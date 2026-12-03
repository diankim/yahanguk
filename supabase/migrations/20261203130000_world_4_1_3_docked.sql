create or replace function pg_temp.yh_fixn(p_name text, p_pairs text[], p_counts int[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> coalesce(p_counts[i], 1) then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

alter table public.world_ship_cabins add column if not exists gate text not null default 'party';
alter table public.world_ship_cabins drop constraint if exists world_ship_cabins_gate_check;
alter table public.world_ship_cabins add constraint world_ship_cabins_gate_check check (gate in ('open', 'friends', 'party', 'closed'));

create or replace function public.world_cabin_gate_of(p_owner uuid) returns text
language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select gate from public.world_ship_cabins where owner_id = p_owner), 'party')
$f$;
revoke all on function public.world_cabin_gate_of(uuid) from public, anon, authenticated;

create or replace function public.world_cabin_can_view(p_viewer uuid, p_owner uuid) returns boolean
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare s public.world_ships%rowtype; pa uuid; pb uuid; g text;
begin
  if p_viewer = p_owner then return true; end if;
  select * into s from public.world_ships where owner_id = p_owner;
  if not found then return false; end if;
  if exists (select 1 from public.world_trade_aboard a join public.world_trade_voyages v on v.voyage_id = a.voyage_id
              where a.owner_id = p_viewer and v.status in ('board', 'sail', 'raid') and s.ship_id = any (v.ships)) then return true; end if;
  if s.status <> 'docked' or public.world_trade_sailing(p_viewer) or public.world_trade_here(p_viewer) is distinct from s.port_id then return false; end if;
  if public.world_housing_blocked(p_viewer, p_owner) then return false; end if;
  g := public.world_cabin_gate_of(p_owner);
  if g = 'open' then return true; end if;
  if g = 'closed' then return false; end if;
  select party_id into pa from public.world_party_members where owner_id = p_viewer;
  select party_id into pb from public.world_party_members where owner_id = p_owner;
  if pa is not null and pa = pb then return true; end if;
  return g = 'friends' and public.world_housing_friends(p_viewer, p_owner);
end $f$;

create or replace function public.world_cabin_set_gate(p_gate text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare uid uuid := public.fn_owner_auth_uid();
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_gate not in ('open', 'friends', 'party', 'closed') then raise exception '알 수 없는 공개 설정입니다.'; end if;
  if not exists (select 1 from public.world_ships where owner_id = uid) then raise exception '아직 배가 없습니다.'; end if;
  insert into public.world_ship_cabins(owner_id, gate) values (uid, p_gate)
  on conflict (owner_id) do update set gate = excluded.gate, updated_at = now();
  return jsonb_build_object('ok', true, 'gate', p_gate);
end $f$;
revoke all on function public.world_cabin_set_gate(text) from public, anon;
grant execute on function public.world_cabin_set_gate(text) to authenticated, service_role;

select pg_temp.yh_fixn('world_cabin_view', array[
  '''role'', case when me then ''owner'' end,', '''role'', case when me then ''owner'' end, ''gate'', public.world_cabin_gate_of(own),',
  '남의 객실은 같은 파티원이 그 배가 대 있는 항구에 함께 있거나 그 배를 함께 타고 갈 때 구경할 수 있습니다.',
  '이 객실은 구경할 수 없습니다. 그 배가 대 있는 항구에 함께 있어야 하고, 선장이 정한 공개 범위(누구나·벗과 파티원·파티원만·닫음)에 들어야 합니다. 그 배를 함께 타고 가는 동안은 늘 들어갈 수 있습니다.'
], array[1, 1]);

create index if not exists idx_world_ships_docked on public.world_ships (port_id) where status = 'docked';

select pg_temp.yh_fixn('world_trade_view', array[
  '''seen'', seen_all, ''mates'', mates);',
  '''seen'', seen_all, ''mates'', mates,
    ''docked'', case when here is not null then (select coalesce(jsonb_agg(jsonb_build_object(''owner'', d.owner_id, ''captain'', d.captain, ''name'', d.name, ''tier'', d.tier, ''view'', d.vw, ''gate'', d.gate)
        order by d.vw desc, d.tier desc, d.updated_at desc), ''[]''::jsonb)
      from (select s.owner_id, ch.character_name as captain, s.name, s.tier, s.updated_at, public.world_cabin_gate_of(s.owner_id) as gate, public.world_cabin_can_view(uid, s.owner_id) and public.world_cabin_size(s.owner_id) > 0 as vw
              from public.world_ships s join public.world_characters ch on ch.owner_id = s.owner_id
             where s.port_id = here and s.status = ''docked'' and s.owner_id <> uid and not public.world_staff_hidden(s.owner_id)
             order by s.tier desc, s.updated_at desc limit 30) d) end);'
], array[1]);

update public.world_patch_notes set body = body || $pn$
- [교역선] 항구 화면에 「이 항구에 대 있는 배」가 생겼습니다. 같은 항구에 대 있는 다른 조사원의 배와 선장을 보고, 객실을 구경할 수 있습니다.
- [교역선] 배 객실의 공개 범위를 선장이 고릅니다 — 누구나 · 벗과 파티원 · 파티원만(처음 값) · 닫음. 그 배를 함께 타고 가는 동안은 공개 범위와 상관없이 들어갈 수 있습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203130000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
