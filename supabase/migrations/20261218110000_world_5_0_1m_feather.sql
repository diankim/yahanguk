do $m$
declare d text; a text := $q$"channel": 21, "feather": 51, "incense": 1}$q$;
begin
  d := pg_get_functiondef('public.world_well_rules()'::regprocedure);
  if position(a in d) = 0 then raise exception 'feather anchor'; end if;
  execute replace(d, a, $q$"channel": 21, "feather": 1, "incense": 1}$q$);
end $m$;
