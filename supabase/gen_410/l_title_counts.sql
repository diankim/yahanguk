create table if not exists public.world_title_counts (
  owner_id uuid not null,
  base text not null,
  n bigint not null default 0,
  primary key (owner_id, base)
);
alter table public.world_title_counts enable row level security;
revoke all on public.world_title_counts from public, anon, authenticated;

create table if not exists public.world_title_distinct (
  owner_id uuid not null,
  base text not null,
  val text not null,
  primary key (owner_id, base, val)
);
alter table public.world_title_distinct enable row level security;
revoke all on public.world_title_distinct from public, anon, authenticated;

create table if not exists public.world_gather_counts (
  owner_id uuid not null,
  item_id text not null,
  n bigint not null default 0,
  q bigint not null default 0,
  mz boolean not null default false,
  primary key (owner_id, item_id)
);
alter table public.world_gather_counts enable row level security;
revoke all on public.world_gather_counts from public, anon, authenticated;

create table if not exists public.world_craft_best (
  owner_id uuid not null,
  category text not null,
  tier int not null,
  primary key (owner_id, category)
);
alter table public.world_craft_best enable row level security;
revoke all on public.world_craft_best from public, anon, authenticated;

create table if not exists public.world_title_ev_bases (
  base text primary key,
  kind text not null default 'ev',
  ev text not null,
  rule jsonb not null
);
create index if not exists idx_world_title_ev_bases_ev on public.world_title_ev_bases (ev);
alter table public.world_title_ev_bases enable row level security;
revoke all on public.world_title_ev_bases from public, anon, authenticated;

create or replace function public.world_title_base(r jsonb) returns text
 language sql immutable set search_path to ''
as $f$ select md5((r - 'n')::text) $f$;

create or replace function public.world_events_keep_rules() returns jsonb
 language sql immutable set search_path to ''
as $f$ select '{"days": 7, "max_days": 30, "cap": 300000, "extra": [{"ev": "supply"}, {"ev": "explore"}, {"ev": "gather"}, {"ev": "combat", "p": {"defeated": true}}, {"ev": "explore", "p": {"outcome": "clue"}}]}'::jsonb $f$;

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
  select distinct on (public.world_title_base(x)) public.world_title_base(x) as base,
         case when x ? 'ev' then 'ev' else 'distinct' end as kind, coalesce(x ->> 'ev', x ->> 'distinct') as ev, x - 'n' as rule
    from (select tc.rule as r from public.world_title_catalog tc where tc.rule is not null
          union all select cc.rule from public.world_cosmetic_catalog cc where cc.rule is not null
          union all select v from jsonb_array_elements(public.world_events_keep_rules() -> 'extra') v) s
    cross join lateral (select s.r as x where s.r ? 'ev' or s.r ? 'distinct'
                        union all select a from jsonb_array_elements(case when jsonb_typeof(s.r -> 'all') = 'array' then s.r -> 'all' else '[]'::jsonb end) a where a ? 'ev' or a ? 'distinct') y;
  delete from yh_new_bases nb where exists (select 1 from public.world_title_ev_bases b where b.base = nb.base);
  select count(*) into added from yh_new_bases;
  if added > 0 then
    insert into public.world_title_ev_bases(base, kind, ev, rule) select base, kind, ev, rule from yh_new_bases;
    insert into public.world_title_counts(owner_id, base, n)
    select e.actor_id, b.base, count(*)
      from public.world_events e join yh_new_bases b on b.kind = 'ev' and b.ev = e.event_type
     where e.actor_id is not null and public.world_title_ev_match(b.rule, e.payload, e.created_at)
     group by 1, 2
    on conflict (owner_id, base) do update set n = excluded.n;
    insert into public.world_title_distinct(owner_id, base, val)
    select distinct e.actor_id, b.base, e.payload ->> (b.rule ->> 'key')
      from public.world_events e join yh_new_bases b on b.kind = 'distinct' and b.ev = e.event_type
     where e.actor_id is not null and e.payload ? (b.rule ->> 'key') and e.payload ->> (b.rule ->> 'key') is not null
       and (not b.rule ? 'has' or e.payload ? (b.rule ->> 'has'))
    on conflict do nothing;
  end if;
  drop table yh_new_bases;
  return added;
end $f$;
revoke all on function public.world_title_counts_sync() from public, anon, authenticated;

create or replace function public.world_title_count_trg() returns trigger
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare pl jsonb := coalesce(new.payload, '{}'::jsonb);
begin
  if new.actor_id is null then return new; end if;
  insert into public.world_title_counts(owner_id, base, n)
  select new.actor_id, b.base, 1 from public.world_title_ev_bases b
   where b.ev = new.event_type and b.kind = 'ev' and public.world_title_ev_match(b.rule, pl, new.created_at)
  on conflict (owner_id, base) do update set n = public.world_title_counts.n + 1;
  insert into public.world_title_distinct(owner_id, base, val)
  select new.actor_id, b.base, pl ->> (b.rule ->> 'key') from public.world_title_ev_bases b
   where b.ev = new.event_type and b.kind = 'distinct' and pl ? (b.rule ->> 'key') and pl ->> (b.rule ->> 'key') is not null
     and (not b.rule ? 'has' or pl ? (b.rule ->> 'has'))
  on conflict do nothing;
  if new.event_type = 'gather' and pl ? 'item_id' then
    insert into public.world_gather_counts(owner_id, item_id, n, q, mz)
    values (new.actor_id, pl ->> 'item_id', 1, coalesce((pl ->> 'qty')::int, 1), pl ? 'meisho_id')
    on conflict (owner_id, item_id) do update set n = public.world_gather_counts.n + 1, q = public.world_gather_counts.q + excluded.q, mz = public.world_gather_counts.mz or excluded.mz;
  end if;
  if new.event_type = 'gather' and pl ? 'meisho_id' and jsonb_typeof(pl -> 'extra') = 'object' then
    insert into public.world_gather_counts(owner_id, item_id, n, q, mz)
    select new.actor_id, x, 0, 0, true from jsonb_object_keys(pl -> 'extra') x
    on conflict (owner_id, item_id) do update set mz = true;
  end if;
  if new.event_type = 'craft' and pl ? 'output' then
    insert into public.world_craft_best(owner_id, category, tier)
    select new.actor_id, i.category, i.tier from public.world_item_catalog i where i.item_id = pl ->> 'output' and i.tier is not null
    on conflict (owner_id, category) do update set tier = greatest(public.world_craft_best.tier, excluded.tier);
  end if;
  return new;
end $f$;
revoke all on function public.world_title_count_trg() from public, anon, authenticated;

drop trigger if exists trg_world_a0_title_count on public.world_events;
create trigger trg_world_a0_title_count after insert on public.world_events for each row execute function public.world_title_count_trg();

create or replace function public.world_title_ev_count(p_owner uuid, p_rule jsonb) returns bigint
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare k text;
begin
  select b.kind into k from public.world_title_ev_bases b where b.base = public.world_title_base(p_rule);
  if k is null then return null; end if;
  if k = 'distinct' then
    return (select count(*) from public.world_title_distinct d where d.owner_id = p_owner and d.base = public.world_title_base(p_rule));
  end if;
  return coalesce((select c.n from public.world_title_counts c where c.owner_id = p_owner and c.base = public.world_title_base(p_rule)), 0);
end $f$;

do $$
declare x text;
begin
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant select on public.world_title_counts, public.world_title_ev_bases, public.world_title_distinct, public.world_gather_counts, public.world_craft_best to %I', x);
  end loop;
end $$;
select pg_temp.yh_share('public.world_title_base(jsonb)');
select pg_temp.yh_share('public.world_events_keep_rules()');
select pg_temp.yh_share('public.world_title_ev_match(jsonb, jsonb, timestamptz)');
select pg_temp.yh_share('public.world_title_ev_count(uuid, jsonb)');

select pg_temp.yh_fix('world_title_rule_ok(uuid,jsonb)', array[
  $o$ELSIF p_rule ? 'ev' THEN
    SELECT k INTO ik$o$,
  $n$ELSIF (p_rule ? 'ev' OR p_rule ? 'distinct') AND public.world_title_ev_count(p_owner, p_rule) IS NOT NULL THEN
    RETURN public.world_title_ev_count(p_owner, p_rule) >= n;
  ELSIF p_rule ? 'ev' THEN
    SELECT k INTO ik$n$
]);

select pg_temp.yh_fix('world_title_rule_progress(uuid,jsonb)', array[
  $o$elsif p_rule ? 'ev' then$o$,
  $n$elsif (p_rule ? 'ev' or p_rule ? 'distinct') and public.world_title_ev_count(p_owner, p_rule) is not null then
    v := public.world_title_ev_count(p_owner, p_rule);
  elsif p_rule ? 'ev' then$n$
]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $o$  delete from public.world_title_presets where owner_id = p_uid;$o$,
  $n$  delete from public.world_title_presets where owner_id = p_uid;
  delete from public.world_title_counts where owner_id = p_uid;
  delete from public.world_title_distinct where owner_id = p_uid;
  delete from public.world_gather_counts where owner_id = p_uid;
  delete from public.world_craft_best where owner_id = p_uid;$n$
]);

select set_config('statement_timeout', '0', true);
select public.world_title_counts_sync();
insert into public.world_gather_counts(owner_id, item_id, n, q, mz)
select e.actor_id, e.payload ->> 'item_id', count(*), sum(coalesce((e.payload ->> 'qty')::int, 1)), bool_or(e.payload ? 'meisho_id')
  from public.world_events e where e.event_type = 'gather' and e.actor_id is not null and e.payload ? 'item_id' group by 1, 2
on conflict (owner_id, item_id) do update set n = excluded.n, q = excluded.q, mz = excluded.mz;
insert into public.world_gather_counts(owner_id, item_id, n, q, mz)
select distinct e.actor_id, x, 0, 0, true from public.world_events e, jsonb_object_keys(e.payload -> 'extra') x
 where e.event_type = 'gather' and e.actor_id is not null and e.payload ? 'meisho_id' and jsonb_typeof(e.payload -> 'extra') = 'object'
on conflict (owner_id, item_id) do update set mz = true;
insert into public.world_craft_best(owner_id, category, tier)
select e.actor_id, i.category, max(i.tier) from public.world_events e join public.world_item_catalog i on i.item_id = e.payload ->> 'output'
 where e.event_type = 'craft' and e.actor_id is not null and i.tier is not null group by 1, 2
on conflict (owner_id, category) do update set tier = excluded.tier;
