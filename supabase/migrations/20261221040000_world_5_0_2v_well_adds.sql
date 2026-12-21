do $$
declare d text := pg_get_functiondef('public.world_well_hook(uuid,uuid,text,jsonb)'::regprocedure);
  o1 text := $a$jsonb_build_object('id', g, 'name', ru -> 'adds' ->> 'boss_name',$a$;
  n1 text := $a$jsonb_build_object('id', gs.i, 'name', ru -> 'adds' ->> 'boss_name',$a$;
  o2 text := $b$+ (ru -> 'adds' ->> 'n_extra')::int) g));$b$;
  n2 text := $b$+ (ru -> 'adds' ->> 'n_extra')::int) gs(i)));$b$;
begin
  if (length(d) - length(replace(d, o1, ''))) <> length(o1) or (length(d) - length(replace(d, o2, ''))) <> length(o2) then raise exception 'well_hook adds not found once'; end if;
  execute replace(replace(d, o1, n1), o2, n2);
end $$;
