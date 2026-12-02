create table if not exists public.world_title_counts (
  owner_id uuid not null,
  base text not null,
  n bigint not null default 0,
  primary key (owner_id, base)
);
alter table public.world_title_counts enable row level security;
revoke all on public.world_title_counts from public, anon, authenticated;

create table if not exists public.world_title_ev_bases (
  base text primary key,
  ev text not null,
  rule jsonb not null
);
create index if not exists idx_world_title_ev_bases_ev on public.world_title_ev_bases (ev);
alter table public.world_title_ev_bases enable row level security;
revoke all on public.world_title_ev_bases from public, anon, authenticated;

create or replace function public.world_title_base(r jsonb) returns text
 language sql immutable set search_path to ''
as $f$ select md5((r - 'n')::text) $f$;

create or replace function public.world_title_ev_match(r jsonb, pl jsonb, at timestamptz) returns boolean
 language sql stable set search_path to ''
as $f$
  select (not r ? 'p' or pl @> (r -> 'p'))
     and (not r ? 'has' or pl ? (r ->> 'has'))
     and (not r ? 'phase' or coalesce(pl ->> 'env_phase', public.world_time_phase(at)) = r ->> 'phase')
     and (not r ? 'gte' or not exists (select 1 from jsonb_each_text(r -> 'gte') g
            where not (coalesce(pl ->> g.key, '') ~ '^-?[0-9]+(\.[0-9]+)?$' and (pl ->> g.key)::numeric >= g.value::numeric)))
$f$;

create or replace function public.world_title_counts_sync() returns int
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare added int;
begin
  create temp table yh_new_bases on commit drop as
  select distinct on (public.world_title_base(x)) public.world_title_base(x) as base, x ->> 'ev' as ev, x - 'n' as rule
    from (select tc.rule as r from public.world_title_catalog tc where tc.rule is not null
          union all select cc.rule from public.world_cosmetic_catalog cc where cc.rule is not null) s
    cross join lateral (select s.r as x where s.r ? 'ev'
                        union all select a from jsonb_array_elements(case when jsonb_typeof(s.r -> 'all') = 'array' then s.r -> 'all' else '[]'::jsonb end) a where a ? 'ev') y;
  delete from yh_new_bases nb where exists (select 1 from public.world_title_ev_bases b where b.base = nb.base);
  select count(*) into added from yh_new_bases;
  if added > 0 then
    insert into public.world_title_ev_bases(base, ev, rule) select base, ev, rule from yh_new_bases;
    insert into public.world_title_counts(owner_id, base, n)
    select e.actor_id, b.base, count(*)
      from public.world_events e join yh_new_bases b on b.ev = e.event_type
     where e.actor_id is not null and public.world_title_ev_match(b.rule, e.payload, e.created_at)
     group by 1, 2
    on conflict (owner_id, base) do update set n = excluded.n;
  end if;
  drop table yh_new_bases;
  return added;
end $f$;
revoke all on function public.world_title_counts_sync() from public, anon, authenticated;

create or replace function public.world_title_count_trg() returns trigger
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
begin
  if new.actor_id is null then return new; end if;
  insert into public.world_title_counts(owner_id, base, n)
  select new.actor_id, b.base, 1 from public.world_title_ev_bases b
   where b.ev = new.event_type and public.world_title_ev_match(b.rule, coalesce(new.payload, '{}'::jsonb), new.created_at)
  on conflict (owner_id, base) do update set n = public.world_title_counts.n + 1;
  return new;
end $f$;
revoke all on function public.world_title_count_trg() from public, anon, authenticated;

drop trigger if exists trg_world_a0_title_count on public.world_events;
create trigger trg_world_a0_title_count after insert on public.world_events for each row execute function public.world_title_count_trg();

create or replace function public.world_title_ev_count(p_owner uuid, p_rule jsonb) returns bigint
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
#variable_conflict use_column
begin
  return (select * from (select case when exists (select 1 from public.world_title_ev_bases b where b.base = public.world_title_base(p_rule))
    then coalesce((select c.n from public.world_title_counts c where c.owner_id = p_owner and c.base = public.world_title_base(p_rule)), 0) end) yhq limit 1);
end $f$;

do $$
declare x text;
begin
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant select on public.world_title_counts, public.world_title_ev_bases to %I', x);
  end loop;
end $$;
select pg_temp.yh_share('public.world_title_base(jsonb)');
select pg_temp.yh_share('public.world_title_ev_match(jsonb, jsonb, timestamptz)');
select pg_temp.yh_share('public.world_title_ev_count(uuid, jsonb)');

select pg_temp.yh_fix('world_title_rule_ok(uuid,jsonb)', array[
  $o$ELSIF p_rule ? 'ev' THEN
    SELECT k INTO ik$o$,
  $n$ELSIF p_rule ? 'ev' AND public.world_title_ev_count(p_owner, p_rule) IS NOT NULL THEN
    RETURN public.world_title_ev_count(p_owner, p_rule) >= n;
  ELSIF p_rule ? 'ev' THEN
    SELECT k INTO ik$n$
]);

select pg_temp.yh_fix('world_title_rule_progress(uuid,jsonb)', array[
  $o$elsif p_rule ? 'ev' then$o$,
  $n$elsif p_rule ? 'ev' and public.world_title_ev_count(p_owner, p_rule) is not null then
    v := public.world_title_ev_count(p_owner, p_rule);
  elsif p_rule ? 'ev' then$n$
]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $o$  delete from public.world_title_presets where owner_id = p_uid;$o$,
  $n$  delete from public.world_title_presets where owner_id = p_uid;
  delete from public.world_title_counts where owner_id = p_uid;$n$
]);

select set_config('statement_timeout', '0', true);
select public.world_title_counts_sync();
