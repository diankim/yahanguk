do $$ declare r jsonb := public.world_tourney_rules();
begin
  if (r #>> '{job,artificer,taken}')::numeric <> 1.03 or (r #>> '{job,bloodknight,taken}')::numeric <> 0.92 then raise exception 'job taken %', r -> 'job'; end if;
  r := jsonb_set(jsonb_set(r, '{job,artificer,taken}', '1'::jsonb), '{job,bloodknight,taken}', '1'::jsonb);
  execute format('create or replace function public.world_tourney_rules() returns jsonb language plpgsql immutable set search_path to ''pg_catalog, public'' as $f$ begin return (%L)::jsonb; end $f$', r::text);
end $$;

do $$ declare r jsonb := public.world_job_skill_rules();
begin
  if (r #>> '{bloodknight,duel,heal}')::numeric <> 0.2 then raise exception 'bk heal %', r #> '{bloodknight,duel}'; end if;
  r := jsonb_set(r, '{bloodknight,duel,heal}', '0.14'::jsonb);
  execute format('create or replace function public.world_job_skill_rules() returns jsonb language plpgsql immutable set search_path to ''pg_catalog, public'' as $f$ begin return (%L)::jsonb; end $f$', r::text);
end $$;

update public.world_app_meta set value = '20261221020000' where key = 'db_version';
