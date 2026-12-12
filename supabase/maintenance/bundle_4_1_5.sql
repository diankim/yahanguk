-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

lock table public.world_characters, public.world_patch_notes in access exclusive mode;

update public.world_patch_notes set body = body || $n$- [제작] 전체 목록이나 검색 결과에서 다른 제작법으로 넘어간 뒤에도 「이전」으로 보던 목록과 검색어로 돌아갈 수 있습니다.
$n$ where note_id = '4.0.0' and position('[제작] 전체 목록이나 검색 결과에서' in body) = 0;

do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_neol_rules()'::regprocedure);
  if position('"hp_mul": 250, "gil_cap": 1800' in d) = 0 then raise exception 'world_neol_rules hp_mul shape changed'; end if;
  d := replace(d, '"hp_mul": 250, "gil_cap": 1800', '"hp_mul": 350, "gil_cap": 1800');
  execute d;
end $m$;

do $c$ begin
  if (public.world_raid_boss_key_rules('neol') ->> 'hp_mul') is distinct from '350'
     or (public.world_raid_boss_key_rules('shadow') ->> 'hp_mul') is distinct from '450' then
    raise exception 'neol hp_mul not applied';
  end if;
end $c$;

update public.world_patch_notes set body = replace(body, '- [엉긴 너울] 체력을 낮췄습니다(참가자 공격력 합 × 450 → × 250).', '- [엉긴 너울] 체력을 낮췄습니다(참가자 공격력 합 × 450 → × 350).')
 where note_id = '4.0.0' and position('- [엉긴 너울] 체력을 낮췄습니다(참가자 공격력 합 × 450 → × 250).' in body) > 0;

do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_storage_rules()'::regprocedure);
  if position($a$'base', 90, 'step', 4,$a$ in d) = 0 then raise exception 'world_storage_rules shape changed'; end if;
  d := replace(d, $a$'base', 90, 'step', 4,$a$, $a$'base', 90, 'max', 250, 'step', 4,$a$);
  execute d;
  d := pg_get_functiondef('public.world_storage_capacity(uuid)'::regprocedure);
  if position($a$'total', (r.j ->> 'base')::int + b.v + st.v + ar.v + fa.v + sv.v + jb.v + rg.v,$a$ in d) = 0 then raise exception 'world_storage_capacity shape changed'; end if;
  d := replace(d, $a$'total', (r.j ->> 'base')::int + b.v + st.v + ar.v + fa.v + sv.v + jb.v + rg.v,$a$,
                  $a$'total', least(coalesce((r.j ->> 'max')::int, 100000), (r.j ->> 'base')::int + b.v + st.v + ar.v + fa.v + sv.v + jb.v + rg.v),$a$);
  execute d;
end $m$;

create or replace function public.world_bag_rules()
 returns jsonb language sql immutable set search_path to 'pg_catalog', 'public'
as $$ select '{"max": 150}'::jsonb $$;

create or replace function public.world_bag_cap()
 returns trigger language plpgsql set search_path to 'pg_catalog', 'public'
as $$
declare cap int := (public.world_bag_rules() ->> 'max')::int;
begin
  if new.bag_capacity > old.bag_capacity and new.bag_capacity > cap then
    new.bag_capacity := greatest(old.bag_capacity, cap);
  end if;
  return new;
end $$;
revoke all on function public.world_bag_cap() from public, anon, authenticated;
grant execute on function public.world_bag_rules() to authenticated;

drop trigger if exists trg_world_bag_cap on public.world_characters;
create trigger trg_world_bag_cap before update of bag_capacity on public.world_characters
  for each row when (new.bag_capacity > old.bag_capacity) execute function public.world_bag_cap();

do $c$ begin
  if (public.world_storage_rules() ->> 'max') is distinct from '250' then raise exception 'storage max not applied'; end if;
end $c$;

create table if not exists public.world_survey_extra (
  owner_id uuid primary key references auth.users(id) on delete cascade,
  n int not null default 0,
  updated_at timestamptz not null default now()
);
alter table public.world_survey_extra enable row level security;
revoke all on public.world_survey_extra from public, anon, authenticated;
grant select, insert, update, delete on public.world_survey_extra to fn_owner_field;

create or replace function public.world_bag_rules()
 returns jsonb language sql immutable set search_path to 'pg_catalog', 'public'
as $$ select '{"max": 150, "survey_per": 3}'::jsonb $$;

create or replace function public.world_stamina_bonus(p_uid uuid)
 returns int language plpgsql stable set search_path to 'pg_catalog', 'public'
as $$
begin
  return coalesce((select x.n / greatest(1, (public.world_bag_rules() ->> 'survey_per')::int)
                     from public.world_survey_extra x where x.owner_id = p_uid), 0);
end $$;

create or replace function public.world_stamina_max(p_level integer, p_uid uuid)
 returns int language plpgsql stable set search_path to 'pg_catalog', 'public'
as $$
begin
  return public.world_stamina_max(p_level) + public.world_stamina_bonus(p_uid);
end $$;

create or replace function public.world_stamina_now(p_stamina integer, p_at timestamptz, p_level integer, p_uid uuid)
 returns int language plpgsql stable set search_path to 'pg_catalog', 'public'
as $$
begin
  return least(public.world_stamina_max(p_level, p_uid),
               greatest(0, p_stamina) + floor(greatest(0, extract(epoch from now() - p_at)) / 900)::int);
end $$;

revoke all on function public.world_stamina_bonus(uuid) from public, anon, authenticated;
revoke all on function public.world_stamina_max(integer, uuid) from public, anon, authenticated;
revoke all on function public.world_stamina_now(integer, timestamptz, integer, uuid) from public, anon, authenticated;
grant execute on function public.world_stamina_bonus(uuid) to fn_owner_field, postgres, service_role;
grant execute on function public.world_stamina_max(integer, uuid) to fn_owner_field, postgres, service_role;
grant execute on function public.world_stamina_now(integer, timestamptz, integer, uuid) to fn_owner_field, postgres, service_role;

do $m$
declare f text; d text; n0 int; n1 int;
begin
  foreach f in array array['public.world_field_rest(text)', 'public.world_field_snapshot()', 'public.world_fish()',
    'public.world_hud_snapshot()', 'public.world_stamina_change(uuid,integer)', 'public.world_use_item(text)',
    'public.world_use_item_batch(text,integer)'] loop
    d := pg_get_functiondef(f::regprocedure);
    n0 := (length(d) - length(replace(d, 'world_stamina_max(c.level)', ''))) / length('world_stamina_max(c.level)')
        + (length(d) - length(replace(d, 'world_stamina_now(c.stamina, c.stamina_at, c.level)', ''))) / length('world_stamina_now(c.stamina, c.stamina_at, c.level)');
    if n0 = 0 then raise exception '% has no stamina call', f; end if;
    d := replace(d, 'world_stamina_max(c.level)', 'world_stamina_max(c.level, c.owner_id)');
    d := replace(d, 'world_stamina_now(c.stamina, c.stamina_at, c.level)', 'world_stamina_now(c.stamina, c.stamina_at, c.level, c.owner_id)');
    execute d;
    d := pg_get_functiondef(f::regprocedure);
    n1 := (length(d) - length(replace(d, 'c.level, c.owner_id)', ''))) / length('c.level, c.owner_id)');
    if n1 <> n0 then raise exception '% replaced % of %', f, n1, n0; end if;
    if d ~ 'world_stamina_(max|now)\([^)]*c\.level\)' then raise exception '% still has an old call', f; end if;
  end loop;

  d := pg_get_functiondef('public.world_survey_award(uuid,text)'::regprocedure);
  if position($a$  update public.world_characters set bag_capacity = least(400, bag_capacity + 1), updated_at = now() where owner_id = p_uid;
  select region_name into nm from public.world_map_regions where region_id = p_region;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (p_uid, 'reward', '완전 답사 · ' || nm, nm || '의 길과 채집터를 모두 찾았습니다. 가방 +1칸.', jsonb_build_object('region_id', p_region));$a$ in d) = 0 then
    raise exception 'world_survey_award shape changed';
  end if;
  d := replace(d, $a$  update public.world_characters set bag_capacity = least(400, bag_capacity + 1), updated_at = now() where owner_id = p_uid;
  select region_name into nm from public.world_map_regions where region_id = p_region;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (p_uid, 'reward', '완전 답사 · ' || nm, nm || '의 길과 채집터를 모두 찾았습니다. 가방 +1칸.', jsonb_build_object('region_id', p_region));$a$,
  $a$  select region_name into nm from public.world_map_regions where region_id = p_region;
  if (select c.bag_capacity from public.world_characters c where c.owner_id = p_uid) >= (public.world_bag_rules() ->> 'max')::int then
    insert into public.world_survey_extra(owner_id, n) values (p_uid, 1)
    on conflict (owner_id) do update set n = world_survey_extra.n + 1, updated_at = now()
    returning n into xn;
    per := greatest(1, (public.world_bag_rules() ->> 'survey_per')::int);
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (p_uid, 'reward', '완전 답사 · ' || nm, nm || '의 길과 채집터를 모두 찾았습니다. '
      || case when xn % per = 0 then '탐색력 최대치 +1.' else '탐색력 최대치 +1까지 ' || (xn % per) || '/' || per || '.' end,
      jsonb_build_object('region_id', p_region, 'stamina_step', xn % per, 'stamina_per', per));
  else
    update public.world_characters set bag_capacity = least(400, bag_capacity + 1), updated_at = now() where owner_id = p_uid;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (p_uid, 'reward', '완전 답사 · ' || nm, nm || '의 길과 채집터를 모두 찾았습니다. 가방 +1칸.', jsonb_build_object('region_id', p_region));
  end if;$a$);
  d := replace(d, 'declare nm text; fully int;', 'declare nm text; fully int; xn int; per int;');
  if position('xn int; per int;' in d) = 0 then raise exception 'world_survey_award declare changed'; end if;
  execute d;

  d := pg_get_functiondef('public.world_character_purge(uuid)'::regprocedure);
  if position('  delete from public.world_gather_focus where owner_id = p_uid;' in d) = 0 then raise exception 'purge shape changed'; end if;
  d := replace(d, '  delete from public.world_gather_focus where owner_id = p_uid;',
    '  delete from public.world_gather_focus where owner_id = p_uid;
  delete from public.world_survey_extra where owner_id = p_uid;');
  execute d;
end $m$;

update public.world_patch_notes set body = body || $n$- [답사] 가방이 150칸에 닿은 뒤로는 지역을 완전히 답사하면 가방 대신 세 곳마다 탐색력 최대치가 1씩 늘어납니다.
$n$ where note_id = '4.0.0' and position('[답사] 가방이 150칸에 닿은 뒤로는' in body) = 0;

do $c$ begin
  if public.world_stamina_max(55, gen_random_uuid()) <> public.world_stamina_max(55) then raise exception 'stamina bonus wrong'; end if;
end $c$;


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
