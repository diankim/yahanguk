begin;
-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

lock table public.world_expeditions, public.world_idle_activities, public.world_quest_steps, public.world_quest_label_cache, public.world_patch_notes, public.world_app_meta in access exclusive mode;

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

alter table public.world_expeditions drop constraint world_expeditions_minutes_check;
alter table public.world_expeditions add constraint world_expeditions_minutes_check check (minutes = any (array[15, 30, 60, 120, 240, 480]));
alter table public.world_idle_activities drop constraint world_idle_activities_duration_minutes_check;
alter table public.world_idle_activities add constraint world_idle_activities_duration_minutes_check check (duration_minutes = any (array[15, 30, 60, 240, 480]));

create or replace function public.world_expedition_xp_rules() returns jsonb language sql immutable set search_path to '' as $function$
  select jsonb_build_object('searches', 30, 'fight', 0.42, 'near', jsonb_build_object('15', 0.85, '30', 0.85, '60', 0.85, '120', 0.85, '240', 0.8, '480', 0.7),
    'full', jsonb_build_object('120', 0.2, '240', 0.3, '480', 0.4),
    'minutes', jsonb_build_array(15, 30, 60, 120, 240, 480),
    'rounds', jsonb_build_object('15', 2, '30', 3, '60', 6, '120', 10, '240', 16, '480', 24))
$function$;

create or replace function public.world_idle_rules() returns jsonb language sql immutable as $function$
  select jsonb_build_object('xp_pct', jsonb_build_object('training', 10, 'research', 8, 'maintenance', 7, 'rest', 2.5), 'skill_h', 20, 'rest_h', 10,
    'minutes', jsonb_build_array(15, 30, 60, 240, 480))
$function$;

create or replace function public.world_expedition_rounds(p_minutes integer) returns integer language sql immutable set search_path to '' as $function$
  select coalesce((public.world_expedition_xp_rules() -> 'rounds' ->> p_minutes::text)::int, 24)
$function$;
revoke all on function public.world_expedition_rounds(integer) from public, anon, authenticated;

do $$
declare r record;
begin
  for r in select p.oid::regprocedure::text sig, (select rolname from pg_roles where oid = p.proowner) own from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.proname in ('world_expedition_settle', 'world_expedition_complete', 'world_expedition_progress', 'world_expedition_start', 'world_party_expedition_propose', 'world_start_idle_activity')
      and (select rolname from pg_roles where oid = p.proowner) <> 'postgres'
  loop
    execute format('grant execute on function public.world_expedition_rounds(integer) to %I', r.own);
    execute format('grant execute on function public.world_expedition_xp_rules() to %I', r.own);
    execute format('grant execute on function public.world_idle_rules() to %I', r.own);
  end loop;
end $$;

select pg_temp.yh_fix('world_expedition_settle', array[
  $a$total := case e.minutes when 30 then 3 when 60 then 6 when 120 then 10 when 240 then 16 else 24 end;$a$,
  $a$total := public.world_expedition_rounds(e.minutes);$a$]);

select pg_temp.yh_fix('world_expedition_complete', array[
  $a$total_rounds := case e.minutes when 30 then 3 when 60 then 6 when 120 then 10 when 240 then 16 else 24 end;$a$,
  $a$total_rounds := public.world_expedition_rounds(e.minutes);$a$]);

select pg_temp.yh_fix('world_expedition_progress', array[
  $a$'rounds_done', greatest(0, least(case x.minutes when 30 then 3 when 60 then 6 when 120 then 10 when 240 then 16 else 24 end,$a$,
  $a$'rounds_done', greatest(0, least(public.world_expedition_rounds(x.minutes),$a$,
  $a$floor((case x.minutes when 30 then 3 when 60 then 6 when 120 then 10 when 240 then 16 else 24 end) * extract$a$,
  $a$floor(public.world_expedition_rounds(x.minutes) * extract$a$,
  $a$'total_rounds', case x.minutes when 30 then 3 when 60 then 6 when 120 then 10 when 240 then 16 else 24 end, 'ends_at'$a$,
  $a$'total_rounds', public.world_expedition_rounds(x.minutes), 'ends_at'$a$,
  $a$total := case e.minutes when 30 then 3 when 60 then 6 when 120 then 10 when 240 then 16 else 24 end;$a$,
  $a$total := public.world_expedition_rounds(e.minutes);$a$]);

select pg_temp.yh_fix('world_expedition_start(uuid,integer,text)', array[
  $a$IF p_minutes IS NULL OR p_minutes NOT IN (30, 60, 120, 240, 480) THEN$a$,
  $a$IF p_minutes IS NULL OR NOT (public.world_expedition_xp_rules() -> 'minutes') @> to_jsonb(p_minutes) THEN$a$]);

select pg_temp.yh_fix('world_party_expedition_propose(uuid,integer,text)', array[
  $a$if p_minutes is null or p_minutes not in (30, 60, 120, 240, 480) then$a$,
  $a$if p_minutes is null or not (public.world_expedition_xp_rules() -> 'minutes') @> to_jsonb(p_minutes) then$a$]);

create or replace function public.world_idle_xp(p_level integer, p_activity text, p_hours numeric) returns integer language sql stable set search_path to '' as $function$
  select case when p_level >= public.world_level_cap() then 0 else floor(p_hours * public.world_expedition_base_xp(p_level, 60)
    * coalesce((public.world_idle_rules() -> 'xp_pct' ->> p_activity)::numeric, (public.world_idle_rules() -> 'xp_pct' ->> 'rest')::numeric) / 100)::int end
$function$;
revoke all on function public.world_idle_xp(integer, text, numeric) from public, anon, authenticated;

create or replace function public.world_idle_gain(p_activity text, p_hours numeric) returns integer language sql immutable set search_path to '' as $function$
  select floor(p_hours * (public.world_idle_rules() ->> case when p_activity = 'rest' then 'rest_h' else 'skill_h' end)::numeric)::int
$function$;
revoke all on function public.world_idle_gain(text, numeric) from public, anon, authenticated;

do $$
declare o text := (select rolname from pg_roles r join pg_proc p on p.proowner = r.oid where p.oid = 'public.world_claim_idle_activity()'::regprocedure);
begin
  if o <> 'postgres' then
    execute format('grant execute on function public.world_idle_xp(integer, text, numeric) to %I', o);
    execute format('grant execute on function public.world_idle_gain(text, numeric) to %I', o);
    execute format('grant execute on function public.world_idle_rules() to %I', o);
    execute format('grant execute on function public.world_expedition_base_xp(integer, integer) to %I', o);
    execute format('grant execute on function public.world_expedition_xp_rules() to %I', o);
    execute format('grant execute on function public.world_expedition_full_bonus(integer) to %I', o);
  end if;
end $$;

select pg_temp.yh_fix('world_claim_idle_activity', array[
  $a$v_gain:=case when v_early then floor(v_hours*(public.world_idle_rules()->>'gain')::numeric*(public.world_idle_rules()->>'eff')::numeric)::integer else greatest(1,floor(v_hours*(public.world_idle_rules()->>'gain')::numeric*(public.world_idle_rules()->>'eff')::numeric)::integer) end;$a$,
  $a$v_gain:=case when v_early then public.world_idle_gain(v.activity_type, v_hours) else greatest(1, public.world_idle_gain(v.activity_type, v_hours)) end;$a$,
  $a$v_exp:=case when c.level>=public.world_level_cap() then 0 else greatest(case when v_early then 0 else 1 end,floor(v_hours*coalesce((public.world_idle_rules()->'rate'->>v.activity_type)::numeric, (public.world_idle_rules()->'rate'->>'rest')::numeric)*(public.world_idle_rules()->>'eff')::numeric)::integer) end;$a$,
  $a$v_exp:=case when c.level>=public.world_level_cap() then 0 else greatest(case when v_early then 0 else 1 end, public.world_idle_xp(c.level, v.activity_type, v_hours)) end;$a$,
  $a$'efficiency',0.35,'level_cap'$a$,
  $a$'level_cap'$a$]);

select pg_temp.yh_fix('world_start_idle_activity(text,integer)', array[
  $a$if p_duration_minutes not in (30,60,240,480) then raise exception '시간은 30분, 1시간, 4시간, 8시간 중에서 선택하세요.'; end if;$a$,
  $a$if p_duration_minutes is null or not (public.world_idle_rules() -> 'minutes') @> to_jsonb(p_duration_minutes) then raise exception '시간은 15분, 30분, 1시간, 4시간, 8시간 중에서 선택하세요.'; end if;$a$]);

select pg_temp.yh_fix('world_environment_snapshot', array[
  $a$    'catalog', (SELECT jsonb_agg($a$,
  $a$    'forecast_realm', coalesce(public.world_domain_rules() -> terr ->> 'realm', 'main'),
    'forecast', (SELECT jsonb_agg(jsonb_build_object('id', t.territory_id, 'name', t.name, 'mine', t.territory_id = terr,
                      'now', public.world_weather_key(t.territory_id, now()), 'next', public.world_weather_key(t.territory_id, weather_end + interval '1 minute')) ORDER BY t.lv, t.name)
                    FROM (SELECT r.territory_id, min(r.territory_name) AS name, min(coalesce(r.min_level, 1)) AS lv FROM public.world_map_regions r
                          WHERE r.territory_id IS NOT NULL AND r.territory_name IS NOT NULL GROUP BY r.territory_id) t
                    WHERE public.world_domain_open(uid, t.territory_id) AND NOT coalesce((public.world_domain_rules() -> t.territory_id ->> 'pin')::boolean, false)
                      AND coalesce(public.world_domain_rules() -> t.territory_id ->> 'realm', 'main') = coalesce(public.world_domain_rules() -> terr ->> 'realm', 'main')),
    'catalog', (SELECT jsonb_agg($a$]);

update public.world_quest_steps s
   set need = jsonb_set(s.need, '{tasks}', (select jsonb_agg(case when t ->> 't' = 'idle' and (t ->> 'min')::int = 30 then jsonb_set(t, '{min}', '15') else t end order by o)
                                             from jsonb_array_elements(s.need -> 'tasks') with ordinality x(t, o))),
       goal = replace(goal, '30분 이상', '15분 이상')
 where exists (select 1 from jsonb_array_elements(s.need -> 'tasks') t where t ->> 't' = 'idle' and (t ->> 'min')::int = 30);

select public.world_quest_label_refresh();

update public.world_patch_notes set body = body || E'\n- [원정·자율] 원정과 자율 활동에 15분이 생겼습니다. 15분 원정은 두 회차이고, 보상은 보낸 시간만큼입니다. 「자율 활동을 30분 이상」 하라던 이야기 할 일은 15분 이상이면 됩니다.\n- [자율] 자율 활동 보상을 올렸습니다. 경험치는 같은 레벨 원정 1시간 경험치의 일부(수련 10% · 조사 8% · 정비 7% · 휴식 2.5%)를 시간만큼 받고, 고른 기술 경험은 시간당 20, 휴식 회복은 시간당 10입니다. 원정보다는 적게 받습니다.\n- [날씨] 날씨 창 아래 「다른 지역 날씨」에서 천명원 관측관 운경이 지금 있는 땅의 열린 영역마다 지금 날씨와 다음 날씨를 알려 줍니다.'
where note_id = '3.8.0' and position('[원정·자율] 원정과 자율 활동에 15분' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261129030000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;

rollback;
