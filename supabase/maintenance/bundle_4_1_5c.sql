-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;
alter table public.world_raid_members add column if not exists jacts jsonb not null default '{}'::jsonb;

create or replace function public.world_raid_members_jacts()
 returns trigger language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $$
declare j text;
begin
  select c.job_key into j from public.world_characters c where c.owner_id = new.owner_id;
  if j is not null then
    new.job_key := j;
    new.jacts := jsonb_set(coalesce(new.jacts, '{}'::jsonb), array[j], to_jsonb(coalesce((new.jacts ->> j)::int, 0) + (new.acts - old.acts)));
  end if;
  return new;
end $$;
revoke all on function public.world_raid_members_jacts() from public, anon, authenticated;
drop trigger if exists trg_world_raid_members_jacts on public.world_raid_members;
create trigger trg_world_raid_members_jacts before update of acts on public.world_raid_members
  for each row when (new.acts > old.acts) execute function public.world_raid_members_jacts();

create or replace function public.world_raid_job_mul(p_jacts jsonb)
 returns numeric language sql stable set search_path to 'pg_catalog', 'public'
as $$
  select case when sum(t.value::numeric) > 0
    then sum(coalesce((public.world_contrib_rules() -> 'job_mul' ->> t.key)::numeric, 1) * t.value::numeric) / sum(t.value::numeric) end
    from jsonb_each_text(coalesce(p_jacts, '{}'::jsonb)) t
$$;
revoke all on function public.world_raid_job_mul(jsonb) from public, anon, authenticated;
grant execute on function public.world_raid_job_mul(jsonb) to fn_owner_field, postgres, service_role;

do $m$
declare d text; o text; n int;
begin
  d := pg_get_functiondef('public.world_contrib_shares(jsonb)'::regprocedure);
  o := $a$select x ->> 'id' id, coalesce(x ->> 'job', (select c.job_key from public.world_characters c where c.owner_id::text = x ->> 'id')) job,$a$;
  if position(o in d) = 0 then raise exception 'world_contrib_shares shape changed (job)'; end if;
  d := replace(d, o, o || $a$ nullif((x ->> 'jm')::numeric, 0) jm,$a$);
  o := $a$coalesce((r -> 'job_mul' ->> e.job)::numeric, 1)$a$;
  n := (length(d) - length(replace(d, o, ''))) / length(o);
  if n <> 2 then raise exception 'world_contrib_shares job_mul count %', n; end if;
  d := replace(d, o, $a$coalesce(e.jm, (r -> 'job_mul' ->> e.job)::numeric, 1)$a$);
  execute d;

  d := pg_get_functiondef('public.world_raid_shares(uuid)'::regprocedure);
  o := $a$jsonb_build_object('id', owner_id, 'cr', credits, 'atk', (stats ->> 'attack')::numeric)$a$;
  if position(o in d) = 0 then raise exception 'world_raid_shares shape changed'; end if;
  d := replace(d, o, $a$jsonb_build_object('id', owner_id, 'cr', credits, 'atk', (stats ->> 'attack')::numeric, 'job', job_key, 'jm', public.world_raid_job_mul(jacts), 'acts', acts)$a$);
  execute d;

  d := pg_get_functiondef('public.world_contrib_rules()'::regprocedure);
  o := $a$"boost_need": 0.1}$a$;
  if position(o in d) = 0 then raise exception 'world_contrib_rules shape changed'; end if;
  d := replace(d, o, $a$"boost_need": 0.1, "act": 0.2}$a$);
  o := $a$"sealmaster": 1.2$a$;
  if position(o in d) = 0 then raise exception 'world_contrib_rules sealmaster changed'; end if;
  d := replace(d, o, $a$"sealmaster": 1.0$a$);
  execute d;

  d := pg_get_functiondef('public.world_contrib_shares(jsonb)'::regprocedure);
  o := $a$  return res;
end$a$;
  if position(o in d) = 0 then raise exception 'world_contrib_shares tail changed'; end if;
  d := replace(d, o, $a$  if coalesce((r ->> 'act')::numeric, 0) > 0 and exists (select 1 from jsonb_array_elements(coalesce(p_rows, '[]'::jsonb)) x where x ? 'acts') then
    with q as (select x ->> 'id' id, greatest(0, coalesce((x ->> 'acts')::numeric, 0)) n from jsonb_array_elements(p_rows) x),
      qt as (select sum(n) tn from q)
    select coalesce(jsonb_object_agg(q.id, round(coalesce((res ->> q.id)::numeric, 0) * (1 - (r ->> 'act')::numeric)
        + case when qt.tn > 0 then q.n / qt.tn * 100 else 0 end * (r ->> 'act')::numeric, 1)), '{}'::jsonb) into res
      from q, qt;
  end if;
  return res;
end$a$);
  execute d;

  d := pg_get_functiondef('public.world_raid_join(uuid)'::regprocedure);
  o := $a$update public.world_raid_members set left_at = null, out_until = greatest(now(), left_at + interval '60 seconds') where raid_id = p_raid and owner_id = uid;$a$;
  if position(o in d) = 0 then raise exception 'world_raid_join shape changed'; end if;
  d := replace(d, o, $a$update public.world_raid_members set left_at = null, out_until = greatest(now(), left_at + interval '60 seconds'),
      job_key = c.job_key, name = c.character_name, level = c.level, stats = public.world_raid_stats_lv(uid, public.world_lv_sync_lv(rd.kind, null, null))
     where raid_id = p_raid and owner_id = uid;$a$);
  execute d;

  d := pg_get_functiondef('public.world_reset_identity(text,text,text)'::regprocedure);
  o := $a$  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_job = 'tamer' then$a$;
  if position(o in d) = 0 then raise exception 'world_reset_identity shape changed'; end if;
  d := replace(d, o, $a$  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if public.world_my_fight(uid) is not null then
    raise exception '싸움에 참가하고 있어 직업을 바꿀 수 없습니다. 합동 토벌은 「나가기」로 나온 뒤에 바꾸고 다시 참가하세요.' using hint = 'in_fight';
  end if;
  if p_job = 'tamer' then$a$);
  execute d;
end $m$;

grant execute on function public.world_my_fight(uuid) to fn_owner_field;

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 9일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 9일' || E' 업데이트\n' else '' end
  || $n$- [합동 토벌] 싸움(합동 토벌·우두머리·파티 토벌·비장고)에 참가하고 있는 동안에는 환골탈태 서첩으로 직업을 바꿀 수 없습니다. 합동 토벌은 「나가기」로 나온 뒤 바꾸고 다시 참가하면 새 직업으로 싸웁니다.
- [기여도] 합동 토벌 중 직업을 바꿨다면 기여도 직업 보정을 직업마다 한 행동 수로 나눠 셉니다. 다시 참가할 때 직업·능력치도 새로 잡힙니다(전에는 처음 신청할 때 직업이 끝까지 남았습니다).
- [기여도] 합동 토벌 기여도에 「성실 몫」을 더했습니다. 싸움 동안 한 행동 수의 몫을 20% 무게로 함께 셉니다.
- [기여도] 봉인술사는 북돋기로 이미 북돋움 몫을 받으므로 기여도 직업 보정을 1.2에서 1.0으로 내렸습니다.
$n$ where note_id = '4.0.0' and position('[기여도] 합동 토벌 중 직업을 바꿨다면' in body) = 0;

update public.world_map_regions r set travel_from = array(select distinct x from unnest(r.travel_from || l.bs) x order by x)
  from (select v.a, array_agg(v.b) bs from (values ('bs_geo', 'dm_field'), ('dm_field', 'bs_geo'), ('dm_field', 'pd_shore'), ('pd_shore', 'dm_field'), ('dm_bamboo', 'dm_gate'), ('dm_gate', 'dm_bamboo'), ('dm_archive', 'dm_field'), ('dm_field', 'dm_archive'), ('nm_snow', 'nm_gorge'), ('nm_gorge', 'nm_snow'), ('dm_bamboo', 'nm_snow'), ('nm_snow', 'dm_bamboo'), ('dm_field', 'gr_pavilion'), ('gr_pavilion', 'dm_field'), ('dm_archive', 'dm_bamboo'), ('dm_bamboo', 'dm_archive')) v(a, b) group by v.a) l
 where r.region_id = l.a and not (l.bs <@ r.travel_from);

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 9일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 9일' || E' 업데이트\n' else '' end
  || $n$- [건넛누리] 본토와 이어짐이 같도록 끊겨 있던 길 여덟을 이었습니다: 김 오르는 비탈 ↔ 달맞이 들녘, 달맞이 들녘 ↔ 밀물 둑길·왕실 장부 서고·바람 재는 누각, 달그늘 대숲 ↔ 재 덮인 옛 관문·깃발 설원·왕실 장부 서고, 깃발 설원 ↔ 서리꽃 골짜기. 화덕골에서 달맞이성까지 크게 돌아가던 길 등이 짧아집니다.
$n$ where note_id = '4.0.0' and position('[건넛누리] 본토와 이어짐이 같도록' in body) = 0;

create or replace function public.world_item_mat_groups()
 returns jsonb
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  with f as (select fish_id id from public.world_fish_species union select 'fish_fillet'),
  g as (select distinct unnest(loot_items) id from public.world_gathering_spots),
  d as (select distinct jsonb_object_keys(drops) id from public.world_region_monsters where drops is not null union select unnest(array['seal_shard', 'neol_drop'])),
  q as (select r.output_item id from public.world_crafting_recipes r
         where not exists (select 1 from public.world_crafting_recipes x where x.ingredients ? r.output_item))
  select coalesce(jsonb_object_agg(i.item_id, case
    when i.item_id in (select id from f) then 'fish'
    when i.item_id like 'fd\_%' or i.item_id like 'mt\_%' then 'food'
    when i.item_id like 'mz\_%' or i.item_id in (select id from g) then 'gather'
    when i.item_id in (select id from d) then 'loot'
    when i.item_id in (select id from q) and coalesce(i.use_fx, '{}'::jsonb) = '{}'::jsonb then 'quest'
    else 'etc' end), '{}'::jsonb)
  from public.world_item_catalog i where i.category = 'material' and i.base_item_id is null
$function$;

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 9일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 9일' || E' 업데이트\n' else '' end
  || $n$- [제작] 퀘스트에 넘기려고만 만드는 물품은 「지금 가능」 목록에 나오지 않습니다. 제작 「거르기·정렬」의 「퀘스트 물품」, 가방·창고 재료의 「퀘스트」 칩에서 볼 수 있습니다.
$n$ where note_id = '4.0.0' and position('[제작] 퀘스트에 넘기려고만' in body) = 0;

update public.world_patch_notes set body = body
  || $n$- [싸움 화면] PC에서 맵 우두머리(먹그림자·값귀·백야·도해수·땅울이·무용담) 판이 화면 여유만큼 커집니다. 세로가 넉넉한 화면은 라운드 띠가 맵 아래로 넓게 깔리고, 세로가 낮은 화면은 싸우는 동안 왼쪽 상태판이 얇게 접힙니다(» 를 눌러 펼침). 맵 위 조사원 표시를 직업 색으로 칠했고, 낌새 글이 길 때 행동 단추가 화면 밖으로 밀리던 것을 고쳤습니다.
$n$ where note_id = '4.0.0' and position('[싸움 화면] PC에서 맵 우두머리' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261209080000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
