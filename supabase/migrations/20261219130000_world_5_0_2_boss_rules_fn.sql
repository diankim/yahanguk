CREATE OR REPLACE FUNCTION public.world_boss_fight_rules(p_fight uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare
  v_boss text;
  v_md text;
  r jsonb;
begin
  select f.boss_id, f.mode into v_boss, v_md from public.world_gw_fights f where f.fight_id = p_fight;
  r := public.world_boss_rules() -> coalesce(v_boss, 'mukjeok');
  if v_md = 'story' then
    return (r - 'story') || ((r -> 'story') - 'board') || jsonb_build_object('board', coalesce(r -> 'board', '{}'::jsonb) || coalesce(r -> 'story' -> 'board', '{}'::jsonb));
  elsif v_md = 'ultimate' and r ? 'ultimate' then
    return (r - 'story' - 'ultimate') || ((r -> 'ultimate') - 'board' - 'acts') || jsonb_build_object('board', coalesce(r -> 'board', '{}'::jsonb) || coalesce(r -> 'ultimate' -> 'board', '{}'::jsonb));
  end if;
  return r;
end
$function$;

CREATE OR REPLACE FUNCTION public.world_mb_on(p_boss text)
 RETURNS boolean
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
begin
  return coalesce(public.world_boss_rules() -> p_boss ->> 'engine', '') = 'mb';
end
$function$;

CREATE OR REPLACE FUNCTION public.world_beast_here(p_uid uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select exists (select 1 from public.world_characters c join public.world_map_regions r on r.region_name = c.location join public.world_beast b on r.region_id in (b.region_id, public.world_beast_mirror(b.region_id))
   where c.owner_id = p_uid and c.downed_at is null and (c.travel_arrives_at is null or c.travel_arrives_at <= now())
     and public.world_region_open(p_uid, r.region_id))
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_beast_mirror(p_region text)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select public.world_domain_rules() -> r.territory_id -> 'twins' ->> r.region_id from public.world_map_regions r where r.region_id = p_region
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_gw_shares(p_fight uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select public.world_contrib_shares(coalesce(jsonb_agg(jsonb_build_object('id', owner_id, 'cr', credits, 'atk', (stats ->> 'attack')::numeric)), '[]'::jsonb))
    from public.world_gw_members where fight_id = p_fight
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_lantern_rule_count(p_owner uuid, p_rule jsonb)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select case p_rule ->> 'lantern'
    when 'caught' then (select count(*) from public.world_lanterns l where l.catcher_id = p_owner and l.reply_to is null)
    when 'book' then coalesce(pg_catalog.cardinality(public.world_lantern_book_of(p_owner)), 0)
    else 0 end::numeric
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_long_night_stage(p_ts timestamp with time zone DEFAULT now())
 RETURNS integer
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO 'pg_catalog'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select case when p_ts >= timestamptz '2026-11-02 00:00+09' then 0
              when p_ts >= timestamptz '2026-11-01 00:00+09' then 3
              when p_ts >= timestamptz '2026-10-31 00:00+09' then 2
              when p_ts >= timestamptz '2026-10-30 00:00+09' then 1 else 0 end
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_meisho_gear(p_uid uuid, p_key text)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'pg_catalog'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select coalesce(public.world_gear_total(p_uid, p_key), 0) + coalesce(public.world_status_self(p_uid, p_key), 0)
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_mentor_rule_count(p_owner uuid, p_rule jsonb)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select case p_rule ->> 'mentor'
    when 'total' then coalesce((select total from public.world_mentor_merit where owner_id = p_owner), 0)
    when 'mentees' then (select count(*) from public.world_mentor_pairs where mentor_id = p_owner)
    when 'follows' then coalesce((select sum(n) from public.world_mentor_pairs where mentee_id = p_owner), 0)
    when 'grad' then case when exists (select 1 from public.world_mentor_pairs where mentee_id = p_owner)
      then coalesce((select total from public.world_mentor_merit where owner_id = p_owner), 0) else 0 end
    when 'feast' then (select count(*) from public.world_mentor_gifts where buyer_id = p_owner and pack = 'feast' and id = feast_id)
    else 0 end::numeric
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_mk_rules(p_fight uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select public.world_boss_fight_rules(p_fight)
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_notify_group(p_kind text)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO 'pg_catalog'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select case
    when p_kind in ('title', 'cosmetic') then 'title'
    when p_kind in ('reward', 'skill_rerank', 'outfit_got', 'pet_skin') then 'reward'
    when p_kind in ('bag_full', 'bag_overflow') then 'bag'
    when p_kind in ('rescue_request') then 'rescue'
    when p_kind in ('friend_down') then 'friend_rescue'
    when p_kind in ('trade_offer', 'trade_result', 'ucomm_done', 'trade_raid', 'trade_arrive') then 'trade'
    when p_kind in ('friend_request', 'friend_accepted') then 'friend'
    when p_kind in ('ride_request', 'ride_departed', 'ride_declined', 'ride_accepted', 'party_invite', 'party_expedition', 'party_exp_offer', 'party_leave', 'party_join', 'party_kick', 'party_leader', 'party_disband', 'party_aid', 'pfight_invite', 'pfight_join', 'party_exp_departed', 'party_exp_result', 'bijang', 'well', 'trade_board', 'trade_board_reply', 'trade_sail', 'trade_cancel') then 'party'
    when p_kind in ('circle_invite') then 'circle'
    when p_kind in ('letter', 'lantern_reply') then 'letter'
    when p_kind in ('meisho_open') then 'meisho'
    when p_kind in ('project_stage') then 'project'
    when p_kind in ('regular_stage', 'hfeast', 'mentor_gift', 'mentor_gift_sent') then 'reward'
    when p_kind in ('spar_watch') then 'spar_watch'
    when p_kind in ('spar_request', 'spar_result', 'tourney_alert', 'tourney_start', 'tourney_result', 'tourney_partner') then 'spar'
    when p_kind like 'bond%' or p_kind = 'wedding_invite' then 'bond'
    when p_kind in ('faction', 'faction_open', 'faction_week', 'feast', 'realm_bond') then 'faction'
    when p_kind in ('raid_invite', 'raid_vote', 'raid', 'raid_result', 'raid_notice', 'gw', 'gw_invite', 'gw_vote') then 'raid'
    when p_kind in ('housing_visit', 'housing_guest', 'housing_item', 'housing_merge', 'pet_play', 'pet_clean', 'garden_shoo', 'pet_new', 'drawing_gift', 'outfit_gift', 'masil_arrive', 'masil_gift', 'masil_gift_got') then 'housing'
    else null end
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_project_rule_count(p_owner uuid, p_rule jsonb)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select case
    when p_rule ->> 'project' = 'faction' then coalesce((select sum(total) from public.world_project_contrib where owner_id = p_owner and project_key like 'f:%'), 0)
    when p_rule ->> 'project' = 'common' then coalesce((select sum(total) from public.world_project_contrib where owner_id = p_owner and project_key like 'c:%'), 0)
    when p_rule ->> 'project' = 'f_stages' then coalesce((select max((select count(distinct m) from unnest(marks) m)) from public.world_project_contrib where owner_id = p_owner and project_key like 'f:%'), 0)
    when p_rule ->> 'project' = 'c_last' then (select count(*) from public.world_project_contrib where owner_id = p_owner and project_key like 'c:%' and 5 = any (marks))
    else coalesce((select total from public.world_project_contrib where owner_id = p_owner and project_key = p_rule ->> 'project'), 0) end::numeric
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_quest_gate_ok(p_req jsonb)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select p_req is null or case when p_req ? 'realm_bond' then public.world_realm_bond_pts_of(public.fn_owner_auth_uid(), p_req ->> 'realm_bond') >= coalesce((p_req ->> 'pts')::numeric, 0)
    when p_req ? 'regular' then public.world_regular_stage_of(public.fn_owner_auth_uid(), p_req ->> 'regular') >= coalesce((p_req ->> 'stage')::int, 0)
    else coalesce((select p.stage from public.world_projects p where p.project_key = p_req ->> 'project'), 0) >= coalesce((p_req ->> 'stage')::int, 0) end
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_realm_bond_rule_count(p_owner uuid, p_rule jsonb)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select case p_rule ->> 'realm_bond'
    when 'stage' then coalesce((select stage from public.world_realm_bonds where owner_id = p_owner and realm = p_rule ->> 'realm'), 0)
    when 'realms' then (select count(*) from public.world_realm_bonds where owner_id = p_owner and stage >= coalesce((p_rule ->> 'stage')::int, 1))
    else 0 end::numeric
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_regular_rule(p_npc text)
 RETURNS jsonb
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select public.world_regular_rules() -> 'npcs' -> p_npc
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_regular_rule_count(p_owner uuid, p_rule jsonb)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select count(*)::numeric from public.world_regular_progress g
   where g.owner_id = p_owner and g.aff >= (public.world_regular_rules() -> 'aff' ->> 'cap')::int
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_regular_stage(p_aff integer)
 RETURNS integer
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select greatest(1, (select count(*) from jsonb_array_elements_text(public.world_regular_rules() -> 'aff' -> 'stages') s where s::int <= coalesce(p_aff, 0))::int)
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_trade_rule_count(p_owner uuid, p_rule jsonb)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
begin
  return (select * from (
select public.world_trade_rec_val(coalesce((select to_jsonb(t) from public.world_trade_record t where t.owner_id = p_owner), '{}'::jsonb), p_rule ->> 'trade',
    case when p_rule ->> 'trade' = 'ports' then public.world_trade_seen_n(p_owner) else 0 end)
  ) yhq limit 1);
end
$function$;

CREATE OR REPLACE FUNCTION public.world_pool_recycle_rules()
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'pg_catalog', 'public'
AS $function$ select '{"age_min": 15, "idle_s": 2, "every": "*/15 * * * *"}'::jsonb $function$;

update public.world_app_meta set value = '20261219130000' where key = 'db_version';
