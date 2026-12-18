-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

lock table public.world_quest_steps, public.world_patch_notes in access exclusive mode;

do $m$
declare src text := pg_get_functiondef('public.world_pet_masil_settle(uuid)'::regprocedure);
  old text := $o$    if (v.was ->> 'profile')::boolean and not exists (select 1 from public.world_pet_profile f where f.owner_id = p_uid) then
      insert into public.world_pet_profile(owner_id, pet_id, set_at) values (p_uid, v.pet_id, now());
    elsif v.was ? 'room' and not exists (select 1 from public.world_pet_profile f where f.owner_id = p_uid and f.pet_id = v.pet_id)
      and (select (public.world_pet_slot_info(p_uid) ->> 'used')::int < (public.world_pet_slot_info(p_uid) ->> 'cap')::int) then
      insert into public.world_housing_pets(keeper_id, pet_id, room, set_at) values (p_uid, v.pet_id, coalesce((v.was ->> 'room')::int, 0), now()) on conflict do nothing;
    end if;
$o$;
begin
  if position(old in src) = 0 then raise exception 'world_pet_masil_settle: 고칠 곳을 못 찾음'; end if;
  execute replace(src, old, '');
end $m$;
update public.world_app_meta set value = '20261219110000' where key = 'db_version';


do $m$
declare src text := pg_get_functiondef('public.world_quest_journal()'::regprocedure);
  o1 text := $o$coalesce(sn.n, 0)::int nst, sn.sc$o$;
  o2 text := $o$left join (select s.quest_id, count(*) n, jsonb_agg(jsonb_build_array(s.step, s.title, s.goal) order by s.step) sc from public.world_quest_steps s group by s.quest_id) sn on sn.quest_id = x.quest_id$o$;
  o3 text := $o$      'scenes', (select coalesce(jsonb_agg(jsonb_build_object('step', (e ->> 0)::int, 'title', e -> 1,
                   'goal', case when (e ->> 0)::int <= stp + 1 then e -> 2 else 'null'::jsonb end, 'done', (e ->> 0)::int <= stp) order by k), '[]'::jsonb)
                   from jsonb_array_elements(q.sc) with ordinality t(e, k)),
$o$;
begin
  if position(o1 in src) = 0 or position(o2 in src) = 0 or position(o3 in src) = 0 then raise exception 'world_quest_journal: 고칠 곳을 못 찾음'; end if;
  execute replace(replace(replace(src, o1, 'coalesce(sn.n, 0)::int nst'), o2, 'left join (select s.quest_id, count(*) n from public.world_quest_steps s group by s.quest_id) sn on sn.quest_id = x.quest_id'), o3, '');
end $m$;

do $m$
declare src text := pg_get_functiondef('public.world_quest_journal()'::regprocedure);
  o1 text := $o$    arr := arr || jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'summary', q.summary,$o$;
  o2 text := $o$from public.world_quest_replays rp where rp.owner_id = uid and rp.quest_id = q.quest_id) end);$o$;
begin
  if position(o1 in src) = 0 or position(o2 in src) = 0 then raise exception 'world_quest_journal: 고칠 곳(2)을 못 찾음'; end if;
  execute replace(replace(src, o1, $n$    arr := arr || jsonb_strip_nulls(jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'summary', q.summary,$n$), o2, $n$from public.world_quest_replays rp where rp.owner_id = uid and rp.quest_id = q.quest_id) end));$n$);
end $m$;

create or replace function public.world_quest_scenes(p_quest text default null)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; q public.world_quests%rowtype; dn text[]; gs int; n int; stp int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  dn := public.world_quest_done_ids(uid);
  if p_quest is null then
    return coalesce((select jsonb_object_agg(s.quest_id, string_agg_t) from (
      select s.quest_id, string_agg(s.title || ' ' || coalesce(s.goal, ''), ' ' order by s.step) string_agg_t
        from public.world_quest_steps s where s.quest_id = any (dn) group by s.quest_id) s), '{}'::jsonb);
  end if;
  select * into q from public.world_quests where quest_id = p_quest and active and (job_key is null or job_key = c.job_key) and (faction_key is null or faction_key = c.faction_key);
  if not found then return '[]'::jsonb; end if;
  n := (select count(*) from public.world_quest_steps where quest_id = q.quest_id);
  if q.quest_id = any (dn) then stp := n;
  else
    select g.step into gs from public.world_quest_progress g where g.owner_id = uid and g.quest_id = q.quest_id;
    stp := least(coalesce(gs, 0), n);
    if stp < 1 and coalesce(q.cat, '') like '외전·%' and not (q.after <@ dn) then return '[]'::jsonb; end if;
  end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('step', s.step, 'title', s.title,
            'goal', case when s.step <= stp + 1 then to_jsonb(s.goal) else 'null'::jsonb end, 'done', s.step <= stp) order by s.step), '[]'::jsonb)
            from public.world_quest_steps s where s.quest_id = q.quest_id);
end $f$;
revoke all on function public.world_quest_scenes(text) from public, anon;
grant execute on function public.world_quest_scenes(text) to authenticated;
update public.world_app_meta set value = '20261219120000' where key = 'db_version';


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


create or replace function pg_temp.yh_sub(d text, o text, n text, c int) returns text language plpgsql as $$
begin
  if (length(d) - length(replace(d, o, ''))) / length(o) <> c then raise exception 'anchor % x% : %', c, (length(d) - length(replace(d, o, ''))) / length(o), left(o, 80); end if;
  return replace(d, o, n);
end $$;

do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_well_act_in(uuid, uuid, text, jsonb)'::regprocedure);
  if position($q$where x <> p_arg ->> 'drop');$q$ in d) = 0 then
    d := pg_temp.yh_sub(d, $q$hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where o <> (select min(o2) from jsonb_array_elements_text(hand) with ordinality z2(x2, o2) where x2 = p_arg ->> 'drop'));$q$,
      $q$hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where x <> p_arg ->> 'drop');$q$, 2);
  end if;
  d := pg_temp.yh_sub(d, $q$select min(o2) from jsonb_array_elements_text($q$, $q$select max(o2) from jsonb_array_elements_text($q$, 3);
  execute d;

  d := pg_get_functiondef('public.world_well_hook(uuid, uuid, text, jsonb)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$gwn text;$q$, $q$gwn text; aix int;$q$, 1);
  d := pg_temp.yh_sub(d, $q$'adds', (select jsonb_agg(jsonb_build_object('name', x ->> 'name', 'h', greatest(0, (x ->> 'h')::int), 'hp', (x ->> 'hp')::int)) from jsonb_array_elements(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) x),$q$,
    $q$'adds', (select jsonb_agg(jsonb_build_object('id', coalesce((x ->> 'id')::int, o::int), 'name', x ->> 'name', 'h', greatest(0, (x ->> 'h')::int), 'hp', (x ->> 'hp')::int,
          'aim', coalesce(coalesce((x ->> 'id')::int, o::int) = (mw ->> 'aim')::int, false), 'kind', x ->> 'kind') order by o) from jsonb_array_elements(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) with ordinality z(x, o)),
        'adds_kind', w -> 'adds' ->> 'kind',
        'adds_left', case when w ? 'adds' and w -> 'adds' ->> 'kind' <> 'lure' then greatest(0, (ru -> 'adds' ->> 'limit')::int - coalesce((w -> 'adds' ->> 'age')::int, 0)) end,$q$, 1);
  d := pg_temp.yh_sub(d, $q$jsonb_agg(jsonb_build_object('name', ru -> 'adds' ->> 'boss_name',$q$, $q$jsonb_agg(jsonb_build_object('id', g, 'name', ru -> 'adds' ->> 'boss_name',$q$, 1);
  d := pg_temp.yh_sub(d, $q$f.max_hp * (ru -> 'adds' ->> 'hp_pct')$q$, $q$f.base_hp * (ru -> 'adds' ->> 'hp_pct')$q$, 2);
  d := pg_temp.yh_sub(d, $q$'n_extra')::int)));$q$, $q$'n_extra')::int) g));
        update public.world_bijang_members set well = well - 'aim' where run_id = rid;$q$, 1);
  d := pg_temp.yh_sub(d, $q$    if greatest(dm, coalesce((rr ->> 'damage')::int, 0)) > 0 and a in ('attack', 'skill') and jsonb_array_length(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) > 0 then
      ad := w -> 'adds'; gmv := ad -> 'list' -> 0; mh := mb;$q$,
    $q$    aix := null;
    if greatest(dm, coalesce((rr ->> 'damage')::int, 0)) > 0 and a in ('attack', 'skill') and jsonb_array_length(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) > 0 then
      select z.o::int - 1 into aix from jsonb_array_elements(w -> 'adds' -> 'list') with ordinality z(x, o), public.world_bijang_members bm
        where bm.run_id = rid and bm.owner_id = p_uid and coalesce((z.x ->> 'id')::int, z.o::int) = (bm.well ->> 'aim')::int limit 1;
      if aix is null and w -> 'adds' ->> 'kind' = 'lure' then aix := 0; end if;
    end if;
    if aix is not null then
      ad := w -> 'adds'; gmv := ad -> 'list' -> aix; mh := mb;$q$, 1);
  d := pg_temp.yh_sub(d, $q$ad := jsonb_set(ad, '{list}', (ad -> 'list') - 0);$q$, $q$ad := jsonb_set(ad, '{list}', (ad -> 'list') - aix);$q$, 1);
  d := pg_temp.yh_sub(d, $q$ad := jsonb_set(ad, '{list,0}', gmv);$q$, $q$ad := jsonb_set(ad, array['list', aix::text], gmv);$q$, 1);
  d := pg_temp.yh_sub(d, $q$replace(ru -> 'adds' ->> 'block', '{name}', gmv ->> 'name')$q$,
    $q$replace(replace(ru -> 'adds' ->> case when w -> 'adds' ->> 'kind' = 'lure' then 'block' else 'aim_hit' end, '{name}', gmv ->> 'name'), '{h}', (gmv ->> 'h'))$q$, 1);
  execute d;

  d := pg_get_functiondef('public.world_well_floor(uuid, text, jsonb)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$jsonb_agg(jsonb_build_object('name', q.monster_name,$q$, $q$jsonb_agg(jsonb_build_object('id', q.rn, 'kind', q.kind, 'name', q.monster_name,$q$, 1);
  d := pg_temp.yh_sub(d, $q$(select x.monster_name from public.world_region_monsters x where abs$q$, $q$(select x.monster_name, x.kind, row_number() over () rn from public.world_region_monsters x where abs$q$, 1);
  execute d;

  d := pg_get_functiondef('public.world_well_act(text, jsonb)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$  select x.fight_id into fid from public.world_bijang_runs x where x.run_id = rid and x.kind = 'well';$q$,
    $q$  if p_act = 'aim' then
    update public.world_bijang_members set well = case when nullif(p_arg ->> 'id', '') is null then well - 'aim' else well || jsonb_build_object('aim', (p_arg ->> 'id')::int) end
     where run_id = rid and owner_id = uid and entered and well ->> 'out' is null;
    if not found then raise exception '이 우물 길에 함께하지 않았습니다.'; end if;
    return jsonb_build_object('ok', true);
  end if;
  select x.fight_id into fid from public.world_bijang_runs x where x.run_id = rid and x.kind = 'well';$q$, 1);
  execute d;

  d := pg_get_functiondef('public.world_well_rules()'::regprocedure);
  d := pg_temp.yh_sub(d, $q$"hp_pct": 0$q$, $q$"hp_pct": 15, "aim_hit": "{name}을(를) 쳤다(남은 체력 {h})."$q$, 1);
  execute d;
end $m$;

update public.world_app_meta set value = '20261219140000' where key = 'db_version';


create or replace function pg_temp.yh_line(q text, st int, o text, n text) returns void language plpgsql as $$
declare t text;
begin
  select lines::text into t from public.world_quest_steps where quest_id = q and step = st;
  if (length(t) - length(replace(t, o, ''))) / length(o) <> 1 then raise exception 'line anchor %:% %', q, st, o; end if;
  update public.world_quest_steps set lines = replace(t, o, n)::jsonb where quest_id = q and step = st;
end $$;

select pg_temp.yh_line('ep_x_hongmae', 1, '그 양반이 늘 시키던 국을 두 그릇만 끓여 줄래요?', '그 양반이 늘 시키던 상을 한 번만 차려 줄래요?');
select pg_temp.yh_line('ep_x_hongmae', 1, '먹물 묻은 손가락이 「이름 새김 탕」 줄에서 멈췄다.', '먹물 묻은 손가락이 차림표의 세 줄을 차례로 짚었다.');
select pg_temp.yh_line('ep_x_hongmae', 1, '이거요. 그 양반은 늘 이것만 먹었어요. 국 위에 파를 이름 모양으로 얹어 주는 탕이라, 누이가 좋아한다고요.', '붕어 갈대죽, 꿩 만둣국, 고구마 맛탕이요. 죽은 그 양반이 여기서 먹고, 만둣국은 누이 몫으로 싸 갔어요. 맛탕은 둘이 나눠 먹는다고 늘 한 접시 더 시켰고요.');
select pg_temp.yh_line('ep_x_hongmae', 2, '이름 새김 탕 두 그릇을 평상에 내려놓자 김이 모락모락 피어올랐다. 홍매댁이 한 그릇을 맡긴 잔 옆에 놓고, 잔에는 데운 술을 따랐다.', '붕어 갈대죽과 꿩 만둣국, 고구마 맛탕을 평상에 내려놓자 김이 모락모락 피어올랐다. 홍매댁이 죽 한 그릇을 맡긴 잔 옆에 놓고, 잔에는 데운 술을 따랐다.');
select pg_temp.yh_line('ep_x_hongmae', 2, '대신 평상에 걸터앉아 탕 그릇을 내려다보았다. 파를 얹은 모양이 이름 글자를 닮아 있었다.', '대신 평상에 걸터앉아 만둣국 그릇을 내려다보았다. 반달처럼 접힌 만두 귀퉁이마다 손톱자국이 나 있었다.');
select pg_temp.yh_line('ep_x_hongmae', 2, '이 잔이랑 국, 사당에 있는', '이 잔이랑 음식, 사당에 있는');
select pg_temp.yh_line('ep_x_hongmae', 2, '홍매댁이 잔과 탕 그릇을 보자기에', '홍매댁이 잔과 그릇들을 보자기에');
select pg_temp.yh_line('ep_x_hongmae', 3, '홍매댁이 탕 그릇을 위패 앞에 놓았다.', '홍매댁이 죽 그릇을 위패 앞에 놓았다.');
select pg_temp.yh_line('ep_x_hongmae', 3, '홍매댁은 두 번째 그릇을 「서하」 위패 앞에 놓았다.', '홍매댁은 만둣국 그릇과 맛탕 접시를 「서하」 위패 앞에 놓았다.');
select pg_temp.yh_line('ep_x_hongmae', 3, '탕 그릇 둘은 위패 앞에 그대로 두었다.', '죽 그릇과 만둣국 그릇, 맛탕 접시는 위패 앞에 그대로 두었다.');

update public.world_quest_steps
   set need = jsonb_build_object('at', jsonb_build_array('mukchang_ferry'),
     'give', jsonb_build_object('crucian_reed_porridge', 2, 'dish_pheasant_dumpling', 2, 'dish_sweet_candy', 3),
     'tasks', jsonb_build_array(jsonb_build_object('n', 2, 't', 'craft', 'items', jsonb_build_array('crucian_reed_porridge')),
                                jsonb_build_object('n', 2, 't', 'craft', 'items', jsonb_build_array('dish_pheasant_dumpling')),
                                jsonb_build_object('n', 3, 't', 'craft', 'items', jsonb_build_array('dish_sweet_candy'))))
 where quest_id = 'ep_x_hongmae' and step = 2 and need -> 'give' ? 'name_carving_soup';

select public.world_quest_label_refresh();

update public.world_app_meta set value = '20261219150000' where key = 'db_version';


update public.world_patch_notes set body = body || E'\n\n## 12월 18일 업데이트\n- [싸움] 현장 토벌과 서버 보스의 행동 단추에, 다시 누를 수 있을 때까지 남은 시간이 시계방향으로 걷히는 표시를 넣었습니다. 협동 기술은 그 기술의 다시 쓰기 시간대로 돕니다.\n- [깊은 우물] 우두머리가 부른 새끼와 유인 덫으로 몰려든 요괴가 우두머리 좌우에 작게 서고, 체력과 터지기까지 남은 라운드가 보입니다.\n- [깊은 우물] 새끼나 몰려든 요괴를 누르면 노란 테가 둘러지고, 그다음 공격은 그 대상을 칩니다. 새끼를 겨누지 않으면 우두머리를 치고, 몰려든 요괴는 겨누지 않으면 맨 앞부터 칩니다.\n- [깊은 우물] 새끼가 공격 한 번에 다 쓰러지지 않도록 체력을 조금 더 주었습니다.\n- [깊은 우물] 손이 찼을 때 버릴 도구를 고르면 그 칸의 도구가 모두 버려집니다. 겹친 도구를 버리지 못하던 것을 고쳤습니다.\n- [깊은 우물] 겹친 도구를 하나 써도 손 칸 자리가 바뀌지 않습니다. 손 칸은 한 줄에 넷씩 보입니다.\n- [깊은 우물] 싸움의 특수 행동을 공격·방어 단추 바로 아래로 옮겼습니다. 두꺼비가 되었을 때는 특수 행동을 쓸 수 없게 표시합니다.\n- [깊은 우물] 우물 싸움의 달아나기를 「나가기」로 부르고, 성공하면 우물에서 함께 빠진다는 안내를 붙였습니다.\n- [깊은 우물] 발판·수문·돌판·디딤돌·손잡이·상자에서 고르는 창을 가운데 팝업으로 바꾸고, 쉼터 상자와 버릴 도구 고르기도 도구 카드로 보입니다.\n- [깊은 우물] 우물 어귀의 「저장된 손」 도구도 눌러서 설명을 볼 수 있고, 이어 내려가면 그 손 그대로 들고 간다는 안내를 붙였습니다.\n- [깊은 우물] 밝은 테마에서 우물 방을 조금 더 밝게 했습니다.\n- [도움말] 깊은 우물 도움말에 우물에서 하는 기본 방법을 더했습니다.\n- [퀘스트] 뒷이야기 한 편에서 명어로 만든 요리를 요구하던 것을 일반 요리로 바꾸고, 대사를 맞췄습니다. 이미 마친 조사원께는 쓰신 명어를 서신으로 돌려드립니다.\n- [물품] 원정 장신구의 효과가 칸 이름만 보이던 것을, 실제 효과와 남은 횟수로 보이게 했습니다.\n- [동무] 마실을 다녀온 동무는 별채로 저절로 돌아오지 않습니다. 다시 두려면 동무 도감에서 「별채」를 누르세요.\n- [별채] 마당에 격자 무늬가 가끔 비치던 것을 고쳤습니다.\n- [별채] 높은 가구에는 비금·천상·은형·경요·군충·영귀 갈래 동무만 올라가고, 갈래 전용 동무 가구에는 그 갈래 동무만 찾아갑니다.\n- [일지] 퀘스트 장면 목록을 펼칠 때 불러오게 바꿔 일지가 더 빨리 열립니다.\n- [도움말] 도움말 본문과 등불 편지 글을 끌어서 고르고 복사할 수 있습니다.\n- [채팅] 파티를 나온 뒤에도 파티 채팅에 계속 다시 연결하려던 것을 고쳤습니다.\n- [서버] 우두머리 싸움과 휴대폰 연결 유지를 가볍게 다듬었습니다.'
 where note_id = '5.0.0' and position('## 12월 18일 업데이트' in body) = 0;
update public.world_app_meta set value = '20261219160000' where key = 'db_version';


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
