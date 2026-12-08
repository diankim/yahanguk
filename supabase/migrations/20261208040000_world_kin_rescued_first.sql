do $$ declare d text := pg_get_functiondef('public.world_kin_ctx'::regproc); a text; b text;
begin
  a := $a$  heavy := case when exists (select 1 from public.world_character_statuses s where s.owner_id = p_uid and s.status_key = 'yohwa') then 'me_yohwa'
                when er >= 80 then 'me_erosion_80'
                when c.downed_at is null and exists (select 1 from public.world_events e where e.actor_id = p_uid and e.event_type = 'downed'
                       and (e.created_at at time zone 'Asia/Seoul')::date = today) then 'me_rescued'$a$;
  b := $b$  heavy := case when c.downed_at is null and exists (select 1 from public.world_events e where e.actor_id = p_uid and e.event_type = 'downed'
                       and (e.created_at at time zone 'Asia/Seoul')::date = today) then 'me_rescued'
                when exists (select 1 from public.world_character_statuses s where s.owner_id = p_uid and s.status_key = 'yohwa') then 'me_yohwa'
                when er >= 80 then 'me_erosion_80'$b$;
  if position(a in d) > 0 then execute replace(d, a, b);
  elsif position(b in d) = 0 then raise exception 'world_kin_ctx 모양이 예상과 다릅니다'; end if;
end $$;
