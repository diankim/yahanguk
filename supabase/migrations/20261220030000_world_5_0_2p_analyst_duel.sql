do $$ declare r jsonb := public.world_tourney_rules();
begin
  if (r #>> '{job,analyst,dealt}')::numeric <> 1.03 then raise exception 'analyst dealt %', r #>> '{job,analyst,dealt}'; end if;
  r := jsonb_set(r, '{job,analyst,dealt}', '0.98'::jsonb);
  execute format('create or replace function public.world_tourney_rules() returns jsonb language plpgsql immutable set search_path to ''pg_catalog, public'' as $f$ begin return (%L)::jsonb; end $f$', r::text);
end $$;

update public.world_app_meta set value = '20261220030000', changed_at = now() where key = 'db_version';
