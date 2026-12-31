lock table public.world_events, public.world_gathering_spots, public.world_gw_fights, public.world_trade_offers in access exclusive mode;

create or replace function public.world_housekeeping()
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare a int; u int; k int; b int; c int; t int; m int; p int; tv int; gf int; bj int; sp int; tof int;
begin
  delete from public.world_mentor_log where day < public.world_mentor_today() - 60;
  delete from public.world_mentor_posts where until < now() - interval '2 days';
  perform public.world_mentor_gift_tick();
  delete from public.world_notifications where read_at is not null and read_at < now() - interval '14 days';
  get diagnostics a = row_count;
  delete from public.world_notifications where read_at is null and created_at < now() - interval '30 days';
  get diagnostics u = row_count;
  delete from cron.job_run_details where end_time < now() - interval '3 days';
  get diagnostics k = row_count;
  delete from public.world_chat_messages where created_at < now() - interval '2 days';
  get diagnostics b = row_count;
  delete from public.world_circle_messages where created_at < now() - interval '2 days';
  get diagnostics m = row_count;
  delete from public.world_party_messages where created_at < now() - interval '2 days';
  get diagnostics p = row_count;
  delete from public.world_economy_ledger where created_at < now() - interval '60 days';
  get diagnostics c = row_count;
  delete from public.world_hidden_trails where expires_at < now() - interval '1 day';
  get diagnostics t = row_count;
  delete from public.world_travel_history where coalesce(completed_at, cancelled_at) < now() - interval '30 days';
  get diagnostics tv = row_count;
  delete from public.world_gw_fights f
   where f.status in ('won', 'failed') and coalesce(f.ended_at, f.updated_at) < now() - interval '30 days'
     and not exists (select 1 from public.world_gw_members gm
                       join public.world_characters ch on ch.owner_id = gm.owner_id
                       left join public.world_task_base_runs r on r.owner_id = gm.owner_id
                      where gm.fight_id = f.fight_id and gm.bot is null
                        and (r.upto is null or r.upto < coalesce(f.ended_at, f.updated_at)));
  get diagnostics gf = row_count;
  delete from public.world_bijang_runs x
   where x.status = 'end' and coalesce(x.ended_at, x.updated_at) < now() - interval '30 days'
     and not exists (select 1 from public.world_bijang_members bm
                       join public.world_characters ch on ch.owner_id = bm.owner_id
                       left join public.world_task_base_runs r on r.owner_id = bm.owner_id
                      where bm.run_id = x.run_id
                        and (r.upto is null or r.upto < coalesce(x.ended_at, x.updated_at)));
  get diagnostics bj = row_count;
  delete from public.world_spars where status <> 'done' and created_at < now() - interval '30 days';
  get diagnostics sp = row_count;
  delete from public.world_trade_offers where status <> 'open' and greatest(created_at, expires_at) < now() - interval '30 days';
  get diagnostics tof = row_count;
  perform public.world_letter_prune(x.recipient_id) from (select distinct recipient_id from public.world_letters where not pinned and created_at < now() - interval '3 days') x;
  delete from public.world_letter_sends where day < (now() at time zone 'Asia/Seoul')::date - 2;
  delete from public.world_drawing_made where made_at < now() - interval '2 days';
  delete from public.world_trade_voyages where status in ('done', 'cancelled') and coalesce(finished_at, created_at) < now() - interval '2 days';
  update public.world_pet_visits set note = null, log = '{}'::jsonb where done_at < now() - interval '30 days' and (note is not null or log <> '{}'::jsonb);
  insert into public.world_gil_daily(owner_id, day, gil, at)
  select c.owner_id, (now() at time zone 'Asia/Seoul')::date, c.gil, now() from public.world_characters c
  on conflict (owner_id, day) do update set gil = excluded.gil, at = excluded.at;
  delete from public.world_gil_daily where day < (now() at time zone 'Asia/Seoul')::date - 120;
  return jsonb_build_object('notifications', a, 'unread', u, 'cron', k, 'chat', b, 'circle', m, 'party', p, 'ledger', c, 'trails', t,
    'travel', tv, 'gw_fights', gf, 'bijang', bj, 'spars', sp, 'offers', tof, 'trim', public.world_events_trim());
end $function$;

create or replace function public.world_events_trim()
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_events_keep_rules(); d interval := make_interval(days => (public.world_events_keep_rules() ->> 'days')::int);
  n int; g int; rl int; j int; pf int; tk jsonb;
begin
  tk := public.world_task_base_tick(date_trunc('minute', now() - d));
  with keep_from as (select c.owner_id, public.world_events_keep_from(c.owner_id) as t from public.world_characters c),
  last_travel as (
    select distinct on (e.actor_id) e.id from public.world_events e
     where e.event_type = 'travel' and e.payload ? 'travel_history_id' order by e.actor_id, e.created_at desc),
  gone as (
    select e.id from public.world_events e left join keep_from k on k.owner_id = e.actor_id
     where e.created_at < coalesce(k.t, now() - d) and e.created_at < now() - d
       and e.id not in (select id from last_travel)
     order by e.created_at limit (r ->> 'cap')::int)
  delete from public.world_events e using gone where e.id = gone.id;
  get diagnostics n = row_count;
  delete from public.world_gw_log l using public.world_gw_fights f
   where l.fight_id = f.fight_id and f.status in ('won', 'failed') and coalesce(f.ended_at, f.updated_at) < now() - d;
  get diagnostics g = row_count;
  delete from public.world_raid_log l using public.world_raids x
   where l.raid_id = x.raid_id and x.status in ('won', 'failed') and coalesce(x.ended_at, x.updated_at) < now() - d;
  get diagnostics rl = row_count;
  update public.world_expeditions x set journal = '[]'::jsonb
   where x.status = 'done' and x.journal is not null and x.journal <> '[]'::jsonb and x.finished_at < now() - d
     and x.finished_at < public.world_events_keep_from(x.owner_id);
  get diagnostics j = row_count;
  update public.world_pfights x set log = '[]'::jsonb
   where x.status in ('won', 'lost', 'fled', 'cancelled') and x.log is not null and x.log <> '[]'::jsonb and x.updated_at < now() - d;
  get diagnostics pf = row_count;
  return jsonb_build_object('tasks', tk, 'events', n, 'gw_log', g, 'raid_log', rl, 'journals', j, 'pf_log', pf);
end $function$;

do $f$
declare src text; a text; s text[] := array[
  '  DELETE FROM public.world_ride_requests WHERE driver_id = uid OR passenger_id = uid;' || chr(10),
  '  DELETE FROM public.world_trade_requests WHERE proposer_id = uid OR partner_id = uid;' || chr(10),
  '  DELETE FROM public.world_region_event_progress WHERE owner_id = uid;' || chr(10),
  '  DELETE FROM public.world_region_site_discoveries WHERE owner_id = uid;' || chr(10),
  '  DELETE FROM public.world_story_progress WHERE owner_id = uid;' || chr(10)];
begin
  src := pg_get_functiondef('public.world_character_delete(text)'::regprocedure);
  foreach a in array s loop
    if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'character_delete: %', a; end if;
    src := replace(src, a, '');
  end loop;
  execute src;
end $f$;

drop function public.world_faction_spread_mult(text, text);
drop function public.world_apply_event_progress();
drop function public.world_award_progression_from_event();
drop function public.world_track_specialized_skill();
drop function public.world_track_major_faction_reputation();
drop function public.world_award_mount_tokens();
drop function public.world_invite_distribute();
drop function public.world_invite_admin(integer);
drop function public.world_invite_make(integer);
drop function public.world_pet_walk(boolean);
drop function public.world_faction_boost(text);
drop function public.world_contrib_score(jsonb, numeric, numeric);
drop function public.world_app_version();
drop function public.world_quest_first_tasks(text);
drop function public.world_banyo_here(uuid);
drop function public.world_store_count(jsonb, uuid);
drop function public.world_kind_job_ok(text, text);
drop function public.world_realm_bond_row(uuid, text);
drop function public.world_bag_room(jsonb, text, integer);
drop function public.world_bag_count(jsonb);
drop function public.world_quest_lines_for(jsonb, text, text);
drop function public.world_stamina_now(integer, timestamp with time zone, integer);

drop table public.world_region_influence, public.world_event_choices, public.world_name_vocab, public.world_spot_vocab,
  public.world_combat_state, public.world_title_seen_migrated, public.world_case_state,
  public.world_region_event_progress, public.world_region_site_discoveries, public.world_ride_requests,
  public.world_story_progress, public.world_trade_requests, public.world_region_contest;

drop index public.idx_fk_world_events_actor_id_fkey;
drop index public.world_gathering_spots_node_idx;
drop index public.idx_world_events_k_use_item_item_id;
drop index public.idx_world_events_k_combat_line;
drop index public.idx_world_events_k_combat_wick;
drop index public.idx_world_events_k_travel_region_id;
drop index public.idx_world_events_k_gather_item_id;
drop index public.idx_world_events_k_explore_wn_alone;

create index world_gw_fights_live_idx on public.world_gw_fights (status) where status in ('wait', 'fight');
create index world_trade_offers_open_item_idx on public.world_trade_offers (item_id) where status = 'open';

revoke all on public.world_commissions, public.world_corpses, public.world_story_chapters, public.world_story_clues, public.world_story_combos from anon, authenticated;
grant select on public.world_story_chapters to anon, authenticated;

alter role authenticator set idle_in_transaction_session_timeout = '60s';

update public.world_app_meta set value = '20261231020000' where key = 'db_version';
