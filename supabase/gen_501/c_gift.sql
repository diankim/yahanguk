alter table public.world_pet_visits add column if not exists gift jsonb;
alter table public.world_pet_visits add column if not exists gift_at timestamptz;
create index if not exists idx_world_pet_visits_gift on public.world_pet_visits (owner_id) where gift is not null and gift_at is null;

select pg_temp.yh_fix('world_masil_rules', array[
  $a$"titles": [5, 15, 30],$a$,
  $a$"titles": [5, 15, 30], "gift": {"max": 5, "deny": ["gwiryeong_cho"], "deny_like": ["bj_map_%"]},$a$]);

create or replace function public.world_pet_masil_gift(p_owner uuid, p_pet text, p_item text, p_qty integer)
 returns jsonb language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_masil_rules() -> 'gift'; home uuid; vr public.world_pet_visits%rowtype;
  c public.world_characters%rowtype; inv jsonb; q int := coalesce(p_qty, 0); nm text; pn text;
begin
  perform public.world_sanction_guard();
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  perform public.world_travel_guard('마실 선물');
  if q < 1 or q > (ru ->> 'max')::int then raise exception '선물은 한 가지를 %개까지 쥐여 보낼 수 있습니다.', ru ->> 'max'; end if;
  if p_item is null or p_item = '' then raise exception '보낼 물품을 고르세요.'; end if;
  if exists (select 1 from jsonb_array_elements_text(ru -> 'deny') d where d = p_item)
     or exists (select 1 from jsonb_array_elements_text(ru -> 'deny_like') d where p_item like d) then
    raise exception '% 동무에게 맡길 수 없습니다.', public.world_josa(coalesce((select item_name from public.world_item_catalog where item_id = p_item), p_item), '은', '는') using hint = 'masil_gift_item'; end if;
  select * into c from public.world_characters where owner_id = uid for update;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  if coalesce(c.is_dead, false) or c.downed_at is not null then raise exception '쓰러진 동안에는 선물을 쥐여 보낼 수 없습니다.'; end if;
  if not exists (select 1 from public.world_current_shop(uid)) or public.world_weak_here(uid, 'letter') then
    raise exception '선물은 안전지대에서 쥐여 보낼 수 있습니다.' using hint = 'masil_gift_safe'; end if;
  home := public.world_housing_home(uid);
  select * into vr from public.world_pet_visits where owner_id = p_owner and pet_id = p_pet and home_id = home and done_at is null and until > now() for update;
  if not found then raise exception '놀러 온 손님 동무가 아닙니다.' using hint = 'masil_gone'; end if;
  if vr.gift is not null then raise exception '이 동무는 이미 선물을 물고 있습니다.' using hint = 'masil_gift_has'; end if;
  if exists (select 1 from public.world_blocks k where (k.owner_id = uid and k.blocked_id = p_owner) or (k.owner_id = p_owner and k.blocked_id = uid)) then
    raise exception '선물을 보낼 수 없는 상대입니다.'; end if;
  inv := coalesce(c.inventory, '{}'::jsonb);
  perform public.world_trade_bundle_check(uid, inv, jsonb_build_object(p_item, q));
  if (select category from public.world_item_catalog where item_id = p_item) = 'quest' then raise exception '임무 물품은 맡길 수 없습니다.'; end if;
  if exists (select 1 from public.world_gear_enhance g where g.owner_id = uid and g.item_id = p_item) and coalesce((inv ->> p_item)::int, 0) - q < 1 then
    raise exception '강화한 장비의 마지막 하나는 맡길 수 없습니다.'; end if;
  inv := public.world_inv_add(inv, p_item, -q);
  update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
  update public.world_pet_visits set gift = jsonb_build_object('item', p_item, 'qty', q, 'from', uid, 'from_name', c.character_name) where id = vr.id;
  nm := (select item_name from public.world_item_catalog where item_id = p_item);
  pn := (select coalesce(p.nickname, s.pet_name) from public.world_pets p join public.world_pet_species s using (pet_id) where p.owner_id = p_owner and p.pet_id = p_pet);
  return jsonb_build_object('ok', true, 'inventory', inv,
    'content', public.world_josa(pn, '이', '가') || ' ' || public.world_josa(coalesce(nm, p_item) || ' ' || q || '개', '을', '를') || ' 물었습니다. 마실이 끝나면 가지고 돌아갑니다.');
end $f$;

create or replace function public.world_pet_masil_gifts(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to '' as $f$
begin
  return (select coalesce(jsonb_agg(jsonb_build_object('vid', v.id, 'id', v.pet_id, 'name', coalesce(p.nickname, s.pet_name), 'adult', public.world_pet_look_adult(p.affinity, p.baby_look),
      'skin', p.skin, 'item', v.gift ->> 'item', 'item_name', ci.item_name, 'qty', (v.gift ->> 'qty')::int, 'from_name', coalesce(fc.character_name, v.gift ->> 'from_name'), 'home', v.log ->> 'home') order by v.done_at), '[]'::jsonb)
    from public.world_pet_visits v join public.world_pets p on p.owner_id = v.owner_id and p.pet_id = v.pet_id join public.world_pet_species s on s.pet_id = v.pet_id
    left join public.world_item_catalog ci on ci.item_id = v.gift ->> 'item' left join public.world_characters fc on fc.owner_id = (v.gift ->> 'from')::uuid
   where v.owner_id = p_uid and v.done_at is not null and v.gift is not null and v.gift_at is null);
end $f$;

create or replace function public.world_pet_masil_take(p_visit bigint)
 returns jsonb language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); vr public.world_pet_visits%rowtype; c public.world_characters%rowtype; inv jsonb; it text; q int; fit int; rest int; nm text; pn text; msg text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  perform public.world_pet_masil_settle(uid);
  select * into c from public.world_characters where owner_id = uid for update;
  select * into vr from public.world_pet_visits where id = p_visit and owner_id = uid for update;
  if not found or vr.done_at is null or vr.gift is null or vr.gift_at is not null then raise exception '받을 선물이 없습니다.' using hint = 'masil_gift_none'; end if;
  it := vr.gift ->> 'item'; q := (vr.gift ->> 'qty')::int;
  inv := coalesce(c.inventory, '{}'::jsonb);
  fit := least(q, greatest(0, public.world_bag_room(inv, it, public.world_bag_limit(uid), uid)));
  rest := q - fit;
  if fit > 0 then inv := public.world_inv_add(inv, it, fit); update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid; end if;
  if rest > 0 then perform public.world_letter_spill(uid, jsonb_build_object(it, rest)); end if;
  update public.world_pet_visits set gift_at = now() where id = vr.id;
  nm := coalesce((select item_name from public.world_item_catalog where item_id = it), it);
  pn := (select coalesce(p.nickname, s.pet_name) from public.world_pets p join public.world_pet_species s using (pet_id) where p.owner_id = uid and p.pet_id = vr.pet_id);
  msg := public.world_josa(pn, '이', '가') || ' ' || coalesce(vr.gift ->> 'from_name', '') || '님 집에서 ' || public.world_josa(nm || ' ' || q || '개', '을', '를') || ' 물고 왔습니다.'
    || case when rest > 0 and fit > 0 then ' 가방에 ' || fit || '개, 창고에 ' || rest || '개를 넣었습니다.' when rest > 0 then ' 가방이 가득 차 창고에 넣었습니다.' else ' 가방에 넣었습니다.' end;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (uid, 'masil_gift', '마실 선물', msg, jsonb_build_object('item', it, 'qty', q, 'stored', rest, 'pet', vr.pet_id));
  if (vr.gift ->> 'from') is not null and exists (select 1 from public.world_characters where owner_id = (vr.gift ->> 'from')::uuid) then
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values ((vr.gift ->> 'from')::uuid, 'masil_gift_got', '마실 선물', c.character_name || '님이 동무 ' || pn || '에게 쥐여 보낸 ' || public.world_josa(nm || ' ' || q || '개', '을', '를') || ' 받았습니다.',
      jsonb_build_object('item', it, 'qty', q, 'to', uid));
  end if;
  return jsonb_build_object('ok', true, 'inventory', inv, 'stored', rest, 'from_storage', case when rest > 0 then jsonb_build_object(it, rest) end, 'content', msg);
end $f$;

select pg_temp.yh_fix('world_pet_masil_guests', array[
  $a$'fed', (v.log ->> 'fed') is not null) order by v.at)$a$,
  $a$'fed', (v.log ->> 'fed') is not null, 'gift', v.gift is not null) order by v.at)$a$]);
select pg_temp.yh_fix('world_housing_snapshot', array[
  $a$'guests', public.world_pet_masil_guests(own),$a$,
  $a$'guests', public.world_pet_masil_guests(own), 'gifts', case when own = public.world_housing_home(uid) then public.world_pet_masil_gifts(uid) else '[]'::jsonb end,$a$]);
select pg_temp.yh_fix('world_notify_group', array[
  $a$'outfit_gift', 'masil_arrive')$a$,
  $a$'outfit_gift', 'masil_arrive', 'masil_gift', 'masil_gift_got')$a$]);
select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$  delete from public.world_pet_visits where owner_id = p_uid;$a$,
  $a$  perform public.world_letter_spill((v.gift ->> 'from')::uuid, jsonb_build_object(v.gift ->> 'item', (v.gift ->> 'qty')::int))
    from public.world_pet_visits v where v.owner_id = p_uid and v.gift is not null and v.gift_at is null
     and exists (select 1 from public.world_characters x where x.owner_id = (v.gift ->> 'from')::uuid);
  delete from public.world_pet_visits where owner_id = p_uid;$a$]);

do $g$ declare f text; x text; begin
  foreach f in array array['public.world_pet_masil_gift(uuid,text,text,integer)', 'public.world_pet_masil_gifts(uuid)', 'public.world_pet_masil_take(bigint)'] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop execute format('grant execute on function %s to %I', f, x); end loop;
  end loop;
  grant execute on function public.world_pet_masil_gift(uuid, text, text, integer) to authenticated;
  grant execute on function public.world_pet_masil_take(bigint) to authenticated;
end $g$;
