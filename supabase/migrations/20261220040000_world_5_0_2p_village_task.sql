do $$
declare d text := pg_get_functiondef('public.world_hw_task_count(uuid, jsonb, timestamp with time zone)'::regprocedure);
  o text := $o$from public.world_village_contrib x where x.owner_id = p_uid and x.updated_at >= p_since$o$;
  n text := $n$from public.world_village_contrib x where x.owner_id = p_uid$n$;
begin
  if (length(d) - length(replace(d, o, ''))) <> length(o) then raise exception 'village count not found once'; end if;
  execute replace(d, o, n);
end $$;
update public.world_app_meta set value = '20261220040000' where key = 'db_version';
