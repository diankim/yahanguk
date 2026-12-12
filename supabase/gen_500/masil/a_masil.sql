create or replace function public.world_masil_rules()
 returns jsonb language plpgsql immutable set search_path to '' as $f$
begin
  return '{
    "per_day": 1, "hours": 4, "guests": 3, "active_days": 2, "affinity": 3, "pat": 1, "feed": 1, "food": "pet_food", "show": 5, "titles": [5, 15, 30],
    "notes": {
      "head": "{집}님 {곳}에 다녀왔습니다.",
      "place": {"yard": "마당", "house": "별채"},
      "furn": ["{가구} 곁에서 한참을 놀다 왔는지, 털 끝에 낯선 집 냄새가 배어 있습니다.", "{가구} 쪽을 자꾸 돌아보는 걸 보니, 거기가 꽤 마음에 들었던 모양입니다."],
      "pat": ["그 집 주인이 쓰다듬어 주었는지, 돌아와서도 머리를 내밀며 눈을 가늘게 뜹니다.", "정수리 털이 반들반들합니다. 누군가 한참 쓰다듬어 준 듯합니다."],
      "fed": ["배를 두둑이 채우고 왔는지, 돌아오자마자 꾸벅꾸벅 졸기 시작합니다.", "입가에 무언가 먹은 흔적이 남아 있습니다. 슬쩍 닦아 주자 꼬리를 흔듭니다."],
      "met": ["다른 손님 동무를 만나고 왔는지, 대문 쪽을 몇 번이나 돌아봅니다.", "낯선 동무와 뛰어놀았는지 숨을 고르며 발을 동동 구릅니다."],
      "none": ["낯선 집을 한 바퀴 돌고 왔는지, 발바닥에 흙이 묻어 있습니다.", "남의 집 볕을 조용히 쬐다 왔는지 털이 보송보송합니다."]
    }
  }'::jsonb;
end $f$;

create table if not exists public.world_pet_visits (
  id bigserial primary key,
  owner_id uuid not null, pet_id text not null, home_id uuid not null,
  at timestamptz not null default now(), until timestamptz not null, day date not null,
  done_at timestamptz, was jsonb not null default '{}'::jsonb, log jsonb not null default '{}'::jsonb, note text, first boolean not null default false);
create index if not exists idx_world_pet_visits_owner on public.world_pet_visits (owner_id, at desc);
create index if not exists idx_world_pet_visits_home on public.world_pet_visits (home_id, until) where done_at is null;
create table if not exists public.world_pet_visit_book (
  owner_id uuid primary key, homes jsonb not null default '[]'::jsonb, updated_at timestamptz not null default now());
alter table public.world_pet_visits enable row level security;
alter table public.world_pet_visit_book enable row level security;
revoke all on public.world_pet_visits, public.world_pet_visit_book from public, anon, authenticated;
revoke all on sequence public.world_pet_visits_id_seq from public, anon, authenticated;

create or replace function public.world_pet_masil_settle(p_uid uuid)
 returns integer language plpgsql security definer set search_path to '' as $f$
declare v public.world_pet_visits%rowtype; ru jsonb := public.world_masil_rules(); h public.world_housing%rowtype; nm text; fu text; met boolean; parts text[]; lines jsonb;
  bk jsonb; nw boolean; n int := 0; grew boolean := false; pick text; rm text;
begin
  if p_uid is null then return 0; end if;
  for v in select * from public.world_pet_visits where owner_id = p_uid and done_at is null and until <= now() order by id for update skip locked loop
    select * into h from public.world_housing where owner_id = v.home_id;
    nm := (select character_name from public.world_characters where owner_id = v.home_id);
    rm := public.world_pet_masil_room(v.home_id)::text;
    fu := (select c.item_name from jsonb_array_elements(coalesce(h.items, '[]'::jsonb)) x join public.world_item_catalog c on c.item_id = 'hf_' || (x ->> 'k')
            where coalesce(x ->> 'm', '0') = rm order by (c.equipment_traits ? 'pet') desc, random() limit 1);
    met := exists (select 1 from public.world_pet_visits o where o.home_id = v.home_id and o.owner_id <> v.owner_id and o.at < v.until and o.until > v.at);
    parts := array[replace(replace(ru -> 'notes' ->> 'head', '{집}', coalesce(nm, '어느 조사원')), '{곳}', ru -> 'notes' -> 'place' ->> case when rm = '3' then 'yard' else 'house' end)];
    foreach pick in array array['pat', 'fed', 'met', 'furn'] loop
      exit when array_length(parts, 1) >= 3;
      if (pick = 'pat' and (v.log ->> 'pat') is not null) or (pick = 'fed' and (v.log ->> 'fed') is not null) or (pick = 'met' and met) or (pick = 'furn' and fu is not null) then
        lines := ru -> 'notes' -> pick;
        parts := parts || replace(lines ->> (floor(random() * jsonb_array_length(lines)))::int, '{가구}', '「' || coalesce(fu, '') || '」');
      end if;
    end loop;
    if array_length(parts, 1) = 1 then lines := ru -> 'notes' -> 'none'; parts := parts || (lines ->> (floor(random() * jsonb_array_length(lines)))::int); end if;
    insert into public.world_pet_visit_book(owner_id) values (p_uid) on conflict (owner_id) do nothing;
    select homes into bk from public.world_pet_visit_book where owner_id = p_uid for update;
    nw := not (bk ? v.home_id::text);
    if nw then update public.world_pet_visit_book set homes = homes || to_jsonb(v.home_id::text), updated_at = now() where owner_id = p_uid; grew := true; end if;
    update public.world_pets set affinity = least(300, affinity + (ru ->> 'affinity')::int) where owner_id = p_uid and pet_id = v.pet_id;
    if (v.was ->> 'profile')::boolean and not exists (select 1 from public.world_pet_profile f where f.owner_id = p_uid) then
      insert into public.world_pet_profile(owner_id, pet_id, set_at) values (p_uid, v.pet_id, now());
    elsif v.was ? 'room' and not exists (select 1 from public.world_pet_profile f where f.owner_id = p_uid and f.pet_id = v.pet_id)
      and (select (public.world_pet_slot_info(p_uid) ->> 'used')::int < (public.world_pet_slot_info(p_uid) ->> 'cap')::int) then
      insert into public.world_housing_pets(keeper_id, pet_id, room, set_at) values (p_uid, v.pet_id, coalesce((v.was ->> 'room')::int, 0), now()) on conflict do nothing;
    end if;
    update public.world_pet_visits set done_at = now(), note = array_to_string(parts, ' '), first = nw, log = log || jsonb_build_object('met', met, 'furn', fu, 'home', nm, 'room', rm::int) where id = v.id;
    n := n + 1;
  end loop;
  if grew then perform public.world_title_award_check(p_uid, 'home'); perform public.world_pet_skin_check(p_uid, 'masil'); end if;
  return n;
end $f$;

create or replace function public.world_pet_masil_brief(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to '' as $f$
declare ru jsonb := public.world_masil_rules(); today date := public.world_housing_today();
begin
  return jsonb_build_object(
    'left', greatest(0, (ru ->> 'per_day')::int - (select count(*) from public.world_pet_visits v where v.owner_id = p_uid and v.day = today)::int),
    'hours', (ru ->> 'hours')::int,
    'book', coalesce((select jsonb_array_length(b.homes) from public.world_pet_visit_book b where b.owner_id = p_uid), 0),
    'out', (select coalesce(jsonb_agg(jsonb_build_object('pet', v.pet_id, 'home', c.character_name, 'until', v.until, 'back', v.until <= now()) order by v.at), '[]'::jsonb)
      from public.world_pet_visits v left join public.world_characters c on c.owner_id = v.home_id where v.owner_id = p_uid and v.done_at is null),
    'notes', (select coalesce(jsonb_agg(jsonb_build_object('pet', x.pet_id, 'note', x.note, 'at', x.done_at, 'first', x.first, 'home', x.log ->> 'home') order by x.done_at desc), '[]'::jsonb)
      from (select * from public.world_pet_visits v where v.owner_id = p_uid and v.done_at is not null order by v.done_at desc limit (ru ->> 'show')::int) x));
end $f$;

create or replace function public.world_pet_masil_room(p_home uuid)
 returns integer language plpgsql stable security definer set search_path to '' as $f$
begin
  return (select case when h.rooms ? '3' then 3 else 0 end from public.world_housing h where h.owner_id = p_home);
end $f$;

create or replace function public.world_pet_masil_guests(p_home uuid)
 returns jsonb language plpgsql stable security definer set search_path to '' as $f$
begin
  return (select coalesce(jsonb_agg(jsonb_build_object('owner', v.owner_id, 'owner_name', c.character_name, 'id', v.pet_id, 'name', s.pet_name, 'nick', p.nickname,
      'adult', public.world_pet_look_adult(p.affinity, p.baby_look), 'skin', p.skin, 'until', v.until, 'room', public.world_pet_masil_room(p_home), 'pat', (v.log ->> 'pat') is not null, 'fed', (v.log ->> 'fed') is not null) order by v.at), '[]'::jsonb)
    from public.world_pet_visits v join public.world_pets p on p.owner_id = v.owner_id and p.pet_id = v.pet_id join public.world_pet_species s on s.pet_id = v.pet_id
    left join public.world_characters c on c.owner_id = v.owner_id
   where v.home_id = p_home and v.done_at is null and v.until > now());
end $f$;

create or replace function public.world_pet_masil(p_act text, p_pet text default null, p_owner uuid default null)
 returns jsonb language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_masil_rules(); today date := public.world_housing_today(); home uuid; tgt uuid; nm text; pn text;
  vr public.world_pet_visits%rowtype; c public.world_characters%rowtype; inv jsonb; fd text; was jsonb; bk jsonb; pl text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_act not in ('view', 'send', 'pat', 'feed') then raise exception '알 수 없는 일입니다.'; end if;
  perform public.world_pet_masil_settle(uid);
  if p_act = 'view' then return public.world_pet_masil_brief(uid); end if;
  perform public.world_seal_guard();
  if p_act = 'send' then
    perform pg_advisory_xact_lock(hashtext('yh_pet_slot:' || uid::text));
    select coalesce(p.nickname, s.pet_name) into pn from public.world_housing_pets hp join public.world_pets p on p.owner_id = hp.keeper_id and p.pet_id = hp.pet_id
      join public.world_pet_species s on s.pet_id = hp.pet_id where hp.keeper_id = uid and hp.pet_id = p_pet;
    if pn is null then raise exception '별채에 둔 동무만 마실을 보낼 수 있습니다.' using hint = 'masil_pet'; end if;
    if (select count(*) from public.world_pet_visits v where v.owner_id = uid and v.day = today) >= (ru ->> 'per_day')::int then
      raise exception '오늘은 마실을 더 보낼 수 없습니다(하루 %번).', ru ->> 'per_day' using hint = 'masil_day'; end if;
    home := public.world_housing_home(uid);
    select homes into bk from public.world_pet_visit_book where owner_id = uid;
    bk := coalesce(bk, '[]'::jsonb);
    select h.owner_id into tgt from public.world_housing h join public.world_characters hc on hc.owner_id = h.owner_id
     where public.world_housing_home(h.owner_id) = h.owner_id and h.owner_id <> home and not coalesce(hc.is_dead, false)
       and public.world_housing_can_view(uid, h.owner_id, h.gate) is null
       and (select count(*) from public.world_pet_visits o where o.home_id = h.owner_id and o.done_at is null and o.until > now()) < (ru ->> 'guests')::int
     order by (hc.updated_at > now() - make_interval(days => (ru ->> 'active_days')::int)
               or exists (select 1 from public.world_characters mc where mc.owner_id = public.world_housing_mate(h.owner_id) and mc.updated_at > now() - make_interval(days => (ru ->> 'active_days')::int))) desc,
              (bk ? h.owner_id::text), random() limit 1;
    if tgt is null then raise exception '지금은 놀러 갈 별채가 없습니다. 별채를 연 조사원이 늘면 다시 보내 보세요.' using hint = 'masil_none'; end if;
    was := jsonb_build_object('room', (select hp.room from public.world_housing_pets hp where hp.keeper_id = uid and hp.pet_id = p_pet));
    delete from public.world_housing_pets where keeper_id = uid and pet_id = p_pet;
    insert into public.world_pet_visits(owner_id, pet_id, home_id, until, day, was) values (uid, p_pet, tgt, now() + make_interval(hours => (ru ->> 'hours')::int), today, was);
    nm := (select character_name from public.world_characters where owner_id = tgt);
    pl := ru -> 'notes' -> 'place' ->> case when public.world_pet_masil_room(tgt) = 3 then 'yard' else 'house' end;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    select u, 'masil_arrive', '마실 손님', c2.character_name || '님의 동무 ' || public.world_josa(pn, '이', '가') || ' ' || pl || '에 놀러 왔습니다.', jsonb_build_object('home', tgt, 'owner', uid, 'pet', p_pet)
      from unnest(array[tgt, public.world_housing_mate(tgt)]) u, public.world_characters c2 where u is not null and c2.owner_id = uid;
    return jsonb_build_object('ok', true, 'pet', p_pet, 'home', nm, 'until', now() + make_interval(hours => (ru ->> 'hours')::int),
      'content', public.world_josa(pn, '이', '가') || ' ' || nm || '님 ' || public.world_josa(pl, '으로', '로') || ' 마실을 나갔습니다. ' || (ru ->> 'hours') || '시간 뒤에 돌아옵니다.');
  end if;
  home := public.world_housing_home(uid);
  select * into vr from public.world_pet_visits where owner_id = p_owner and pet_id = p_pet and home_id = home and done_at is null and until > now() for update;
  if not found then raise exception '놀러 온 손님 동무가 아닙니다.' using hint = 'masil_gone'; end if;
  pn := (select coalesce(p.nickname, s.pet_name) from public.world_pets p join public.world_pet_species s using (pet_id) where p.owner_id = p_owner and p.pet_id = p_pet);
  if p_act = 'pat' then
    if (vr.log ->> 'pat') is not null then raise exception '이번 마실에는 이미 쓰다듬어 주었습니다.'; end if;
    update public.world_pet_visits set log = log || jsonb_build_object('pat', uid) where id = vr.id;
    update public.world_pets set affinity = least(300, affinity + (ru ->> 'pat')::int) where owner_id = p_owner and pet_id = p_pet;
    return jsonb_build_object('ok', true, 'act', 'pat', 'content', public.world_josa(pn, '이', '가') || ' 눈을 가늘게 뜨고 손에 머리를 비빕니다.');
  end if;
  if (vr.log ->> 'fed') is not null then raise exception '이번 마실에는 이미 먹이를 주었습니다.'; end if;
  fd := ru ->> 'food';
  select * into c from public.world_characters where owner_id = uid for update;
  inv := coalesce(c.inventory, '{}'::jsonb);
  if coalesce((inv ->> fd)::int, 0) < 1 then raise exception '%이(가) 필요합니다.', (select item_name from public.world_item_catalog where item_id = fd) using hint = 'masil_food'; end if;
  perform public.world_item_give_guard(uid, fd, (inv ->> fd)::int, 1);
  inv := jsonb_set(inv, array[fd], to_jsonb((inv ->> fd)::int - 1));
  if (inv ->> fd)::int <= 0 then inv := inv - fd; end if;
  update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
  update public.world_pet_visits set log = log || jsonb_build_object('fed', uid) where id = vr.id;
  update public.world_pets set affinity = least(300, affinity + (ru ->> 'feed')::int) where owner_id = p_owner and pet_id = p_pet;
  return jsonb_build_object('ok', true, 'act', 'feed', 'inventory', inv, 'content', public.world_josa(pn, '이', '가') || ' 먹이를 맛있게 먹고 꼬리를 흔듭니다.');
end $f$;

do $g$ declare f text; x text; begin
  foreach f in array array['public.world_masil_rules()', 'public.world_pet_masil_settle(uuid)', 'public.world_pet_masil_brief(uuid)', 'public.world_pet_masil_guests(uuid)', 'public.world_pet_masil_room(uuid)', 'public.world_pet_masil(text,text,uuid)'] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop execute format('grant execute on function %s to %I', f, x); end loop;
  end loop;
  grant execute on function public.world_pet_masil(text, text, uuid) to authenticated;
end $g$;
do $g$ declare x text; begin
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' loop
    execute format('grant select on public.world_pet_visits, public.world_pet_visit_book to %I', x);
    if to_regclass('public.world_beast_kinder') is not null then execute format('grant select on public.world_beast_kinder to %I', x); end if;
  end loop;
end $g$;
