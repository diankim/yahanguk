create or replace function public.world_event_rt()
 returns trigger language plpgsql security definer set search_path to ''
as $function$
declare k text := tg_argv[0]; id text;
begin
  id := case k when 'feast' then coalesce(to_jsonb(new) ->> 'feast_id', to_jsonb(old) ->> 'feast_id') else coalesce(to_jsonb(new) ->> 'wed_id', to_jsonb(old) ->> 'wed_id') end;
  if id is null then return null; end if;
  if current_setting('yh.ev_rt_' || k || replace(id, '-', ''), true) = '1' then return null; end if;
  perform set_config('yh.ev_rt_' || k || replace(id, '-', ''), '1', true);
  perform realtime.send(jsonb_build_object('id', id, 'who', public.fn_owner_auth_uid()), 'change', k || ':' || id, true);
  return null;
end $function$;
revoke all on function public.world_event_rt() from public, anon, authenticated;
do $t$ declare r record; begin
  for r in select * from (values ('world_feasts', 'feast'), ('world_feast_members', 'feast'), ('world_feast_lines', 'feast'),
                                 ('world_weddings', 'wed'), ('world_wedding_guests', 'wed'), ('world_wedding_lines', 'wed')) x(t, k) loop
    execute format('drop trigger if exists trg_world_event_rt on public.%I', r.t);
    execute format('create constraint trigger trg_world_event_rt after insert or update on public.%I deferrable initially deferred for each row execute function public.world_event_rt(%L)', r.t, r.k);
  end loop;
end $t$;
select pg_temp.yh_fix('world_rt_can', array[
  $a$  if k = 'gw' then$a$,
  $a$  if k in ('feast', 'wed') then return v ~ '^[0-9a-zA-Z_-]{1,40}$'; end if;
  if k = 'gw' then$a$]);
select pg_temp.yh_fix('world_feast_view', array[
  $a$return t || jsonb_build_object('now', now(), 'status', st,$a$,
  $a$return t || jsonb_build_object('now', now(), 'feast_id', f.feast_id, 'status', st,$a$]);
