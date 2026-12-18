create or replace function pg_temp.yh_sub(d text, o text, n text, c int) returns text language plpgsql as $$
begin
  if (length(d) - length(replace(d, o, ''))) / length(o) <> c then raise exception 'anchor % x% : %', c, (length(d) - length(replace(d, o, ''))) / length(o), left(o, 80); end if;
  return replace(d, o, n);
end $$;

alter table public.world_pet_visits add column if not exists taken_at timestamptz;
update public.world_pet_visits set taken_at = coalesce(gift_at, done_at)
 where taken_at is null and done_at is not null and (gift is null or gift_at is not null);
drop index if exists public.idx_world_pet_visits_gift;
create index if not exists idx_world_pet_visits_wait on public.world_pet_visits(owner_id) where taken_at is null;

do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_pet_masil(text, text, uuid)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$    select coalesce(p.nickname, s.pet_name) into pn from public.world_housing_pets hp join public.world_pets p on p.owner_id = hp.keeper_id and p.pet_id = hp.pet_id
      join public.world_pet_species s on s.pet_id = hp.pet_id where hp.keeper_id = uid and hp.pet_id = p_pet;
    if pn is null then raise exception '별채에 둔 동무만 마실을 보낼 수 있습니다.' using hint = 'masil_pet'; end if;$q$,
  $q$    select coalesce(p.nickname, s.pet_name) into pn from public.world_pets p join public.world_pet_species s on s.pet_id = p.pet_id
     where p.owner_id = uid and p.pet_id = p_pet
       and (exists (select 1 from public.world_housing_pets hp where hp.keeper_id = uid and hp.pet_id = p_pet) or exists (select 1 from public.world_pet_profile f where f.owner_id = uid and f.pet_id = p_pet));
    if pn is null then raise exception '별채에 둔 동무나 데리고 다니는 동무만 마실을 보낼 수 있습니다.' using hint = 'masil_pet'; end if;
    if exists (select 1 from public.world_pet_visits v where v.owner_id = uid and v.pet_id = p_pet and v.taken_at is null) then raise exception '지금 나가 있거나 돌아와 기다리는 동무입니다.' using hint = 'pet_away'; end if;$q$, 1);
  d := pg_temp.yh_sub(d, $q$    was := jsonb_build_object('room', (select hp.room from public.world_housing_pets hp where hp.keeper_id = uid and hp.pet_id = p_pet));
    delete from public.world_housing_pets where keeper_id = uid and pet_id = p_pet;$q$,
  $q$    was := jsonb_build_object('room', (select hp.room from public.world_housing_pets hp where hp.keeper_id = uid and hp.pet_id = p_pet),
      'profile', exists (select 1 from public.world_pet_profile f where f.owner_id = uid and f.pet_id = p_pet));
    delete from public.world_housing_pets where keeper_id = uid and pet_id = p_pet;
    delete from public.world_pet_profile where owner_id = uid and pet_id = p_pet;$q$, 1);
  d := pg_temp.yh_sub(d, $q$ ' 마실을 나갔습니다. ' || (ru ->> 'hours') || '시간 뒤에 돌아옵니다.'$q$,
    $q$ ' 마실을 나갔습니다. ' || (ru ->> 'hours') || '시간 뒤에 돌아와 별채 대문 앞에서 기다립니다.'$q$, 1);
  execute d;

  d := pg_get_functiondef('public.world_pet_place(text)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$v.pet_id = p_pet and v.done_at is null)$q$, $q$v.pet_id = p_pet and v.taken_at is null)$q$, 1);
  execute pg_temp.yh_sub(d, $q$지금 다른 곳에 나가 있습니다(마실·동무 유치원). 돌아온 뒤에 둘 수 있습니다.$q$, $q$지금 다른 곳에 나가 있거나 돌아와 별채 대문 앞에서 기다립니다(마실·동무 유치원). 맞이한 뒤에 둘 수 있습니다.$q$, 1);
  d := pg_get_functiondef('public.world_pet_profile_set(text)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$v.pet_id = p_pet and v.done_at is null)$q$, $q$v.pet_id = p_pet and v.taken_at is null)$q$, 1);
  execute pg_temp.yh_sub(d, $q$지금 다른 곳에 나가 있습니다(마실·동무 유치원). 돌아온 뒤에 데리고 다닐 수 있습니다.$q$, $q$지금 다른 곳에 나가 있거나 돌아와 별채 대문 앞에서 기다립니다(마실·동무 유치원). 맞이한 뒤에 데리고 다닐 수 있습니다.$q$, 1);

  d := pg_get_functiondef('public.world_beast_act(text, jsonb)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$v.pet_id = it and v.done_at is null)$q$, $q$v.pet_id = it and v.taken_at is null)$q$, 1);
  d := pg_temp.yh_sub(d, $q$    if (k.was ->> 'profile')::boolean and not exists (select 1 from public.world_pet_profile f where f.owner_id = uid) then insert into public.world_pet_profile(owner_id, pet_id, set_at) values (uid, k.pet_id, now()); end if;
    if k.was ->> 'room' is not null and (select (public.world_pet_slot_info(uid) ->> 'used')::int < (public.world_pet_slot_info(uid) ->> 'cap')::int) then
      insert into public.world_housing_pets(keeper_id, pet_id, room, set_at) values (uid, k.pet_id, (k.was ->> 'room')::int, now()) on conflict do nothing; end if;
$q$, '', 1);
  execute d;

  d := pg_get_functiondef('public.world_pet_masil_brief(uuid)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$'back', v.until <= now())$q$, $q$'back', v.until <= now(), 'done', v.done_at is not null)$q$, 1);
  execute pg_temp.yh_sub(d, $q$where v.owner_id = p_uid and v.done_at is null)$q$, $q$where v.owner_id = p_uid and v.taken_at is null)$q$, 1);
end $m$;

create or replace function public.world_pet_masil_gifts(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'public' as $function$
declare home uuid := public.world_housing_home(p_uid); ppl uuid[];
begin
  ppl := array_remove(array[home, public.world_housing_mate(home)], null);
  if not (p_uid = any(ppl)) then ppl := ppl || p_uid; end if;
  return (select coalesce(jsonb_agg(x.j order by x.t), '[]'::jsonb) from (
    select v.done_at t, jsonb_build_object('vid', v.id, 'src', 'masil', 'keeper', v.owner_id, 'keeper_name', oc.character_name, 'mine', v.owner_id = p_uid,
      'id', v.pet_id, 'name', coalesce(p.nickname, s.pet_name), 'adult', public.world_pet_look_adult(p.affinity, p.baby_look), 'skin', p.skin,
      'item', v.gift ->> 'item', 'item_name', ci.item_name, 'qty', (v.gift ->> 'qty')::int, 'from_name', coalesce(fc.character_name, v.gift ->> 'from_name'), 'home', v.log ->> 'home', 'note', v.note) j
      from public.world_pet_visits v join public.world_pets p on p.owner_id = v.owner_id and p.pet_id = v.pet_id join public.world_pet_species s on s.pet_id = v.pet_id
      left join public.world_characters oc on oc.owner_id = v.owner_id
      left join public.world_item_catalog ci on ci.item_id = v.gift ->> 'item' left join public.world_characters fc on fc.owner_id = (v.gift ->> 'from')::uuid
     where v.owner_id = any(ppl) and v.taken_at is null and (v.done_at is not null or v.until <= now())
    union all
    select k.until, jsonb_build_object('vid', null, 'src', 'kinder', 'keeper', k.owner_id, 'keeper_name', oc.character_name, 'mine', k.owner_id = p_uid,
      'id', k.pet_id, 'name', coalesce(p.nickname, s.pet_name), 'adult', public.world_pet_look_adult(p.affinity, p.baby_look), 'skin', p.skin)
      from public.world_beast_kinder k join public.world_pets p on p.owner_id = k.owner_id and p.pet_id = k.pet_id join public.world_pet_species s on s.pet_id = k.pet_id
      left join public.world_characters oc on oc.owner_id = k.owner_id
     where k.owner_id = any(ppl) and k.pet_id is not null and k.until <= now()) x);
end $function$;

create or replace function public.world_pet_masil_take(p_visit bigint)
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare uid uuid := public.fn_owner_auth_uid(); vr public.world_pet_visits%rowtype; c public.world_characters%rowtype; inv jsonb; it text; q int; fit int := 0; rest int := 0; nm text; pn text; msg text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  perform public.world_pet_masil_settle(uid);
  select * into c from public.world_characters where owner_id = uid for update;
  select * into vr from public.world_pet_visits where id = p_visit and owner_id = uid for update;
  if not found or vr.done_at is null or vr.taken_at is not null then raise exception '맞이할 동무가 없습니다.' using hint = 'masil_gift_none'; end if;
  inv := coalesce(c.inventory, '{}'::jsonb);
  pn := (select coalesce(p.nickname, s.pet_name) from public.world_pets p join public.world_pet_species s using (pet_id) where p.owner_id = uid and p.pet_id = vr.pet_id);
  msg := public.world_josa(pn, '이', '가') || ' 돌아왔습니다. ' || coalesce(vr.note, '');
  if vr.gift is not null and vr.gift_at is null then
    it := vr.gift ->> 'item'; q := (vr.gift ->> 'qty')::int;
    fit := least(q, greatest(0, public.world_bag_room(inv, it, public.world_bag_limit(uid), uid)));
    rest := q - fit;
    if fit > 0 then inv := public.world_inv_add(inv, it, fit); update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid; end if;
    if rest > 0 then perform public.world_letter_spill(uid, jsonb_build_object(it, rest)); end if;
    nm := coalesce((select item_name from public.world_item_catalog where item_id = it), it);
    msg := msg || ' ' || coalesce(vr.gift ->> 'from_name', '') || '님 집에서 ' || public.world_josa(nm || ' ' || q || '개', '을', '를') || ' 물고 왔습니다.'
      || case when rest > 0 and fit > 0 then ' 가방에 ' || fit || '개, 창고에 ' || rest || '개를 넣었습니다.' when rest > 0 then ' 가방이 가득 차 창고에 넣었습니다.' else ' 가방에 넣었습니다.' end;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (uid, 'masil_gift', '마실 선물', msg, jsonb_build_object('item', it, 'qty', q, 'stored', rest, 'pet', vr.pet_id));
    if (vr.gift ->> 'from') is not null and exists (select 1 from public.world_characters where owner_id = (vr.gift ->> 'from')::uuid) then
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values ((vr.gift ->> 'from')::uuid, 'masil_gift_got', '마실 선물', c.character_name || '님이 동무 ' || pn || '에게 쥐여 보낸 ' || public.world_josa(nm || ' ' || q || '개', '을', '를') || ' 받았습니다.',
        jsonb_build_object('item', it, 'qty', q, 'to', uid));
    end if;
  end if;
  update public.world_pet_visits set taken_at = now(), gift_at = case when gift is not null then coalesce(gift_at, now()) end where id = vr.id;
  return jsonb_build_object('ok', true, 'pet', vr.pet_id, 'inventory', inv, 'stored', rest, 'from_storage', case when rest > 0 then jsonb_build_object(it, rest) end, 'content', msg);
end $function$;
