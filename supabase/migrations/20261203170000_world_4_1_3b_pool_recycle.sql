create or replace function public.world_pool_recycle_rules() returns jsonb
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select '{"age_min": 30, "idle_s": 2, "every": "*/15 * * * *"}'::jsonb $f$;

create or replace function public.world_pool_recycle() returns int
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_pool_recycle_rules(); n int;
begin
  select count(pg_terminate_backend(a.pid)) into n from (
    select pid from pg_stat_activity
     where usename = 'authenticator' and application_name like 'PostgREST%' and backend_type = 'client backend'
       and state = 'idle' and query not ilike 'listen%'
       and backend_start < now() - make_interval(mins => (r->>'age_min')::int)
       and state_change < now() - make_interval(secs => (r->>'idle_s')::int)
     order by backend_start limit 1) a;
  return n;
end $f$;
revoke all on function public.world_pool_recycle_rules() from public, anon, authenticated;
revoke all on function public.world_pool_recycle() from public, anon, authenticated;

select cron.unschedule('yh-pool-recycle') where exists (select 1 from cron.job where jobname = 'yh-pool-recycle');
select cron.schedule('yh-pool-recycle', public.world_pool_recycle_rules()->>'every', 'select public.world_pool_recycle()');

create or replace function public.world_events_keep_rules() returns jsonb
 language sql immutable set search_path to ''
as $f$ select '{"days": 7, "max_days": 14, "cap": 300000, "extra": [{"ev": "supply"}, {"ev": "explore"}, {"ev": "gather"}, {"ev": "combat", "p": {"defeated": true}}, {"ev": "explore", "p": {"outcome": "clue"}}]}'::jsonb $f$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203170000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
