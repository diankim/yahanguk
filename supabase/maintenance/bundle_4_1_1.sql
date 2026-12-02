-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

lock table public.world_housing, public.world_ship_cabins, public.world_skill_catalog, public.world_patch_notes, public.world_app_meta in access exclusive mode;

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


create or replace function public.world_tank_rules() returns jsonb
 language sql immutable set search_path to ''
as $f$ select '{"named_slots": 2, "named_max": 1}'::jsonb $f$;

create or replace function public.world_tank_used(p_fish jsonb) returns int
 language sql stable set search_path to 'pg_catalog', 'public'
as $f$
  select coalesce(sum(case when s.named then (public.world_tank_rules() ->> 'named_slots')::int else 1 end), 0)::int
    from jsonb_array_elements_text(coalesce(p_fish, '[]'::jsonb)) x left join public.world_fish_species s on s.fish_id = x
$f$;

select pg_temp.yh_fix('world_housing_tank(integer,numeric,numeric,text,text,integer,uuid)', array[
  $o$    if jsonb_array_length(fl) >= cap then raise exception '이 수조에는 물고기를 %마리까지 넣을 수 있습니다.', cap; end if;$o$,
  $n$    if (select s.named from public.world_fish_species s where s.fish_id = p_item)
       and (select count(*) from jsonb_array_elements_text(fl) x join public.world_fish_species s on s.fish_id = x and s.named) >= (public.world_tank_rules() ->> 'named_max')::int then
      raise exception '명어는 수조 하나에 %마리까지 넣을 수 있습니다.', public.world_tank_rules() ->> 'named_max' using hint = 'tank_named';
    end if;
    if public.world_tank_used(fl || to_jsonb(p_item)) > cap then
      raise exception '이 수조에는 %칸까지 넣을 수 있습니다. 명어는 %칸을 차지합니다.', cap, public.world_tank_rules() ->> 'named_slots' using hint = 'tank_full';
    end if;$n$
]);

select pg_temp.yh_fix('world_housing_tank_view(integer,numeric,numeric,uuid)', array[
  $o$  return jsonb_build_object('cap', cap, 'can', can,$o$,
  $n$  return jsonb_build_object('cap', cap, 'can', can, 'used', public.world_tank_used(it -> 'f'), 'rules', public.world_tank_rules(),$n$
]);

revoke all on function public.world_tank_rules() from public, anon, authenticated;
revoke all on function public.world_tank_used(jsonb) from public, anon, authenticated;
select pg_temp.yh_share('public.world_tank_rules()');
select pg_temp.yh_share('public.world_tank_used(jsonb)');

create or replace function public.world_cabin_crew(p_owner uuid) returns uuid[]
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare sid uuid := (select s.ship_id from public.world_ships s where s.owner_id = p_owner);
begin
  if sid is null then return '{}'::uuid[]; end if;
  return array(select a.owner_id from public.world_trade_aboard a join public.world_trade_voyages v on v.voyage_id = a.voyage_id
                where v.status in ('board', 'sail', 'raid') and sid = any (v.ships) order by (a.owner_id = p_owner) desc, a.joined_at);
end $f$;

create or replace function public.world_cabin_folks(p_owner uuid) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
begin
  return (select coalesce(jsonb_agg(jsonb_build_object('id', c.owner_id, 'name', c.character_name, 'job', c.job_key, 'look', public.world_avatar_look_of(c.owner_id), 'room', 0) order by o), '[]'::jsonb)
            from unnest(public.world_cabin_crew(p_owner)) with ordinality u(id, o) join public.world_characters c on c.owner_id = u.id);
end $f$;

create or replace function public.world_cabin_card(p_owner uuid) returns boolean
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := public.fn_owner_auth_uid();
begin
  return uid is not null and uid <> p_owner and public.world_cabin_size(p_owner) > 0 and public.world_cabin_can_view(uid, p_owner);
end $f$;

select pg_temp.yh_fix('world_cabin_view(uuid)', array[
  $o$    'pets', '[]'::jsonb, 'avatars', '[]'::jsonb, 'kin', '[]'::jsonb);$o$,
  $n$    'pets', '[]'::jsonb, 'avatars', public.world_cabin_folks(own), 'kin', '[]'::jsonb,
    'avatar_designs', public.world_outfit_design_map(uid, (select coalesce(array_agg(x), '{}'::bigint[]) from jsonb_array_elements(public.world_cabin_folks(own)) r, unnest(public.world_avatar_design_ids(r -> 'look')) x)));$n$
]);

select pg_temp.yh_fix('world_character_card(uuid)', array[
  $o$'kin', public.world_kin_brief(c.owner_id, false),$o$,
  $n$'kin', public.world_kin_brief(c.owner_id, false), 'cabin', public.world_cabin_card(c.owner_id),$n$
]);

select pg_temp.yh_share('public.world_cabin_crew(uuid)');
select pg_temp.yh_share('public.world_cabin_folks(uuid)');
select pg_temp.yh_share('public.world_cabin_card(uuid)');

create or replace function public.world_static_catalog() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare cat jsonb; rec jsonb; fxn jsonb; st jsonb; g jsonb := public.world_item_mat_groups();
begin
  select coalesce(jsonb_agg(jsonb_build_object('id',item_id,'name',item_name,'category',category,'tier',tier,'rarity',rarity,'acquisition_difficulty',acquisition_difficulty,'drop_rate_modifier',drop_rate_modifier,'description',description,'required_stats',required_stats,'required_job',required_job,'required_faction',required_faction,'minimum_level',minimum_level,'equipment_traits',equipment_traits,'crafting_specialization',crafting_specialization) || jsonb_strip_nulls(jsonb_build_object('fx',use_fx,'mk',case when market_only then 1 end,'tl',(select t.line from public.world_tool_lines t where t.item_id = i.item_id limit 1),'sg',g ->> coalesce(base_item_id, item_id))) order by item_id),'[]'::jsonb),
         coalesce(jsonb_object_agg(item_id, greatest(1, coalesce(stack_size, 1))), '{}'::jsonb)
    into cat, st from public.world_item_catalog i;
  select coalesce(jsonb_object_agg(s.status_key, jsonb_build_object('n', s.status_name, 'm', s.duration_minutes, 'e', s.effects)), '{}'::jsonb) into fxn
    from public.world_status_catalog s
   where s.status_key in (select jsonb_array_elements_text(coalesce(i.use_fx->'buffs','[]') || coalesce(i.use_fx->'cures','[]')) from public.world_item_catalog i where i.use_fx is not null);
  select coalesce(jsonb_agg(jsonb_build_object('id',r.recipe_id,'name',r.recipe_name,'output',r.output_item,'qty',r.output_qty,'ingredients',r.ingredients,'tool',r.required_tool,'tool_tier',r.required_tool_tier,'location',r.required_location,'description',r.description,'output_name',o.item_name,'tool_name',t.item_name,'minimum_level',r.minimum_level,'required_job',r.required_job,'difficulty',r.recipe_difficulty,'quality_bonus',r.quality_bonus,'required_skill',r.required_skill,'required_skill_rank',r.required_skill_rank,'field',r.craft_field) order by r.recipe_id),'[]'::jsonb)
    into rec from public.world_crafting_recipes r join public.world_item_catalog o on o.item_id=r.output_item left join public.world_item_catalog t on t.item_id=r.required_tool;
  return jsonb_build_object('catalog', cat, 'fx_names', fxn, 'recipes', rec, 'st', st);
end $f$;
revoke all on function public.world_static_catalog() from public, anon, authenticated;

update public.world_skill_catalog set skill_name = '목재 다듬기', description = '택일 기술 · 목공으로 재료(다듬은 목재·강화 목재·옻·송진 등)를 만들면 만드는 개수 +25%(올림)'
 where skill_id = 'carpentry_c24b';

select pg_temp.yh_fix('world_craft_item', array[
  $o$    if line = 'carpentry' and 'carpentry_c24b' = any (sk) and r.output_item in ('ammo_arrow', 'ammo_bolt', 'ammo_dart') then
      out_qty := ceil(out_qty * 1.25)::int; notes := notes || '「살대 다듬기」 25% 더 만들었습니다'::text; end if;$o$,
  $n$    if line = 'carpentry' and 'carpentry_c24b' = any (sk) and ocat = 'material' then
      out_qty := ceil(out_qty * 1.25)::int; notes := notes || '「목재 다듬기」 25% 더 만들었습니다'::text; end if;$n$
]);

update public.world_patch_notes set body = body || $pn$

## 4.1.1
- [별채] 수조 속 물고기가 어종마다 제 모습과 빛깔을 갖고, 수조 안을 천천히 오가며 헤엄칩니다. 명어는 저마다 따로 그린 모습으로 보입니다.
- [별채] 명어는 수조에서 두 칸을 차지하고, 한 수조에 한 마리만 넣을 수 있습니다.
- [교역선] 같은 파티원의 배 객실을 조사원 카드의 「객실 구경」으로 볼 수 있습니다(그 배가 대 있는 항구에 함께 있거나 그 배를 함께 타고 갈 때). 항해하는 동안에는 배에 탄 사람들이 객실 안에 서 있습니다.
- [접속] 접속할 때 같은 정보를 두 번 받던 곳을 한 번으로 줄이고, 당장 보지 않는 목록은 현장 화면이 뜬 뒤에 받습니다. 물품·제작법 목록은 서버 대신 게임 파일에서 받아 업데이트 직후 접속이 가벼워집니다.
- [채팅] 실시간 연결이 끊긴 동안 새 말이 없으면 다시 읽는 간격을 조금씩 늘립니다.
- [기술] 목공 24단계 택일 ② 「살대 다듬기」를 「목재 다듬기」로 바꿨습니다. 목공으로 재료(다듬은 목재·강화 목재·옻·송진 등)를 만들면 만드는 개수가 25% 늘어납니다(올림). 화살을 만들지 않게 되어 효과가 비어 있던 기술입니다.$pn$
 where note_id = '4.0.0' and position($pk$## 4.1.1$pk$ in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261202110000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
