lock table public.world_characters, public.world_expeditions, public.world_character_equipment, public.world_item_catalog, public.world_pet_visits in access exclusive mode;
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;
create or replace function public.world_exg_rules() returns jsonb language plpgsql immutable as $f$ begin return '{
  "exg": {"march": "combat", "trail": "gather", "night": "craft"},
  "names": {"combat": "전투", "gather": "채집", "craft": "제작"},
  "xp_pct": {"120": 10, "240": 15, "480": 20},
  "drop": {"base": {"15": 0, "30": 0, "60": 0, "120": 30, "240": 50, "480": 100},
           "map": {"15": 15, "30": 15, "60": 15, "120": 50, "240": 100, "480": 100}},
  "two": {"480": 30},
  "map_n": {"15": 2, "30": 2, "60": 2, "120": 2, "240": 3, "480": 6}
}'::jsonb; end $f$;
revoke all on function public.world_exg_rules() from public, anon;
grant execute on function public.world_exg_rules() to authenticated;

create or replace function public.world_skill_add_many(p_sp jsonb, p_add jsonb) returns jsonb language plpgsql immutable as $f$
declare r jsonb := coalesce(p_sp, '{}'::jsonb); k text; v jsonb;
begin
  for k, v in select * from jsonb_each(coalesce(p_add, '{}'::jsonb)) loop r := public.world_skill_add(r, k, v::text::int); end loop;
  return r;
end $f$;
revoke all on function public.world_skill_add_many(jsonb, jsonb) from public, anon, authenticated;

select pg_temp.yh_fix('world_expedition_start(uuid,integer,text,jsonb)', array[
$a$if k in ('tonic', 'herbal_extract', 'herb', 'ward_talisman', 'seal_paper', 'revival_charm', 'travel_ration') and jsonb_typeof(v) = 'number' then$a$,
$b$if k in ('tonic', 'herbal_extract', 'herb', 'ward_talisman', 'seal_paper', 'revival_charm', 'travel_ration', 'trail_map') and jsonb_typeof(v) = 'number' then$b$]);

select pg_temp.yh_fix('world_expedition_start(uuid,integer,text)', array[
$a$  PERFORM set_config('yh.exp_sup', '', true);$a$,
$b$  IF coalesce((nullif(current_setting('yh.exp_sup', true), '')::jsonb ->> 'trail_map')::int, 0) > 0 THEN
    q := (public.world_exg_rules() #>> array['map_n', p_minutes::text])::int;
    IF coalesce((inv ->> 'trail_map')::int, 0) < q THEN RAISE EXCEPTION '%', format('비경 지도가 %s장 필요합니다. (가진 것 %s장)', q, coalesce((inv ->> 'trail_map')::int, 0)) USING HINT = 'trail_map'; END IF;
    sup := sup || jsonb_build_object('trail_map', q); inv := public.world_inv_add(inv, 'trail_map', -q);
  END IF;
  PERFORM set_config('yh.exp_sup', '', true);$b$]);

select pg_temp.yh_fix('world_expedition_complete(boolean)', array[
$a$full_gear text; mt jsonb := '{}'::jsonb;$a$,
$b$full_gear text; mt jsonb := '{}'::jsonb; exg_add jsonb := '{}'::jsonb; exr jsonb := public.world_exg_rules(); exn int := 0; exk text; exl text; exa int; exm boolean;$b$,
$a$if e.settled_rounds >= total_rounds and ended = 'complete' and e.minutes >= 60 and depth_ >= 2 and random() < (case depth_ when 2 then 0.04 else 0.08 end) then$a$,
$b$exm := coalesce((e.supplies ->> 'trail_map')::int, 0) > 0;
    if e.settled_rounds >= total_rounds and ended = 'complete' and random() * 100 < coalesce((exr #>> array['drop', case when exm then 'map' else 'base' end, e.minutes::text])::numeric, 0) then
      exn := case when exm and random() * 100 < coalesce((exr #>> array['two', e.minutes::text])::numeric, 0) then 2 else 1 end;
      for exk in select (array['exg_march_2', 'exg_trail_2', 'exg_night_2'])[1 + floor(random() * 3)::int] from generate_series(1, exn) loop
        loot := public.world_inv_add(loot, exk, 1);
        lg := lg || jsonb_build_array('원정길에서 ' || (select item_name from public.world_item_catalog where item_id = exk) || '을(를) 얻었습니다.');
      end loop;
    end if;
    if false then$b$,
$a$for k, q in select key, value::text::int from jsonb_each(sup) where value::text::int > 0 loop inv := public.world_inv_add(inv, k, q); end loop;$a$,
$b$sup := sup - 'trail_map';
  for k, q in select key, value::text::int from jsonb_each(sup) where value::text::int > 0 loop inv := public.world_inv_add(inv, k, q); end loop;$b$,
$a$from jsonb_each(e.supplies) s loop$a$,
$b$from jsonb_each(e.supplies) s where s.key <> 'trail_map' loop$b$,
$a$if e.settled_rounds > 0 then
$a$,
$b$if e.settled_rounds >= total_rounds and ended = 'complete' and (exr -> 'xp_pct') ? e.minutes::text then
      for exk in select jsonb_object_keys(exr -> 'exg') loop
        nxt := case when coalesce((inv ->> ('exg_' || exk || '_1'))::int, 0) > 0 then 'exg_' || exk || '_1'
                    when coalesce((inv ->> ('exg_' || exk || '_2'))::int, 0) > 0 then 'exg_' || exk || '_2' end;
        continue when nxt is null;
        exl := case exr #>> array['exg', exk] when 'combat' then public.world_job_line(c.job_key)
                 when 'gather' then case c.gathering_profession when 'mining' then 'mining' when 'fishing' then 'fishing' else 'foraging' end
                 else public.world_craft_line_of(c.crafting_profession) end;
        continue when exl is null;
        exa := greatest(1, coalesce((c.skill_progress -> exl ->> 'rank')::int, 1));
        exa := case when exa >= public.world_skill_line_rank(1000000000) then 0
                    else round((public.world_skill_line_xp(exa + 1) - public.world_skill_line_xp(exa)) * (exr #>> array['xp_pct', e.minutes::text])::numeric / 100)::int end;
        inv := public.world_inv_add(public.world_inv_add(inv, nxt, -1), left(nxt, length(nxt) - 1) || (right(nxt, 1)::int - 1)::text, 1);
        if exa > 0 then exg_add := exg_add || jsonb_build_object(exl, coalesce((exg_add ->> exl)::int, 0) + exa); end if;
        lg := lg || jsonb_build_array((select item_name from public.world_item_catalog where item_id = nxt) || ' — '
          || case when exa > 0 then public.world_line_name(exl) || ' 숙련 경험 +' || exa else public.world_line_name(exl) || ' 기술이 이미 최고 단계' end
          || case when right(nxt, 1) = '1' then '. 다 닳아 부서졌습니다.' else '. 한 번 더 쓸 수 있습니다.' end);
      end loop;
    end if;
    if false then
$b$,
$a$skill_progress = public.world_skill_add(public.world_skill_add(public.world_skill_add(skill_progress, public.world_idle_skill_for(uid, 'training'), cxp / 2), 'foraging', gxp / 2), 'tracking', ixp / 2),$a$,
$b$skill_progress = public.world_skill_add_many(public.world_skill_add(public.world_skill_add(public.world_skill_add(skill_progress, public.world_idle_skill_for(uid, 'training'), cxp / 2), 'foraging', gxp / 2), 'tracking', ixp / 2), exg_add),$b$]);

select pg_temp.yh_fix('world_equip_item(text)', array[
$a$ inv:=coalesce(c.inventory,'{}'::jsonb);
 if coalesce((inv->>p_item_id)::int,0)<1 then raise exception '소지하지 않은 물품입니다.'; end if;$a$,
$b$ if p_item_id ~ '^exg_' then raise exception '원정 장신구는 끼지 않아도 가방에 있으면 원정에서 저절로 씁니다.' using hint = 'exg'; end if;
 inv:=coalesce(c.inventory,'{}'::jsonb);
 if coalesce((inv->>p_item_id)::int,0)<1 then raise exception '소지하지 않은 물품입니다.'; end if;$b$]);

delete from public.world_character_equipment where item_id like 'exg\_%';

update public.world_item_catalog i set equipment_traits = jsonb_build_object('trait', i.equipment_traits ->> 'trait', 'exg', x.k),
  description = case when right(i.item_id, 2) = '_0' then '다 닳아 부서진 원정 장신구. 효과가 없고 싸게 팔린다.'
    else '가방에 넣어 두면 2시간 이상 원정을 끝까지 다녀왔을 때 저절로 써서, ' || x.d || ' 기술에 다음 단계까지 필요한 경험의 몫(2시간 10%·4시간 15%·8시간 20%)을 채운다. 원정 두 번이면 부서진다.' end
from (values ('march', '직업 전투'), ('trail', '생활 전문화 채집'), ('night', '생활 전문화 제작')) x(k, d)
where i.item_id like 'exg\_' || x.k || '\_%';

update public.world_item_catalog set description = '원정대가 그려 온 숨은 길. 안전지대 밖에서 펼치면 그 지역의 비경이 3시간 동안 열린다(채집량 +50%·희귀품 +10%·단서 +10%). 원정 보급품으로 챙기면 원정 장신구가 더 잘 나온다.'
 where item_id = 'trail_map';

do $g$ declare r record; begin
  for r in with f as (select o.rolname owner, p.prosrc from pg_proc p join pg_roles o on o.oid = p.proowner
                       where p.prosecdef and p.pronamespace = 'public'::regnamespace and o.rolname <> 'postgres'),
    c as (select distinct f.owner, m[1] callee from f, regexp_matches(f.prosrc, 'public\.(world_[a-z0-9_]+)\(', 'g') m
           where m[1] = any (array['world_exg_rules', 'world_skill_add_many', 'world_line_name', 'world_skill_line_xp', 'world_skill_line_rank', 'world_job_line', 'world_craft_line_of']))
    select c.owner, q.oid::regprocedure fn from c join pg_proc q on q.proname = c.callee and q.pronamespace = 'public'::regnamespace
    where not has_function_privilege(c.owner, q.oid, 'execute')
  loop execute format('grant execute on function %s to %I', r.fn, r.owner); end loop;
end $g$;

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

create or replace function public.world_well_beat(p_fight uuid, p_kind text, p_round int, p_every int)
 returns boolean language plpgsql immutable set search_path to '' as $f$
declare r int := 0; i int := 0;
begin
  if p_round is null or p_round < 1 then return false; end if;
  if coalesce(p_every, 0) <= 1 then return true; end if;
  loop
    r := r + p_every - 1 + get_byte(decode(md5(p_fight::text || p_kind || r::text), 'hex'), 0) % 3;
    if r = p_round then return true; end if;
    if r > p_round then return false; end if;
    i := i + 1; exit when i > 1000;
  end loop;
  return false;
end $f$;
revoke all on function public.world_well_beat(uuid, text, int, int) from public, anon, authenticated;

select pg_temp.yh_fix('world_well_rules', array[
  $a$"turn_s": 30,$a$, $a$"turn_s": 30, "turn_by": [[1, 20], [51, 15], [101, 10], [151, 7]], "rush": {"pct": 10, "max": 3},$a$,
  $a$넷째 라운드마다 바닥이 꺼진다. 그 라운드에$a$, $a$3~5라운드마다 바닥이 꺼진다(한 라운드 전에 알림). 그 라운드에$a$,
  $a$셋째 라운드마다 숨이 막힌다.$a$, $a$2~4라운드마다 숨이 막힌다(한 라운드 전에 알림).$a$,
  $a$파수꾼이 되살아난 뒤에는 셋째 라운드마다 바닥이 꺼진다.$a$, $a$파수꾼이 되살아난 뒤에는 2~4라운드마다 바닥이 꺼진다.$a$]);

select pg_temp.yh_fix('world_well_hook', array[
  $a$when 'fast' = any(mon) then (num ->> 'fast_s')::int else (num ->> 'turn_s')::int end);$a$,
  $a$when 'fast' = any(mon) then least((num ->> 'fast_s')::int, coalesce((select (x ->> 1)::int from jsonb_array_elements(num -> 'turn_by') x where (x ->> 0)::int <= coalesce((w ->> 'floor')::int, 1) order by (x ->> 0)::int desc limit 1), (num ->> 'turn_s')::int)) else coalesce((select (x ->> 1)::int from jsonb_array_elements(num -> 'turn_by') x where (x ->> 0)::int <= coalesce((w ->> 'floor')::int, 1) order by (x ->> 0)::int desc limit 1), (num ->> 'turn_s')::int) end);$a$,
  $a$'due', (select coalesce(jsonb_agg(jsonb_build_object('k', d.k, 'text', d.t)), '[]'::jsonb) from (select 'collapse' k, '이번 라운드에 바닥이 꺼진다 — 「방어」로 버텨야 한다.' t, (num ->> 'collapse_every')::int e union all select 'suffocate', '이번 라운드에 숨이 막힌다 — 「방어」나 「물품」으로 숨을 골라야 한다.', (num ->> 'breath_every')::int) d
          where d.k = any(mon) and coalesce((select x.round from public.world_pfights x where x.fight_id = p_fight), 0) % d.e = 0),$a$, $a$'due', (select coalesce(jsonb_agg(jsonb_build_object('k', d.k, 'text', d.t) order by d.o), '[]'::jsonb) from (values
            ('collapse', '이번 라운드에 바닥이 꺼진다 — 「방어」로 버텨야 한다.', 'collapse', 0, 1),
            ('suffocate', '이번 라운드에 숨이 막힌다 — 「방어」나 「물품」으로 숨을 골라야 한다.', 'breath', 0, 2),
            ('collapse', '다음 라운드에 바닥이 꺼진다 — 「방어」를 준비하자.', 'collapse', 1, 3),
            ('suffocate', '다음 라운드에 숨이 막힌다 — 「방어」나 「물품」을 준비하자.', 'breath', 1, 4)) d(k, t, b, off, o)
          where d.k = any(mon) and public.world_well_beat(p_fight, d.b, coalesce((select x.round from public.world_pfights x where x.fight_id = p_fight), 0) + d.off,
            case when d.b = 'breath' then (num ->> 'breath_every')::int when 'collapse_revive' = any(tg_on) and coalesce((w ->> 'revived')::int, 0) > 0 then (num ->> 'collapse_rv')::int else (num ->> 'collapse_every')::int end)),$a$,
  $a$'poison_suffocate' = any(tg_on) and f.round % (num ->> 'breath_every')::int = 0 then 2$a$,
  $a$'poison_suffocate' = any(tg_on) and public.world_well_beat(p_fight, 'breath', f.round, (num ->> 'breath_every')::int) then 2$a$,
  $a$'suffocate' = any(mon) and f.round % (num ->> 'breath_every')::int = 0 and a not in$a$,
  $a$'suffocate' = any(mon) and public.world_well_beat(p_fight, 'breath', f.round, (num ->> 'breath_every')::int) and a not in$a$,
  $a$'collapse' = any(mon) and f.round % (case when 'collapse_revive' = any(tg_on) and coalesce((w ->> 'revived')::int, 0) > 0 then (num ->> 'collapse_rv')::int else (num ->> 'collapse_every')::int end) = 0 and a <> 'guard'$a$,
  $a$'collapse' = any(mon) and public.world_well_beat(p_fight, 'collapse', f.round, case when 'collapse_revive' = any(tg_on) and coalesce((w ->> 'revived')::int, 0) > 0 then (num ->> 'collapse_rv')::int else (num ->> 'collapse_every')::int end) and a <> 'guard'$a$]);

create or replace function public.world_well_rush_ok(p_run uuid, p_floor int)
 returns int language plpgsql security definer set search_path to '' as $f$
declare ru jsonb := public.world_well_rules(); nm jsonb; best int; k int := 0; n int;
begin
  nm := public.world_well_num(ru, p_floor) -> 'rush';
  if nm is null or random() * 100 >= (nm ->> 'pct')::numeric then return 0; end if;
  select min(coalesce((s.got ->> 'tbest')::int, 0)) into best from public.world_bijang_members b left join public.world_well_state s on s.owner_id = b.owner_id
   where b.run_id = p_run and b.entered and b.well ->> 'out' is null;
  for n in p_floor + 1 .. p_floor + (nm ->> 'max')::int loop
    exit when n > coalesce(best, 0) or n % 10 = 0 or n % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int or n + 1 > (ru ->> 'bottom')::int;
    k := k + 1;
  end loop;
  return k;
end $f$;
revoke all on function public.world_well_rush_ok(uuid, int) from public, anon, authenticated;

select pg_temp.yh_fix('world_well_floor', array[
  $a$    t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (w ->> 'floor')::int + 1));
    update public.world_bijang_runs set well = w || jsonb_build_object('next', t), updated_at = now() where run_id = p_run;$a$,
  $a$    t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (w ->> 'floor')::int + 1));
    t := t || jsonb_build_object('rush', public.world_well_rush_ok(p_run, (w ->> 'floor')::int));
    update public.world_bijang_runs set well = w || jsonb_build_object('next', t), updated_at = now() where run_id = p_run;$a$]);

select pg_temp.yh_fix('world_well_act_in', array[
  $a$if p_act in ('descend', 'slide') then$a$, $a$if p_act in ('descend', 'slide', 'rush') then$a$,
  $a$    if p_act = 'slide' then
      if not 'slide' = any(mon)$a$,
  $a$    if p_act = 'rush' then
      if coalesce((t ->> 'rush')::int, 0) < 1 then raise exception '이 층에는 빠른 물길이 없습니다.'; end if;
      perform public.world_bijang_say(p_run, jsonb_build_array('빠른 물길에 몸을 맡겨 이미 지나 본 ' || (t ->> 'rush') || '층을 단숨에 건너뛰었다.'));
      t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (t ->> 'floor')::int + (t ->> 'rush')::int));
    elsif p_act = 'slide' then
      if not 'slide' = any(mon)$a$]);

select pg_temp.yh_fix('world_well_view', array[
  $a$'slide', 'slide' = any(mon)) end,$a$, $a$'slide', 'slide' = any(mon), 'rush', coalesce((nx ->> 'rush')::int, 0)) end,$a$]);

select pg_temp.yh_fix('world_pfight_snapshot', array[
  $a$'monster', f.monster_name, 'rank', f.rank,$a$, $a$'monster', f.monster_name, 'kind', (select rm.kind from public.world_region_monsters rm where rm.monster_id = f.monster_id limit 1), 'rank', f.rank,$a$,
  $a$'turn_id', f.turn_id,$a$, $a$'turn_id', f.turn_id, 'turn_ends', case when f.status = 'fight' then f.round_ends end, 'turn_len', case when f.status = 'fight' and exists (select 1 from public.world_bijang_fights bf where bf.fight_id = f.fight_id) then coalesce((public.world_well_hook(f.fight_id, null, 'secs', null) ->> 's')::int, 30) end,$a$]);

do $g$ declare r record; begin
  for r in select distinct o.rolname owner, q.oid::regprocedure fn from pg_proc p join pg_roles o on o.oid = p.proowner
    join pg_proc q on q.proname in ('world_well_beat', 'world_well_rush_ok') and q.pronamespace = 'public'::regnamespace
   where p.pronamespace = 'public'::regnamespace and p.proname in ('world_well_hook', 'world_well_floor', 'world_well_act_in', 'world_well_view') and o.rolname <> 'postgres'
     and not has_function_privilege(o.rolname, q.oid, 'execute')
  loop execute format('grant execute on function %s to %I', r.fn, r.owner); end loop;
end $g$;

do $wtx$ declare d text := pg_get_functiondef('public.world_well_rules()'::regprocedure); n text; begin
  n := replace(replace(replace(d,
    $a${who} 한 사람의 이름을 물밑으로 부르기 시작한다 — 셋을 세면 끌려 들어간다.$a$, $a${who} 이름 하나를 물밑으로 부른다. 셋을 세면 끌려간다.$a$),
    $a${who} 우물물을 한껏 머금는다. 다음 라운드에 쏟아 낸다.$a$, $a${who} 우물물을 한껏 머금는다.$a$),
    $a$맞은 사람이 「물품」 쓰기 · 누구든 정화 향·바람 부채$a$, $a$맞은 사람 「물품」 · 정화 향·바람 부채$a$);
  if n = d or position('셋을 세면 끌려 들어간다' in n) > 0 or position('다음 라운드에 쏟아 낸다' in n) > 0 or position('맞은 사람이 「물품」 쓰기' in n) > 0 then raise exception 'well text fix failed'; end if;
  execute n;
end $wtx$;

do $sf$
declare v_n int := 0; r record;
begin
  for r in select * from (values
    ('nk_isle','어귀의 산호석 담 아래', array['coral_stone','fd_hw_dried_tuna']),
    ('rb_spring','어귀의 대추야자 그늘', array['red_spice_pod','red_salt']),
    ('bu_town','어귀의 포도 말림 벽', array['fd_hw_raisin']),
    ('gr_city','어귀의 호두나무 돌담', array['fd_hw_pomegranate'])) v(reg, nm, items)
  loop
    if exists (select 1 from unnest(r.items) i where not exists (select 1 from public.world_item_catalog c where c.item_id = i)) then
      raise exception 'safe spot item missing %', r.items;
    end if;
    update public.world_gathering_spots g
       set loot_items = g.loot_items || array(select i from unnest(r.items) i where not (i = any(g.loot_items)))
      from public.world_exploration_nodes n
     where n.node_id = g.node_id and n.region_id = r.reg and g.spot_name = r.nm;
    if not found then raise exception 'safe spot not found % %', r.reg, r.nm; end if;
    v_n := v_n + 1;
  end loop;
  if v_n <> 4 then raise exception 'safe spot count %', v_n; end if;
end $sf$;

update public.world_patch_notes set body = body || $N$

- [원정] 원정 장신구(행군 노리개·비경 호신부·야행 탈)를 끼지 않아도 됩니다. 가방에 넣어 두면 2시간 이상 원정을 끝까지 다녀왔을 때 저절로 써서, 노리개는 지금 직업의 전투 기술, 호신부는 생활 전문화 채집 기술, 탈은 생활 전문화 제작 기술에 다음 단계까지 필요한 경험의 일부(2시간 10%·4시간 15%·8시간 20%)를 채웁니다. 종류마다 하나씩, 닳은 것부터 쓰고 두 번 쓰면 부서집니다. 예전 효과(원정 경험치·비경 찾기·보급품 아끼기 등)는 없어지고, 끼고 있던 원정 장신구는 가방으로 돌아갑니다.
- [원정] 원정 장신구가 나오는 때가 바뀌었습니다. 원정지 깊이와 상관없이 끝까지 다녀오면 2시간 30%·4시간 50%·8시간은 반드시 하나 나옵니다.
- [원정] 비경 지도를 원정 보급품으로 챙길 수 있습니다(15분~2시간 2장·4시간 3장·8시간 6장). 챙기면 원정 장신구가 더 잘 나와 15분~1시간 15%·2시간 50%·4시간 반드시 하나·8시간은 30% 확률로 둘이 됩니다.
- [별채] 마실 온 손님 동무에게 선물을 쥐여 보낼 수 있습니다. 집주인(과 정인)이 안전지대에서 손님 동무를 골라 한 가지를 5개까지 맡기면, 마실이 끝난 뒤 동무가 대문 앞에서 머리 위에 노란 「?」를 띄우고 기다립니다. 동무 주인이 별채에서 그 동무를 누르면 가방(가득 차면 창고)으로 받습니다. 귀령초·비장도·임무 물품·거래할 수 없는 물품은 맡길 수 없고, 이동·원정·자율 활동 중에는 쥐여 보낼 수 없습니다.
- [깊은 우물] 싸움에서 내 차례에 남은 시간이 줄어드는 막대로 보입니다. 차례 시간은 깊이 내려갈수록 짧아집니다(1~50층 20초·51~100층 15초·101~150층 10초·151~200층 7초).
- [깊은 우물] 「무너지는 바닥」·「숨 막힘」이 정해진 박자 대신 매번 조금씩 다른 라운드에 일어나고, 한 라운드 전에 「다음 라운드에 …」 띠로 미리 알려 줍니다.
- [깊은 우물] 이미 내려가 본 층을 지날 때 가끔 「빠른 물길」이 생겨, 타면 몇 층을 한 번에 건너뜁니다(우두머리 층·쉬는 방 앞에서 멈춤). 함께 내려가는 일행 모두가 가 본 층만 건너뛰고, 건너뛴 층의 상자·징표·벼림은 받지 않습니다.
- [싸움 화면] 깊은 우물 싸움에서 우두머리 수법은 체력바 아래 시전바로, 내 차례 막대·우물 줄(층·특수 행동·도구)은 아래 내 행동 칸으로 옮겼습니다. 보스 칸 가운데에는 흐린 우물방 위에 요괴가 섭니다.
- [싸움 화면] 우물·파티 토벌·현장 토벌에 요괴 갈래마다 다른 그림이 나오고, 때리면 요괴가 번쩍이며 밀려납니다. 내가 맞으면 화면 가장자리가 붉게 물듭니다. 파티 토벌·현장 토벌은 바탕에 그 지역 풍경을 흐리게 깔고, 이름 줄을 「Lv · 이름 · 등급 · 갈래」로 맞췄습니다(무기 줄의 「효과 좋음」은 갈래 칩과 같은 뜻이라 뺐습니다).$N$
where note_id = '5.0.0';
update public.world_patch_notes set body = replace(body, $N$세로가 짧은 휴대폰에서는 파티원 칸이 한 줄로 뜨고 라운드 칩이 「n라운드」 옆으로 올라가, 맵이 더 크게 보이면서 행동 단추도 한 화면에 들어옵니다.$N$, $N$세로가 짧은 휴대폰에서는 파티원 칸이 한 줄로 뜨고 라운드 칩이 「n라운드」 옆으로 올라가, 맵이 더 크게 보이면서 행동 단추도 한 화면에 들어옵니다. 휴대폰 세로 화면에서 파티원 칸을 아래에 두면 파티원이 많아질 때 파티원 칸과 화면을 두 번 내려야 하고, 기종에 따라 파티원 목록이 늘 잘려 보일 수 있기 때문에 파티원 칸은 상단에 위치합니다.$N$) where note_id = '5.0.0' and strpos(body, $N$세로가 짧은 휴대폰에서는 파티원 칸이 한 줄로 뜨고 라운드 칩이 「n라운드」 옆으로 올라가, 맵이 더 크게 보이면서 행동 단추도 한 화면에 들어옵니다.$N$) > 0;
update public.world_app_meta set value = '20261217190100' where key = 'db_version';
