-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

lock table public.world_gw_fights, public.world_gw_members, public.world_tourneys, public.world_tourney_entries, public.world_title_catalog, public.world_patch_notes, public.world_app_meta in access exclusive mode;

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

create or replace function public.world_bot_rules() returns jsonb language sql immutable set search_path to '' as $f$ select $br${"max": 3, "roles": {"tank": ["artificer", "bloodknight"], "heal": ["medic", "formation"], "dps": ["analyst", "spearman", "scout", "tamer", "exorcist", "sealmaster"]}, "comp": {"tank": 1, "heal": 1, "dps": 2}, "role_names": {"tank": "방패", "heal": "치유", "dps": "공격"}, "bosses": ["gwiheo", "mukjeok", "gapgwi", "baekya", "dohaesu", "ttangul"], "names": {"artificer": "북령 호송대장 여운비", "scout": "수향 잠수꾼 청파", "exorcist": "적월 무녀 단비", "medic": "정청 서기관 연서희", "sealmaster": "묵창 출납 서리 희수", "analyst": "흑련 거둠꾼 월하", "tamer": "반요촌 길잡이 여울", "bloodknight": "남명 정찰대장 갈매", "spearman": "정청 감찰관 한설", "formation": "천명 관측관 서하람"}, "heal_item": "rejuv_pill", "items": 2, "heal_at": 15, "heal_p": 0.7, "coop": {"analyst": 0.18, "medic": 0.14, "scout": 0.14, "tamer": 0.13, "artificer": 0.09, "bloodknight": 0.07, "sealmaster": 0.06, "exorcist": 0.04, "formation": 0.08, "spearman": 0.08}, "brace": {"sealmaster": 0.14, "exorcist": 0.16, "analyst": 0.12, "artificer": 0.06, "scout": 0.05, "tamer": 0.04, "medic": 0.01, "bloodknight": 0.02, "spearman": 0.03, "formation": 0.04}, "main": {"analyst": "art_mend", "sealmaster": "seal_chain", "bloodknight": "bk_drink", "tamer": "tm_herd", "medic": "med_aid", "artificer": "an_break", "exorcist": "an_command", "scout": "sc_mark", "spearman": "sp_charge", "formation": "fm_gate"}, "main_p": 0.75, "early": ["an_share", "exo_cover", "art_array"], "late_mul": 1.7, "mech_ok": 0.88, "jitter": 0.25, "dmg_mul": {"all": 1.0}, "tune": {"gwiheo": {"3": {"dmg": -10, "guard": -10}}, "baekya": {"3": {"dmg": 0, "guard": 0}}, "gapgwi": {"3": {"dmg": 5, "guard": 5}}, "dohaesu": {"3": {"dmg": -30, "guard": -30}}, "ttangul": {"3": {"dmg": -7, "guard": -7}}, "mukjeok": {"3": {"dmg": -40, "guard": -40}}}}$br$::jsonb $f$;
grant execute on function public.world_bot_rules() to authenticated;

create or replace function public.world_bot_stats_of(p_job text, p_level int, p_boss text) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_bot_rules(); s jsonb; mul numeric := coalesce((r -> 'dmg_mul' ->> p_boss)::numeric, (r -> 'dmg_mul' ->> 'all')::numeric, 1);
begin
  select b.stats into s from public.world_bot_stats b where b.job = p_job and b.level = greatest(38, least(55, p_level));
  if s is null then raise exception '동료 봇 능력치가 없습니다(%, Lv%).', p_job, p_level; end if;
  return s || jsonb_build_object('hp_atk', coalesce((s ->> 'hp_atk')::numeric, (s ->> 'attack')::numeric),
    'attack', round((s ->> 'attack')::numeric * mul), 'bot', true);
end $f$;
select pg_temp.yh_share('public.world_bot_stats_of(text, int, text)');

create or replace function public.world_gw_bot_add(p_fight uuid, p_job text, p_level int, p_slot int, p_n int) returns uuid
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare u uuid := md5(p_fight::text || ':bot:' || p_slot)::uuid; nm text := public.world_bot_rules() -> 'names' ->> p_job;
  b text := (select boss_id from public.world_gw_fights where fight_id = p_fight); t jsonb;
begin
  if nm is null then raise exception '알 수 없는 직업입니다.'; end if;
  t := coalesce(public.world_bot_rules() -> 'tune' -> b -> p_n::text, '{}'::jsonb);
  insert into public.world_gw_members(fight_id, owner_id, name, job_key, level, stats, bot, joined_at)
  values (p_fight, u, nm, p_job, p_level, public.world_bot_stats_of(p_job, p_level, b)
    || jsonb_build_object('solo_dmg', coalesce((t ->> 'dmg')::int, 0), 'solo_guard', coalesce((t ->> 'guard')::int, 0)), p_job, now() + make_interval(secs => p_slot));
  return u;
end $f$;
select pg_temp.yh_share('public.world_gw_bot_add(uuid, text, int, int, int)');

create or replace function public.world_gw_open_bots(p_boss text, p_bots text[]) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_bot_rules(); j text;
begin
  if public.fn_owner_auth_uid() is null then raise exception '로그인이 필요합니다.'; end if;
  if not (r -> 'bosses' ? coalesce(p_boss, '')) then raise exception '동료 봇과 함께할 수 없는 우두머리입니다.'; end if;
  if coalesce(cardinality(p_bots), 0) <> (r ->> 'max')::int then raise exception '동료 봇은 %명을 데려갑니다.', r ->> 'max'; end if;
  foreach j in array p_bots loop
    if not (r -> 'names' ? coalesce(j, '')) then raise exception '알 수 없는 직업입니다.'; end if;
  end loop;
  if (select count(distinct x) from unnest(p_bots) x) <> cardinality(p_bots) then raise exception '같은 직업의 봇은 한 명만 데려갈 수 있습니다.'; end if;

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
    for x in select k, (public.world_bot_rules() -> 'comp' ->> k)::int n from jsonb_object_keys(public.world_bot_rules() -> 'comp') k loop
      if (select count(*) from unnest(string_to_array(current_setting('yh.gw_bots', true), ',') || c.job_key) z where public.world_bot_rules() -> 'roles' -> x.k ? z) <> x.n then
        raise exception '동료는 내 직업을 넣어 방패 %·치유 %·공격 %이 되도록 골라야 합니다.', public.world_bot_rules() -> 'comp' ->> 'tank', public.world_bot_rules() -> 'comp' ->> 'heal', public.world_bot_rules() -> 'comp' ->> 'dps'; end if;
    end loop;
    for x in select b, o from unnest(string_to_array(current_setting('yh.gw_bots', true), ',')) with ordinality u(b, o) loop
      perform public.world_gw_bot_add(fid, x.b, c.level, x.o::int, cardinality(string_to_array(current_setting('yh.gw_bots', true), ',')));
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
    if f.boss_id = 'baekya' and (coalesce((f.board -> 'stun' ->> b.owner_id::text)::int = f.round, false)
        or (f.board ? 'wn' and (a ->> 'a' = 'attack' or (a ->> 'a' = 'coop' and coalesce((select (s.effect ->> 'strike')::boolean from public.world_coop_skills s where s.skill_id = a ->> 's'), false))))) then
      a := jsonb_build_object('a', 'guard');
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

create or replace function public.world_bot_by_dist(p_a int, p_b int) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select case when p_a is null or p_b is null or p_a not between 1 and 14 or p_b not between 1 and 14 then 9
  else least(abs(((p_a - 1) % 7) - ((p_b - 1) % 7)), 7 - abs(((p_a - 1) % 7) - ((p_b - 1) % 7))) + case when (p_a <= 7) = (p_b <= 7) then 0 else 1 end end $f$;
select pg_temp.yh_share('public.world_bot_by_dist(int, int)');

create or replace function public.world_bot_by_pred(p_m public.world_gw_members) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select case when p_m.act ? 'm' and (p_m.act ->> 'm')::int = any (public.world_by_nb(p_m.pos)) then (p_m.act ->> 'm')::int else p_m.pos::int end $f$;
select pg_temp.yh_share('public.world_bot_by_pred(public.world_gw_members)');

create or replace function public.world_bot_by_esc(p_c int, p_cells int[]) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select coalesce(min(public.world_bot_by_dist(p_c, z)), 9) from generate_series(1, 14) z where not (z = any (p_cells)) $f$;
select pg_temp.yh_share('public.world_bot_by_esc(int, int[])');

create or replace function public.world_bot_by_look(p_c int, p_cells int[], p_lf int, p_w numeric) returns numeric
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select case when not (p_c = any (p_cells)) then 0 when p_lf <= 0 then 0
  when public.world_bot_by_esc(p_c, p_cells) > p_lf then p_w else 0.5 + 2.0 / p_lf end $f$;
select pg_temp.yh_share('public.world_bot_by_look(int, int[], int, numeric)');

create or replace function public.world_bot_by_roles(p_fight uuid) returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; b jsonb; lamps int[]; h jsonb; roles jsonb := '{}'; x record; bots uuid[] := '{}'; bpos int[] := '{}'; bprev int[] := '{}'; lock_ uuid[] := '{}';
  i int; j int; best int; bd numeric; dn numeric; d int; c int; need int; area int[]; cell int; un int[]; taken int[] := '{}'; bc int; lf int; tg public.world_gw_members%rowtype; spt text[];
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  b := coalesce(f.board, '{}'::jsonb);
  lamps := array(select jsonb_array_elements_text(coalesce(b -> 'lamps', '[]'::jsonb))::int);
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and bot is not null order by joined_at, owner_id loop
    bots := bots || x.owner_id; bpos := bpos || x.pos::int; bprev := bprev || case when x.prev ~ '^[0-9]+$' then x.prev::int end;
    if coalesce((b -> 'stun' ->> x.owner_id::text)::int = f.round, false)
       or exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'clock' and e ->> 't' = x.owner_id::text and (e ->> 'left')::int <= 0) then
      lock_ := lock_ || x.owner_id;
    end if;
  end loop;
  if coalesce(cardinality(bots), 0) = 0 then return roles; end if;
  spt := array(select e ->> 't' from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'spread');
  if b ? 'wn' then
  un := array(select z from generate_series(1, 7) z where not (z = any (lamps)) order by z);
  if coalesce(cardinality(un), 0) > 0 then
    loop
      best := null; bd := 99; bc := null;
      for i in 1 .. cardinality(bots) loop
        if roles ? bots[i]::text or bots[i] = any (lock_) then continue; end if;
        foreach c in array un loop
          if c = any (taken) then continue; end if;
          d := public.world_bot_by_dist(bpos[i], c);
          if d < bd then bd := d; best := i; bc := c; end if;
        end loop;
      end loop;
      exit when best is null;
      if not (b ? 'wn') and bd > 3 then exit; end if;
      taken := taken || bc;
      roles := roles || jsonb_build_object(bots[best]::text, jsonb_build_object('k', case when b ? 'wn' then 'light' else 'relight' end, 'cell', bc, 'c', bc));
    end loop;
  end if;
  end if;
  for h in select e from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e
            where e ->> 'k' in ('gust', 'tower', 'big', 'stack') and not (b ? 'wn' and e ->> 'k' = 'big') order by (e ->> 'k' = 'stack'), (e ->> 'id')::int loop
    lf := greatest(0, (h ->> 'left')::int);
    if h ->> 'k' = 'gust' then
      c := (h ->> 's')::int;
      if not (c = any (lamps)) and lf = 0 then continue; end if;
      need := 1; area := array[c];
    elsif h ->> 'k' = 'tower' then
      c := (h ->> 'c')::int; need := (h ->> 'need')::int; area := array[c];
    elsif h ->> 'k' = 'big' then
      c := (h ->> 'c')::int; need := 1; area := public.world_by_area(c);
    else
      select * into tg from public.world_gw_members where fight_id = p_fight and owner_id = (h ->> 't')::uuid;
      if tg.owner_id is null or tg.pos is null then continue; end if;
      c := tg.pos; need := case when tg.out_rounds > 0 or tg.rest then 2 else 1 end; area := array[c];
      need := need - (select count(*) from jsonb_each(roles) r where r.key <> h ->> 't' and (r.value ->> 'cell')::int = any (public.world_by_area(c)))::int;
      if need <= 0 then continue; end if;
    end if;
    for j in 1 .. need loop
      best := null; bd := 99;
      for i in 1 .. cardinality(bots) loop
        if roles ? bots[i]::text then continue; end if;
        if h ->> 'k' = 'stack' and bots[i]::text = h ->> 't' then continue; end if;
        if (h ->> 'k' = 'stack' or (h ->> 'k' = 'tower' and need > 1)) and bots[i]::text = any (spt) then continue; end if;
        select min(public.world_bot_by_dist(bpos[i], z)) into d from unnest(area) z;
        if bots[i] = any (lock_) and d > 0 then continue; end if;
        if d > lf + 1 then continue; end if;
        dn := d - case when bprev[i] is not null and (select min(public.world_bot_by_dist(bprev[i], z)) from unnest(area) z) > d then 0.5 else 0 end;
        if dn < bd then bd := dn; best := i; end if;
      end loop;
      if best is null then exit; end if;
      select z into cell from unnest(area) z order by public.world_bot_by_dist(bpos[best], z), z limit 1;
      roles := roles || jsonb_build_object(bots[best]::text, jsonb_build_object('k', h ->> 'k', 'id', h -> 'id', 'cell', cell, 'c', c, 'left', lf, 't', h -> 't'));
    end loop;
  end loop;
  if not (b ? 'wn') then
  un := array(select z from generate_series(1, 7) z where not (z = any (lamps)) order by z);
  if coalesce(cardinality(un), 0) > 0 then
    loop
      best := null; bd := 99; bc := null;
      for i in 1 .. cardinality(bots) loop
        if roles ? bots[i]::text or bots[i] = any (lock_) then continue; end if;
        foreach c in array un loop
          if c = any (taken) then continue; end if;
          d := public.world_bot_by_dist(bpos[i], c);
          if d < bd then bd := d; best := i; bc := c; end if;
        end loop;
      end loop;
      exit when best is null;
      if not (b ? 'wn') and bd > 3 then exit; end if;
      taken := taken || bc;
      roles := roles || jsonb_build_object(bots[best]::text, jsonb_build_object('k', case when b ? 'wn' then 'light' else 'relight' end, 'cell', bc, 'c', bc));
    end loop;
  end if;
  end if;
  return roles;
end $f$;
select pg_temp.yh_share('public.world_bot_by_roles(uuid)');

create or replace function public.world_bot_mech_baekya(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; o public.world_gw_members%rowtype; b jsonb; lamps int[]; hz jsonb; h jsonb; wn boolean;
  role jsonb; cands int[]; cand int; best int; bp numeric; p numeric; pd numeric; bpd numeric; pdue_here numeric := 0; lf int; c int; tp int; tpos int; cells int[];
  near_n int; mycl int; res jsonb; miss jsonb; a text; need boolean := false; noatk boolean := false; locked boolean := false; claimed int[] := '{}'; mv int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if f.mode <> 'hard' or me.pos is null then return null; end if;
  b := coalesce(f.board, '{}'::jsonb); hz := coalesce(b -> 'hz', '[]'::jsonb); wn := b ? 'wn';
  lamps := array(select jsonb_array_elements_text(coalesce(b -> 'lamps', '[]'::jsonb))::int);
  if coalesce((b -> 'stun' ->> p_uid::text)::int = f.round, false) then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard'), 'miss', jsonb_build_object('a', 'guard'), 'noatk', true);
  end if;
  if exists (select 1 from jsonb_array_elements(hz) e where e ->> 'k' = 'clock' and e ->> 't' = p_uid::text and (e ->> 'left')::int <= 0) then locked := true; end if;
  select min((e ->> 'left')::int) into mycl from jsonb_array_elements(hz) e where e ->> 'k' = 'clock' and e ->> 't' = p_uid::text;
  role := public.world_bot_by_roles(p_fight) -> p_uid::text;
  for o in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and owner_id <> p_uid and world_gw_members.act ->> 'a' = 'light' loop
    claimed := claimed || public.world_bot_by_pred(o);
  end loop;
  cands := case when locked then array[me.pos::int] else array[me.pos::int] || public.world_by_nb(me.pos) end;
  best := me.pos; bp := 1e9; bpd := 0;
  foreach cand in array cands loop
    p := case when cand = me.pos then 0 else 0.3 end; pd := 0;
    for h in select * from jsonb_array_elements(hz) loop
      lf := greatest(0, (h ->> 'left')::int);
      if mycl is not null and mycl >= 1 and lf >= mycl then lf := lf - 1; end if;
      if h ->> 'k' = 'arrow' then
        if coalesce((h ->> 'frozen')::boolean, false) then
          if cand = (h ->> 'c')::int and wn then p := p + 1; end if;
          continue;
        end if;
        if (h ->> 'left')::int <= 0 then
          if cand = (h ->> 'c')::int then pd := pd + 30; end if;
        else p := p + public.world_bot_by_look(cand, array[(h ->> 'c')::int], lf, 25); end if;
      elsif h ->> 'k' = 'big' then
        if not (role ->> 'k' = 'big' and role ->> 'id' = h ->> 'id') then
          cells := public.world_by_area((h ->> 'c')::int);
          if (h ->> 'left')::int <= 0 then
            if cand = any (cells) then pd := pd + 60; end if;
          else p := p + public.world_bot_by_look(cand, cells, lf, 50); end if;
        end if;
      elsif h ->> 'k' = 'brush' then
        cells := public.world_by_sweep_cells((h ->> 's')::int, coalesce((public.world_boss_fight_rules(p_fight) -> 'board' -> 'brush' ->> 'width')::int, 1));
        if (h ->> 'left')::int <= 0 then
          if cand = any (cells) then pd := pd + 40; end if;
        else p := p + public.world_bot_by_look(cand, cells, lf, 35); end if;
      elsif h ->> 'k' = 'stack' then
        if h ->> 't' = p_uid::text and cand <> me.pos then p := p + case when lf = 0 then 6 else 2 end; end if;
      elsif h ->> 'k' = 'spread' then
        select * into o from public.world_gw_members where fight_id = p_fight and owner_id = (h ->> 't')::uuid;
        if o.owner_id is null or o.pos is null then continue; end if;
        if o.owner_id = p_uid then
          select count(*) into near_n from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.owner_id <> p_uid
            and public.world_bot_by_pred(y) = any (public.world_by_area(cand));
          if lf = 0 then pd := pd + 20 * near_n; else p := p + 4 * near_n; end if;
        else
          tpos := o.pos; tp := public.world_bot_by_pred(o);
          if lf = 0 then
            if cand = any (public.world_by_area(tp)) then pd := pd + 30;
            elsif o.act is null and public.world_bot_by_dist(cand, tpos) <= 2 then pd := pd + 8; end if;
          else
            p := p + public.world_bot_by_look(cand, public.world_by_area(tpos), lf, 25);
            if public.world_bot_by_dist(cand, tpos) <= 2 then p := p + (3 - public.world_bot_by_dist(cand, tpos)); end if;
          end if;
        end if;
      end if;
    end loop;
    if role is not null then
      c := (role ->> 'cell')::int; lf := coalesce((role ->> 'left')::int, 9);
      if role ->> 'k' = 'stack' then
        select * into o from public.world_gw_members where fight_id = p_fight and owner_id = (role ->> 't')::uuid;
        tp := public.world_bot_by_pred(o);
        if lf <= 0 then
          if not (cand = any (public.world_by_area(tp))) then pd := pd + 50; end if;
        else p := p + 3 * public.world_bot_by_dist(cand, o.pos) + case when public.world_bot_by_dist(cand, o.pos) > lf then 30 else 0 end; end if;
      elsif role ->> 'k' in ('tower', 'gust', 'big') then
        if lf <= 0 and role ->> 'k' <> 'big' and cand <> c then pd := pd + 70;
        elsif lf <= 0 and role ->> 'k' = 'big' and not (cand = any (public.world_by_area((role ->> 'c')::int))) then pd := pd + 70;
        else p := p + 3 * public.world_bot_by_dist(cand, c) + case when public.world_bot_by_dist(cand, c) > lf then 40 else 0 end; end if;
      elsif role ->> 'k' = 'light' then
        p := p + 3 * public.world_bot_by_dist(cand, c);
      elsif role ->> 'k' = 'relight' then
        p := p + public.world_bot_by_dist(cand, c);
      end if;
    end if;
    if wn and cand <= 7 and not (cand = any (lamps)) and not (cand = any (claimed)) then p := p - 10; end if;
    if cand = me.pos then pdue_here := pd; end if;
    if p + pd < bp then bp := p + pd; best := cand; bpd := pd; end if;
  end loop;
  if pdue_here > 0 or bpd > 0 then need := true; end if;
  if role ->> 'k' = 'gust' and best = (role ->> 'cell')::int and (role ->> 'left')::int <= 0 and best = any (lamps) then
    a := 'light'; need := true;
  elsif role ->> 'k' = 'big' and (role ->> 'left')::int <= 0 and best = any (public.world_by_area((role ->> 'c')::int)) then
    a := 'sweep'; c := (role ->> 'c')::int; need := true;
  elsif wn and best <= 7 and not (best = any (lamps)) and not (best = any (claimed)) then
    a := 'light'; need := true;
  elsif exists (select 1 from jsonb_array_elements(hz) e where e ->> 'k' in ('arrow', 'big') and (e ->> 'c')::int = best and (e ->> 'left')::int <= 0 and not coalesce((e ->> 'frozen')::boolean, false)) then
    a := 'sweep'; c := best; need := true;
  elsif wn and me.hp < (public.world_bot_rules() ->> 'heal_at')::int and me.items_used < (public.world_bot_rules() ->> 'items')::int then
    a := 'item'; need := true;
  elsif wn then
    a := 'guard'; need := true;
  elsif role ->> 'k' = 'gust' and best = (role ->> 'cell')::int and not (best = any (lamps)) then
    a := 'light';
  elsif role ->> 'k' = 'relight' and best = (role ->> 'cell')::int and not (best = any (lamps)) then
    a := 'light';
  elsif bpd > 0 then
    a := 'guard'; noatk := true;
  elsif coalesce((f.mech ->> 'aoe')::boolean, false) then
    a := 'guard'; need := true; noatk := true;
  end if;
  if locked then need := true; end if;
  if role ->> 'k' in ('tower', 'stack') and (role ->> 'left')::int <= 0 then need := true; end if;
  if wn then noatk := true; end if;
  res := case when a is not null then jsonb_build_object('a', a) else '{}'::jsonb end
    || case when a = 'sweep' then jsonb_build_object('c', c::text) when a = 'item' then jsonb_build_object('i', public.world_bot_rules() ->> 'heal_item', 't', p_uid) else '{}'::jsonb end
    || case when best <> me.pos then jsonb_build_object('m', best) else '{}'::jsonb end;
  if res = '{}'::jsonb and not need then return null; end if;
  if not need then return jsonb_build_object('need', false, 'act', res, 'noatk', noatk); end if;
  if locked then
    select z into mv from unnest(public.world_by_nb(me.pos)) z order by z limit 1;
    miss := (res - 'm') || jsonb_build_object('m', mv);
  elsif wn then
    miss := jsonb_build_object('a', 'guard') || case when res ? 'm' and coalesce(res ->> 'a', '') <> 'light' then jsonb_build_object('m', res -> 'm') else '{}'::jsonb end;
  elsif a in ('light', 'sweep') then
    miss := jsonb_build_object('a', 'attack') || case when res ? 'm' then jsonb_build_object('m', res -> 'm') else '{}'::jsonb end;
  elsif res ? 'm' then
    miss := res - 'm';
  elsif a = 'guard' then
    miss := jsonb_build_object('a', 'attack');
  else
    miss := jsonb_build_object('a', 'guard');
  end if;
  return jsonb_build_object('need', true, 'act', res, 'miss', miss, 'noatk', noatk);
end $f$;
select pg_temp.yh_share('public.world_bot_mech_baekya(uuid, uuid)');

create or replace function public.world_bot_dh_trace(b jsonb, rb jsonb, wetm boolean, uid uuid, c int, brace boolean, wet0 int, blocked boolean, glim int default 0, tfail boolean default false) returns jsonb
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
      if tfail then
        sc := sc - 60;
        nx := public.world_dh_step(p, 'C');
        if nx is not null and not nx = any (rift) then p := nx; end if;
      end if;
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
select pg_temp.yh_share('public.world_bot_dh_trace(jsonb, jsonb, boolean, uuid, int, boolean, int, boolean, int, boolean)');

create or replace function public.world_bot_dh_plan(p_fight uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; rb jsonb; x public.world_gw_members; hz jsonb; need int := 0; guiders uuid[] := '{}'; due_g boolean := false; g_left int := 99; keep_only boolean := false;
  hd int; na int; wetm boolean; blocked boolean := false; opts jsonb := '{}'; ch jsonb := '{}'; o jsonb; tr jsonb; c int; k int; s numeric;
  tn jsonb; a uuid; bb uuid; tl int; oa jsonb; ob jsonb; bs numeric; pa jsonb; pb jsonb; tdist int; dist int; tent boolean; tf int; e0 jsonb; prim uuid[];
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
      order by public.world_dh_dist(pos, hd), joined_at limit need + 1);
    prim := guiders[1:need];
    blocked := not keep_only and cardinality(prim) * 2 >= na
      and (select count(*) from public.world_gw_members where owner_id = any (prim) and fight_id = p_fight and public.world_dh_dist(pos, hd) <= 1) = cardinality(prim);
  end if;
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and bot is not null and pos is not null order by joined_at loop
    o := '[]';
    tent := exists (select 1 from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'tentacle' and (e ->> 'left')::int = 0 and x.owner_id::text in (e ->> 'a', e ->> 'b'));
    foreach c in array array[x.pos] || public.world_dh_nb(x.pos) loop
      for k in 0 .. 1 loop
        e0 := null;
        for tf in 0 .. case when tent then 1 else 0 end loop
          tr := public.world_bot_dh_trace(f.board, rb, wetm, x.owner_id, c, k = 1, coalesce(x.gval, 0), blocked, g_left, tf = 1);
          s := (tr ->> 's')::numeric - case when k = 1 then 6 else 0 end - case when c = x.pos then 0 else 0.5 end;
          if x.owner_id = any (guiders) then
            s := s - case when keep_only then 15 * greatest(0, public.world_dh_dist((tr ->> 'p')::int, hd) - 1) + 3 * public.world_dh_dist((tr ->> 'p')::int, hd)
              when g_left = 0 then 0 else 60 * greatest(0, public.world_dh_dist((tr ->> 'pf')::int, hd) - g_left) + 4 * public.world_dh_dist((tr ->> 'pf')::int, hd) end;
            if due_g and c = hd then s := s + 300; end if;
          end if;
          if tf = 0 then e0 := tr || jsonb_build_object('s', s, 'c', c, 'br', k = 1);
          else e0 := e0 || jsonb_build_object('sf', s); end if;
        end loop;
        o := o || jsonb_build_array(e0);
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
        s := case when tl = 0 and tdist < dist then coalesce((oa ->> 'sf')::numeric, (oa ->> 's')::numeric) + coalesce((ob ->> 'sf')::numeric, (ob ->> 's')::numeric) - 400
            else (oa ->> 's')::numeric + (ob ->> 's')::numeric end
          + case when tl = 0 then 0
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

create or replace function public.world_bot_gg_step(p_v int, p_a text, p_max int) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select case p_a when 'attack' then least(p_max, p_v + 1) when 'deal' then greatest(0, p_v - 5) else p_v end $f$;
select pg_temp.yh_share('public.world_bot_gg_step(int, text, int)');

create or replace function public.world_bot_gg_reach(p_v int, p_r int, p_max int) returns jsonb
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$
  with recursive w(n, v, atk, first, pri) as (
    select 0, p_v, 0, null::text, 0
    union all
    select w.n + 1, public.world_bot_gg_step(w.v, a.a, p_max), w.atk + case when a.a = 'attack' then 1 else 0 end, coalesce(w.first, a.a),
      case when w.first is null then a.p else w.pri end
      from w cross join (values ('attack', 0), ('deal', 1), ('guard', 2)) a(a, p) where w.n < p_r
  ), b as (
    select distinct on (v) v, atk, first from w where n = p_r order by v, atk desc, pri
  )
  select coalesce(jsonb_object_agg(v::text, jsonb_build_array(atk, first)), '{}'::jsonb) from b
$f$;
select pg_temp.yh_share('public.world_bot_gg_reach(int, int, int)');

create or replace function public.world_bot_gg_pred(p_m public.world_gw_members, p_r int, p_max int) returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare v int := coalesce(p_m.gval, 0); a text := coalesce(p_m.act ->> 'a', case when p_m.bot is null then 'attack' else 'guard' end); p int := p_m.pos;
begin
  if p_m.act ? 'm' and (p_m.act ->> 'm')::int = any (public.world_gg_nb(p_m.pos)) then p := (p_m.act ->> 'm')::int; end if;
  v := public.world_bot_gg_step(v, a, p_max);
  if p_m.bot is null and p_r > 1 then v := least(p_max, v + p_r - 1); end if;
  return jsonb_build_object('pos', p, 'v', v);
end $f$;
select pg_temp.yh_share('public.world_bot_gg_pred(public.world_gw_members, int, int)');

create or replace function public.world_bot_gg_plan(p_fight uuid) returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; rb jsonb; h jsonb; cells int[]; r int; mx int; x public.world_gw_members%rowtype; pr jsonb;
  hum_v int := 0; covered int[] := '{}'; bots uuid[] := '{}'; bpos int[] := '{}'; bval int[] := '{}'; asg jsonb := '{}'; c int; i int; best int; bd int;
  ab uuid[] := '{}'; ac int[] := '{}'; rs jsonb[] := '{}'; need int; nadue int; kneed int; k1 text; k2 text; k3 text; sc int; bs int := -1; pick text[]; nb int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  rb := public.world_boss_fight_rules(p_fight) -> 'board'; mx := coalesce((rb ->> 'max')::int, 9);
  select e into h from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'ledger' limit 1;
  if h is null then return null; end if;
  cells := array(select jsonb_array_elements_text(h -> 'cells')::int);
  r := greatest(0, (h ->> 'left')::int) + 1;
  select count(*) into nadue from public.world_gw_members where fight_id = p_fight
    and ((bot is null and out_rounds = 0 and not rest) or (bot is not null and out_rounds <= r - 1));
  kneed := least(cardinality(cells), nadue);
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and (not rest or bot is not null) order by joined_at, owner_id loop
    if x.bot is null then
      pr := public.world_bot_gg_pred(x, r, mx);
      if (pr ->> 'pos')::int = any (cells) then hum_v := hum_v + (pr ->> 'v')::int; covered := covered || (pr ->> 'pos')::int; end if;
    else
      bots := bots || x.owner_id; bpos := bpos || x.pos::int; bval := bval || coalesce(x.gval, 0)::int;
    end if;
  end loop;
  foreach c in array cells loop
    if c = any (covered) then continue; end if;
    for i in 1 .. coalesce(cardinality(bots), 0) loop
      if bpos[i] = c and not (bots[i] = any (ab)) then
        ab := ab || bots[i]; ac := ac || c; rs := rs || public.world_bot_gg_reach(bval[i], r, mx); covered := covered || c; exit;
      end if;
    end loop;
  end loop;
  foreach c in array cells loop
    if c = any (covered) then continue; end if;
    best := null; bd := 99;
    for i in 1 .. coalesce(cardinality(bots), 0) loop
      if bots[i] = any (ab) then continue; end if;
      if public.world_gg_dist(bpos[i], c) <= r and public.world_gg_dist(bpos[i], c) < bd then best := i; bd := public.world_gg_dist(bpos[i], c); end if;
    end loop;
    if best is null then continue; end if;
    ab := ab || bots[best]; ac := ac || c; rs := rs || public.world_bot_gg_reach(bval[best], r, mx); covered := covered || c;
  end loop;
  if coalesce(cardinality(covered), 0) < kneed then return jsonb_build_object('ok', false, 'cells', to_jsonb(cells), 'left', h ->> 'left'); end if;
  need := (h ->> 't')::int - hum_v;
  nb := coalesce(cardinality(ab), 0);
  for k1 in select jsonb_object_keys(case when nb >= 1 then rs[1] else '{"0":[0,null]}'::jsonb end) loop
    for k2 in select jsonb_object_keys(case when nb >= 2 then rs[2] else '{"0":[0,null]}'::jsonb end) loop
      for k3 in select jsonb_object_keys(case when nb >= 3 then rs[3] else '{"0":[0,null]}'::jsonb end) loop
        if k1::int + k2::int + k3::int <> need then continue; end if;
        sc := coalesce((rs[1] -> k1 ->> 0)::int, 0) + coalesce((rs[2] -> k2 ->> 0)::int, 0) + coalesce((rs[3] -> k3 ->> 0)::int, 0);
        if sc > bs then bs := sc; pick := array[k1, k2, k3]; end if;
      end loop;
    end loop;
  end loop;
  for i in 1 .. nb loop
    asg := asg || jsonb_build_object(ab[i]::text, jsonb_build_object('cell', ac[i], 'tgt', case when pick is null then null else pick[i]::int end,
      'first', case when pick is null then 'attack' else rs[i] -> pick[i] ->> 1 end));
  end loop;
  return jsonb_build_object('ok', pick is not null, 'cells', to_jsonb(cells), 'left', h ->> 'left', 'who', asg);
end $f$;
select pg_temp.yh_share('public.world_bot_gg_plan(uuid)');

create or replace function public.world_bot_mech_gapgwi(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; rb jsonb; mx int; hz jsonb; h jsonb; closed int[]; plan jsonb; my jsonb;
  cand int; best int; bp numeric; p numeric; col int; lf int; pp int; pm public.world_gw_members%rowtype; cells int[]; d int;
  act jsonb; miss jsonb; need boolean := false; a text; due_bar boolean := false; bar_pend boolean := false; jdue int[] := '{}'; tdue boolean := false;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if f.mode <> 'hard' or me.pos is null then return null; end if;
  rb := public.world_boss_fight_rules(p_fight) -> 'board'; mx := coalesce((rb ->> 'max')::int, 9);
  hz := coalesce(f.board -> 'hz', '[]'::jsonb);
  closed := array(select jsonb_array_elements_text(coalesce(f.board -> 'closed', '[]'::jsonb))::int);
  plan := public.world_bot_gg_plan(p_fight);
  my := case when coalesce((plan ->> 'ok')::boolean, false) then plan -> 'who' -> p_uid::text end;
  if plan is not null then cells := array(select jsonb_array_elements_text(plan -> 'cells')::int); else cells := '{}'; end if;
  for h in select * from jsonb_array_elements(hz) loop
    if h ->> 'k' = 'bargain' then if (h ->> 'left')::int <= 0 then due_bar := true; else bar_pend := true; end if; end if;
  end loop;
  best := me.pos; bp := 1e9;
  foreach cand in array array[me.pos::int] || public.world_gg_nb(me.pos) loop
    col := ((cand - 1) % 5) + 1;
    p := case when cand = me.pos then 0 else 0.5 end;
    if col = any (closed) then p := p + 50; end if;
    for h in select * from jsonb_array_elements(hz) loop
      lf := greatest(0, (h ->> 'left')::int);
      if h ->> 'k' = 'close' and col = (h ->> 'col')::int then p := p + case when lf = 0 then 50 else 8 end; end if;
      if h ->> 'k' = 'judge' and col = (h ->> 'col')::int then p := p + case when lf = 0 then 40 when lf = 1 then 6 else 1 end; end if;
      if h ->> 'k' = 'tether' and p_uid::text in (h ->> 'a', h ->> 'b') then
        select * into pm from public.world_gw_members where fight_id = p_fight and owner_id = case when h ->> 'a' = p_uid::text then (h ->> 'b')::uuid else (h ->> 'a')::uuid end;
        pp := pm.pos;
        if pm.act ? 'm' and (pm.act ->> 'm')::int = any (public.world_gg_nb(pm.pos)) then pp := (pm.act ->> 'm')::int; end if;
        d := public.world_gg_dist(cand, pp);
        if d < (rb -> 'tether' ->> 'dist')::int then p := p + ((rb -> 'tether' ->> 'dist')::int - d) * case when lf = 0 then 15 else 3 end; end if;
      end if;
    end loop;
    if plan is not null then
      lf := greatest(0, (plan ->> 'left')::int);
      if my is not null then
        d := public.world_gg_dist(cand, (my ->> 'cell')::int);
        p := p + case when lf = 0 and d > 0 then 60 when d > lf then 45 else d * 2 end;
      elsif cand = any (cells) then
        p := p + case when lf = 0 and (coalesce(me.gval, 0) > 0 or coalesce((plan ->> 'ok')::boolean, false) is false) then 30 when lf = 0 then 4 else 2 end;
      end if;
    end if;
    if p < bp then bp := p; best := cand; end if;
  end loop;
  for h in select * from jsonb_array_elements(hz) loop
    if (h ->> 'left')::int > 0 then continue; end if;
    if h ->> 'k' = 'judge' then jdue := jdue || (h ->> 'col')::int; need := true; end if;
    if h ->> 'k' = 'close' then need := true; end if;
    if h ->> 'k' = 'tether' and p_uid::text in (h ->> 'a', h ->> 'b') then tdue := true; need := true; end if;
  end loop;
  if my is not null then
    a := my ->> 'first';
    if (plan ->> 'left')::int <= 0 then need := true; end if;
  elsif due_bar then
    a := 'guard'; need := true;
  elsif bar_pend and coalesce(me.gval, 0) >= 4 then
    a := 'deal';
  elsif (((best - 1) % 5) + 1) = any (jdue) then
    a := 'guard';
  elsif plan is not null and (plan ->> 'left')::int <= 0 and best = any (cells) then
    need := true;
  end if;
  act := case when a is not null then jsonb_build_object('a', a) else '{}'::jsonb end || case when best <> me.pos then jsonb_build_object('m', best) else '{}'::jsonb end;
  if act = '{}'::jsonb then return null; end if;
  if not need then
    return jsonb_build_object('need', false, 'act', act);
  end if;
  if act ? 'm' then miss := act - 'm';
  else miss := jsonb_build_object('a', case when coalesce(act ->> 'a', 'attack') = 'attack' then 'guard' else 'attack' end); end if;
  return jsonb_build_object('need', true, 'act', act, 'miss', miss, 'noatk', a = 'guard');
end $f$;
select pg_temp.yh_share('public.world_bot_mech_gapgwi(uuid, uuid)');

create or replace function public.world_bot_mk_held(p_fight uuid, p_uid uuid) returns boolean
 language sql stable set search_path to 'pg_catalog', 'public'
as $f$
  select coalesce((select (f.board -> 'held' ->> p_uid::text)::int = f.round - 1 from public.world_gw_fights f where f.fight_id = p_fight), false)
$f$;
select pg_temp.yh_share('public.world_bot_mk_held(uuid, uuid)');

create or replace function public.world_bot_mk_keeper(p_fight uuid) returns uuid
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare lm jsonb := public.world_mk_lines(); h uuid; b uuid;
begin
  select x.owner_id into h from public.world_gw_members x where x.fight_id = p_fight and x.bot is null and x.out_rounds = 0 and not x.rest
    and x.act ->> 'a' = 'brace' and coalesce((x.act ->> 'm')::int, x.pos) = 5 order by x.joined_at limit 1;
  if h is not null then return h; end if;
  select x.owner_id into b from public.world_gw_members x where x.fight_id = p_fight and x.bot is not null and x.out_rounds = 0
    order by (x.pos = 5) desc,
      (x.pos is not null and (lm -> 'nb' -> '5') @> to_jsonb(x.pos::int) and not public.world_bot_mk_held(p_fight, x.owner_id)) desc,
      coalesce((x.stats ->> 'pres')::numeric, 30) desc, x.joined_at, x.owner_id limit 1;
  return b;
end $f$;
select pg_temp.yh_share('public.world_bot_mk_keeper(uuid)');

create or replace function public.world_bot_mech_mukjeok(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; lm jsonb := public.world_mk_lines();
  k text; ph int; cells int[] := '{}'; lit int[]; claimed int[]; held boolean; kp uuid; warden boolean; keep boolean; need_keep boolean;
  aoe boolean; mim text; cand int; s numeric; rec boolean; best int; bs numeric := -1e9; brec boolean := false; nb5 int[] := array[9, 3, 7, 1];
  mv jsonb := '{}'::jsonb; must_move boolean;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if f.status <> 'fight' or f.mode <> 'hard' or me.owner_id is null or me.out_rounds > 0 or me.pos is null then return null; end if;
  k := coalesce(f.mech ->> 'k', 'normal'); ph := f.phase;
  aoe := coalesce((f.mech ->> 'aoe')::boolean, false); mim := f.mech ->> 'mimic';
  if k = 'line' then cells := array(select jsonb_array_elements_text(f.mech -> 'cells')::int); end if;
  lit := array(select jsonb_array_elements_text(coalesce(f.board -> 'lit', '[]'::jsonb))::int);
  claimed := array(select coalesce((x.act ->> 'm')::int, x.pos) from public.world_gw_members x
    where x.fight_id = p_fight and x.owner_id <> p_uid and x.act ->> 'a' = 'recall');
  held := public.world_bot_mk_held(p_fight, p_uid);
  kp := public.world_bot_mk_keeper(p_fight);
  warden := kp = p_uid;
  need_keep := k = 'erase' or (k = 'line' and 5 = any (cells));
  keep := warden and need_keep;
  for cand in select c from unnest(array[me.pos::int] || case when held then '{}'::int[] else array(select jsonb_array_elements_text(lm -> 'nb' -> me.pos::text)::int) end) c loop
    s := 0; rec := false;
    if cand = any (cells) and not (keep and cand = 5) then s := s - 100; end if;
    if ph = 3 and cand = me.pos and me.pos <> 5 and not held then s := s - 50; end if;
    if cand = 5 then s := s + case when warden and (keep or ph = 3) then 30 when warden then 12 else -15 end; end if;
    if warden and cand = any (nb5) then s := s + 10; end if;
    if not warden and ph = 3 and cand = any (nb5) then s := s - 2; end if;
    if cand <> me.pos then s := s - 1; end if;
    if (not warden or (cand = any (nb5) and ph <> 3 and not need_keep)) and cand <> 5 and not (cand = any (lit)) and not (cand = any (claimed)) and k <> 'erase' and not aoe
       and coalesce(mim, '') <> 'attack' and not (cand = any (cells)) then
      s := s + 5; rec := true;
    end if;
    s := s + 0.01 * public.world_bot_frac(p_uid, f.round::text || ':' || cand::text);
    if s > bs then bs := s; best := cand; brec := rec; end if;
  end loop;
  if best is distinct from me.pos then mv := jsonb_build_object('m', best); end if;
  must_move := (me.pos = any (cells) and not (keep and me.pos = 5)) or (ph = 3 and me.pos <> 5 and not held);
  if k = 'erase' then
    if warden and best = 5 then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'brace') || mv, 'miss', jsonb_build_object('a', 'guard') || mv, 'noatk', true);
    end if;
    if kp is not null and not warden then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'call', 't', kp) || mv, 'miss', jsonb_build_object('a', 'call', 't', p_uid) || mv, 'noatk', true);
    end if;
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv, 'noatk', true);
  end if;
  if keep and best = 5 then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'brace') || mv, 'miss', jsonb_build_object('a', 'guard') || mv, 'noatk', true);
  end if;
  if best = any (cells) and not (keep and best = 5) then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv, 'noatk', true);
  end if;
  if brec then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'recall') || mv, 'miss', jsonb_build_object('a', 'attack') || mv);
  end if;
  if aoe then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv, 'noatk', true);
  end if;
  if ph = 2 and mim = 'attack' then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv, 'noatk', true);
  end if;
  if must_move and mv <> '{}'::jsonb then
    return jsonb_build_object('need', true, 'act', mv, 'miss', '{}'::jsonb);
  end if;
  if mv <> '{}'::jsonb then
    return jsonb_build_object('need', false, 'act', mv);
  end if;
  return null;
end $f$;
select pg_temp.yh_share('public.world_bot_mech_mukjeok(uuid, uuid)');

create or replace function public.world_bot_du_geo() returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare cells jsonb := public.world_boss_rules() -> 'ttangul' -> 'board' -> 'cells'; idx jsonb := '{}'; g jsonb := '{}'; i int; q int; r int; d int; dv int[]; st jsonb; nb jsonb; o int; ov numeric[]; bv numeric[]; nq int; nr int; z int;
begin
  for i in 1 .. jsonb_array_length(cells) loop
    idx := idx || jsonb_build_object((cells -> (i - 1) ->> 0) || ',' || (cells -> (i - 1) ->> 1), i);
  end loop;
  for i in 1 .. jsonb_array_length(cells) loop
    q := (cells -> (i - 1) ->> 0)::int; r := (cells -> (i - 1) ->> 1)::int;
    st := '[]'; nb := '[]'; o := null; bv := null;
    for d in 0 .. 5 loop
      dv := public.world_du_dir(d);
      nq := q + dv[1][1]; nr := r + dv[1][2];
      z := (idx ->> (nq || ',' || nr))::int;
      st := st || coalesce(to_jsonb(z), 'null'::jsonb);
      ov := array[greatest(abs(nq), abs(nr), abs(nq + nr)), abs(q * dv[1][1] + r * dv[1][2])];
      if bv is null or ov[1] > bv[1] or (ov[1] = bv[1] and ov[2] > bv[2]) then bv := ov; o := d; end if;
    end loop;
    nb := coalesce((select jsonb_agg(v order by v::int) from jsonb_array_elements(st) v where v <> 'null'::jsonb and v::int <> 10), '[]');
    g := g || jsonb_build_object(i::text, jsonb_build_object('ring', greatest(abs(q), abs(r), abs(q + r)), 'out', o, 's', st, 'nb', nb));
  end loop;
  return g;
end $f$;
select pg_temp.yh_share('public.world_bot_du_geo()');

create or replace function public.world_bot_du_nbg(g jsonb, c int) returns int[]
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select coalesce(array(select jsonb_array_elements_text(g -> c::text -> 'nb')::int), '{}') $f$;
select pg_temp.yh_share('public.world_bot_du_nbg(jsonb, int)');

create or replace function public.world_bot_du_ringg(g jsonb, c int) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select (g -> c::text ->> 'ring')::int $f$;
select pg_temp.yh_share('public.world_bot_du_ringg(jsonb, int)');

create or replace function public.world_bot_du_stepg(g jsonb, c int, d int) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select (g -> c::text -> 's' ->> (((d % 6) + 6) % 6))::int $f$;
select pg_temp.yh_share('public.world_bot_du_stepg(jsonb, int, int)');

create or replace function public.world_bot_du_open(g jsonb, b jsonb, c int) returns boolean
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$
  select c is not null and c <> 10 and g ? c::text and not (coalesce((b ->> 'gone')::boolean, false) and public.world_bot_du_ringg(g, c) = 2) and not (coalesce(b -> 'holes', '{}'::jsonb) ? c::text)
$f$;
select pg_temp.yh_share('public.world_bot_du_open(jsonb, jsonb, int)');

create or replace function public.world_bot_du_ddb(g jsonb, b jsonb, a int, t int) returns int
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare seen int[] := array[a]; fr int[] := array[a]; nx int[]; d int := 0; c int; z int;
begin
  if a is null or t is null then return 99; end if;
  while d < 20 loop
    if t = any (fr) then return d; end if;
    nx := '{}';
    foreach c in array fr loop foreach z in array public.world_bot_du_nbg(g, c) loop
      if not z = any (seen) and (z = t or public.world_bot_du_open(g, b, z)) then seen := seen || z; nx := nx || z; end if;
    end loop; end loop;
    exit when cardinality(nx) = 0;
    fr := nx; d := d + 1;
  end loop;
  return 99;
end $f$;
select pg_temp.yh_share('public.world_bot_du_ddb(jsonb, jsonb, int, int)');

create or replace function public.world_bot_du_push(g jsonb, b jsonb, c int, d int, n int) returns int
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare i int; nx int; dd int;
begin
  for i in 1 .. greatest(0, n) loop
    dd := coalesce(d, (g -> c::text ->> 'out')::int);
    nx := public.world_bot_du_stepg(g, c, dd);
    if nx = 10 then exit; end if;
    if nx is null or not public.world_bot_du_open(g, b, nx) then return null; end if;
    c := nx;
  end loop;
  return c;
end $f$;
select pg_temp.yh_share('public.world_bot_du_push(jsonb, jsonb, int, int, int)');

create or replace function public.world_bot_du_cell(g jsonb, b jsonb, rb jsonb, uid uuid, c int, brace boolean) returns jsonb
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare h jsonb; sc numeric := 0; cells int[]; p int; l int; br int := case when brace then 1 else 0 end;
begin
  if not public.world_bot_du_open(g, b, c) then return jsonb_build_object('s', -5000, 'p', c, 'fell', true); end if;
  if public.world_bot_du_ringg(g, c) = 1 then sc := sc + 2; end if;
  sc := sc - 3 * (6 - (select count(*) from unnest(public.world_bot_du_nbg(g, c)) z where public.world_bot_du_open(g, b, z)) - case when public.world_bot_du_ringg(g, c) = 2 then 3 else 0 end);
  p := c;
  for h in select e from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) with ordinality q(e, o) order by case e ->> 'k' when 'weight' then 2 when 'shave' then 3 else 1 end, o loop
    l := (h ->> 'left')::int;
    cells := case when h ->> 'k' in ('weight', 'boulder', 'slide') then array(select jsonb_array_elements_text(h -> 'cells')::int) else '{}'::int[] end;
    if h ->> 'k' = 'pull' then continue; end if;
    if l > 0 then
      if h ->> 'k' = 'fist' and (h ->> 't')::uuid = uid and public.world_bot_du_ringg(g, c) = 2 then sc := sc - 8 / l; end if;
      if h ->> 'k' = 'shave' and public.world_bot_du_ringg(g, c) = 2 then sc := sc - 300 / l; end if;
      if h ->> 'k' = 'weight' and c = any (cells) then sc := sc - 60 / l; end if;
      if h ->> 'k' in ('slide', 'boulder') and c = any (cells) and l <= 1 then sc := sc - 15; end if;
      continue;
    end if;
    if h ->> 'k' = 'fist' then
      continue when (h ->> 't')::uuid <> uid;
      sc := sc - case when brace then 5 else 20 end;
      p := public.world_bot_du_push(g, b, p, null, coalesce((rb -> 'fist' ->> 'push')::int, 1) - br);
    elsif h ->> 'k' = 'slide' and p = any (cells) then
      sc := sc - 30; p := public.world_bot_du_push(g, b, p, null, coalesce((rb -> 'slide' ->> 'push')::int, 1) - br);
    elsif h ->> 'k' = 'boulder' and p = any (cells) then
      sc := sc - 35; p := public.world_bot_du_push(g, b, p, (h ->> 'dir')::int, coalesce((rb -> 'boulder' ->> 'push')::int, 1) - br);
    elsif h ->> 'k' = 'tilt' then
      p := public.world_bot_du_push(g, b, p, (h ->> 'dir')::int, coalesce((rb -> 'final' ->> 'push')::int, 1) - br);
    elsif h ->> 'k' = 'weight' and p = any (cells) then p := null;
    elsif h ->> 'k' = 'shave' and public.world_bot_du_ringg(g, p) = 2 then p := null;
    end if;
    if p is null then return jsonb_build_object('s', -5000, 'p', c, 'fell', true); end if;
  end loop;
  return jsonb_build_object('s', sc, 'p', p);
end $f$;
select pg_temp.yh_share('public.world_bot_du_cell(jsonb, jsonb, jsonb, uuid, int, boolean)');

create or replace function public.world_bot_du_plan(p_fight uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; rb jsonb; x public.world_gw_members; pull jsonb; pc int; pl int; carriers uuid[] := '{}'; picker uuid; w int;
  c int; z int; tr jsonb; s numeric; o jsonb; opts jsonb := '{}'; ch jsonb := '{}'; g jsonb; dd int; pickers jsonb := '{}';
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.boss_id <> 'ttangul' or f.status <> 'fight' then return null; end if;
  rb := public.world_boss_fight_rules(p_fight) -> 'board';
  g := public.world_bot_du_geo();
  select e into pull from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'pull' and not coalesce((e ->> 'wm')::boolean, false) and public.world_bot_du_open(g, f.board, (e ->> 'c')::int) order by (e ->> 'left')::int, (e ->> 'c')::int limit 1;
  pc := (pull ->> 'c')::int; pl := (pull ->> 'left')::int;
  if pull is not null or (coalesce(f.mech -> 'mechs', '[]'::jsonb) ? 'pull' and not coalesce((f.board ->> 'gone')::boolean, false)) then
    carriers := array(select owner_id from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and bot is not null and pos is not null and coalesce(gval, 0) > 0 order by joined_at);
    while cardinality(carriers) + (select count(*) from jsonb_object_keys(pickers))::int < 2 loop
      select y.owner_id, (w2)::int into picker, w from public.world_gw_members y, jsonb_array_elements_text(coalesce(f.board -> 'wedges', '[]'::jsonb)) w2
        where y.fight_id = p_fight and y.out_rounds = 0 and y.bot is not null and y.pos is not null and y.pos <> (w2)::int and coalesce(y.gval, 0) = 0
          and not pickers ? y.owner_id::text and not exists (select 1 from jsonb_each_text(pickers) pk where pk.value = w2)
        order by public.world_bot_du_ddb(g, f.board, y.pos, (w2)::int) + case when pc is not null then public.world_bot_du_ddb(g, f.board, (w2)::int, pc) else 0 end
          + case when y.job_key in ('artificer', 'bloodknight') then 1 else 0 end, y.joined_at, (w2)::int limit 1;
      exit when picker is null;
      pickers := pickers || jsonb_build_object(picker::text, w);
      picker := null; w := null;
    end loop;
  end if;
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and bot is not null and pos is not null order by joined_at loop
    o := '[]';
    foreach c in array array[x.pos] || public.world_bot_du_nbg(g, x.pos) loop
      for z in 0 .. 1 loop
        tr := public.world_bot_du_cell(g, f.board, rb, x.owner_id, c, z = 1);
        s := (tr ->> 's')::numeric - case when z = 1 then 6 else 0 end - case when c = x.pos then 0 else 0.5 end;
        if x.owner_id = any (carriers) and pc is not null then
          if pl = 0 then s := s + case when c = pc and z = 0 then 400 else 0 end;
          else dd := least(8, public.world_bot_du_ddb(g, f.board, coalesce((tr ->> 'p')::int, c), pc)); s := s - 60 * greatest(0, dd - greatest(0, pl - 1)) - 35 * dd; end if;
        elsif pickers ? x.owner_id::text then
          w := (pickers ->> x.owner_id::text)::int;
          s := s + case when c = w and c <> x.pos then 250 else -40 * least(8, public.world_bot_du_ddb(g, f.board, c, w)) end;
        end if;
        o := o || jsonb_build_array(tr || jsonb_build_object('s', s, 'c', c, 'br', z = 1));
      end loop;
    end loop;
    opts := opts || jsonb_build_object(x.owner_id::text, o);
    ch := ch || jsonb_build_object(x.owner_id::text, (select e from jsonb_array_elements(o) e order by (e ->> 's')::numeric desc, (e ->> 'c')::int = x.pos desc limit 1));
  end loop;
  return jsonb_build_object('round', f.round, 'pc', pc, 'pl', pl, 'carriers', to_jsonb(carriers), 'pickers', pickers, 'opts', opts, 'ch', ch);
end $f$;
select pg_temp.yh_share('public.world_bot_du_plan(uuid)');

create or replace function public.world_bot_mech_ttangul(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; pl jsonb; o jsonb; opt jsonb; stay jsonb; alt jsonb; best int; br boolean;
  pc int; carrier boolean; aoe boolean; act jsonb; miss jsonb; mv jsonb; gap numeric;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.boss_id <> 'ttangul' or f.status <> 'fight' then return null; end if;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found or me.out_rounds > 0 or me.pos is null then return null; end if;
  pl := public.world_bot_du_plan(p_fight);
  o := pl -> 'ch' -> p_uid::text;
  if o is null then return null; end if;
  opt := pl -> 'opts' -> p_uid::text;
  best := (o ->> 'c')::int; br := coalesce((o ->> 'br')::boolean, false);
  pc := (pl ->> 'pc')::int;
  carrier := coalesce(pl -> 'carriers' @> to_jsonb(p_uid::text), false);
  aoe := coalesce((f.mech ->> 'aoe')::boolean, false);
  mv := case when best is distinct from me.pos then jsonb_build_object('m', best) else '{}'::jsonb end;
  select e into stay from jsonb_array_elements(opt) e where (e ->> 'c')::int = me.pos and not (e ->> 'br')::boolean limit 1;
  if carrier and (pl ->> 'pl')::int = 0 and best = pc and not br and coalesce(me.gval, 0) > 0 then
    act := jsonb_build_object('a', 'stop') || mv;
    miss := case when best is distinct from me.pos and coalesce((stay ->> 's')::numeric, -9999) > -4000 then jsonb_build_object('a', 'stop') else jsonb_build_object('a', 'attack') || mv end;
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
select pg_temp.yh_share('public.world_bot_mech_ttangul(uuid, uuid)');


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
    update public.world_tourney_entries set members = array[a, bu], names = array[na, split_part(nb, ' ', -1) || ' (봇)'] where entry_id = ea;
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

select pg_temp.yh_fix('world_scene_folks', array[
  $q$    if nm is null then continue; end if;$q$,
  $q$    if nm is null and r ? 'bot' then
      total := total + 1;
      if jsonb_array_length(res) < cap then
        res := res || jsonb_build_array(r - 'bot' || jsonb_build_object('id', pid, 'name', split_part(r -> 'bot' ->> 'name', ' ', -1), 'job', r -> 'bot' ->> 'job', 'look', '{}'::jsonb, 'pet', null, 'me', false, 'bot', true));
      end if;
      continue;
    end if;
    if nm is null then continue; end if;$q$]);

select pg_temp.yh_fix('world_tourney_view', array[
  $q$jsonb_build_object('id', z.u, 'role', 'fighter', 'side', z.s)$q$,
  $q$jsonb_build_object('id', z.u, 'role', 'fighter', 'side', z.s) || case when coalesce(t.bots, '{}'::jsonb) ? z.u::text then jsonb_build_object('bot', t.bots -> z.u::text) else '{}'::jsonb end$q$,
  $q$      || coalesce((select jsonb_agg(jsonb_build_object('id', x.owner_id)) from public.world_tourney_entrants x where x.t_id = p_t), '[]'::jsonb)));$q$,
  $q$      || coalesce((select jsonb_agg(jsonb_build_object('id', x.owner_id)) from public.world_tourney_entrants x where x.t_id = p_t), '[]'::jsonb)
      || coalesce((select jsonb_agg(jsonb_build_object('id', b.k, 'bot', b.v)) from jsonb_each(coalesce(t.bots, '{}'::jsonb)) b(k, v)), '[]'::jsonb)));$q$]);

select pg_temp.yh_setjson('public.world_boss_rules()'::regprocedure, (
  select jsonb_object_agg(k, case when k in ('gwiheo', 'mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul') then v || '{"hard_min": 2}'::jsonb else v end)
  from jsonb_each(public.world_boss_rules()) e(k, v)));

alter table public.world_title_catalog add column if not exists retired boolean not null default false;
update public.world_title_catalog set retired = true where title_key in ('gw_solo', 'mk_solo', 'gg_solo', 'by_solo');

select pg_temp.yh_fix('world_title_snapshot', array[
$q$  where tc.active and (coalesce(tc.category, '') not in ('운영', '레거시') or ct.owner_id is not null);$q$,
$q$  where tc.active and ((coalesce(tc.category, '') not in ('운영', '레거시') and not tc.retired) or ct.owner_id is not null);$q$]);

select pg_temp.yh_fix('world_inventory_snapshot', array[
  $o$'tl',(select t.line from public.world_tool_lines t where t.item_id = world_item_catalog.item_id limit 1)))$o$,
  $n$'tl',(select t.line from public.world_tool_lines t where t.item_id = world_item_catalog.item_id limit 1),'sg',(select public.world_item_mat_groups()) ->> coalesce(base_item_id, item_id)))$n$
]);

create or replace function public.world_item_mat_groups() returns jsonb
 language sql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
  with f as (select fish_id id from public.world_fish_species union select 'fish_fillet'),
  g as (select distinct unnest(loot_items) id from public.world_gathering_spots),
  d as (select distinct jsonb_object_keys(drops) id from public.world_region_monsters where drops is not null union select unnest(array['seal_shard', 'neol_drop']))
  select coalesce(jsonb_object_agg(i.item_id, case
    when i.item_id in (select id from f) then 'fish'
    when i.item_id like 'fd\_%' or i.item_id like 'mt\_%' then 'food'
    when i.item_id like 'mz\_%' or i.item_id in (select id from g) then 'gather'
    when i.item_id in (select id from d) then 'loot'
    else 'etc' end), '{}'::jsonb)
  from public.world_item_catalog i where i.category = 'material' and i.base_item_id is null
$f$;
select pg_temp.yh_share('public.world_item_mat_groups()');
grant execute on function public.world_item_mat_groups() to authenticated;

create or replace function public.world_region_finds(p_region text) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := auth.uid(); p int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if not exists (select 1 from public.world_map_regions r where r.region_id = p_region) then return null; end if;
  if not public.world_region_open(uid, p_region) then return jsonb_build_object('open', false); end if;
  p := coalesce((public.world_field_survey(uid, p_region) ->> 'pct')::int, 0);
  return jsonb_build_object('open', true, 'pct', p,
    'gather', (select coalesce(jsonb_agg(distinct li), '[]'::jsonb) from public.world_gathering_spots gs join public.world_exploration_nodes gn on gn.node_id = gs.node_id join public.world_gathering_discoveries d on d.spot_id = gs.spot_id and d.owner_id = uid, unnest(gs.loot_items) li where gn.region_id = p_region and gs.active),
    'drops', case when p >= 70 then (select coalesce(jsonb_agg(distinct dd.key), '[]'::jsonb) from public.world_region_monsters dm, jsonb_each(coalesce(dm.drops, '{}'::jsonb)) dd where dm.region_id = p_region and dm.role <> 'raider') end,
    'rare', case when p >= 100 then (select coalesce(jsonb_agg(si), '[]'::jsonb) from public.world_region_profiles rp, unnest(rp.signature_items) si where rp.region_id = p_region and si not in ('courier_token', 'spirit_compass')) end,
    'fish', (select coalesce(jsonb_agg(jsonb_build_object('name', g.ground_name, 'fish', (select coalesce(jsonb_agg(s.fish_id order by s.sort), '[]'::jsonb) from public.world_fish_species s join public.world_fish_log l on l.fish_id = s.fish_id and l.owner_id = uid
        where s.active and s.habitat = g.habitat and (s.grounds is null or cardinality(s.grounds) = 0 or g.region_id = any(s.grounds)))) order by g.ground_name), '[]'::jsonb) from public.world_fish_grounds g where g.region_id = p_region),
    'meisho', (select coalesce(jsonb_agg(m.meisho_name order by m.sort), '[]'::jsonb) from public.world_meisho m join public.world_meisho_finds f on f.meisho_id = m.meisho_id and f.owner_id = uid where m.region_id = p_region and m.active));
end $f$;
revoke all on function public.world_region_finds(text) from public, anon;
grant execute on function public.world_region_finds(text) to authenticated;

create or replace function public.world_sp_name_of(p_uid uuid) returns text
 language sql stable security definer set search_path to 'pg_catalog', 'public'
as $f$ select public.world_sp_name((select i.equipment_traits ->> 'weapon_type' from public.world_character_equipment ce join public.world_item_catalog i on i.item_id = ce.item_id where ce.owner_id = p_uid and ce.slot = 'weapon' limit 1)) $f$;
revoke all on function public.world_sp_name_of(uuid) from public, anon, authenticated;
grant execute on function public.world_sp_name_of(uuid) to fn_owner_social, fn_owner_field;

create or replace function public.world_sp_of(p_uid uuid) returns jsonb
 language sql stable security definer set search_path to 'pg_catalog', 'public'
as $f$ select jsonb_build_object('n', c.spiritual_power, 'name', public.world_sp_name_of(p_uid)) from public.world_characters c where c.owner_id = p_uid $f$;
revoke all on function public.world_sp_of(uuid) from public, anon, authenticated;
grant execute on function public.world_sp_of(uuid) to fn_owner_social;

select pg_temp.yh_fix('world_party_overview', array[
  $o$'mental', c.mental$o$,
  $n$'mental', c.mental, 'sp', public.world_sp_of(c.owner_id)$n$
]);

select pg_temp.yh_fix('world_party_use_item', array[
  $o$hp int := 0; mn int := 0; er int := 0;$o$,
  $n$hp int := 0; mn int := 0; er int := 0; sp int := 0; spn text;$n$,
  $o$'purify_water', 'calm_brew') then
    raise exception '동료에게 쓸 수 있는 것은 약과 부적입니다.'; end if;$o$,
  $n$'purify_water', 'calm_brew', 'spirit_tea', 'clear_spirit_pill', 'spirit_qi_pill', 'moonlight_essence', 'heavenly_dew') then
    raise exception '동료에게 쓸 수 있는 것은 약·부적과 영력 회복약입니다.'; end if;
  sp := coalesce((public.world_item_fx(public.world_item_base(p_item_id)) ->> 'sp')::int, 0);
  sp := ceil(sp * (case when p_item_id like '%\_hq' then 1.15 else 1 end))::int;
  spn := public.world_sp_name_of(p_target);$n$,
  $o$and (er = 0 or coalesce(t.erosion, 0) <= 0) then raise exception$o$,
  $n$and (er = 0 or coalesce(t.erosion, 0) <= 0) and (sp = 0 or coalesce(t.spiritual_power, 0) >= 100) then raise exception$n$,
  $o$er := least(er, coalesce(t.erosion, 0));$o$,
  $n$er := least(er, coalesce(t.erosion, 0)); sp := greatest(0, least(sp, 100 - coalesce(t.spiritual_power, 0)));$n$,
  $o$update public.world_characters set health = health + hp, mental = mental + mn, erosion = ne,$o$,
  $n$update public.world_characters set health = health + hp, mental = mental + mn, spiritual_power = coalesce(spiritual_power, 0) + sp, erosion = ne,$n$,
  $o$|| case when er > 0 then ' 침식 -' || er else '' end$o$,
  $n$|| case when sp > 0 then ' ' || spn || ' +' || sp else '' end || case when er > 0 then ' 침식 -' || er else '' end$n$
]);

select pg_temp.yh_fix('world_item_sources_all(text)', array[
  $o$       t as (select distinct r.region_name$o$,
  $n$       sp as (select r.region_name, n.node_name, s.spot_name, (hp.d -> r.region_name ->> 1)::float8 as c, s.min_level
               from public.world_gathering_spots s join public.world_exploration_nodes n on n.node_id = s.node_id
               join public.world_map_regions r on r.region_id = n.region_id
               join public.world_gathering_discoveries gd on gd.spot_id = s.spot_id and gd.owner_id = public.fn_owner_auth_uid(), hp
              where s.active and p_item = any (s.loot_items) and public.world_source_region_ok('gather', r.is_safe_zone, r.active)),
       t as (select distinct r.region_name$n$,
  $o$  select jsonb_build_object($o$,
  $n$  select jsonb_build_object(
    'spots', (select coalesce(jsonb_agg(jsonb_build_object('r', region_name, 'k', k, 'list', list) order by c nulls last, lv, region_name), '[]')
                from (select region_name, min(c) c, min(min_level) lv, count(*) k,
                             (select jsonb_agg(z.o) from (select jsonb_build_object('n', y.node_name, 's', y.spot_name) o from sp y where y.region_name = sp.region_name order by y.min_level, y.node_name, y.spot_name limit 3) z) list
                        from sp group by region_name order by min(c) nulls last, min(min_level), region_name limit 10) x),
    'spots_n', (select count(*) from sp),$n$
]);

select pg_temp.yh_fix('world_item_sources(text)', array[
  $o$  return s;$o$,
  $n$  if jsonb_array_length(coalesce(s -> 'spots', '[]'::jsonb)) > 0 then s := jsonb_set(s, array['spots'], jsonb_build_array(jsonb_set(s -> 'spots' -> 0, array['list'], jsonb_build_array(s -> 'spots' -> 0 -> 'list' -> 0)))); end if;
  return s;$n$
]);

update public.world_quest_steps
   set lines = replace(lines::text, '이 고찰에 와서 나한테 울었네.', '이 고찰에 와서 나를 붙잡고 울었네.')::jsonb
 where quest_id = 'mde_unbi_1' and step = 4 and lines::text like '%이 고찰에 와서 나한테 울었네.%';

select pg_temp.yh_fix('world_garden_act(text,integer,text,uuid,text)', array[
  $o$return jsonb_build_object('ok', true, 'content', '훠이! 까마귀가 날아갔습니다.');$o$,
  $n$return jsonb_build_object('ok', true, 'content', '훠이! 까마귀가 날아갔습니다.', 'view', public.world_garden_view(p_owner));$n$,
  $o$return jsonb_build_object('ok', true, 'content', msg, 'got', case when p_act = 'harvest' then got end, 'from_storage', fs);$o$,
  $n$return jsonb_build_object('ok', true, 'content', msg, 'got', case when p_act = 'harvest' then got end, 'from_storage', fs, 'view', public.world_garden_view(p_owner));$n$]);

select pg_temp.yh_fix('world_trade_offer_buy(uuid,integer)', array[
  $o$item public.world_item_catalog%rowtype;$o$,
  $n$item public.world_item_catalog%rowtype; nid uuid;$n$,
  $o$values(s.seller_id,s.item_id,s.quantity-q,s.unit_price,'open',s.created_at,s.expires_at);$o$,
  $n$values(s.seller_id,s.item_id,s.quantity-q,s.unit_price,'open',s.created_at,s.expires_at) returning offer_id into nid;$n$,
  $o$'left',s.quantity-q);$o$,
  $n$'left',s.quantity-q,'offer_id',nid);$n$
]);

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

create or replace function public.world_events_keep_from(p_owner uuid) returns timestamptz
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_events_keep_rules();
begin
  return greatest(now() - make_interval(days => (r ->> 'max_days')::int),
    least(now() - make_interval(days => (r ->> 'days')::int),
          coalesce((select min(q.step_started_at) from public.world_quest_progress q where q.owner_id = p_owner and q.done_at is null), 'infinity'),
          coalesce((select max(q.done_at) from public.world_quest_progress q where q.owner_id = p_owner), 'infinity'),
          coalesce((select min(x.step_started_at) from public.world_quest_replays x where x.owner_id = p_owner), 'infinity'),
          coalesce((select min(f.step_started_at) from public.world_faction_progress f where f.owner_id = p_owner and (f.join_done_at is null or f.rank < 5)), 'infinity')));
end $f$;
revoke all on function public.world_events_keep_from(uuid) from public, anon, authenticated;

create or replace function public.world_events_trim() returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_events_keep_rules(); d interval := make_interval(days => (public.world_events_keep_rules() ->> 'days')::int);
  n int; g int; rl int; j int;
begin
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
  return jsonb_build_object('events', n, 'gw_log', g, 'raid_log', rl, 'journals', j);
end $f$;
revoke all on function public.world_events_trim() from public, anon, authenticated;

select pg_temp.yh_fix('world_housekeeping()', array[
  $o$  return jsonb_build_object('notifications', a, 'chat', b, 'circle', m, 'party', p, 'ledger', c, 'trails', t);$o$,
  $n$  return jsonb_build_object('notifications', a, 'chat', b, 'circle', m, 'party', p, 'ledger', c, 'trails', t, 'trim', public.world_events_trim());$n$
]);

update public.world_patch_notes set body = body || $pn$

## 4.1 · 함께 서는 이들
- [깊은 판] 귀허의 주인·먹그림자·값귀·백야·도해수·땅울이의 깊은 판은 이제 둘 이상이 함께 섭니다. 혼자라면 대기실의 「동료 봇과 함께 서기」에서 동료 봇 셋을 데리고 넷이서 섭니다. 내 직업을 넣어 방패 1·치유 1·공격 2가 되도록 남은 자리의 동료를 역할마다 고릅니다. 이야기판은 지금처럼 혼자서도 섭니다.
- [동료 봇] 본편에서 만난 열 사람이 직업마다 한 명씩 함께 섭니다 — 북령 호송대장 여운비(호위 무사)·수향 잠수꾼 청파(월궁 사수)·적월 무녀 단비(퇴마관)·정청 서기관 연서희(의무관)·묵창 출납 서리 희수(봉인술사)·흑련 거둠꾼 월하(암영 검객)·반요촌 길잡이 여울(조련사)·남명 정찰대장 갈매(혈기사)·정청 감찰관 한설(여명 창객)·천명 관측관 서하람(진법가).
- [동료 봇] 봇은 조사원들이 실제로 싸워 온 모습대로 공격·버티기·협동 기술·회복품을 고르고, 수법도 대부분 제대로 처리하지만 가끔은 사람처럼 놓칩니다. 넷이 사람끼리 설 때보다 조금 더 어렵습니다.
- [동료 봇] 봇의 레벨은 데려간 조사원과 같고, 그 레벨에서 갖출 수 있는 그 직업 장비 한 벌의 능력으로 싸웁니다. 봇도 노림을 받고 쓰러지며, 회복품은 한 싸움에 둘까지 씁니다.
- [동료 봇] 봇은 보상·기여도를 받지 않습니다. 처치 인정과 보상은 사람끼리 깬 것과 같습니다. 무용담에는 데려갈 수 없습니다.
- [칭호] 깊은 판을 혼자 깨는 칭호(귀허·먹그림자·값귀·백야)는 이미 얻은 분은 그대로 갖고, 새로 얻을 수는 없습니다. 아직 얻지 않은 분의 칭호 목록에서는 빠집니다.
- [비무] 팀전은 이제 혼자 신청합니다. 경기 직전에 그날 나서는 사람끼리 무작위로 두 사람씩 짝을 짓고, 사람이 홀수면 남은 한 사람은 그 회차 참가자 평균 능력의 동료 봇과 짝이 됩니다. 같은 파티끼리 함께 신청하는 길은 없어졌습니다.
- [가방] 소모품에 「기운」 칩(전투·발견·버팀·이동·회복)을 더했습니다. 음식·비약이 주는 기운의 효과 갈래로 거릅니다.
- [가방] 재료에 「갈래」 칩(어류·식재료·채집·전리품·기타)을 더했습니다. 창고에서도 재료를 같은 갈래로 나눠 봅니다.
- [지도] 지역을 누르면 그곳에서 내가 알아낸 것이 보입니다 — 찾은 채집터에서 나오는 재료, 낚시터마다 거기서 낚아 본 물고기, 답사도 70%부터 토벌 전리품, 100%면 특산물, 찾은 명소. 재료 이름을 누르면 물품 정보가 열립니다.
- [파티] 「돌보기」로 동료에게 영력 회복약(영초 차·청령단·영기환·월광 정수·천령 감로)도 쓸 수 있습니다. 의무관이 써도 영력·기력 회복량은 그대로입니다. 현장 파티 칸에 동료의 영력·기력도 보입니다.
- [물품 정보] 「얻는 곳」 맨 위에 내가 찾은 채집터 가운데 가장 가까운 곳이 지역 이름과 「답사 지점 › 채집터」로 보입니다. 「외 n곳」을 누르면 찾은 채집터를 지역마다 모아 보여 줍니다.
- [대화] 퀘스트·세력 대사 창은 이제 「이전」·「다음」 단추로 넘깁니다(키보드 ← → 도 됨). 글 칸을 잘못 눌러 줄을 놓치는 일이 없습니다.
- [이야기] 명등기 일부 장면의 대사를 다듬었습니다.
- [화면] 휴대폰에서 상단 상태바를 펼친 동안 뒤 화면이 같이 스크롤되거나, 펼칠 때 화면이 아래로 밀리던 것을 고쳤습니다.
- [별채] 곳간에서 꺼내기·넣기·버리기를 해도 목록이 맨 위로 올라가지 않습니다.
- [화면] 현장에서 전투를 마치고 돌아올 때 화면이 위쪽에 머물렀다가 내려가던 것, 돌아온 뒤 위로 올리면 원래 자리로 끌려 내려가던 것을 고쳤습니다.
- [화면] 창고·대장간·거래소·마구간·별채(동무·수조·곳간·도안·그림첩·초상)·뒤뜰 밭·항구·세력 비고·권역 인연·서신·등불 편지·무용담 교환에서 한 줄을 처리할 때 창 전체를 다시 불러오지 않고 그 줄만 바뀝니다. 깜빡임과 목록이 맨 위로 올라가던 일이 줄고, 적어 둔 수량도 그대로 남습니다.
- [화면] 현장에서 다른 조사원이 오가거나 동료 상태가 바뀔 때 현장 전체를 다시 그리지 않고 「여기 있는 이들」·파티 칸만 바뀝니다.
- [채팅] 채팅 연결 일부가 끊겼을 때 끊긴 채널만 다시 읽어, 서버에 가는 요청을 줄였습니다.
- [칭호] 칭호 창이 더 빨리 열리고, 행동할 때마다 하던 칭호 판정도 가벼워졌습니다. 칭호 진행 숫자와 얻는 조건은 그대로입니다.
- [서버] 오래된 행동 기록을 정리하도록 바꿨습니다. 칭호·도감·동무 무늬·첫 걸음 진행은 따로 셈을 남겨 그대로이고, 진행 중인 퀘스트 셈도 그대로입니다.
- [서버] 접속할 때나 화면을 바꿀 때 한꺼번에 몰려 나가던 요청을 차례로 나눠 보내, 사람이 많이 들어올 때도 서버가 덜 붐비게 했습니다.
- [서버] 점검이 끝날 때 점검 화면에서 기다리던 분들이 한꺼번에 들어오지 않도록, 1분 안에서 차례로 들어오게 했습니다.$pn$
 where note_id = '4.0.0' and position($pk$## 4.1 · 함께 서는 이들$pk$ in body) = 0;
delete from public.world_patch_notes where note_id = '4.1.0';

update public.world_patch_notes set body = replace(replace(replace(replace(body, $na0$제2부의 첫 이야기에 함께해 주셔서 고맙습니다.$na0$, $nb0$제2부의 첫 이야기를 소개합니다.$nb0$), $na1$장신구와 생활 도구가 들어옵니다.$na1$, $nb1$장신구와 생활 도구가 들어왔습니다.$nb1$), $na2$건넛누리 물가에 떠오릅니다($na2$, $nb2$건넛누리 물가에 떠오르기 시작했습니다($nb2$), $na3$
· 건넛누리 보조 퀘스트 쉰여덟 편$na3$, $nb3$
· **동료 봇** — 깊은 판은 이제 둘 이상이 함께 섭니다. 혼자라면 대기실에서 본편에서 만난 인물 셋을 동료 봇으로 데리고 넷이서 설 수 있습니다.
· 건넛누리 보조 퀘스트 쉰여덟 편$nb3$)
 where note_id = '0.0.0' and position($ng$바다 건너 새 땅의 문이 열렸습니다$ng$ in body) > 0 and position($nh$**동료 봇**$nh$ in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261202100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
