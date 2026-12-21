do $$ declare r jsonb := public.world_bijang_rules();
begin
  if (r ->> 'entry_day')::int <> 3 then raise exception 'entry_day %', r ->> 'entry_day'; end if;
  r := jsonb_set(r, '{entry_day}', '6'::jsonb);
  execute format('create or replace function public.world_bijang_rules() returns jsonb language plpgsql immutable set search_path to ''pg_catalog, public'' as $f$ begin return (%L)::jsonb; end $f$', r::text);
end $$;

do $$
declare d text := pg_get_functiondef('public.world_bijang_entries_left(uuid)'::regprocedure);
  o text := $o$where x.run_id = m.run_id and x.kind = 'bijang')$o$;
  n text := $n$where x.run_id = m.run_id and x.kind = 'bijang' and x.leader_id = p_uid)$n$;
begin
  if (length(d) - length(replace(d, o, ''))) <> length(o) then raise exception 'entries_left not found once'; end if;
  execute replace(d, o, n);
end $$;

update public.world_app_meta set value = '20261221010000' where key = 'db_version';
