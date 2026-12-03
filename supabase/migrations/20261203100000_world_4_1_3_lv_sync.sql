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

create or replace function public.world_lv_sync_rules() returns jsonb language sql immutable as $f$
  select jsonb_build_object('final_lv', 30, 'modes', jsonb_build_array('hard', 'ultimate'), 'ref', '{"30":{"analyst":228,"artificer":150,"bloodknight":172,"exorcist":212,"formation":157,"medic":160,"scout":199,"sealmaster":198,"spearman":213,"tamer":205},"38":{"analyst":311,"artificer":204,"bloodknight":228,"exorcist":282,"formation":206,"medic":213,"scout":269,"sealmaster":267,"spearman":288,"tamer":317},"44":{"analyst":378,"artificer":246,"bloodknight":276,"exorcist":342,"formation":250,"medic":259,"scout":327,"sealmaster":325,"spearman":350,"tamer":388},"47":{"analyst":436,"artificer":275,"bloodknight":309,"exorcist":382,"formation":279,"medic":290,"scout":369,"sealmaster":375,"spearman":401,"tamer":437},"50":{"analyst":450,"artificer":284,"bloodknight":319,"exorcist":395,"formation":336,"medic":300,"scout":381,"sealmaster":388,"spearman":414,"tamer":451},"51":{"analyst":454,"artificer":286,"bloodknight":321,"exorcist":399,"formation":339,"medic":303,"scout":385,"sealmaster":391,"spearman":417,"tamer":456},"55":{"analyst":515,"artificer":318,"bloodknight":357,"exorcist":443,"formation":377,"medic":336,"scout":427,"sealmaster":441,"spearman":463,"tamer":507}}'::jsonb)
$f$;
grant execute on function public.world_lv_sync_rules() to anon, authenticated, service_role;

create or replace function public.world_lv_sync_lv(p_kind text, p_boss text, p_mode text) returns int
language sql stable security definer set search_path = pg_catalog, public as $f$
  select case
    when p_kind = 'final' then (public.world_lv_sync_rules() ->> 'final_lv')::int
    when p_kind = 'gw' and p_mode = 'ultimate' then coalesce((public.world_ultimate_rules() -> 'boards' -> p_boss ->> 'level')::int, (public.world_ultimate_rules() ->> 'level')::int)
    when p_kind = 'gw' and public.world_lv_sync_rules() -> 'modes' ? p_mode then (public.world_boss_rules() -> p_boss ->> 'lv')::int
  end
$f$;
select pg_temp.yh_share('public.world_lv_sync_lv(text, text, text)');

create or replace function public.world_lv_sync_ref(p_job text, p_lv int) returns numeric
language sql immutable as $f$
  select coalesce((r -> k ->> p_job)::numeric, 480)
    from (select public.world_lv_sync_rules() -> 'ref' r) x,
    lateral (select coalesce(max(kk::int) filter (where kk::int <= p_lv), min(kk::int))::text k from jsonb_object_keys(x.r) kk) y
$f$;
select pg_temp.yh_share('public.world_lv_sync_ref(text, integer)');

create or replace function public.world_lv_sync_hp(p_stats jsonb, p_job text, p_lv int) returns numeric
language sql immutable as $f$
  select case when p_lv is null or coalesce((p_stats ->> 'bot')::boolean, false) then v else least(v, public.world_lv_sync_ref(p_job, p_lv)) end
    from (select coalesce((p_stats ->> 'hp_atk')::numeric, (p_stats ->> 'attack')::numeric, 50) v) x
$f$;
select pg_temp.yh_share('public.world_lv_sync_hp(jsonb, text, integer)');

create or replace function public.world_lv_sync_stat(p_job text, p_stat text, p_val int, p_from int, p_to int) returns int
language sql immutable as $f$
  select least(b + floor(greatest(0, p_val - b) * greatest(0, p_to - 1)::numeric / greatest(1, p_from - 1))::int, greatest(b, public.world_stat_cap_of(p_job, p_stat, p_to)))
    from (select coalesce((public.world_job_base(p_job) ->> p_stat)::int, 5) b) x
$f$;
select pg_temp.yh_share('public.world_lv_sync_stat(text, text, integer, integer, integer)');

select pg_temp.yh_fixn('world_combat_stats(uuid,jsonb)', array[
  'g_def numeric; g_eva numeric;', 'lv int; g_def numeric; g_eva numeric;',
  ' s_agi := greatest(1, round(s_agi * (1 + public.world_status_self(p_owner, ''agility_pct'') / 100.0))::int);', '',
  's_spi := c.spirit_affinity + coalesce((p_delta ->> ''spirit_affinity'')::int, 0);',
  's_spi := c.spirit_affinity + coalesce((p_delta ->> ''spirit_affinity'')::int, 0);
  lv := c.level;
  IF (p_delta ->> ''lv_cap'') IS NOT NULL AND c.level > (p_delta ->> ''lv_cap'')::int THEN
    lv := (p_delta ->> ''lv_cap'')::int;
    s_str := public.world_lv_sync_stat(c.job_key, ''strength'', s_str, c.level, lv); s_agi := public.world_lv_sync_stat(c.job_key, ''agility'', s_agi, c.level, lv);
    s_vit := public.world_lv_sync_stat(c.job_key, ''vitality'', s_vit, c.level, lv); s_per := public.world_lv_sync_stat(c.job_key, ''perception'', s_per, c.level, lv);
    s_wil := public.world_lv_sync_stat(c.job_key, ''willpower'', s_wil, c.level, lv); s_spi := public.world_lv_sync_stat(c.job_key, ''spirit_affinity'', s_spi, c.level, lv);
  END IF;
  s_agi := greatest(1, round(s_agi * (1 + public.world_status_self(p_owner, ''agility_pct'') / 100.0))::int);',
  'c.level * 0.8', 'lv * 0.8',
  'c.level * 0.5', 'lv * 0.5'
], array[1, 1, 1, 3, 1]);

select pg_temp.yh_fixn('world_raid_stats', array[
  's := public.world_combat_stats(p_owner) ||',
  's := public.world_combat_stats(p_owner, case when nullif(current_setting(''yh.lv_cap'', true), '''') is not null then jsonb_build_object(''lv_cap'', current_setting(''yh.lv_cap'', true)::int) else ''{}''::jsonb end) ||',
  '''heal'', coalesce((s ->> ''heal_pct'')::numeric, 0))',
  '''heal'', coalesce((s ->> ''heal_pct'')::numeric, 0))
    || case when nullif(current_setting(''yh.lv_cap'', true), '''') is not null and (select level from public.world_characters where owner_id = p_owner) > current_setting(''yh.lv_cap'', true)::int
         then jsonb_build_object(''sync'', current_setting(''yh.lv_cap'', true)::int) else ''{}''::jsonb end'
], array[1, 1]);

create or replace function public.world_raid_stats_lv(p_owner uuid, p_lv int) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare o text := current_setting('yh.lv_cap', true); s jsonb;
begin
  perform set_config('yh.lv_cap', coalesce(p_lv::text, ''), true);
  s := public.world_raid_stats(p_owner);
  perform set_config('yh.lv_cap', coalesce(o, ''), true);
  return s;
end $f$;
select pg_temp.yh_share('public.world_raid_stats_lv(uuid, integer)');
select pg_temp.yh_own('public.world_raid_stats_lv(uuid, integer)', 'fn_owner_field');

select pg_temp.yh_fixn('world_gw_start', array[
  's := public.world_raid_stats(x.owner_id);', 's := public.world_raid_stats_lv(x.owner_id, public.world_lv_sync_lv(''gw'', f.boss_id, f.mode));',
  'sa := sa + coalesce((s ->> ''hp_atk'')::numeric, (s ->> ''attack'')::numeric, 50); n := n + 1;',
  'sa := sa + public.world_lv_sync_hp(s, (select job_key from public.world_characters where owner_id = x.owner_id), public.world_lv_sync_lv(''gw'', f.boss_id, f.mode)); n := n + 1;'
], array[1, 1]);

select pg_temp.yh_fixn('world_raid_final_start', array[
  'public.world_raid_stats(uid)', 'public.world_raid_stats_lv(uid, public.world_lv_sync_lv(''final'', null, null))'
], array[1]);

select pg_temp.yh_fixn('world_raid_join', array[
  'values (p_raid, uid, c.character_name, c.level, c.job_key, public.world_raid_stats(uid));',
  'values (p_raid, uid, c.character_name, c.level, c.job_key, public.world_raid_stats_lv(uid, public.world_lv_sync_lv(rd.kind, null, null)));'
], array[1]);

select pg_temp.yh_fixn('world_raid_action', array[
  'st := public.world_raid_stats(uid);', 'st := public.world_raid_stats_lv(uid, public.world_lv_sync_lv(rd.kind, null, null));'
], array[1]);

select pg_temp.yh_fixn('world_raid_begin_fight', array[
  'coalesce(sum(coalesce((stats ->> ''hp_atk'')::numeric, (stats ->> ''attack'')::numeric)), 0), coalesce(avg(coalesce((stats ->> ''hp_atk'')::numeric, (stats ->> ''attack'')::numeric)), 0)',
  'coalesce(sum(coalesce((stats ->> ''hp_atk'')::numeric, (stats ->> ''attack'')::numeric)), 0), coalesce(avg(public.world_lv_sync_hp(stats, job_key, public.world_lv_sync_lv(rd.kind, null, null))), 0)'
], array[1]);

select pg_temp.yh_fixn('world_raid_boss_base', array[
  'select avg(level), avg(coalesce((stats ->> ''attack'')::numeric, 50)) into al, aa from public.world_raid_members where raid_id = p_raid;',
  'select avg(least(level, public.world_lv_sync_lv(''final'', null, null))), avg(least(coalesce((stats ->> ''attack'')::numeric, 50), public.world_lv_sync_ref(job_key, public.world_lv_sync_lv(''final'', null, null)))) into al, aa from public.world_raid_members where raid_id = p_raid;'
], array[1]);

select pg_temp.yh_fixn('world_gw_snapshot', array[
  '''solo'', case when (select count(*) from public.world_gw_members x where x.fight_id = fid) = 1 then',
  '''sync'', me.stats -> ''sync'', ''solo'', case when (select count(*) from public.world_gw_members x where x.fight_id = fid) = 1 then'
], array[1]);

select pg_temp.yh_fixn('world_raid_snapshot_core', array[
  '''solo'', case when rd.kind = ''final'' and me.owner_id is not null',
  '''sync'', me.stats -> ''sync'', ''solo'', case when rd.kind = ''final'' and me.owner_id is not null'
], array[1]);

update public.world_patch_notes set body = body || $pn$
- [토벌] 「구중 봉주와의 결전」·깊은 판·무용담에 **레벨 조율**이 들어갑니다. 그 판의 입장 레벨보다 높으면 싸우는 동안 레벨로 받은 능력치만 입장 레벨에 맞춰 낮춥니다. 장비·강화·기술은 그대로 둡니다.
- [토벌] 결전과 깊은 판(귀허·먹그림자·값귀·백야)의 보스 체력은 참가자마다 「그 판 입장 레벨에 맞는 장비를 갖춘 정도」까지만 셉니다. 그보다 잘 갖춘 만큼 보스를 더 빨리 쓰러뜨립니다. 결전의 보스 공격도 같은 기준으로 셉니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
