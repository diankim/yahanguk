-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;
lock table public.world_app_meta, public.world_patch_notes, public.world_skill_catalog, public.world_exp_skill_def, public.world_skill_picks, public.world_ship_cabins, public.world_ships in access exclusive mode;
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

update public.world_skill_catalog set slot = 'a', description = '택일 기술(겨눔) · 싸움의 첫 공격은 허상·회피에 막히지 않는다' where skill_id = 'ranged_x13' and slot = 'extra';
update public.world_skill_catalog set slot = 'a', description = '택일 기술(겨눔) · 비금·천상 요괴에게 원거리 피해 +25%, 그 밖의 요괴에게 +8%' where skill_id = 'ranged_x30' and slot = 'extra';
update public.world_skill_catalog set description = '택일 기술(겨눔) · 적 체력이 70% 위면 원거리 피해 +30%(선제 저격)' where skill_id = 'ranged_c24a';
update public.world_skill_catalog set description = '택일 기술(연사) · 원거리 공격 때 20% 확률로 연사(두 번째 화살 피해 60%)' where skill_id = 'ranged_c24b';
update public.world_skill_catalog set description = '택일 기술(겨눔) · 원거리 공격이 결계·껍질을 무시하고 꿰뚫는다' where skill_id = 'ranged_c43a';
update public.world_skill_catalog set description = '택일 기술(연사) · 연사가 나가면 50% 확률로 세 번째 화살(피해 60%)' where skill_id = 'ranged_c43b';
update public.world_skill_catalog set slot = 'a', description = '택일 기술(사냥) · 싸움의 첫 공격 차례에 동무의 동작이 반드시 터진다' where skill_id = 'taming_x13' and slot = 'extra';
update public.world_skill_catalog set slot = 'a', description = '택일 기술(사냥) · 군충·은형 요괴에게 동무 피해 +25%, 그 밖의 요괴에게 +8%' where skill_id = 'taming_x30' and slot = 'extra';

insert into public.world_skill_catalog(skill_id, skill_name, category, description, passive_effect, unlock_rank, slot) values
  ('ranged_c13b', '잇는 시위', 'ranged', '택일 기술(연사) · 원거리 공격이 맞으면 25% 확률로 화살이 이어져 피해 40% 추가', '{}', 13, 'b'),
  ('ranged_c30b', '겹시위', 'ranged', '택일 기술(연사) · 원거리 공격 때 25% 확률로 한 번 더 쏜다(피해 70%)', '{}', 30, 'b'),
  ('taming_c13b', '곁 지키기', 'taming', '택일 기술(돌봄) · 싸움에서 처음 받는 공격을 동무가 막아서 피해 −30%', '{}', 13, 'b'),
  ('taming_c30b', '약초 물어 오기', 'taming', '택일 기술(돌봄) · 체력이 40 아래로 처음 떨어지면 동무가 약초를 물어 와 체력 +15(한 싸움 한 번)', '{}', 30, 'b')
on conflict (skill_id) do nothing;

insert into public.world_exp_skill_def(skill_id, atk, guard, heal, kind, txt) values
  ('ranged_c13b', 3, 0, 0, 'fight', '시위를 잇달아 당겨 화살을 잇습니다.'),
  ('ranged_c30b', 4, 0, 0, 'fight', '화살 두 대를 겹쳐 메겨 쏩니다.'),
  ('taming_c13b', 0, 3, 0, 'fight', '동무가 앞을 막아서 첫 공격을 받아 냅니다.'),
  ('taming_c30b', 0, 0, 1, 'camp', '동무가 약초를 물어 와 상처를 다스립니다.')
on conflict (skill_id) do nothing;

select pg_temp.yh_fixn('world_pet_partner_rules', array[
  '"x30_pct": 25,', '"x30_pct": 25, "x30_else": 8, "c13b_pct": 30, "c30b_hp": 40, "c30b_heal": 15,'
], array[1]);

select pg_temp.yh_fixn('world_battle_action', array[
  'IF style = ''ranged'' AND ''ranged_x30'' = ANY (sk) AND m.kind IN (''bird'', ''sky'') THEN mul := mul * 1.25; END IF;',
  'IF style = ''ranged'' AND ''ranged_x30'' = ANY (sk) THEN mul := mul * CASE WHEN m.kind IN (''bird'', ''sky'') THEN 1.25 ELSE 1.08 END; END IF;',
  '    -- 고유 효과: 치명타가 남기는 것',
  '    IF style = ''ranged'' AND dmg > 0 AND a.current_hp > 0 THEN
      IF ''ranged_c13b'' = ANY (sk) AND random() < 0.25 THEN extra := greatest(1, round(dmg * 0.4)); a.current_hp := greatest(0, a.current_hp - extra); ex_total := ex_total + extra; lines := lines || jsonb_build_array(''「잇는 시위」 화살이 이어져 '' || extra || '' 피해''); END IF;
      IF ''ranged_c30b'' = ANY (sk) AND random() < 0.25 AND a.current_hp > 0 THEN extra := greatest(1, round(dmg * 0.7)); a.current_hp := greatest(0, a.current_hp - extra); ex_total := ex_total + extra; lines := lines || jsonb_build_array(''「겹시위」 한 번 더 쏘았다: '' || extra || '' 피해''); END IF;
    END IF;
    -- 고유 효과: 치명타가 남기는 것',
  '        IF ''taming_x30'' = ANY (sk) THEN pet_x := pet_x * (1 + (pr ->> ''x30_pct'')::numeric / 100); END IF;
      END IF;',
  '      END IF;
      IF ''taming_x30'' = ANY (sk) THEN pet_x := pet_x * (1 + (CASE WHEN pr -> ''fav_kinds'' ? m.kind THEN pr ->> ''x30_pct'' ELSE pr ->> ''x30_else'' END)::numeric / 100); END IF;',
  'IF ''melee_c13b'' = ANY (sk) AND mdmg > 0',
  'IF pt IS NOT NULL AND ''taming_c13b'' = ANY (sk) AND mdmg > 0 AND NOT coalesce((v_pfx ->> ''pet_off'')::boolean, false) AND NOT coalesce((v_pfx ->> ''pguard'')::boolean, false) THEN mdmg := round(mdmg * (1 - (pr ->> ''c13b_pct'')::numeric / 100)); v_pfx := v_pfx || jsonb_build_object(''pguard'', true); lines := lines || jsonb_build_array(''「곁 지키기」 '' || (pt ->> ''name'') || ''이(가) 앞을 막아섰다.''); END IF;
        IF ''melee_c13b'' = ANY (sk) AND mdmg > 0',
  '|| '': '' || mdmg || '' 피해'' || CASE WHEN guarding THEN '' (막음)'' ELSE '''' END);',
  '|| '': '' || mdmg || '' 피해'' || CASE WHEN guarding THEN '' (막음)'' ELSE '''' END);
        IF pt IS NOT NULL AND ''taming_c30b'' = ANY (sk) AND hp > 0 AND hp < (pr ->> ''c30b_hp'')::int AND NOT coalesce((v_pfx ->> ''pet_off'')::boolean, false) AND NOT coalesce((v_pfx ->> ''pherb'')::boolean, false) THEN
          hp := least(100, hp + (pr ->> ''c30b_heal'')::int); v_pfx := v_pfx || jsonb_build_object(''pherb'', true); lines := lines || jsonb_build_array(''「약초 물어 오기」 '' || (pt ->> ''name'') || ''이(가) 약초를 물어 왔다. 체력 +'' || (pr ->> ''c30b_heal''));
        END IF;'
], array[1, 1, 1, 1, 1]);

update public.world_skill_picks pk set
  picks = pk.picks || (select coalesce(jsonb_object_agg(k, 'a'), '{}'::jsonb) from unnest(array['ranged:13', 'ranged:30', 'taming:13', 'taming:30']) k
    where coalesce((c.skill_progress -> split_part(k, ':', 1) ->> 'rank')::int, 1) >= split_part(k, ':', 2)::int and not pk.picks ? k),
  free_repick = array(select distinct x from unnest(pk.free_repick || array(select k from unnest(array['ranged:13', 'ranged:30', 'taming:13', 'taming:30']) k
    where coalesce((c.skill_progress -> split_part(k, ':', 1) ->> 'rank')::int, 1) >= split_part(k, ':', 2)::int)) x order by x),
  updated_at = now()
from public.world_characters c
where c.owner_id = pk.owner_id
  and (coalesce((c.skill_progress -> 'ranged' ->> 'rank')::int, 1) >= 13 or coalesce((c.skill_progress -> 'taming' ->> 'rank')::int, 1) >= 13);

insert into public.world_skill_picks(owner_id, picks, free_repick)
select c.owner_id,
  (select jsonb_object_agg(k, 'a') from unnest(array['ranged:13', 'ranged:30', 'taming:13', 'taming:30']) k
    where coalesce((c.skill_progress -> split_part(k, ':', 1) ->> 'rank')::int, 1) >= split_part(k, ':', 2)::int),
  array(select k from unnest(array['ranged:13', 'ranged:30', 'taming:13', 'taming:30']) k
    where coalesce((c.skill_progress -> split_part(k, ':', 1) ->> 'rank')::int, 1) >= split_part(k, ':', 2)::int order by k)
from public.world_characters c
where (coalesce((c.skill_progress -> 'ranged' ->> 'rank')::int, 1) >= 13 or coalesce((c.skill_progress -> 'taming' ->> 'rank')::int, 1) >= 13)
  and not exists (select 1 from public.world_skill_picks p where p.owner_id = c.owner_id);

update public.world_patch_notes set body = body || $pn$
- [기술] 월궁 사수(사격)와 조련사(조련)도 다른 직업처럼 13·24·30·43단계를 모두 택일로 고릅니다. 13·30단계에 원래 있던 기술은 ①(겨눔·사냥)로 남고, ②(연사·돌봄)가 새로 생깁니다 — 사격 「잇는 시위」·「겹시위」, 조련 「곁 지키기」·「약초 물어 오기」. 이미 그 단계에 닿은 조사원은 ①을 고른 것으로 두고, 한 번은 무료로 바꿀 수 있습니다.
- [기술] 「풍향 사격」은 비금·천상이 아닌 요괴에게도 원거리 피해 +8%, 「군충몰이」는 군충·은형이 아닌 요괴에게도 동무 피해 +8%를 더합니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203120000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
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

alter table public.world_ship_cabins add column if not exists gate text not null default 'party';
alter table public.world_ship_cabins drop constraint if exists world_ship_cabins_gate_check;
alter table public.world_ship_cabins add constraint world_ship_cabins_gate_check check (gate in ('open', 'friends', 'party', 'closed'));

create or replace function public.world_cabin_gate_of(p_owner uuid) returns text
language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select gate from public.world_ship_cabins where owner_id = p_owner), 'party')
$f$;
revoke all on function public.world_cabin_gate_of(uuid) from public, anon, authenticated;

create or replace function public.world_cabin_can_view(p_viewer uuid, p_owner uuid) returns boolean
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare s public.world_ships%rowtype; pa uuid; pb uuid; g text;
begin
  if p_viewer = p_owner then return true; end if;
  select * into s from public.world_ships where owner_id = p_owner;
  if not found then return false; end if;
  if exists (select 1 from public.world_trade_aboard a join public.world_trade_voyages v on v.voyage_id = a.voyage_id
              where a.owner_id = p_viewer and v.status in ('board', 'sail', 'raid') and s.ship_id = any (v.ships)) then return true; end if;
  if s.status <> 'docked' or public.world_trade_sailing(p_viewer) or public.world_trade_here(p_viewer) is distinct from s.port_id then return false; end if;
  if public.world_housing_blocked(p_viewer, p_owner) then return false; end if;
  g := public.world_cabin_gate_of(p_owner);
  if g = 'open' then return true; end if;
  if g = 'closed' then return false; end if;
  select party_id into pa from public.world_party_members where owner_id = p_viewer;
  select party_id into pb from public.world_party_members where owner_id = p_owner;
  if pa is not null and pa = pb then return true; end if;
  return g = 'friends' and public.world_housing_friends(p_viewer, p_owner);
end $f$;

create or replace function public.world_cabin_set_gate(p_gate text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare uid uuid := public.fn_owner_auth_uid();
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_gate not in ('open', 'friends', 'party', 'closed') then raise exception '알 수 없는 공개 설정입니다.'; end if;
  if not exists (select 1 from public.world_ships where owner_id = uid) then raise exception '아직 배가 없습니다.'; end if;
  insert into public.world_ship_cabins(owner_id, gate) values (uid, p_gate)
  on conflict (owner_id) do update set gate = excluded.gate, updated_at = now();
  return jsonb_build_object('ok', true, 'gate', p_gate);
end $f$;
revoke all on function public.world_cabin_set_gate(text) from public, anon;
grant execute on function public.world_cabin_set_gate(text) to authenticated, service_role;

select pg_temp.yh_fixn('world_cabin_view', array[
  '''role'', case when me then ''owner'' end,', '''role'', case when me then ''owner'' end, ''gate'', public.world_cabin_gate_of(own),',
  '남의 객실은 같은 파티원이 그 배가 대 있는 항구에 함께 있거나 그 배를 함께 타고 갈 때 구경할 수 있습니다.',
  '이 객실은 구경할 수 없습니다. 그 배가 대 있는 항구에 함께 있어야 하고, 선장이 정한 공개 범위(누구나·벗과 파티원·파티원만·닫음)에 들어야 합니다. 그 배를 함께 타고 가는 동안은 늘 들어갈 수 있습니다.'
], array[1, 1]);

create index if not exists idx_world_ships_docked on public.world_ships (port_id) where status = 'docked';

select pg_temp.yh_fixn('world_trade_view', array[
  '''seen'', seen_all, ''mates'', mates);',
  '''seen'', seen_all, ''mates'', mates,
    ''docked'', case when here is not null then (select coalesce(jsonb_agg(jsonb_build_object(''owner'', d.owner_id, ''captain'', d.captain, ''name'', d.name, ''tier'', d.tier, ''view'', d.vw, ''gate'', d.gate)
        order by d.vw desc, d.tier desc, d.updated_at desc), ''[]''::jsonb)
      from (select s.owner_id, ch.character_name as captain, s.name, s.tier, s.updated_at, public.world_cabin_gate_of(s.owner_id) as gate, public.world_cabin_can_view(uid, s.owner_id) and public.world_cabin_size(s.owner_id) > 0 as vw
              from public.world_ships s join public.world_characters ch on ch.owner_id = s.owner_id
             where s.port_id = here and s.status = ''docked'' and s.owner_id <> uid and not public.world_staff_hidden(s.owner_id)
             order by s.tier desc, s.updated_at desc limit 30) d) end);'
], array[1]);

update public.world_patch_notes set body = body || $pn$
- [교역선] 항구 화면에 「이 항구에 대 있는 배」가 생겼습니다. 같은 항구에 대 있는 다른 조사원의 배와 선장을 보고, 객실을 구경할 수 있습니다.
- [교역선] 배 객실의 공개 범위를 선장이 고릅니다 — 누구나 · 벗과 파티원 · 파티원만(처음 값) · 닫음. 그 배를 함께 타고 가는 동안은 공개 범위와 상관없이 들어갈 수 있습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203130000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
