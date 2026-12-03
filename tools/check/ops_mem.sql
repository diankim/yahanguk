select 'server' what, pg_postmaster_start_time() started, now() - pg_postmaster_start_time() up, current_setting('shared_buffers') sb, current_setting('max_connections') maxc,
 pg_size_pretty(pg_database_size(current_database())) db,
 round(100.0 * blks_hit / greatest(blks_hit + blks_read, 1), 2) hit_pct, temp_files, pg_size_pretty(temp_bytes) temp
from pg_stat_database where datname = current_database();

select 'conns' what, usename, coalesce(application_name, '') app, state, count(*) n,
 max(now() - backend_start) oldest, round(avg(extract(epoch from now() - backend_start)) / 60) avg_min
from pg_stat_activity where datname = current_database() and backend_type = 'client backend'
group by 2, 3, 4 order by n desc;

select 'funcs' what, count(*) n, pg_size_pretty(sum(length(prosrc))::bigint) body,
 count(*) filter (where prolang = (select oid from pg_language where lanname = 'plpgsql')) plpgsql,
 count(*) filter (where has_function_privilege('authenticated', p.oid, 'execute') and prosecdef) callable_definer
from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public';

select 'tables' what, relname, pg_size_pretty(pg_total_relation_size(relid)) total, n_live_tup live, n_dead_tup dead
from pg_stat_user_tables order by pg_total_relation_size(relid) desc limit 8;

select 'cron' what, j.jobname, count(*) runs, round(avg(extract(epoch from d.end_time - d.start_time)) * 1000) avg_ms, max(d.end_time) last,
 count(*) filter (where d.status <> 'succeeded') failed
from cron.job j left join cron.job_run_details d on d.jobid = j.jobid and d.start_time > now() - interval '1 day'
group by 2 order by 2;
