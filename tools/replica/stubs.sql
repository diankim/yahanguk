create schema if not exists extensions;
create schema if not exists auth;
create schema if not exists realtime;
create schema if not exists cron;
create schema if not exists vault;
create extension if not exists pgcrypto with schema extensions;
create extension if not exists "uuid-ossp" with schema extensions;
create extension if not exists pg_stat_statements with schema extensions;
create or replace function auth.uid() returns uuid language sql stable as $f$
  select coalesce(nullif(current_setting('request.jwt.claim.sub', true), ''), (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub'))::uuid
$f$;
create or replace function auth.role() returns text language sql stable as $f$
  select coalesce(nullif(current_setting('request.jwt.claim.role', true), ''), (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role'))::text
$f$;
create or replace function auth.email() returns text language sql stable as $f$
  select coalesce(nullif(current_setting('request.jwt.claim.email', true), ''), (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'email'))::text
$f$;
create or replace function auth.jwt() returns jsonb language sql stable as $f$
  select coalesce(nullif(current_setting('request.jwt.claim', true), ''), nullif(current_setting('request.jwt.claims', true), ''))::jsonb
$f$;
create or replace function realtime.topic() returns text language sql stable as $f$
  select nullif(current_setting('realtime.topic', true), '')::text
$f$;
create extension if not exists pgcrypto;
create or replace function realtime.send(payload jsonb, event text, topic text, private boolean default true) returns void language plpgsql as $f$
begin
  perform set_config('yh.rt_sent', coalesce(current_setting('yh.rt_sent', true), '') || topic || ' ', true);
end
$f$;
create or replace function cron.schedule(job_name text, schedule text, command text) returns bigint language sql as $f$ select 0::bigint $f$;
create or replace function cron.unschedule(job_name text) returns boolean language sql as $f$ select true $f$;
grant usage on schema extensions, auth, realtime to public;
grant execute on all functions in schema auth to public;
grant execute on all functions in schema realtime to public;
create table if not exists realtime.messages (topic text, extension text, payload jsonb, event text, private boolean default false, updated_at timestamp default now(), inserted_at timestamp default now(), id uuid default gen_random_uuid());
