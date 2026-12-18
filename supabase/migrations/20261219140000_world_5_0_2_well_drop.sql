do $m$
declare d text;
  o text := $q$hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where o <> (select min(o2) from jsonb_array_elements_text(hand) with ordinality z2(x2, o2) where x2 = p_arg ->> 'drop'));$q$;
  n text := $q$hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where x <> p_arg ->> 'drop');$q$;
begin
  d := pg_get_functiondef('public.world_well_act_in(uuid, uuid, text, jsonb)'::regprocedure);
  if (length(d) - length(replace(d, o, ''))) / length(o) <> 2 then raise exception 'drop anchor'; end if;
  execute replace(d, o, n);
end $m$;

update public.world_app_meta set value = '20261219140000' where key = 'db_version';
