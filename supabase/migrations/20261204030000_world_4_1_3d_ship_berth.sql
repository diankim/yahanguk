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

create or replace function public.world_ship_berth(p_uid uuid)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare s public.world_ships%rowtype; r jsonb; port jsonb; rn text; dest text;
begin
  if p_uid is null then return null; end if;
  select * into s from public.world_ships w where w.owner_id = p_uid;
  if s.owner_id is null then return null; end if;
  r := public.world_trade_rules();
  port := r -> 'ports' -> s.port_id;
  if s.status <> 'docked' and s.voyage_id is not null then
    select coalesce(r -> 'ports' -> v.to_port ->> 'name', v.to_port) into dest from public.world_trade_voyages v where v.voyage_id = s.voyage_id;
  end if;
  select m.region_name into rn from public.world_map_regions m where m.region_id = coalesce(port ->> 'region', s.port_id);
  return jsonb_build_object('name', s.name, 'kind', (select x ->> 'name' from jsonb_array_elements(r -> 'ships') x where (x ->> 'tier')::int = s.tier limit 1),
    'port', coalesce(port ->> 'name', rn), 'region', rn, 'status', s.status, 'dest', dest);
end $function$;
select pg_temp.yh_share('public.world_ship_berth(uuid)');

select pg_temp.yh_fix('world_hud_snapshot', array[
  $q$'voyage', public.world_trade_brief(uid),$q$,
  $q$'voyage', public.world_trade_brief(uid), 'ship', public.world_ship_berth(uid),$q$
]);

update public.world_patch_notes set body = body || $pn$
- [교역선] 상태판에 내 배가 어느 항구에 대 있는지 한 줄로 보입니다(「파도너울성에 정박」·「해오름성으로 항해 중」). 정박해 있으면 누르면 지도에서 그 항구를 짚어 줍니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204030000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
