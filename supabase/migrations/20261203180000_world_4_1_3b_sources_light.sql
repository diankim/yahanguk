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

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

create or replace function pg_temp.yh_own(p_fn text, p_role text) returns void language plpgsql as $f$
declare g boolean := not has_schema_privilege(p_role, 'public', 'CREATE');
begin
  if g then execute format('grant create on schema public to %I', p_role); end if;
  execute format('alter function %s owner to %I', p_fn, p_role);
  if g then execute format('revoke create on schema public from %I', p_role); end if;
end $f$;

select pg_temp.yh_fixn('world_item_sources_all(text)', array[
  $o$with hp as materialized (select coalesce(public.world_region_dist(public.fn_owner_auth_uid()) -> 'd', '{}'::jsonb) as d),$o$,
  $n$with hp as materialized (select case when current_setting('yh.src_nodist', true) = '1' then '{}'::jsonb else coalesce(public.world_region_dist(public.fn_owner_auth_uid()) -> 'd', '{}'::jsonb) end as d),$n$,
  $o$order by min(c) nulls last, min(min_level), region_name limit 10) x),$o$,
  $n$order by min(c) nulls last, min(min_level), region_name limit case when current_setting('yh.src_nodist', true) = '1' then 40 else 10 end) x),$n$
], array[1, 1]);

create or replace function public.world_item_sources_plain(p_item text) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare s jsonb;
begin
  perform set_config('yh.src_nodist', '1', true);
  s := public.world_item_sources_all(p_item);
  perform set_config('yh.src_nodist', '', true);
  return s - 'near';
end $f$;
revoke all on function public.world_item_sources_plain(text) from public, anon;
grant execute on function public.world_item_sources_plain(text) to authenticated;

create or replace function public.world_region_dist_me() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
begin
  return public.world_region_dist(public.fn_owner_auth_uid());
end $f$;
revoke all on function public.world_region_dist_me() from public, anon;
grant execute on function public.world_region_dist_me() to authenticated;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203180000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
