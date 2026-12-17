do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_well_rules()'::regprocedure);
  if position('"gk": {' in d) = 0 then raise exception 'anchor gk'; end if;
  if position('"lure": {"n"' in d) > 0 then raise exception 'lure exists'; end if;
  execute replace(d, '"gk": {', '"gk": {"lure": {"n": 1, "name": "유인 덫", "pool": ["brace", "name"], "limit": 4}, ');
end $m$;
