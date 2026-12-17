do $m$
declare d text; o text; n text;
begin
  d := pg_get_functiondef('public.world_battle_action(text,text)'::regprocedure);
  o := $o$  FOREACH k IN ARRAY statuses LOOP PERFORM public.world_field_status(uid, k, 'combat'); END LOOP;$o$;
  n := $o$  IF coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1' THEN statuses := '{}'; END IF;
  FOREACH k IN ARRAY statuses LOOP PERFORM public.world_field_status(uid, k, 'combat'); END LOOP;$o$;
  if position(o in d) = 0 then raise exception 'anchor statuses'; end if;
  execute replace(d, o, n);
  d := pg_get_functiondef('public.world_apply_activity_status()'::regprocedure);
  o := $o$ if activity_key is null then return new; end if;$o$;
  n := $o$ if activity_key is null or coalesce((new.payload ->> 'well')::boolean, false) then return new; end if;$o$;
  if position(o in d) = 0 then raise exception 'anchor roll'; end if;
  execute replace(d, o, n);
end $m$;
