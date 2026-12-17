do $m$
declare d text;
  a text := $q$  secs := greatest(12, least(10800, secs));$q$;
  b text := $q$  secs := secs * (1 + greatest(-95, least(0, public.world_title_bonus('gm_travel_pct'))) / 100.0);
  secs := greatest(12, least(10800, secs));$q$;
begin
  d := pg_get_functiondef('public.world_travel_plan(uuid, text, integer)'::regprocedure);
  if position(a in d) = 0 then raise exception 'travel anchor'; end if;
  d := replace(d, a, b);
  execute d;
end $m$;
update public.world_title_catalog set bonus = jsonb_build_object('gm_travel_pct', -95) where title_key = 'gm_staff';
