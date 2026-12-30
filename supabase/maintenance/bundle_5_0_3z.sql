-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;
create or replace function public.world_act(p_fn text, p_args jsonb default '{}'::jsonb, p_hud boolean default false, p_field boolean default false, p_inv boolean default false, p_lean boolean default false)
returns jsonb language plpgsql security invoker set search_path = public, pg_temp as $$
declare a jsonb := coalesce(p_args, '{}'::jsonb); f record; best oid; bn int; parts text[]; i int; nm text; ty oid; sql text; res jsonb; me jsonb;
begin
  if p_fn !~ '^world_[a-z0-9_]+$' or p_fn = 'world_act' or jsonb_typeof(a) <> 'object' then raise exception 'world_act: bad call'; end if;
  for f in select p.oid, p.proargnames, p.proargtypes::oid[] t, p.pronargs, p.pronargdefaults, p.prorettype from pg_proc p
    where p.pronamespace = 'public'::regnamespace and p.proname = p_fn and p.prokind = 'f' and p.prorettype in ('jsonb'::regtype, 'void'::regtype) loop
    if not has_function_privilege(f.oid, 'execute') then continue; end if;
    if exists (select 1 from jsonb_object_keys(a) k where not k = any(coalesce(f.proargnames[1:f.pronargs], '{}'))) then continue; end if;
    if exists (select 1 from generate_series(1, f.pronargs - f.pronargdefaults) g where not coalesce(f.proargnames[g], '') = any(array(select jsonb_object_keys(a)))) then continue; end if;
    if best is null or f.pronargs < bn then best := f.oid; bn := f.pronargs; end if;
  end loop;
  if best is null then raise exception 'world_act: no function %', p_fn; end if;
  select p.proargnames, p.proargtypes::oid[] t, p.pronargs, p.prorettype into f from pg_proc p where p.oid = best;
  parts := '{}';
  for i in 1 .. f.pronargs loop
    nm := f.proargnames[i]; ty := f.t[i - 1];
    if a ? nm then parts := parts || format('%I => %s', nm, case when ty = 'jsonb'::regtype then format('$1 -> %L', nm) when ty = 'json'::regtype then format('($1 -> %L)::json', nm) else format('($1 ->> %L)::%s', nm, format_type(ty, null)) end); end if;
  end loop;
  sql := format(case when f.prorettype = 'void'::regtype then 'select public.%I(%s), null::jsonb' else 'select null, public.%I(%s)' end, p_fn, array_to_string(parts, ', '));
  execute 'select r2 from (' || sql || ') q(r1, r2)' into res using a;
  if p_hud or p_field or p_inv then
    begin me := public.world_me(p_hud, p_field, p_inv, p_lean); exception when others then me := null; end;
  end if;
  return jsonb_build_object('r', res, 'me', me);
end $$;
revoke all on function public.world_act(text, jsonb, boolean, boolean, boolean, boolean) from public, anon;
grant execute on function public.world_act(text, jsonb, boolean, boolean, boolean, boolean) to authenticated;
update public.world_app_meta set value = '20261230010000' where key = 'db_version';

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

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

create or replace function public.world_rt_party(p_uid uuid, p_k text) returns void
language plpgsql security definer set search_path to 'pg_catalog', 'public' as $$
declare pid uuid;
begin
  select m.party_id into pid from public.world_party_members m where m.owner_id = p_uid;
  if pid is not null then
    perform realtime.send(jsonb_build_object('who', p_uid, 'k', p_k, 'at', now()), 'move', 'party:' || pid::text, true);
  end if;
end $$;
select pg_temp.yh_share('public.world_rt_party(uuid, text)');

create or replace function public.world_travel_eta(p_uid uuid) returns timestamptz
language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $$
begin
  return (select c.travel_arrives_at from public.world_characters c where c.owner_id = p_uid);
end $$;
select pg_temp.yh_share('public.world_travel_eta(uuid)');

create or replace function public.world_rt_travel() returns trigger
language plpgsql security definer set search_path to 'pg_catalog', 'public' as $$
begin
  if tg_op = 'INSERT' then perform public.world_rt_party(new.owner_id, 'go');
  elsif new.cancelled_at is not null and old.cancelled_at is null then perform public.world_rt_party(new.owner_id, 'cancel');
  elsif new.completed_at is not null and old.completed_at is null then perform public.world_rt_party(new.owner_id, 'arrive');
  end if;
  return null;
end $$;
revoke all on function public.world_rt_travel() from public, anon, authenticated;
drop trigger if exists trg_world_rt_travel on public.world_travel_history;
create trigger trg_world_rt_travel after insert or update of completed_at, cancelled_at on public.world_travel_history
  for each row execute function public.world_rt_travel();

create or replace function public.world_rt_offer() returns trigger
language plpgsql security definer set search_path to 'pg_catalog', 'public' as $$
declare r int;
begin
  if old.status = 'open' and new.status = 'completed' then
    perform realtime.send(jsonb_build_object('k', 'sold', 'offer', new.offer_id, 'item', new.item_id, 'qty', new.quantity, 'stall', new.stall_until is not null,
      'gil', (select c.gil from public.world_characters c where c.owner_id = new.seller_id), 'at', now()), 'sold', 'note:' || new.seller_id::text, true);
  end if;
  if new.stall_until is not null then
    select b.round into r from public.world_beast b where b.id = 1;
    if r is not null then perform realtime.send(jsonb_build_object('k', 'stall', 'who', new.seller_id), 'act', 'beast:' || r, true); end if;
  end if;
  return null;
end $$;
revoke all on function public.world_rt_offer() from public, anon, authenticated;
drop trigger if exists trg_world_rt_offer on public.world_trade_offers;
create trigger trg_world_rt_offer after update of status, stall_until on public.world_trade_offers
  for each row when (old.status is distinct from new.status or old.stall_until is distinct from new.stall_until)
  execute function public.world_rt_offer();

select pg_temp.yh_fix('world_notify_downed', array[
  $x$  insert into public.world_events(actor_id,actor_name,event_type,content,payload) values(new.owner_id,new.character_name,'downed'$x$,
  $x$  perform public.world_rt_party(new.owner_id, 'down');
  insert into public.world_events(actor_id,actor_name,event_type,content,payload) values(new.owner_id,new.character_name,'downed'$x$,
  $x$ elsif old.downed_at is not null and new.downed_at is null and new.health > 0 and not coalesce(new.is_dead, false) then$x$,
  $x$ elsif old.downed_at is not null and new.downed_at is null and new.health > 0 and not coalesce(new.is_dead, false) then
  perform public.world_rt_party(new.owner_id, 'up');$x$]);

select pg_temp.yh_fix('world_party_overview', array[
  $x$'traveling', c.travel_destination,$x$,
  $x$'traveling', case when public.world_travel_eta(c.owner_id) <= now() then null else c.travel_destination end,
        'arrived', case when public.world_travel_eta(c.owner_id) <= now() then c.travel_destination end, 'arrives_at', public.world_travel_eta(c.owner_id),$x$]);

update public.world_app_meta set value = '20261230020000' where key = 'db_version';

do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_battle_action(text,text)'::regprocedure);
  a := $a$    IF a.current_hp <= 0 THEN ended := 'victory'; END IF;$a$;
  b := $b$    IF a.current_hp <= 0 AND coalesce(current_setting('yh.well_hold', true), '') = '1' THEN a.current_hp := 1; END IF;
    IF a.current_hp <= 0 THEN ended := 'victory'; END IF;$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'well counter'; end if;
  execute replace(src, a, b);
end $f$;
do $$ declare src text := pg_get_functiondef('public.world_battle_action(text,text)'::regprocedure); begin
  if (length(src) - length(replace(src, 'yh.well_hold', ''))) / length('yh.well_hold') <> 2 then raise exception 'well counter check'; end if;
end $$;
update public.world_app_meta set value = '20261230030000' where key = 'db_version';

do $f$
declare src text; n int;
  r text[][] := array[
    array[$a$here jsonb := '[]'::jsonb; near boolean := false;$a$, $b$here jsonb := '[]'::jsonb; near boolean := false; opn jsonb;$b$],
    array[$a$      and coalesce((public.world_meisho_when(x.meisho_id) ->> 'open')::boolean, false));
$a$, $b$      and coalesce((public.world_meisho_when(x.meisho_id) ->> 'open')::boolean, false));
    select jsonb_agg(jsonb_build_object('node_id', x.node_id, 'name', x.meisho_name, 'close_at', w2.w ->> 'close_at') order by x.sort) into opn
      from public.world_meisho x join public.world_meisho_finds f on f.meisho_id = x.meisho_id and f.owner_id = p_uid
      cross join lateral (select public.world_meisho_when(x.meisho_id) as w) w2
     where x.region_id = p_region and x.active and public.world_meisho_seen(p_uid, x.meisho_id) and coalesce((w2.w ->> 'open')::boolean, false);
$b$],
    array[$a$and not near and sense is null and nxt is null then$a$, $b$and not near and sense is null and nxt is null and opn is null then$b$],
    array[$a$'sense', sense, 'next', nxt);$a$, $b$'sense', sense, 'next', nxt, 'open', opn);$b$]];
  i int;
begin
  src := pg_get_functiondef('public.world_meisho_field(uuid,text,uuid)'::regprocedure);
  for i in 1 .. array_length(r, 1) loop
    n := (length(src) - length(replace(src, r[i][1], ''))) / length(r[i][1]);
    if n <> 1 then raise exception 'meisho tree % (%)', i, n; end if;
    src := replace(src, r[i][1], r[i][2]);
  end loop;
  execute src;
end $f$;
update public.world_app_meta set value = '20261230040000' where key = 'db_version';

do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_letter_claim(bigint)'::regprocedure);
  a := $a$'가방이 가득 찼습니다. 가방을 비운 뒤 받으세요. (% / %칸)', public.world_bag_count(inv, uid), lim;$a$;
  b := $b$'가방이 가득 찼습니다. 가방을 비운 뒤 받으세요. (% / %칸)', public.world_bag_count(inv, uid) - (lim - c.bag_capacity - case when c.major_faction_id = 'river_alliance' then 6 else 0 end), c.bag_capacity + case when c.major_faction_id = 'river_alliance' then 6 else 0 end;$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'letter bag msg'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_app_meta set value = '20261230050000' where key = 'db_version';

update public.world_map_regions set travel_from = array_append(travel_from, 'nk_isle') where region_id = 'bs_town' and not ('nk_isle' = any(travel_from));
update public.world_map_regions set travel_from = array_append(travel_from, 'bs_town') where region_id = 'nk_isle' and not ('bs_town' = any(travel_from));
update public.world_app_meta set value = '20261230060000' where key = 'db_version';

update public.world_patch_notes set body = body || $n$

## 12월 30일 업데이트
- [접속] 행동 한 번에 서버를 두 번 오가던 것을 한 번으로 줄여, 물품 사용·채집 같은 단추가 다시 켜지기까지 걸리는 시간을 줄였습니다.
- [파티] 파티원이 길을 떠나거나 도착하고, 쓰러지거나 일어나는 것이 새로 고치지 않아도 바로 보입니다.
- [거래소] 거래소·큰 짐승 가판에 올린 내 물건이 팔리면 바로 안내가 뜨고 소지금이 고쳐집니다.
- [세력] 세력 퀘스트나 의뢰를 보고할 수 있으면 캐릭터 탭·세력 칸에 빨간 점이 뜹니다.
- [답사 지도] 내가 찾은 명소가 지금 열려 있으면 답사 지도의 그 장소에 「명소 열림」이 보입니다.
- [깊은 우물] 수법을 다 풀기 전에는 되받아치는 피해로도 요괴가 쓰러지지 않게 했습니다.
- [건넛누리] 너울끝섬과 화덕골 사이에 길을 열었습니다.
- [이동] 이동하는 동안 물품을 버리면 위쪽 이동 막대가 처음부터 다시 차오르던 것을 고쳤습니다.
- [제작] 제작 거르기에서 가구를 바닥 가구·깔개·벽걸이·벽지·바닥재·마당으로 나눠 고를 수 있습니다. 별채 곳간에서도 같은 종류로 나눠 볼 수 있습니다.
- [서신] 가방이 가득 차 서신 물품을 받지 못할 때 칸 수가 가방 칸보다 크게 나오던 것을 고쳤습니다.
- [별채] 마당 작은 못 위에 놓은 무지개 돌다리가 못에 가려지던 것, 동무가 그물 침상 아래 땅바닥에서 자던 것을 고쳤습니다.$n$ where note_id = '5.0.0';


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
