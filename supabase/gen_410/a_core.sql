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

create or replace function public.world_bot_rules() returns jsonb language sql immutable set search_path to '' as $f$ select '@RULES@'::jsonb $f$;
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
