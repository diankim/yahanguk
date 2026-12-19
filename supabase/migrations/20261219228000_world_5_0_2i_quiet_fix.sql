do $m$
declare d text; o text := $o$coalesce((ev.payload ->> 'quiet_mode')::boolean, false) = (p_task ->> 'quiet')::boolean$o$;
  n text := $n$(coalesce(ev.payload ->> 'quiet_mode', '0') not in ('0', 'false')) = (p_task ->> 'quiet')::boolean$n$;
begin
  d := pg_get_functiondef('public.world_faction_task_count(uuid,jsonb,timestamp with time zone)'::regprocedure);
  if position(o in d) = 0 then raise exception 'quiet_fix: 옛 조각을 찾지 못함'; end if;
  execute replace(d, o, n);
end $m$;
