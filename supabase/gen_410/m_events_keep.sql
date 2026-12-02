select pg_temp.yh_fix('world_codex_rule_count(uuid,jsonb)', array[
  $o$    when 'gather' then (select count(distinct e.payload ->> 'item_id') from public.world_events e
      where e.actor_id = p_owner and e.event_type = 'gather' and e.payload ->> 'item_id' in (select unnest(s.loot_items) from public.world_gathering_spots s where s.active))$o$,
  $n$    when 'gather' then (select count(*) from public.world_gather_counts g
      where g.owner_id = p_owner and g.n > 0 and g.item_id in (select unnest(s.loot_items) from public.world_gathering_spots s where s.active))$n$
]);

select pg_temp.yh_fix('world_gather_codex_snapshot()', array[
  $o$'got', exists (select 1 from public.world_events e
        where e.actor_id = uid and e.event_type = 'gather' and e.payload ? 'meisho_id' and (e.payload ->> 'item_id' = i.v or coalesce(e.payload -> 'extra', '{}'::jsonb) ? i.v)))$o$,
  $n$'got', exists (select 1 from public.world_gather_counts g where g.owner_id = uid and g.item_id = i.v and g.mz))$n$,
  $o$got as (select e.payload ->> 'item_id' as item_id, count(*) as n, sum(coalesce((e.payload ->> 'qty')::int, 1)) as q
          from public.world_events e where e.actor_id = uid and e.event_type = 'gather' and e.payload ? 'item_id' group by 1)$o$,
  $n$got as (select g.item_id, g.n, g.q from public.world_gather_counts g where g.owner_id = uid and g.n > 0)$n$
]);

select pg_temp.yh_fix('world_pet_skin_prog(uuid,jsonb,jsonb)', array[
  $o$    select count(*) into v from (select 1 from public.world_events e join public.world_item_catalog i on i.item_id = e.payload ->> 'output'
     where e.actor_id = p_uid and e.event_type = 'craft' and i.tier >= (p_rule ->> 'tier')::int
       and i.category in (select jsonb_array_elements_text(p_rule -> 'cats')) limit 1) z;$o$,
  $n$    select count(*) into v from (select 1 from public.world_craft_best b where b.owner_id = p_uid and b.tier >= (p_rule ->> 'tier')::int
       and b.category in (select jsonb_array_elements_text(p_rule -> 'cats')) limit 1) z;$n$
]);

select pg_temp.yh_fix('world_tutorial_snapshot()', array[
  $o$      'supply', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'supply' limit 3) x),
      'outside', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'explore' limit 3) x)$o$,
  $n$      'supply', least(3, coalesce(public.world_title_ev_count(uid, '{"ev": "supply"}'), 0)),
      'outside', least(3, coalesce(public.world_title_ev_count(uid, '{"ev": "explore"}'), 0))$n$,
  $o$      'search', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'explore' limit 3) x),
      'gather', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'gather' limit 3) x),
      'victory', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'combat' and e.payload ->> 'defeated' = 'true' limit 3) x),
      'clue', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'explore' and e.payload ->> 'outcome' = 'clue' limit 3) x)));$o$,
  $n$      'search', least(3, coalesce(public.world_title_ev_count(uid, '{"ev": "explore"}'), 0)),
      'gather', least(3, coalesce(public.world_title_ev_count(uid, '{"ev": "gather"}'), 0)),
      'victory', least(3, coalesce(public.world_title_ev_count(uid, '{"ev": "combat", "p": {"defeated": true}}'), 0)),
      'clue', least(3, coalesce(public.world_title_ev_count(uid, '{"ev": "explore", "p": {"outcome": "clue"}}'), 0))));$n$
]);

select pg_temp.yh_fix('world_mentor_board()', array[
  $o$'last_active', (select max(e.created_at) from public.world_events e where e.actor_id = p.owner_id))$o$,
  $n$'last_active', coalesce((select max(e.created_at) from public.world_events e where e.actor_id = p.owner_id), c.updated_at))$n$
]);

create or replace function public.world_events_trim() returns int
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_events_keep_rules(); n int;
begin
  with keep_from as (
    select c.owner_id,
           greatest(now() - make_interval(days => (r ->> 'max_days')::int),
                    least(now() - make_interval(days => (r ->> 'days')::int),
                          coalesce((select min(q.step_started_at) from public.world_quest_progress q where q.owner_id = c.owner_id and q.done_at is null), 'infinity'),
                          coalesce((select max(q.done_at) from public.world_quest_progress q where q.owner_id = c.owner_id), 'infinity'),
                          coalesce((select min(x.step_started_at) from public.world_quest_replays x where x.owner_id = c.owner_id), 'infinity'),
                          coalesce((select min(f.step_started_at) from public.world_faction_progress f where f.owner_id = c.owner_id and (f.join_done_at is null or f.rank < 5)), 'infinity'))) as t
      from public.world_characters c),
  last_travel as (
    select distinct on (e.actor_id) e.id from public.world_events e
     where e.event_type = 'travel' and e.payload ? 'travel_history_id' order by e.actor_id, e.created_at desc),
  gone as (
    select e.id from public.world_events e left join keep_from k on k.owner_id = e.actor_id
     where e.created_at < coalesce(k.t, now() - make_interval(days => (r ->> 'days')::int))
       and e.created_at < now() - make_interval(days => (r ->> 'days')::int)
       and e.id not in (select id from last_travel)
     order by e.created_at limit (r ->> 'cap')::int)
  delete from public.world_events e using gone where e.id = gone.id;
  get diagnostics n = row_count;
  return n;
end $f$;
revoke all on function public.world_events_trim() from public, anon, authenticated;

select pg_temp.yh_fix('world_housekeeping()', array[
  $o$  return jsonb_build_object('notifications', a, 'chat', b, 'circle', m, 'party', p, 'ledger', c, 'trails', t);$o$,
  $n$  return jsonb_build_object('notifications', a, 'chat', b, 'circle', m, 'party', p, 'ledger', c, 'trails', t, 'events', public.world_events_trim());$n$
]);
