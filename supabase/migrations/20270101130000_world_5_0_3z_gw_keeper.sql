insert into public.world_app_meta(key, value) values ('gwiryeong_keeper', '8c28cc52-3a48-4f98-81b4-4bc63a4912be') on conflict (key) do update set value = excluded.value, changed_at = now();
create or replace function public.world_gwiryeong_keeper() returns uuid language sql stable security definer set search_path to pg_catalog, public as $f$
  select nullif(value, '')::uuid from public.world_app_meta where key = 'gwiryeong_keeper'
$f$;
revoke all on function public.world_gwiryeong_keeper() from public, anon, authenticated;
create or replace function public.world_gwiryeong_full() returns boolean language plpgsql stable security definer set search_path to pg_catalog, public as $f$
declare ru jsonb := public.world_gwiryeong_rules(); k uuid := public.world_gwiryeong_keeper(); n int;
begin
  n := (select count(distinct s.owner_id) from public.world_character_statuses s where s.status_key = 'yohwa')::int / (ru ->> 'cap_div')::int;
  return (select count(*) from public.world_gwiryeong_plants p where p.ended is null)
    >= case when k is null then greatest(1, n) else n end;
end $f$;
do $$
declare d text; o text := $a$  return n;
end $a$;
begin
  select prosrc into d from pg_proc where proname = 'world_gwiryeong_wither_tick' and pronamespace = 'public'::regnamespace;
  if (length(d) - length(replace(d, o, ''))) <> length(o) then raise exception 'wither anchor'; end if;
  d := replace(d, o, $b$  perform public.world_gwiryeong_keeper_fill();
  return n;
end $b$);
  execute format('create or replace function public.world_gwiryeong_wither_tick() returns integer language plpgsql security definer set search_path to pg_catalog, public as %L', d);
end $$;
create or replace function public.world_gwiryeong_keeper_fill() returns boolean language plpgsql security definer set search_path to pg_catalog, public as $f$
declare k uuid := public.world_gwiryeong_keeper(); inv jsonb; gwp jsonb;
begin
  if k is null then return false; end if;
  if coalesce((select h.n from public.world_gwiryeong_held() h where h.owner_id = k), 0) > 0 then return false; end if;
  if (select count(*) from public.world_gwiryeong_plants p where p.ended is null) >= greatest(1, (select count(distinct s.owner_id) from public.world_character_statuses s where s.status_key = 'yohwa')::int / (public.world_gwiryeong_rules() ->> 'cap_div')::int) then return false; end if;
  select inventory into inv from public.world_characters where owner_id = k for update;
  if not found then return false; end if;
  insert into public.world_gwiryeong_log(owner_id, source) values (k, 'keeper');
  gwp := public.world_gwiryeong_place(k, inv);
  if not (gwp ->> 'stored')::boolean then
    update public.world_characters set inventory = gwp -> 'inv', updated_at = now() where owner_id = k;
  end if;
  return true;
end $f$;
revoke all on function public.world_gwiryeong_keeper_fill() from public, anon, authenticated;
update public.world_app_meta set value = '20270101130000' where key = 'db_version';
