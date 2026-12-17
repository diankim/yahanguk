do $m$
declare d text; o text; n text;
begin
  d := pg_get_functiondef('public.world_battle_action(text,text)'::regprocedure);
  o := $o$IF v_intent = 'breach' THEN PERFORM$o$;
  n := $o$IF v_intent = 'breach' AND NOT (coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1') THEN PERFORM$o$;
  if position(o in d) = 0 then raise exception 'anchor breach'; end if;
  d := replace(d, o, n);
  o := $o$IF g.erosion > 0 THEN PERFORM$o$;
  n := $o$IF g.erosion > 0 AND NOT (coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1') THEN PERFORM$o$;
  if position(o in d) = 0 then raise exception 'anchor gimmick'; end if;
  execute replace(d, o, n);
  d := pg_get_functiondef('public.world_event_char_apply()'::regprocedure);
  o := $o$elsif k = 'explore' and coalesce(p ->> 'kind', '') <> 'field_search'$o$;
  n := $o$  if coalesce((p ->> 'well')::boolean, false) then er := 0; end if;
  elsif k = 'explore' and coalesce(p ->> 'kind', '') <> 'field_search'$o$;
  if position(o in d) = 0 then raise exception 'anchor eca'; end if;
  execute replace(d, o, n);
end $m$;
