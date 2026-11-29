create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

create or replace function pg_temp.yh_fix_all(p_name text, p_old text, p_new text) returns void language plpgsql as $f$
declare d text;
begin
  select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name;
  if position(p_old in d) = 0 then raise exception '함수 % 에 고칠 곳이 없습니다', p_name; end if;
  execute replace(d, p_old, p_new);
end $f$;

create or replace function pg_temp.yh_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, ' select ' || quote_literal(p_j::text) || '::jsonb ');
end $f$;

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

alter table public.world_gw_members add column if not exists bot text;

create table if not exists public.world_bot_stats (
  job text not null,
  level int not null,
  stats jsonb not null,
  primary key (job, level)
);
alter table public.world_bot_stats enable row level security;
revoke all on public.world_bot_stats from public, anon, authenticated;

create or replace function public.world_bot_rules() returns jsonb language sql immutable set search_path to '' as $f$ select $br${"max": 3, "bosses": ["gwiheo", "mukjeok", "gapgwi", "baekya", "dohaesu", "ttangul"], "names": {"artificer": "북령 호송대장 여운비", "scout": "반요촌 길잡이 여울", "exorcist": "적월 무녀 단비", "medic": "정청 서기관 연서희", "sealmaster": "새 출납관 한비", "analyst": "흑련 거둠꾼 월하", "tamer": "수향 잠수꾼 청파", "bloodknight": "철벽 고찰 강두철", "spearman": "남명 장군 갈매", "formation": "천명 관측관 서하람"}, "heal_item": "rejuv_pill", "items": 2, "heal_at": 15, "heal_p": 0.7, "coop": {"analyst": 0.18, "medic": 0.14, "scout": 0.14, "tamer": 0.13, "artificer": 0.09, "bloodknight": 0.07, "sealmaster": 0.06, "exorcist": 0.04, "formation": 0.08, "spearman": 0.08}, "brace": {"sealmaster": 0.14, "exorcist": 0.16, "analyst": 0.12, "artificer": 0.06, "scout": 0.05, "tamer": 0.04, "medic": 0.01, "bloodknight": 0.02, "spearman": 0.03, "formation": 0.04}, "main": {"analyst": "art_mend", "sealmaster": "seal_chain", "bloodknight": "bk_drink", "tamer": "tm_herd", "medic": "med_aid", "artificer": "an_break", "exorcist": "an_command", "scout": "sc_mark", "spearman": "sp_charge", "formation": "fm_gate"}, "main_p": 0.75, "early": ["an_share", "exo_cover", "art_array"], "late_mul": 1.7, "mech_ok": 0.88, "jitter": 0.25, "dmg_mul": 1.0}$br$::jsonb $f$;
grant execute on function public.world_bot_rules() to authenticated;

create or replace function public.world_bot_stats_of(p_job text, p_level int) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_bot_rules(); s jsonb; mul numeric := coalesce((r ->> 'dmg_mul')::numeric, 1);
begin
  select b.stats into s from public.world_bot_stats b where b.job = p_job and b.level = greatest(38, least(55, p_level));
  if s is null then raise exception '동료 봇 능력치가 없습니다(%, Lv%).', p_job, p_level; end if;
  return s || jsonb_build_object('hp_atk', coalesce((s ->> 'hp_atk')::numeric, (s ->> 'attack')::numeric),
    'attack', round((s ->> 'attack')::numeric * mul), 'bot', true);
end $f$;
select pg_temp.yh_share('public.world_bot_stats_of(text, int)');

create or replace function public.world_gw_bot_add(p_fight uuid, p_job text, p_level int, p_slot int) returns uuid
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare u uuid := md5(p_fight::text || ':bot:' || p_slot)::uuid; nm text := public.world_bot_rules() -> 'names' ->> p_job;
begin
  if nm is null then raise exception '알 수 없는 직업입니다.'; end if;
  insert into public.world_gw_members(fight_id, owner_id, name, job_key, level, stats, bot, joined_at)
  values (p_fight, u, nm, p_job, p_level, public.world_bot_stats_of(p_job, p_level), p_job, now() + make_interval(secs => p_slot));
  return u;
end $f$;
select pg_temp.yh_share('public.world_gw_bot_add(uuid, text, int, int)');

create or replace function public.world_gw_open_bots(p_boss text, p_bots text[]) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_bot_rules(); j text;
begin
  if public.fn_owner_auth_uid() is null then raise exception '로그인이 필요합니다.'; end if;
  if not (r -> 'bosses' ? coalesce(p_boss, '')) then raise exception '동료 봇과 함께할 수 없는 우두머리입니다.'; end if;
  if coalesce(cardinality(p_bots), 0) < 1 or cardinality(p_bots) > (r ->> 'max')::int then raise exception '동료 봇은 1~%명까지 데려갈 수 있습니다.', r ->> 'max'; end if;
  foreach j in array p_bots loop
    if not (r -> 'names' ? coalesce(j, '')) then raise exception '알 수 없는 직업입니다.'; end if;
  end loop;
  perform set_config('yh.gw_bots', array_to_string(p_bots, ','), true);
  return public.world_gw_open(p_boss, 'hard');
end $f$;
revoke all on function public.world_gw_open_bots(text, text[]) from public, anon;
grant execute on function public.world_gw_open_bots(text, text[]) to authenticated;

select pg_temp.yh_fix('world_gw_open', array[
$q$  select count(*) into n from public.world_party_members a join public.world_party_members b on b.party_id = a.party_id and b.owner_id <> a.owner_id
    join public.world_characters o on o.owner_id = b.owner_id where a.owner_id = uid and o.location = c.location and o.downed_at is null and public.world_gw_invitable(b.owner_id, boss, md);$q$,
$q$  if nullif(current_setting('yh.gw_bots', true), '') is not null and md = 'hard' then n := 0; else
  select count(*) into n from public.world_party_members a join public.world_party_members b on b.party_id = a.party_id and b.owner_id <> a.owner_id
    join public.world_characters o on o.owner_id = b.owner_id where a.owner_id = uid and o.location = c.location and o.downed_at is null and public.world_gw_invitable(b.owner_id, boss, md);
  end if;$q$,
$q$  if md = 'hard' and n + 1 < $q$,
$q$  if md = 'hard' and n + 1 + coalesce(cardinality(string_to_array(nullif(current_setting('yh.gw_bots', true), ''), ',')), 0) < $q$,
$q$  insert into public.world_gw_members(fight_id, owner_id, name, job_key, level) values (fid, uid, c.character_name, c.job_key, c.level);$q$,
$q$  insert into public.world_gw_members(fight_id, owner_id, name, job_key, level) values (fid, uid, c.character_name, c.job_key, c.level);
  if md = 'hard' and nullif(current_setting('yh.gw_bots', true), '') is not null then
    for x in select b, o from unnest(string_to_array(current_setting('yh.gw_bots', true), ',')) with ordinality u(b, o) loop
      perform public.world_gw_bot_add(fid, x.b, c.level, x.o::int);
    end loop;
    perform set_config('yh.gw_bots', '', true);
  end if;$q$,
$q$where a.owner_id = uid and o.location = c.location and o.downed_at is null and public.world_gw_invitable(b.owner_id, boss, md) limit 3 loop$q$,
$q$where a.owner_id = uid and o.location = c.location and o.downed_at is null and public.world_gw_invitable(b.owner_id, boss, md) and n > 0 limit 3 loop$q$]);

select pg_temp.yh_fix('world_gw_start', array[
$q$  if n = 0 then
    update public.world_gw_fights set status = 'failed'$q$,
$q$  if n > 0 then
    for x in select m.owner_id, m.stats from public.world_gw_members m where m.fight_id = p_fight and m.bot is not null loop
      sa := sa + coalesce((x.stats ->> 'hp_atk')::numeric, (x.stats ->> 'attack')::numeric, 50); n := n + 1;
    end loop;
  else
    delete from public.world_gw_members where fight_id = p_fight and bot is not null;
  end if;
  if n = 0 then
    update public.world_gw_fights set status = 'failed'$q$]);

select pg_temp.yh_fix('world_gw_resolve', array[
$q$  if now() < f.round_ends_at and exists$q$,
$q$  perform public.world_bot_pick(p_fight);
  if now() < f.round_ends_at and exists$q$,
$q$    select spiritual_power into csp from public.world_characters where owner_id = m.owner_id for update;$q$,
$q$    if m.bot is not null then csp := 100; else select spiritual_power into csp from public.world_characters where owner_id = m.owner_id for update; end if;$q$,
$q$coalesce((select (x.skill_progress -> 'first_aid' ->> 'rank')::int from public.world_characters x where x.owner_id = m.owner_id), 0)$q$,
$q$coalesce((select (x.skill_progress -> 'first_aid' ->> 'rank')::int from public.world_characters x where x.owner_id = m.owner_id), case when m.bot is not null then 30 end, 0)$q$,
$q$      elsif coalesce(((select x.inventory from public.world_characters x where x.owner_id = m.owner_id) ->> (a ->> 'i'))::int, 0) < 1 then$q$,
$q$      elsif m.bot is null and coalesce(((select x.inventory from public.world_characters x where x.owner_id = m.owner_id) ->> (a ->> 'i'))::int, 0) < 1 then$q$]);

do $d$ declare fn text; begin
  foreach fn in array array['world_gw_settle', 'world_mk_settle', 'world_gg_settle', 'world_by_settle', 'world_dh_settle', 'world_du_settle', 'world_gw_story_settle', 'world_ug_settle'] loop
    perform pg_temp.yh_fix_all(fn, 'for m in select * from public.world_gw_members where fight_id = p_fight loop', 'for m in select * from public.world_gw_members where fight_id = p_fight and bot is null loop');
  end loop;
end $d$;

select pg_temp.yh_fix('world_gw_forfeit', array[
$q$  select count(*) into n from public.world_gw_members where fight_id = p_fight;$q$,
$q$  select count(*) into n from public.world_gw_members where fight_id = p_fight and bot is null;$q$,
$q$    from public.world_gw_members m where m.fight_id = p_fight and m.owner_id <> uid;$q$,
$q$    from public.world_gw_members m where m.fight_id = p_fight and m.owner_id <> uid and m.bot is null;$q$]);
select pg_temp.yh_fix('world_gw_forfeit_vote', array[
$q$select 1 from public.world_gw_members m where m.fight_id = p_fight and not (m.owner_id = any (v.yes))$q$,
$q$select 1 from public.world_gw_members m where m.fight_id = p_fight and m.bot is null and not (m.owner_id = any (v.yes))$q$]);
select pg_temp.yh_fix('world_gw_vote_view', array[
$q$'need', (select count(*) from public.world_gw_members m where m.fight_id = v.fight_id)$q$,
$q$'need', (select count(*) from public.world_gw_members m where m.fight_id = v.fight_id and m.bot is null)$q$]);
select pg_temp.yh_fix('world_gw_snapshot', array[
$q$jsonb_build_object('id', m.owner_id, 'name', m.name, 'job', m.job_key, 'level', m.level, 'hp', m.hp,$q$,
$q$jsonb_build_object('id', m.owner_id, 'name', m.name, 'job', m.job_key, 'level', m.level, 'hp', m.hp, 'bot', m.bot is not null,$q$]);

insert into public.world_bot_stats(job, level, stats) values
($j$analyst$j$, 38, $s${"attack": 411, "crit": 60.0, "eva": 39.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 59.7, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 39, $s${"attack": 415, "crit": 60.0, "eva": 39.7, "heal": 23, "inc": 0.0, "pres": 5, "red": 60.0, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 40, $s${"attack": 421, "crit": 60.0, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 60.2, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 41, $s${"attack": 424, "crit": 60.0, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 60.4, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 42, $s${"attack": 471, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 63.4, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 43, $s${"attack": 475, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 63.2, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 44, $s${"attack": 481, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 63.8, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 45, $s${"attack": 484, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 64.0, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 46, $s${"attack": 490, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 63.8, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 47, $s${"attack": 527, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 65.6, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 48, $s${"attack": 533, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 66.1, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 49, $s${"attack": 536, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 66.3, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 50, $s${"attack": 542, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 66.1, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 51, $s${"attack": 546, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 66.6, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 52, $s${"attack": 552, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 66.8, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 53, $s${"attack": 580, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 67.6, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 54, $s${"attack": 586, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 68.1, "style": "melee"}$s$::jsonb),
($j$analyst$j$, 55, $s${"attack": 590, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 68.3, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 38, $s${"attack": 265, "crit": 20.2, "eva": 8.9, "heal": 28, "inc": -40.5, "pres": 300, "red": 79.9, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 39, $s${"attack": 267, "crit": 20.2, "eva": 9.2, "heal": 28, "inc": -40.5, "pres": 300, "red": 80.2, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 40, $s${"attack": 271, "crit": 20.2, "eva": 9.4, "heal": 28, "inc": -40.5, "pres": 300, "red": 80.3, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 41, $s${"attack": 273, "crit": 20.2, "eva": 9.7, "heal": 28, "inc": -40.5, "pres": 300, "red": 80.6, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 42, $s${"attack": 303, "crit": 22.2, "eva": 8.8, "heal": 32, "inc": -43.5, "pres": 300, "red": 82.2, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 43, $s${"attack": 305, "crit": 22.2, "eva": 9.0, "heal": 32, "inc": -43.5, "pres": 300, "red": 82.4, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 44, $s${"attack": 309, "crit": 22.2, "eva": 9.3, "heal": 32, "inc": -43.5, "pres": 300, "red": 82.5, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 45, $s${"attack": 311, "crit": 22.2, "eva": 9.6, "heal": 32, "inc": -43.5, "pres": 300, "red": 82.7, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 46, $s${"attack": 315, "crit": 22.2, "eva": 9.8, "heal": 32, "inc": -43.5, "pres": 300, "red": 82.8, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 47, $s${"attack": 339, "crit": 23.2, "eva": 9.5, "heal": 34, "inc": -45.0, "pres": 300, "red": 83.9, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 48, $s${"attack": 342, "crit": 23.2, "eva": 9.7, "heal": 34, "inc": -45.0, "pres": 300, "red": 84.0, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 49, $s${"attack": 345, "crit": 23.2, "eva": 10.0, "heal": 34, "inc": -45.0, "pres": 300, "red": 84.1, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 50, $s${"attack": 348, "crit": 23.2, "eva": 10.3, "heal": 34, "inc": -45.0, "pres": 300, "red": 84.2, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 51, $s${"attack": 351, "crit": 23.2, "eva": 10.5, "heal": 34, "inc": -45.0, "pres": 300, "red": 84.4, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 52, $s${"attack": 355, "crit": 23.2, "eva": 10.8, "heal": 34, "inc": -45.0, "pres": 300, "red": 84.5, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 53, $s${"attack": 373, "crit": 24.2, "eva": 11.1, "heal": 36, "inc": -46.5, "pres": 300, "red": 85.1, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 54, $s${"attack": 376, "crit": 24.2, "eva": 11.3, "heal": 36, "inc": -46.5, "pres": 300, "red": 85.2, "style": "melee"}$s$::jsonb),
($j$artificer$j$, 55, $s${"attack": 379, "crit": 24.2, "eva": 11.6, "heal": 36, "inc": -46.5, "pres": 300, "red": 85.3, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 38, $s${"attack": 292, "crit": 18.2, "eva": 9.0, "heal": 31, "inc": -30.5, "pres": 300, "red": 80.0, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 39, $s${"attack": 294, "crit": 18.2, "eva": 9.3, "heal": 31, "inc": -30.5, "pres": 300, "red": 80.3, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 40, $s${"attack": 298, "crit": 18.2, "eva": 9.5, "heal": 31, "inc": -30.5, "pres": 300, "red": 80.4, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 41, $s${"attack": 301, "crit": 18.2, "eva": 9.8, "heal": 31, "inc": -30.5, "pres": 300, "red": 80.7, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 42, $s${"attack": 334, "crit": 20.2, "eva": 8.9, "heal": 35, "inc": -33.5, "pres": 300, "red": 82.3, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 43, $s${"attack": 337, "crit": 20.2, "eva": 9.1, "heal": 35, "inc": -33.5, "pres": 300, "red": 82.5, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 44, $s${"attack": 341, "crit": 20.2, "eva": 9.4, "heal": 35, "inc": -33.5, "pres": 300, "red": 82.6, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 45, $s${"attack": 344, "crit": 20.2, "eva": 9.6, "heal": 35, "inc": -33.5, "pres": 300, "red": 82.8, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 46, $s${"attack": 348, "crit": 20.2, "eva": 9.9, "heal": 35, "inc": -33.5, "pres": 300, "red": 82.9, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 47, $s${"attack": 374, "crit": 21.2, "eva": 9.6, "heal": 37, "inc": -35.0, "pres": 300, "red": 83.9, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 48, $s${"attack": 378, "crit": 21.2, "eva": 9.8, "heal": 37, "inc": -35.0, "pres": 300, "red": 84.0, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 49, $s${"attack": 380, "crit": 21.2, "eva": 10.1, "heal": 37, "inc": -35.0, "pres": 300, "red": 84.2, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 50, $s${"attack": 384, "crit": 21.2, "eva": 10.4, "heal": 37, "inc": -35.0, "pres": 300, "red": 84.3, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 51, $s${"attack": 387, "crit": 21.2, "eva": 10.6, "heal": 37, "inc": -35.0, "pres": 300, "red": 84.4, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 52, $s${"attack": 391, "crit": 21.2, "eva": 10.9, "heal": 37, "inc": -35.0, "pres": 300, "red": 84.5, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 53, $s${"attack": 411, "crit": 22.2, "eva": 11.1, "heal": 39, "inc": -36.5, "pres": 300, "red": 85.2, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 54, $s${"attack": 415, "crit": 22.2, "eva": 11.4, "heal": 39, "inc": -36.5, "pres": 300, "red": 85.3, "style": "melee"}$s$::jsonb),
($j$bloodknight$j$, 55, $s${"attack": 418, "crit": 22.2, "eva": 11.7, "heal": 39, "inc": -36.5, "pres": 300, "red": 85.4, "style": "melee"}$s$::jsonb),
($j$exorcist$j$, 38, $s${"attack": 350, "crit": 59.1, "eva": 34.2, "heal": 23, "inc": -6.0, "pres": 5, "red": 57.8, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 39, $s${"attack": 354, "crit": 59.1, "eva": 34.8, "heal": 23, "inc": -6.0, "pres": 5, "red": 58.1, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 40, $s${"attack": 359, "crit": 59.1, "eva": 35.3, "heal": 23, "inc": -6.0, "pres": 5, "red": 58.4, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 41, $s${"attack": 363, "crit": 59.1, "eva": 35.8, "heal": 23, "inc": -6.0, "pres": 5, "red": 58.6, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 42, $s${"attack": 400, "crit": 60.0, "eva": 38.3, "heal": 27, "inc": -6.0, "pres": 5, "red": 61.2, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 43, $s${"attack": 404, "crit": 60.0, "eva": 38.9, "heal": 27, "inc": -6.0, "pres": 5, "red": 61.4, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 44, $s${"attack": 409, "crit": 60.0, "eva": 39.4, "heal": 27, "inc": -6.0, "pres": 5, "red": 61.6, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 45, $s${"attack": 413, "crit": 60.0, "eva": 39.9, "heal": 27, "inc": -6.0, "pres": 5, "red": 61.8, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 46, $s${"attack": 418, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": -6.0, "pres": 5, "red": 62.0, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 47, $s${"attack": 448, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": -6.0, "pres": 5, "red": 63.8, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 48, $s${"attack": 453, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": -6.0, "pres": 5, "red": 64.0, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 49, $s${"attack": 457, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": -6.0, "pres": 5, "red": 64.2, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 50, $s${"attack": 462, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": -6.0, "pres": 5, "red": 64.4, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 51, $s${"attack": 466, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": -6.0, "pres": 5, "red": 64.6, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 52, $s${"attack": 471, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": -6.0, "pres": 5, "red": 64.7, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 53, $s${"attack": 494, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": -6.0, "pres": 5, "red": 66.0, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 54, $s${"attack": 499, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": -6.0, "pres": 5, "red": 66.2, "style": "magic"}$s$::jsonb),
($j$exorcist$j$, 55, $s${"attack": 503, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": -6.0, "pres": 5, "red": 66.3, "style": "magic"}$s$::jsonb),
($j$formation$j$, 38, $s${"attack": 273, "crit": 25.0, "eva": 40.0, "heal": 15, "inc": -6.0, "pres": 5, "red": 60.7, "style": "magic"}$s$::jsonb),
($j$formation$j$, 39, $s${"attack": 276, "crit": 25.0, "eva": 40.0, "heal": 15, "inc": -6.0, "pres": 5, "red": 61.0, "style": "magic"}$s$::jsonb),
($j$formation$j$, 40, $s${"attack": 280, "crit": 25.0, "eva": 40.0, "heal": 15, "inc": -6.0, "pres": 5, "red": 61.2, "style": "magic"}$s$::jsonb),
($j$formation$j$, 41, $s${"attack": 283, "crit": 25.0, "eva": 40.0, "heal": 15, "inc": -6.0, "pres": 5, "red": 61.5, "style": "magic"}$s$::jsonb),
($j$formation$j$, 42, $s${"attack": 313, "crit": 28.0, "eva": 40.0, "heal": 19, "inc": -6.0, "pres": 5, "red": 64.8, "style": "magic"}$s$::jsonb),
($j$formation$j$, 43, $s${"attack": 316, "crit": 28.0, "eva": 40.0, "heal": 19, "inc": -6.0, "pres": 5, "red": 65.0, "style": "magic"}$s$::jsonb),
($j$formation$j$, 44, $s${"attack": 319, "crit": 28.0, "eva": 40.0, "heal": 19, "inc": -6.0, "pres": 5, "red": 64.9, "style": "magic"}$s$::jsonb),
($j$formation$j$, 45, $s${"attack": 323, "crit": 28.0, "eva": 40.0, "heal": 19, "inc": -6.0, "pres": 5, "red": 65.1, "style": "magic"}$s$::jsonb),
($j$formation$j$, 46, $s${"attack": 326, "crit": 28.0, "eva": 40.0, "heal": 19, "inc": -6.0, "pres": 5, "red": 65.3, "style": "magic"}$s$::jsonb),
($j$formation$j$, 47, $s${"attack": 350, "crit": 30.0, "eva": 40.0, "heal": 21, "inc": -6.0, "pres": 5, "red": 67.5, "style": "magic"}$s$::jsonb),
($j$formation$j$, 48, $s${"attack": 354, "crit": 30.0, "eva": 40.0, "heal": 21, "inc": -6.0, "pres": 5, "red": 67.6, "style": "magic"}$s$::jsonb),
($j$formation$j$, 49, $s${"attack": 357, "crit": 30.0, "eva": 40.0, "heal": 21, "inc": -6.0, "pres": 5, "red": 67.8, "style": "magic"}$s$::jsonb),
($j$formation$j$, 50, $s${"attack": 361, "crit": 30.0, "eva": 40.0, "heal": 21, "inc": -6.0, "pres": 5, "red": 68.0, "style": "magic"}$s$::jsonb),
($j$formation$j$, 51, $s${"attack": 364, "crit": 30.0, "eva": 40.0, "heal": 21, "inc": -6.0, "pres": 5, "red": 68.2, "style": "magic"}$s$::jsonb),
($j$formation$j$, 52, $s${"attack": 367, "crit": 30.0, "eva": 40.0, "heal": 21, "inc": -6.0, "pres": 5, "red": 68.3, "style": "magic"}$s$::jsonb),
($j$formation$j$, 53, $s${"attack": 386, "crit": 32.0, "eva": 40.0, "heal": 23, "inc": -6.0, "pres": 5, "red": 69.9, "style": "magic"}$s$::jsonb),
($j$formation$j$, 54, $s${"attack": 390, "crit": 32.0, "eva": 40.0, "heal": 23, "inc": -6.0, "pres": 5, "red": 70.0, "style": "magic"}$s$::jsonb),
($j$formation$j$, 55, $s${"attack": 393, "crit": 32.0, "eva": 40.0, "heal": 23, "inc": -6.0, "pres": 5, "red": 70.2, "style": "magic"}$s$::jsonb),
($j$medic$j$, 38, $s${"attack": 283, "crit": 24.2, "eva": 40.0, "heal": 68, "inc": 0.0, "pres": 5, "red": 61.9, "style": "magic"}$s$::jsonb),
($j$medic$j$, 39, $s${"attack": 286, "crit": 24.2, "eva": 40.0, "heal": 68, "inc": 0.0, "pres": 5, "red": 62.2, "style": "magic"}$s$::jsonb),
($j$medic$j$, 40, $s${"attack": 290, "crit": 24.2, "eva": 40.0, "heal": 68, "inc": 0.0, "pres": 5, "red": 62.4, "style": "magic"}$s$::jsonb),
($j$medic$j$, 41, $s${"attack": 293, "crit": 24.2, "eva": 40.0, "heal": 68, "inc": 0.0, "pres": 5, "red": 62.6, "style": "magic"}$s$::jsonb),
($j$medic$j$, 42, $s${"attack": 324, "crit": 27.2, "eva": 40.0, "heal": 72, "inc": 0.0, "pres": 5, "red": 65.8, "style": "magic"}$s$::jsonb),
($j$medic$j$, 43, $s${"attack": 327, "crit": 27.2, "eva": 40.0, "heal": 72, "inc": 0.0, "pres": 5, "red": 66.0, "style": "magic"}$s$::jsonb),
($j$medic$j$, 44, $s${"attack": 331, "crit": 27.2, "eva": 40.0, "heal": 72, "inc": 0.0, "pres": 5, "red": 66.1, "style": "magic"}$s$::jsonb),
($j$medic$j$, 45, $s${"attack": 334, "crit": 27.2, "eva": 40.0, "heal": 72, "inc": 0.0, "pres": 5, "red": 66.3, "style": "magic"}$s$::jsonb),
($j$medic$j$, 46, $s${"attack": 338, "crit": 27.2, "eva": 40.0, "heal": 72, "inc": 0.0, "pres": 5, "red": 66.5, "style": "magic"}$s$::jsonb),
($j$medic$j$, 47, $s${"attack": 363, "crit": 29.2, "eva": 40.0, "heal": 74, "inc": 0.0, "pres": 5, "red": 68.3, "style": "magic"}$s$::jsonb),
($j$medic$j$, 48, $s${"attack": 366, "crit": 29.2, "eva": 40.0, "heal": 74, "inc": 0.0, "pres": 5, "red": 68.5, "style": "magic"}$s$::jsonb),
($j$medic$j$, 49, $s${"attack": 370, "crit": 29.2, "eva": 40.0, "heal": 74, "inc": 0.0, "pres": 5, "red": 68.6, "style": "magic"}$s$::jsonb),
($j$medic$j$, 50, $s${"attack": 374, "crit": 29.2, "eva": 40.0, "heal": 74, "inc": 0.0, "pres": 5, "red": 68.8, "style": "magic"}$s$::jsonb),
($j$medic$j$, 51, $s${"attack": 377, "crit": 29.2, "eva": 40.0, "heal": 74, "inc": 0.0, "pres": 5, "red": 69.0, "style": "magic"}$s$::jsonb),
($j$medic$j$, 52, $s${"attack": 381, "crit": 29.2, "eva": 40.0, "heal": 74, "inc": 0.0, "pres": 5, "red": 69.1, "style": "magic"}$s$::jsonb),
($j$medic$j$, 53, $s${"attack": 400, "crit": 31.2, "eva": 40.0, "heal": 76, "inc": 0.0, "pres": 5, "red": 70.6, "style": "magic"}$s$::jsonb),
($j$medic$j$, 54, $s${"attack": 404, "crit": 31.2, "eva": 40.0, "heal": 76, "inc": 0.0, "pres": 5, "red": 70.7, "style": "magic"}$s$::jsonb),
($j$medic$j$, 55, $s${"attack": 407, "crit": 31.2, "eva": 40.0, "heal": 76, "inc": 0.0, "pres": 5, "red": 70.9, "style": "magic"}$s$::jsonb),
($j$scout$j$, 38, $s${"attack": 338, "crit": 60.0, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 56.2, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 39, $s${"attack": 342, "crit": 60.0, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 56.4, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 40, $s${"attack": 346, "crit": 60.0, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 56.7, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 41, $s${"attack": 350, "crit": 60.0, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 57.0, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 42, $s${"attack": 387, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 59.5, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 43, $s${"attack": 391, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 59.7, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 44, $s${"attack": 395, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 60.0, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 45, $s${"attack": 399, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 60.2, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 46, $s${"attack": 404, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 60.4, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 47, $s${"attack": 434, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 62.1, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 48, $s${"attack": 438, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 62.3, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 49, $s${"attack": 442, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 62.6, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 50, $s${"attack": 446, "crit": 60.0, "eva": 38.1, "heal": 29, "inc": 0.0, "pres": 5, "red": 67.2, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 51, $s${"attack": 450, "crit": 60.0, "eva": 38.4, "heal": 29, "inc": 0.0, "pres": 5, "red": 67.3, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 52, $s${"attack": 455, "crit": 60.0, "eva": 39.1, "heal": 29, "inc": 0.0, "pres": 5, "red": 67.5, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 53, $s${"attack": 478, "crit": 60.0, "eva": 39.5, "heal": 31, "inc": 0.0, "pres": 5, "red": 68.6, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 54, $s${"attack": 483, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 68.7, "style": "ranged"}$s$::jsonb),
($j$scout$j$, 55, $s${"attack": 487, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 68.9, "style": "ranged"}$s$::jsonb),
($j$sealmaster$j$, 38, $s${"attack": 348, "crit": 35.1, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 11, "red": 69.7, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 39, $s${"attack": 352, "crit": 35.1, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 11, "red": 69.8, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 40, $s${"attack": 357, "crit": 35.1, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 11, "red": 69.9, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 41, $s${"attack": 361, "crit": 35.1, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 11, "red": 70.1, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 42, $s${"attack": 398, "crit": 38.8, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 71.4, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 43, $s${"attack": 402, "crit": 38.8, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 71.5, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 44, $s${"attack": 407, "crit": 38.8, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 71.7, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 45, $s${"attack": 411, "crit": 38.8, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 71.8, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 46, $s${"attack": 416, "crit": 38.8, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 71.9, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 47, $s${"attack": 446, "crit": 41.6, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 72.9, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 48, $s${"attack": 451, "crit": 41.6, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 73.0, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 49, $s${"attack": 455, "crit": 41.6, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 73.1, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 50, $s${"attack": 460, "crit": 41.6, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 73.2, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 51, $s${"attack": 464, "crit": 41.6, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 73.3, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 52, $s${"attack": 469, "crit": 41.6, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 73.4, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 53, $s${"attack": 492, "crit": 44.6, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 74.1, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 54, $s${"attack": 497, "crit": 44.6, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 74.2, "style": "magic"}$s$::jsonb),
($j$sealmaster$j$, 55, $s${"attack": 501, "crit": 44.6, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 74.3, "style": "magic"}$s$::jsonb),
($j$spearman$j$, 38, $s${"attack": 369, "crit": 55.6, "eva": 39.4, "heal": 23, "inc": 0.0, "pres": 5, "red": 59.7, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 39, $s${"attack": 373, "crit": 55.6, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 60.0, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 40, $s${"attack": 378, "crit": 55.6, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 60.2, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 41, $s${"attack": 381, "crit": 55.6, "eva": 40.0, "heal": 23, "inc": 0.0, "pres": 5, "red": 60.4, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 42, $s${"attack": 423, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 63.0, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 43, $s${"attack": 427, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 63.2, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 44, $s${"attack": 432, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 63.4, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 45, $s${"attack": 435, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 63.6, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 46, $s${"attack": 440, "crit": 60.0, "eva": 40.0, "heal": 27, "inc": 0.0, "pres": 5, "red": 64.2, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 47, $s${"attack": 473, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 66.0, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 48, $s${"attack": 478, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 65.8, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 49, $s${"attack": 482, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 65.9, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 50, $s${"attack": 487, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 66.1, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 51, $s${"attack": 490, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 66.3, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 52, $s${"attack": 496, "crit": 60.0, "eva": 40.0, "heal": 29, "inc": 0.0, "pres": 5, "red": 66.8, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 53, $s${"attack": 521, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 67.6, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 54, $s${"attack": 526, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 67.7, "style": "melee"}$s$::jsonb),
($j$spearman$j$, 55, $s${"attack": 530, "crit": 60.0, "eva": 40.0, "heal": 31, "inc": 0.0, "pres": 5, "red": 68.3, "style": "melee"}$s$::jsonb),
($j$tamer$j$, 38, $s${"attack": 329, "crit": 60.0, "eva": 34.4, "heal": 23, "hp_atk": 407.8, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 56.6, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 39, $s${"attack": 333, "crit": 60.0, "eva": 34.8, "heal": 23, "hp_atk": 412.8, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 56.9, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 40, $s${"attack": 337, "crit": 60.0, "eva": 35.5, "heal": 23, "hp_atk": 417.8, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 57.2, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 41, $s${"attack": 341, "crit": 60.0, "eva": 35.8, "heal": 23, "hp_atk": 422.7, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 57.4, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 42, $s${"attack": 377, "crit": 60.0, "eva": 38.5, "heal": 27, "hp_atk": 467.3, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 59.9, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 43, $s${"attack": 381, "crit": 60.0, "eva": 38.9, "heal": 27, "hp_atk": 472.3, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 60.1, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 44, $s${"attack": 386, "crit": 60.0, "eva": 39.6, "heal": 27, "hp_atk": 478.5, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 60.3, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 45, $s${"attack": 398, "crit": 60.0, "eva": 39.9, "heal": 27, "hp_atk": 493.4, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 60.6, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 46, $s${"attack": 403, "crit": 60.0, "eva": 40.0, "heal": 27, "hp_atk": 499.6, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 60.8, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 47, $s${"attack": 433, "crit": 60.0, "eva": 40.0, "heal": 29, "hp_atk": 536.8, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 62.5, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 48, $s${"attack": 437, "crit": 60.0, "eva": 40.0, "heal": 29, "hp_atk": 541.7, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 62.7, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 49, $s${"attack": 441, "crit": 60.0, "eva": 40.0, "heal": 29, "hp_atk": 546.7, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 62.9, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 50, $s${"attack": 445, "crit": 60.0, "eva": 40.0, "heal": 29, "hp_atk": 551.6, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 63.1, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 51, $s${"attack": 449, "crit": 60.0, "eva": 40.0, "heal": 29, "hp_atk": 556.6, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 63.3, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 52, $s${"attack": 454, "crit": 60.0, "eva": 40.0, "heal": 29, "hp_atk": 562.8, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 63.5, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 53, $s${"attack": 477, "crit": 60.0, "eva": 40.0, "heal": 31, "hp_atk": 591.3, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 64.5, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 54, $s${"attack": 482, "crit": 60.0, "eva": 40.0, "heal": 31, "hp_atk": 597.5, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 64.7, "style": "ranged"}$s$::jsonb),
($j$tamer$j$, 55, $s${"attack": 486, "crit": 60.0, "eva": 40.0, "heal": 31, "hp_atk": 602.5, "inc": 0.0, "pet": {"grp": "bite", "grp_name": "물기", "id": "tuxedo_cat", "kind": "shadow", "mul": 0.3115, "name": "까치 고양이", "p": 0.131, "pct": 35, "pow": 0.874, "procs": ["taming_m50", "taming_x13", "taming_x30"], "rank8": true, "species": "까치 고양이", "style": "melee"}, "pres": 5, "red": 64.9, "style": "ranged"}$s$::jsonb)
on conflict (job, level) do update set stats = excluded.stats;

create or replace function public.world_bot_frac(p_uid uuid, p_salt text) returns numeric language sql immutable as $f$
  select ('x' || substr(md5(p_uid::text || ':' || p_salt), 1, 8))::bit(32)::bigint / 4294967296.0
$f$;
select pg_temp.yh_share('public.world_bot_frac(uuid, text)');

create or replace function public.world_bot_mech(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare b text := (select boss_id from public.world_gw_fights where fight_id = p_fight);
begin
  return case b
    when 'gwiheo' then public.world_bot_mech_gwiheo(p_fight, p_uid)
    when 'mukjeok' then public.world_bot_mech_mukjeok(p_fight, p_uid)
    when 'gapgwi' then public.world_bot_mech_gapgwi(p_fight, p_uid)
    when 'baekya' then public.world_bot_mech_baekya(p_fight, p_uid)
    when 'dohaesu' then public.world_bot_mech_dohaesu(p_fight, p_uid)
    when 'ttangul' then public.world_bot_mech_ttangul(p_fight, p_uid)
    else null end;
end $f$;
select pg_temp.yh_share('public.world_bot_mech(uuid, uuid)');

create or replace function public.world_bot_coop(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_bot_rules(); f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; sk record; best text; tgt uuid;
  ph int; w numeric; tot numeric := 0; pick numeric; opts jsonb := '[]'; o jsonb; main text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  ph := case when f.hp * 4 > f.max_hp * 3 then 1 when f.hp * 2 > f.max_hp then 2 when f.hp * 4 > f.max_hp then 3 else 4 end;
  main := r -> 'main' ->> me.job_key;
  for sk in select s.* from public.world_coop_skills s where s.job_key = me.job_key and coalesce((me.cds ->> s.skill_id)::int, 0) <= f.round order by s.unlock_rank loop
    if f.boss_id = 'baekya' and f.board ? 'wn' and coalesce((sk.effect ->> 'strike')::boolean, false) then continue; end if;
    tgt := null;
    if sk.target = 'ally' then
      if sk.effect ->> 'type' = 'revive' then
        select owner_id into tgt from public.world_gw_members where fight_id = p_fight and out_rounds > 0 order by bot nulls first, joined_at limit 1;
        continue when tgt is null;
      elsif sk.effect ->> 'type' in ('heal', 'cleanse_heal', 'shield', 'ward', 'evade', 'cover') then
        select owner_id into tgt from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and (sk.effect ->> 'type' <> 'cover' or owner_id <> p_uid)
          order by hp + case when bot is null then -10 else 0 end, joined_at limit 1;
        continue when tgt is null;
        continue when sk.effect ->> 'type' in ('heal', 'cleanse_heal') and (select hp from public.world_gw_members where fight_id = p_fight and owner_id = tgt) > 60;
      else
        select owner_id into tgt from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest order by bot nulls first, (stats ->> 'attack')::numeric desc limit 1;
      end if;
    end if;
    continue when sk.effect ->> 'type' = 'heal_all' and (select avg(hp) from public.world_gw_members where fight_id = p_fight and out_rounds = 0) > 65;
    w := case when sk.skill_id = main then (r ->> 'main_p')::numeric else (1 - (r ->> 'main_p')::numeric) / 3 end;
    if sk.skill_id = any (array(select jsonb_array_elements_text(r -> 'early'))) then w := w * case when ph = 1 then 2 else 0.4 end; end if;
    opts := opts || jsonb_build_array(jsonb_build_object('s', sk.skill_id, 't', tgt, 'w', w));
    tot := tot + w;
  end loop;
  if tot <= 0 then return null; end if;
  pick := random() * tot;
  for o in select * from jsonb_array_elements(opts) loop
    pick := pick - (o ->> 'w')::numeric;
    if pick <= 0 then
      return jsonb_build_object('a', 'coop', 's', o ->> 's') || case when o ->> 't' is not null then jsonb_build_object('t', o ->> 't') else '{}'::jsonb end;
    end if;
  end loop;
  return null;
end $f$;
select pg_temp.yh_share('public.world_bot_coop(uuid, uuid)');

create or replace function public.world_bot_pick(p_fight uuid) returns void
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_bot_rules(); f public.world_gw_fights%rowtype; b public.world_gw_members%rowtype; mech jsonb; a jsonb; g jsonb; ph int;
  quirk numeric; cr numeric; br numeric; ok boolean; noatk boolean;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if f.status <> 'fight' or f.mode <> 'hard' or coalesce(f.mech ->> 'k', '') = 'rest' then return; end if;
  if not exists (select 1 from public.world_gw_members where fight_id = p_fight and bot is not null and act is null and out_rounds = 0) then return; end if;
  ph := case when f.hp * 4 > f.max_hp * 3 then 1 when f.hp * 2 > f.max_hp then 2 when f.hp * 4 > f.max_hp then 3 else 4 end;
  for b in select * from public.world_gw_members where fight_id = p_fight and bot is not null and act is null and out_rounds = 0 order by joined_at loop
    quirk := 1 + (r ->> 'jitter')::numeric * (2 * public.world_bot_frac(b.owner_id, 'q') - 1);
    mech := public.world_bot_mech(p_fight, b.owner_id);
    noatk := coalesce((mech ->> 'noatk')::boolean, false);
    a := null;
    if mech ? 'act' and coalesce((mech ->> 'need')::boolean, true) then
      ok := random() < least(0.97, (r ->> 'mech_ok')::numeric * (1 + 0.05 * (2 * public.world_bot_frac(b.owner_id, 'm') - 1)));
      a := case when ok then mech -> 'act' else coalesce(mech -> 'miss', jsonb_build_object('a', 'attack')) end;
      if not (a ? 'a') then a := null; g := case when ok then mech -> 'act' else coalesce(mech -> 'miss', '{}'::jsonb) end; else g := null; end if;
    else
      g := coalesce(mech -> 'act', '{}'::jsonb);
    end if;
    if a is null then
      if b.hp < (r ->> 'heal_at')::int and b.items_used < (r ->> 'items')::int and random() < (r ->> 'heal_p')::numeric then
        a := jsonb_build_object('a', 'item', 'i', r ->> 'heal_item', 't', b.owner_id);
      else
        cr := coalesce((r -> 'coop' ->> b.job_key)::numeric, 0.08) * quirk * case when ph = 4 then (r ->> 'late_mul')::numeric else 1 end;
        br := coalesce((r -> 'brace' ->> b.job_key)::numeric, 0.03) * quirk;
        if random() < cr then a := public.world_bot_coop(p_fight, b.owner_id); end if;
        if a is null and (noatk or random() < br) then a := jsonb_build_object('a', case when noatk then 'guard' else 'brace' end); end if;
        if a is null then a := jsonb_build_object('a', 'attack'); end if;
      end if;
      a := a || coalesce(g, '{}'::jsonb);
    end if;
    update public.world_gw_members set act = a, rest = false where fight_id = p_fight and owner_id = b.owner_id;
  end loop;
end $f$;
select pg_temp.yh_share('public.world_bot_pick(uuid)');

create or replace function public.world_bot_mech_gwiheo(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; k text; phys boolean; t uuid; col text; glow text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  k := f.mech ->> 'k';
  phys := coalesce(me.stats ->> 'style', 'melee') in ('melee', 'ranged');
  if k = 'chain' then
    col := f.mech -> 'colors' ->> p_uid::text; glow := f.mech ->> 'glow';
    if col is not null and (glow is null or glow = col) then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'chain', 'c', col),
        'miss', jsonb_build_object('a', 'chain', 'c', (select v from jsonb_each_text(f.mech -> 'colors') x(k2, v) where v <> col order by random() limit 1)));
    end if;
    return null;
  end if;
  if k = 'name' then
    t := nullif(f.mech ->> 'target', '')::uuid;
    if t is not null and t <> p_uid and exists (select 1 from public.world_gw_members where fight_id = p_fight and owner_id = t and nameless) then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'call', 't', t), 'miss', jsonb_build_object('a', 'attack'));
    end if;
    if me.nameless then return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard'), 'miss', jsonb_build_object('a', 'call', 't', p_uid)); end if;
    return null;
  end if;
  if k = 'vortex' then
    if f.mech ->> 'tank' = p_uid::text then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'brace'), 'miss', jsonb_build_object('a', 'attack'));
    end if;
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'attack'), 'miss', jsonb_build_object('a', 'guard'));
  end if;
  if k = 'face' and ((f.mech ->> 'face' = 'human') <> phys) then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard'), 'miss', jsonb_build_object('a', 'attack'), 'noatk', true);
  end if;
  if coalesce((f.mech ->> 'aoe')::boolean, false) then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard'), 'miss', jsonb_build_object('a', 'attack'));
  end if;
  return null;
end $f$;
select pg_temp.yh_share('public.world_bot_mech_gwiheo(uuid, uuid)');

do $d$ declare b text; begin
  foreach b in array array['mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul'] loop
    if not exists (select 1 from pg_proc where proname = 'world_bot_mech_' || b and pronamespace = 'public'::regnamespace) then
      execute format('create function public.world_bot_mech_%s(p_fight uuid, p_uid uuid) returns jsonb language sql stable set search_path to %L as $s$ select null::jsonb $s$', b, '');
      perform pg_temp.yh_share(format('public.world_bot_mech_%s(uuid, uuid)', b));
    end if;
  end loop;
end $d$;

create or replace function public.world_bot_dh_trace(b jsonb, rb jsonb, wetm boolean, uid uuid, c int, brace boolean, wet0 int, blocked boolean, glim int default 0) returns jsonb
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare h jsonb; sc numeric := 0; p int := c; i int; n int; nx int; wet int := wet0; tpos int; rift int[]; ex int; fell boolean := false; pf int;
begin
  rift := array(select jsonb_array_elements_text(rb -> 'rift')::int);
  ex := coalesce((rb -> 'wet' ->> 'extra_at')::int, 99);
  if c = any (rift) then sc := sc - 3; end if;
  for h in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) loop
    if h ->> 'k' = 'whirl' then
      if p = (h ->> 'c')::int then
        sc := sc - 150;
        nx := public.world_dh_step(p, coalesce(b ->> 'dir', 'E'));
        if nx is not null and not nx = any (rift) then p := nx; if wetm then wet := least(3, wet + 1); end if; end if;
      elsif (h ->> 'life')::int > 1 and p = public.world_dh_step((h ->> 'c')::int, coalesce(b ->> 'dir', 'E')) then sc := sc - 8;
      end if;
      continue;
    end if;
    if (h ->> 'left')::int > 0 then
      if h ->> 'k' = 'spray' and (h ->> 'left')::int <= 1 and c = any (array(select jsonb_array_elements_text(h -> 'cells')::int)) then sc := sc - 25; end if;
      continue;
    end if;
    if h ->> 'k' in ('current', 'surge') or (h ->> 'k' = 'breath' and not blocked) then
      n := case when h ->> 'k' = 'surge' then coalesce((rb -> 'surge' ->> 'push')::int, 2) when h ->> 'k' = 'breath' then coalesce((rb -> 'breath' ->> 'pull')::int, 1) else 1 end
        - case when brace then 1 else 0 end + case when wetm and h ->> 'k' <> 'breath' and wet >= ex then 1 else 0 end;
      for i in 1 .. greatest(0, n) loop
        nx := public.world_dh_step(p, case when h ->> 'k' = 'breath' then 'C' else h ->> 'dir' end);
        exit when nx is null;
        if nx = any (rift) then fell := true; exit; end if;
        p := nx;
      end loop;
      exit when fell;
      if wetm and h ->> 'k' <> 'breath' then wet := least(3, wet + 1); end if;
    elsif h ->> 'k' = 'spray' and p = any (array(select jsonb_array_elements_text(h -> 'cells')::int)) then
      sc := sc - 60; if wetm then wet := least(3, wet + 1); end if;
    elsif h ->> 'k' = 'tentacle' and uid in ((h ->> 'a')::uuid, (h ->> 'b')::uuid) then
      tpos := p;
    end if;
  end loop;
  if fell then return jsonb_build_object('s', -5000, 'fell', true, 'p', p, 't', coalesce(tpos, p), 'pf', p); end if;
  if p = any (rift) then sc := sc - 3; end if;
  pf := p;
  for h in select e from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'k' in ('current', 'surge') and (e ->> 'left')::int > 0 and (e ->> 'left')::int < glim order by (e ->> 'left')::int loop
    n := case when h ->> 'k' = 'surge' then coalesce((rb -> 'surge' ->> 'push')::int, 2) else 1 end - 1 + case when wetm and wet >= ex then 1 else 0 end;
    for i in 1 .. greatest(0, n) loop
      nx := public.world_dh_step(pf, h ->> 'dir');
      exit when nx is null or nx = any (rift);
      pf := nx;
    end loop;
  end loop;
  return jsonb_build_object('s', sc - case when wetm then 2 * wet else 0 end, 'p', p, 't', coalesce(tpos, p), 'pf', pf);
end $f$;
select pg_temp.yh_share('public.world_bot_dh_trace(jsonb, jsonb, boolean, uuid, int, boolean, int, boolean, int)');

create or replace function public.world_bot_dh_plan(p_fight uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; rb jsonb; x public.world_gw_members; hz jsonb; need int := 0; guiders uuid[] := '{}'; due_g boolean := false; g_left int := 99; keep_only boolean := false;
  hd int; na int; wetm boolean; blocked boolean := false; opts jsonb := '{}'; ch jsonb := '{}'; o jsonb; tr jsonb; c int; k int; s numeric;
  tn jsonb; a uuid; bb uuid; tl int; oa jsonb; ob jsonb; bs numeric; pa jsonb; pb jsonb; tdist int; dist int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.boss_id <> 'dohaesu' or f.status <> 'fight' then return null; end if;
  rb := public.world_boss_fight_rules(p_fight) -> 'board';
  dist := coalesce((rb -> 'tentacle' ->> 'dist')::int, 4);
  hd := (f.board ->> 'head')::int;
  wetm := coalesce(f.mech -> 'mechs', '[]'::jsonb) ? 'wet';
  select count(*) into na from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and (not rest or bot is not null);
  for hz in select * from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) loop
    if hz ->> 'k' = 'head' then need := greatest(need, 1); g_left := least(g_left, (hz ->> 'left')::int); due_g := due_g or (hz ->> 'left')::int = 0; end if;
    if hz ->> 'k' = 'breath' then need := greatest(need, ceil(na / 2.0)::int); g_left := least(g_left, (hz ->> 'left')::int); due_g := due_g or (hz ->> 'left')::int = 0; end if;
  end loop;
  if need = 0 and coalesce(f.mech -> 'mechs', '[]'::jsonb) ? 'head' then
    need := case when f.mech -> 'mechs' ? 'breath' then ceil(na / 2.0)::int else 1 end; g_left := 3; keep_only := true;
  end if;
  if need > 0 and hd is not null then
    guiders := array(select owner_id from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and bot is not null and pos is not null
      order by public.world_dh_dist(pos, hd), joined_at limit need);
    blocked := not keep_only and cardinality(guiders) * 2 >= na
      and (select count(*) from public.world_gw_members where owner_id = any (guiders) and fight_id = p_fight and public.world_dh_dist(pos, hd) <= 1) = cardinality(guiders);
  end if;
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and bot is not null and pos is not null order by joined_at loop
    o := '[]';
    foreach c in array array[x.pos] || public.world_dh_nb(x.pos) loop
      for k in 0 .. 1 loop
        tr := public.world_bot_dh_trace(f.board, rb, wetm, x.owner_id, c, k = 1, coalesce(x.gval, 0), blocked, g_left);
        s := (tr ->> 's')::numeric - case when k = 1 then 6 else 0 end - case when c = x.pos then 0 else 0.5 end;
        if x.owner_id = any (guiders) then
          s := s - case when keep_only then 15 * greatest(0, public.world_dh_dist((tr ->> 'p')::int, hd) - 1) + 3 * public.world_dh_dist((tr ->> 'p')::int, hd)
            when g_left = 0 then 0 else 60 * greatest(0, public.world_dh_dist((tr ->> 'pf')::int, hd) - g_left) + 4 * public.world_dh_dist((tr ->> 'pf')::int, hd) end;
          if due_g and c = hd then s := s + 300; end if;
        end if;
        o := o || jsonb_build_array(tr || jsonb_build_object('s', s, 'c', c, 'br', k = 1));
      end loop;
    end loop;
    opts := opts || jsonb_build_object(x.owner_id::text, o);
    ch := ch || jsonb_build_object(x.owner_id::text, (select e from jsonb_array_elements(o) e order by (e ->> 's')::numeric desc, (e ->> 'c')::int = x.pos desc limit 1));
  end loop;
  for tn in select * from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'tentacle' loop
    a := (tn ->> 'a')::uuid; bb := (tn ->> 'b')::uuid; tl := (tn ->> 'left')::int;
    continue when not (opts ? a::text or opts ? bb::text);
    bs := -1e12;
    for oa in select * from jsonb_array_elements(coalesce(opts -> a::text, (select jsonb_build_array(jsonb_build_object('s', 0, 'fixed', true, 'c', pos, 'p', pos, 't', pos)) from public.world_gw_members where fight_id = p_fight and owner_id = a))) loop
      for ob in select * from jsonb_array_elements(coalesce(opts -> bb::text, (select jsonb_build_array(jsonb_build_object('s', 0, 'fixed', true, 'c', pos, 'p', pos, 't', pos)) from public.world_gw_members where fight_id = p_fight and owner_id = bb))) loop
        tdist := public.world_dh_dist(case when tl = 0 then (oa ->> 't')::int else (oa ->> 'p')::int end, case when tl = 0 then (ob ->> 't')::int else (ob ->> 'p')::int end);
        s := (oa ->> 's')::numeric + (ob ->> 's')::numeric
          + case when tl = 0 then case when tdist >= dist then 0 else -400 end
                 else 8 * least(tdist, 6) - case when tl <= 2 then 40 * greatest(0, dist + 1 - tdist) else 0 end end;
        if s > bs then bs := s; pa := oa; pb := ob; end if;
      end loop;
    end loop;
    if opts ? a::text then ch := ch || jsonb_build_object(a::text, pa || jsonb_build_object('tent', true)); end if;
    if opts ? bb::text then ch := ch || jsonb_build_object(bb::text, pb || jsonb_build_object('tent', true)); end if;
  end loop;
  return jsonb_build_object('round', f.round, 'hd', hd, 'due', due_g, 'guiders', to_jsonb(guiders), 'opts', opts, 'ch', ch);
end $f$;
select pg_temp.yh_share('public.world_bot_dh_plan(uuid)');

create or replace function public.world_bot_mech_dohaesu(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; pl jsonb; o jsonb; opt jsonb; stay jsonb; alt jsonb; best int; br boolean;
  hd int; guider boolean; due boolean; aoe boolean; act jsonb; miss jsonb; mv jsonb; gap numeric;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.boss_id <> 'dohaesu' or f.status <> 'fight' then return null; end if;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found or me.out_rounds > 0 or me.pos is null then return null; end if;
  pl := public.world_bot_dh_plan(p_fight);
  o := pl -> 'ch' -> p_uid::text;
  if o is null then return null; end if;
  opt := pl -> 'opts' -> p_uid::text;
  best := (o ->> 'c')::int; br := coalesce((o ->> 'br')::boolean, false);
  hd := (pl ->> 'hd')::int; due := coalesce((pl ->> 'due')::boolean, false);
  guider := coalesce(pl -> 'guiders' @> to_jsonb(p_uid::text), false);
  aoe := coalesce((f.mech ->> 'aoe')::boolean, false);
  mv := case when best is distinct from me.pos then jsonb_build_object('m', best) else '{}'::jsonb end;
  select e into stay from jsonb_array_elements(opt) e where (e ->> 'c')::int = me.pos and not (e ->> 'br')::boolean limit 1;
  if guider and due and best = hd then
    act := jsonb_build_object('a', 'guide') || mv;
    miss := case when best is distinct from me.pos then jsonb_build_object('a', 'guide') else jsonb_build_object('a', 'attack') end;
    if best is distinct from me.pos and coalesce((stay ->> 's')::numeric, -9999) <= -4000 then miss := jsonb_build_object('a', 'attack') || mv; end if;
    return jsonb_build_object('need', true, 'act', act, 'miss', miss);
  end if;
  if br then
    act := jsonb_build_object('a', 'brace') || mv;
    select e into alt from jsonb_array_elements(opt) e where (e ->> 'c')::int = best and not (e ->> 'br')::boolean limit 1;
    if coalesce((alt ->> 's')::numeric, -9999) > -4000 then miss := jsonb_build_object('a', 'attack') || mv;
    elsif best is distinct from me.pos and coalesce((select (e ->> 's')::numeric from jsonb_array_elements(opt) e where (e ->> 'c')::int = me.pos and (e ->> 'br')::boolean limit 1), -9999) > -4000 then
      miss := jsonb_build_object('a', 'brace');
    else miss := act; end if;
    return jsonb_build_object('need', true, 'act', act, 'miss', miss);
  end if;
  gap := (o ->> 's')::numeric - coalesce((stay ->> 's')::numeric, -9999);
  if best is distinct from me.pos and gap >= 10 then
    if coalesce((stay ->> 's')::numeric, -9999) > -4000 then miss := '{}'::jsonb;
    else
      select e into alt from jsonb_array_elements(opt) e where (e ->> 's')::numeric > -4000 and (e ->> 'c')::int <> best order by (e ->> 's')::numeric desc limit 1;
      miss := case when alt is null then mv when (alt ->> 'br')::boolean then jsonb_build_object('a', 'brace', 'm', (alt ->> 'c')::int) else jsonb_build_object('m', (alt ->> 'c')::int) end;
      if miss ? 'm' and (miss ->> 'm')::int = me.pos then miss := miss - 'm'; end if;
    end if;
    if aoe then return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || (coalesce(miss, '{}'::jsonb) - 'a')); end if;
    return jsonb_build_object('need', true, 'act', mv, 'miss', miss);
  end if;
  if aoe then return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv); end if;
  if best is distinct from me.pos then return jsonb_build_object('need', false, 'act', mv); end if;
  return null;
end $f$;
select pg_temp.yh_share('public.world_bot_mech_dohaesu(uuid, uuid)');


CREATE OR REPLACE FUNCTION public.world_tourney_signup(p_mode text, p_partner uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; t public.world_tourneys%rowtype; eid uuid;
begin perform public.world_travel_guard('비무회 신청');
  perform public.world_seal_guard();
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_mode not in ('solo', 'team') then raise exception '알 수 없는 대회입니다.'; end if;
  perform public.world_tourney_ensure();
  select * into t from public.world_tourneys where week = date_trunc('week', now() at time zone 'Asia/Seoul')::date and mode = p_mode for update;
  if t.status <> 'signup' or now() >= t.signup_ends then raise exception '이번 주 신청은 끝났습니다(월요일 0시부터 금요일 23시 59분까지).'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if not coalesce((public.world_field_region(c.location)).is_safe_zone, false) then raise exception '안전지대의 비무 방에서 신청할 수 있습니다.'; end if;
  if exists (select 1 from public.world_tourney_entrants where t_id = t.t_id and owner_id = uid) then raise exception '이미 신청했습니다.'; end if;
  insert into public.world_tourney_entries(t_id, members, names) values (t.t_id, array[uid], array[c.character_name]) returning entry_id into eid;
  insert into public.world_tourney_entrants(t_id, owner_id, entry_id) values (t.t_id, uid, eid);
  return jsonb_build_object('ok', true, 'content', case when p_mode = 'solo' then '이번 주 1:1 비무회(토요일 21시)에 신청했습니다.' else '이번 주 팀전(일요일 21시)에 신청했습니다. 경기 직전에 그날 나서는 사람끼리 무작위로 짝을 짓습니다.' end);
end $function$;

alter table public.world_tourneys add column if not exists bots jsonb not null default '{}'::jsonb;

create or replace function public.world_tourney_pair(p_t uuid) returns void
 language plpgsql set search_path to ''
as $f$
declare t public.world_tourneys%rowtype; ids uuid[]; es uuid[]; i int; a uuid; b uuid; ea uuid; eb uuid; na text; nb text; bu uuid; st jsonb; sts jsonb[] := '{}'; lv numeric; ag numeric;
  bj text; oc text := current_setting('request.jwt.claims', true); os text := current_setting('request.jwt.claim.sub', true); k text; v numeric; avg jsonb := '{}'; venue text;
begin
  select * into t from public.world_tourneys where t_id = p_t for update;
  if t.mode <> 'team' then return; end if;
  select array_agg(e.members[1] order by e.entry_id), array_agg(e.entry_id order by e.entry_id) into ids, es from public.world_tourney_entries e where e.t_id = p_t and e.status = 'in' and cardinality(e.members) = 1;
  if ids is null then return; end if;
  select array_agg(o order by random()) into es from unnest(es) o;
  ids := array(select x.members[1] from unnest(es) with ordinality u(eid, n) join public.world_tourney_entries x on x.entry_id = u.eid order by u.n);
  select region_name into venue from public.world_map_regions where region_id = t.venue_region;
  i := 1;
  while i + 1 <= cardinality(ids) loop
    a := ids[i]; b := ids[i + 1]; ea := es[i]; eb := es[i + 1];
    select names[1] into na from public.world_tourney_entries where entry_id = ea;
    select names[1] into nb from public.world_tourney_entries where entry_id = eb;
    update public.world_tourney_entrants set entry_id = ea where t_id = p_t and owner_id = b;
    delete from public.world_tourney_entries where entry_id = eb;
    update public.world_tourney_entries set members = array[a, b], names = array[na, nb] where entry_id = ea;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (a, 'tourney_partner', '비무회 팀전 짝', '이번 팀전은 ' || nb || '와(과) 한 팀으로 ' || venue || '에서 나섭니다.', jsonb_build_object('t_id', p_t)),
           (b, 'tourney_partner', '비무회 팀전 짝', '이번 팀전은 ' || na || '와(과) 한 팀으로 ' || venue || '에서 나섭니다.', jsonb_build_object('t_id', p_t));
    i := i + 2;
  end loop;
  if i = cardinality(ids) then
    a := ids[i]; ea := es[i];
    for b in select x.u from public.world_tourney_entries e, unnest(e.members) x(u) where e.t_id = p_t and e.status = 'in' and exists (select 1 from public.world_characters c where c.owner_id = x.u) loop
      perform set_config('request.jwt.claim.sub', b::text, true);
      perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
      sts := sts || public.world_combat_stats(b);
    end loop;
    perform set_config('request.jwt.claims', coalesce(oc, ''), true);
    perform set_config('request.jwt.claim.sub', coalesce(os, ''), true);
    select avg(c.level), avg(c.agility) into lv, ag from public.world_tourney_entries e, unnest(e.members) x(u) join public.world_characters c on c.owner_id = x.u where e.t_id = p_t and e.status = 'in';
    foreach k in array array['attack', 'crit_pct', 'crit_mult', 'evasion_pct', 'reduction_pct', 'presence'] loop
      select avg((s ->> k)::numeric) into v from unnest(sts) s where s ? k;
      if v is not null then avg := avg || jsonb_build_object(k, round(v, 1)); end if;
    end loop;
    select j into bj from jsonb_object_keys(public.world_bot_rules() -> 'names') j order by random() limit 1;
    bu := md5(p_t::text || ':tourney-bot')::uuid;
    select names[1] into na from public.world_tourney_entries where entry_id = ea;
    nb := public.world_bot_rules() -> 'names' ->> bj;
    update public.world_tourney_entries set members = array[a, bu], names = array[na, nb] where entry_id = ea;
    update public.world_tourneys set bots = jsonb_build_object(bu::text, jsonb_build_object('name', nb, 'job', bj, 'level', round(coalesce(lv, 1)), 'agility', round(coalesce(ag, 5)), 'stats', avg)) where t_id = p_t;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (a, 'tourney_partner', '비무회 팀전 짝', '이번 팀전은 나서는 사람이 홀수라 동료 봇 ' || nb || '와(과) 한 팀으로 ' || venue || '에서 나섭니다(참가자 평균 능력).', jsonb_build_object('t_id', p_t));
  end if;
end $f$;
select pg_temp.yh_share('public.world_tourney_pair(uuid)');

select pg_temp.yh_fix('world_tourney_tick', array[
$q$        select count(*) into n from public.world_tourney_entries where t_id = t.t_id and status = 'in';$q$,
$q$        if t.mode = 'team' then perform public.world_tourney_pair(t.t_id); end if;
        select count(*) into n from public.world_tourney_entries where t_id = t.t_id and status = 'in';$q$]);

select pg_temp.yh_fix('world_tourney_duel', array[
$q$  return (select r - 'hp'$q$,
$q$  perform set_config('yh.duel_bots', coalesce((select x.bots::text from public.world_tourneys x where x.t_id = p_t), ''), true);
  return (select r - 'hp'$q$]);

select pg_temp.yh_fix('world_duel_run', array[
$q$    select * into ch from public.world_characters where owner_id = uid;
$q$,
$q$    select * into ch from public.world_characters where owner_id = uid;
    if ch.owner_id is null and nullif(current_setting('yh.duel_bots', true), '')::jsonb ? uid::text then
      ch.character_name := current_setting('yh.duel_bots', true)::jsonb -> uid::text ->> 'name';
      ch.level := (current_setting('yh.duel_bots', true)::jsonb -> uid::text ->> 'level')::int;
      ch.job_key := current_setting('yh.duel_bots', true)::jsonb -> uid::text ->> 'job';
      ch.agility := (current_setting('yh.duel_bots', true)::jsonb -> uid::text ->> 'agility')::int;
    end if;
$q$,
$q$    st := public.world_combat_stats(uid);$q$,
$q$    st := coalesce(nullif(current_setting('yh.duel_bots', true), '')::jsonb -> uid::text -> 'stats', public.world_combat_stats(uid));$q$]);

select pg_temp.yh_fix('world_tourney_finish', array[
$q$  for u in select unnest(members) from public.world_tourney_entries where entry_id = ch loop$q$,
$q$  for u in select x.u from public.world_tourney_entries e, unnest(e.members) x(u) where e.entry_id = ch and exists (select 1 from public.world_characters c where c.owner_id = x.u) loop$q$]);

select pg_temp.yh_setjson('public.world_boss_rules()'::regprocedure, (
  select jsonb_object_agg(k, case when k in ('gwiheo', 'mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul') then v || '{"hard_min": 2}'::jsonb else v end)
  from jsonb_each(public.world_boss_rules()) e(k, v)));

alter table public.world_title_catalog add column if not exists retired boolean not null default false;
update public.world_title_catalog set retired = true where title_key in ('gw_solo', 'mk_solo', 'gg_solo', 'by_solo');

select pg_temp.yh_fix('world_title_snapshot', array[
$q$  where tc.active and (coalesce(tc.category, '') not in ('운영', '레거시') or ct.owner_id is not null);$q$,
$q$  where tc.active and ((coalesce(tc.category, '') not in ('운영', '레거시') and not tc.retired) or ct.owner_id is not null);$q$]);

insert into public.world_patch_notes(note_id, title, body) values ('4.1.0', $pt$4.1 · 함께 서는 이들$pt$, $pn$## 4.1
- [깊은 판] 귀허의 주인·먹그림자·값귀·백야·도해수·땅울이의 깊은 판은 이제 둘 이상이 함께 섭니다. 혼자라면 대기실의 「동료 봇과 함께 서기」에서 동료 봇을 1~3명 데려갈 수 있습니다. 이야기판은 지금처럼 혼자서도 섭니다.
- [동료 봇] 본편에서 만난 열 사람이 직업마다 한 명씩 함께 섭니다 — 북령 호송대장 여운비(호위 무사)·반요촌 길잡이 여울(월궁 사수)·적월 무녀 단비(퇴마관)·정청 서기관 연서희(의무관)·새 출납관 한비(봉인술사)·흑련 거둠꾼 월하(암영 검객)·수향 잠수꾼 청파(조련사)·철벽 고찰 강두철(혈기사)·남명 장군 갈매(여명 창객)·천명 관측관 서하람(진법가).
- [동료 봇] 봇은 조사원들이 실제로 싸워 온 모습대로 공격·버티기·협동 기술·회복품을 고르고, 수법도 대부분 제대로 처리하지만 가끔은 사람처럼 놓칩니다. 같은 인원의 사람끼리보다 조금 더 어렵습니다.
- [동료 봇] 봇의 레벨은 데려간 조사원과 같고, 그 레벨에서 갖출 수 있는 그 직업 장비 한 벌의 능력으로 싸웁니다. 봇도 노림을 받고 쓰러지며, 회복품은 한 싸움에 둘까지 씁니다.
- [동료 봇] 봇은 보상·기여도를 받지 않습니다. 처치 인정과 보상은 사람끼리 깬 것과 같습니다. 무용담에는 데려갈 수 없습니다.
- [칭호] 깊은 판을 혼자 깨는 칭호(귀허·먹그림자·값귀·백야)는 이미 얻은 분은 그대로 갖고, 새로 얻을 수는 없습니다. 아직 얻지 않은 분의 칭호 목록에서는 빠집니다.
- [비무] 팀전은 이제 혼자 신청합니다. 경기 직전에 그날 나서는 사람끼리 무작위로 두 사람씩 짝을 짓고, 사람이 홀수면 남은 한 사람은 그 회차 참가자 평균 능력의 동료 봇과 짝이 됩니다. 같은 파티끼리 함께 신청하는 길은 없어졌습니다.$pn$)
on conflict (note_id) do update set title = excluded.title, body = excluded.body;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261202100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
