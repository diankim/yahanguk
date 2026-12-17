do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_well_act_in(uuid, uuid, text, jsonb)'::regprocedure);
  if position($q$w := jsonb_set(w, array['boxes', i::text, 'open'], 'true');$q$ in d) = 0 then raise exception 'act anchor'; end if;
  d := replace(d, $q$w := jsonb_set(w, array['boxes', i::text, 'open'], 'true');$q$, $q$w := jsonb_set(w, array['boxes', i::text, 'open'], 'true') || jsonb_build_object('lbox', i);$q$);
  execute d;
  d := pg_get_functiondef('public.world_well_view(uuid)'::regprocedure);
  if position($q$'peeked', coalesce(x -> 'seen', '{}'::jsonb) ? uid::text) order by o)$q$ in d) = 0 then raise exception 'view anchor'; end if;
  d := replace(d, $q$'peeked', coalesce(x -> 'seen', '{}'::jsonb) ? uid::text) order by o)$q$, $q$'peeked', coalesce(x -> 'seen', '{}'::jsonb) ? uid::text, 'last', (w ->> 'lbox')::int = o - 1) order by o)$q$);
  execute d;
end $m$;
