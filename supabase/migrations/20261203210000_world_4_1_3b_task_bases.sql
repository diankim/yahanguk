create or replace function pg_temp.yh_fixn(p_name text, p_pairs text[], p_counts int[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> coalesce(p_counts[i], 1) then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

create or replace function pg_temp.yh_own(p_fn text, p_role text) returns void language plpgsql as $f$
declare g boolean := not has_schema_privilege(p_role, 'public', 'CREATE');
begin
  if g then execute format('grant create on schema public to %I', p_role); end if;
  execute format('alter function %s owner to %I', p_fn, p_role);
  if g then execute format('revoke create on schema public from %I', p_role); end if;
end $f$;


create table if not exists public.world_task_bases (
  owner_id uuid not null,
  k text not null,
  n int not null default 0,
  upto timestamptz not null,
  primary key (owner_id, k));
create table if not exists public.world_task_base_runs (
  owner_id uuid primary key,
  upto timestamptz not null);
alter table public.world_task_bases enable row level security;
alter table public.world_task_base_runs enable row level security;
revoke all on public.world_task_bases, public.world_task_base_runs from public, anon, authenticated;
grant select, insert, update, delete on public.world_task_bases, public.world_task_base_runs to service_role;
do $$
declare x text;
begin
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' loop
    execute format('grant select on public.world_task_bases to %I', x);
  end loop;
end $$;

create or replace function public.world_task_key(p_task jsonb, p_since timestamptz) returns text
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select md5(p_task::text || '|' || extract(epoch from p_since)::text) $f$;

create or replace function public.world_task_count(p_uid uuid, p_task jsonb, p_since timestamptz) returns int
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare b public.world_task_bases%rowtype;
begin
  if p_since is not null then
    select * into b from public.world_task_bases x where x.owner_id = p_uid and x.k = public.world_task_key(p_task, p_since);
  end if;
  if b.owner_id is null or b.upto <= p_since then return public.world_quest_task_count(p_uid, p_task, p_since); end if;
  if coalesce((p_task ->> 'distinct')::boolean, false) then
    return greatest(b.n, public.world_quest_task_count(p_uid, p_task, p_since));
  end if;
  return b.n + public.world_quest_task_count(p_uid, p_task, b.upto);
end $f$;
select pg_temp.yh_own('public.world_task_count(uuid, jsonb, timestamptz)', 'fn_owner_field');
select pg_temp.yh_share('public.world_task_count(uuid, jsonb, timestamptz)');

select pg_temp.yh_fixn('world_task_row', array[
  'else least((p_task ->> ''n'')::int, public.world_quest_task_count(p_uid, p_task, p_since)) end;',
  'else least((p_task ->> ''n'')::int, public.world_task_count(p_uid, p_task, p_since)) end;',
  'begin
  n := case when not p_live',
  'begin
  if current_setting(''yh.task_cap'', true) = ''1'' and p_since is not null then
    perform set_config(''yh.task_list'', coalesce(current_setting(''yh.task_list'', true), '''') || jsonb_build_array(p_task, extract(epoch from p_since))::text || '','', true);
  end if;
  n := case when not p_live'], array[1, 1]);

select pg_temp.yh_fixn('world_pending_clue_task', array[
  'public.world_quest_task_count(p_uid, t, coalesce(p.step_started_at, p.started_at))',
  'public.world_task_count(p_uid, t, coalesce(p.step_started_at, p.started_at))'], array[1]);

create or replace function public.world_task_base_tick(p_to timestamptz) returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare o record; l jsonb; x jsonb; t jsonb; s timestamptz; kk text; b public.world_task_bases%rowtype; fr timestamptz; ks text[]; nown int := 0; nfail int := 0; nb int := 0; ferr text;
  sub0 text := current_setting('request.jwt.claim.sub', true); cl0 text := current_setting('request.jwt.claims', true);
begin
  for o in
    select c.owner_id, r.upto from public.world_characters c left join public.world_task_base_runs r on r.owner_id = c.owner_id
     where r.upto is null or r.upto < p_to
  loop
    if not exists (select 1 from public.world_events e where e.actor_id = o.owner_id and e.created_at < p_to and e.created_at >= coalesce(o.upto, '-infinity'))
       and not exists (select 1 from public.world_expeditions e where e.owner_id = o.owner_id and e.status = 'done' and e.finished_at < p_to and e.finished_at >= coalesce(o.upto, '-infinity')) then
      continue;
    end if;
    begin
      perform set_config('request.jwt.claim.sub', o.owner_id::text, true);
      perform set_config('request.jwt.claims', jsonb_build_object('sub', o.owner_id, 'role', 'authenticated')::text, true);
      perform set_config('yh.task_list', '', true);
      perform set_config('yh.task_cap', '1', true);
      perform public.world_quest_board();
      perform set_config('yh.task_cap', '', true);
      l := ('[' || rtrim(coalesce(current_setting('yh.task_list', true), ''), ',') || ']')::jsonb;
      ks := '{}';
      for x in select distinct a.v from jsonb_array_elements(l) as a(v) loop
        t := x -> 0; s := to_timestamp((x ->> 1)::double precision); kk := public.world_task_key(t, s);
        ks := ks || kk;
        if s >= p_to then continue; end if;
        select * into b from public.world_task_bases z where z.owner_id = o.owner_id and z.k = kk;
        if b.owner_id is not null and b.upto >= p_to then continue; end if;
        fr := case when b.owner_id is null or b.upto < s then s else b.upto end;
        if coalesce((t ->> 'distinct')::boolean, false) then
          insert into public.world_task_bases as z (owner_id, k, n, upto) values (o.owner_id, kk, public.world_quest_task_count(o.owner_id, t, s), p_to)
          on conflict (owner_id, k) do update set n = greatest(z.n, excluded.n), upto = excluded.upto;
        else
          insert into public.world_task_bases as z (owner_id, k, n, upto)
          values (o.owner_id, kk, public.world_quest_task_count(o.owner_id, t, fr) - public.world_quest_task_count(o.owner_id, t, p_to), p_to)
          on conflict (owner_id, k) do update set n = z.n + excluded.n, upto = excluded.upto;
        end if;
        nb := nb + 1;
      end loop;
      delete from public.world_task_bases z where z.owner_id = o.owner_id and not (z.k = any (ks));
      insert into public.world_task_base_runs (owner_id, upto) values (o.owner_id, p_to)
      on conflict (owner_id) do update set upto = excluded.upto;
      nown := nown + 1;
    exception when others then
      nfail := nfail + 1; ferr := coalesce(ferr, sqlerrm);
    end;
  end loop;
  perform set_config('yh.task_cap', '', true);
  perform set_config('request.jwt.claim.sub', coalesce(sub0, ''), true);
  perform set_config('request.jwt.claims', coalesce(cl0, ''), true);
  return jsonb_strip_nulls(jsonb_build_object('owners', nown, 'failed', nfail, 'bases', nb, 'err', ferr));
end $f$;
revoke all on function public.world_task_base_tick(timestamptz) from public, anon, authenticated;

create or replace function public.world_events_keep_from(p_owner uuid)
 returns timestamptz language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_events_keep_rules(); d timestamptz := now() - make_interval(days => (public.world_events_keep_rules() ->> 'days')::int);
begin
  return least(d, coalesce((select x.upto from public.world_task_base_runs x where x.owner_id = p_owner),
    greatest(now() - make_interval(days => (r ->> 'max_days')::int),
      least(d,
          coalesce((select min(q.step_started_at) from public.world_quest_progress q where q.owner_id = p_owner and q.done_at is null), 'infinity'),
          coalesce((select max(q.done_at) from public.world_quest_progress q where q.owner_id = p_owner), 'infinity'),
          coalesce((select min(x.step_started_at) from public.world_quest_replays x where x.owner_id = p_owner), 'infinity'),
          coalesce((select min(f.step_started_at) from public.world_faction_progress f where f.owner_id = p_owner and (f.join_done_at is null or f.rank < 5)), 'infinity')))));
end $f$;

select pg_temp.yh_fixn('world_events_trim', array[
  'begin
  with keep_from as',
  'begin
  tk := public.world_task_base_tick(date_trunc(''minute'', now() - d));
  with keep_from as',
  'n int; g int; rl int; j int;',
  'n int; g int; rl int; j int; tk jsonb;',
  'return jsonb_build_object(''events'', n,',
  'return jsonb_build_object(''tasks'', tk, ''events'', n,'], array[1, 1, 1]);

select pg_temp.yh_fixn('world_character_purge', array[
  'delete from public.world_title_counts where owner_id = p_uid;',
  'delete from public.world_title_counts where owner_id = p_uid;
  delete from public.world_task_bases where owner_id = p_uid;
  delete from public.world_task_base_runs where owner_id = p_uid;'], array[1]);

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203210000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
