do $m$
declare d text;
  a1 text := $q$where rc.week = wk) q$q$; b1 text := $q$where rc.week = wk and not exists (select 1 from public.world_staff sf where sf.owner_id = rc.owner_id)) q$q$;
  a2 text := $q$join public.world_characters ch on ch.owner_id = s.owner_id) q$q$; b2 text := $q$join public.world_characters ch on ch.owner_id = s.owner_id where not exists (select 1 from public.world_staff sf where sf.owner_id = s.owner_id)) q$q$;
begin
  d := pg_get_functiondef('public.world_well_view(uuid)'::regprocedure);
  if position(a1 in d) = 0 or position(a2 in d) = 0 then raise exception 'board anchor'; end if;
  d := replace(replace(d, a1, b1), a2, b2);
  execute d;
end $m$;
