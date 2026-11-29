-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

lock table public.world_characters, public.world_storage, public.world_shop_stock, public.world_shop_catalog, public.world_crafting_recipes, public.world_item_catalog, public.world_quest_steps, public.world_economy_ledger, public.world_notifications, public.world_patch_notes, public.world_app_meta in access exclusive mode;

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

create or replace function public.world_sp_name(p_style text) returns text language sql immutable set search_path to '' as $f$
  select case coalesce(p_style, 'melee') when 'melee' then '기력' when 'ranged' then '탄약' else '영력' end
$f$;
grant execute on function public.world_sp_name(text) to public;

create or replace function public.world_ammo_of(p_uid uuid) returns text language sql stable set search_path to '' as $f$ select null::text $f$;

select pg_temp.yh_fix('world_battle_action', array[
$q$CASE WHEN style = 'melee' THEN '기력' ELSE '영력' END || '이 모자랍니다.$q$,
$q$public.world_sp_name(style) || '이 모자랍니다.$q$,
$q$CASE WHEN style = 'melee' THEN '기력 ' ELSE '영력 ' END || heal || ' 회복'$q$,
$q$public.world_sp_name(style) || ' ' || heal || ' 회복'$q$,
$q$    IF style = 'ranged' THEN
      ammo_k := public.world_ammo_of(uid);
      IF ammo_k IS NOT NULL THEN
        IF coalesce((inv ->> ammo_k)::int, 0) > 0 THEN IF NOT public.world_sp_save(uid) THEN inv := public.world_inv_add(inv, ammo_k, -1); END IF;
        ELSE base := base * 0.5; v_weak := 'ammo'; lines := lines || jsonb_build_array('쏠 것이 떨어져 활대로 내리쳤다. (피해 절반)'); END IF;
      END IF;
    END IF;$q$,
$q$    IF style = 'ranged' AND act = 'attack' THEN
      IF sp >= 2 THEN IF NOT public.world_sp_save(uid) THEN sp := sp - 2; END IF; ELSE base := base * 0.5; v_weak := 'ammo'; lines := lines || jsonb_build_array('탄약이 바닥나 활대로 내리쳤다. (피해 절반)'); END IF;
    END IF;$q$]);

select pg_temp.yh_fix('world_raid_action', array[
$q$    elsif st ->> 'style' = 'ranged' then
      ammo := public.world_ammo_of(uid);
      if ammo is not null and coalesce((inv ->> ammo)::int, 0) >= 1 then if not public.world_sp_save(uid) then inv := public.world_inv_add(inv, ammo, -1); if (inv ->> ammo)::int <= 0 then inv := inv - ammo; end if; end if;
      else mul := mul * 0.5; end if;
$q$,
$q$$q$]);

select pg_temp.yh_fix('world_field_rest', array[
$q$    case when coalesce((select i.equipment_traits ->> 'weapon_type' from public.world_character_equipment e join public.world_item_catalog i on i.item_id = e.item_id
                         where e.owner_id = uid and e.slot = 'weapon' limit 1), 'melee') = 'melee' then '기력' else '영력' end,$q$,
$q$    public.world_sp_name((select i.equipment_traits ->> 'weapon_type' from public.world_character_equipment e join public.world_item_catalog i on i.item_id = e.item_id
                         where e.owner_id = uid and e.slot = 'weapon' limit 1)),$q$]);

select pg_temp.yh_fix('world_gw_act', array[
$q$'영력(기력)이 모자랍니다(%).'$q$,
$q$'영력(기력·탄약)이 모자랍니다(%).'$q$]);

select pg_temp.yh_fix('world_shop_refresh', array[
$q$'ore_pick', 'ammo_arrow', 'reset_identity', 'ammo_dart', 'pet_food',$q$,
$q$'ore_pick', 'reset_identity', 'pet_food',$q$,
$q$(not public.world_weak_shop(p_shop) or sc.item_id like 'ammo%')$q$,
$q$not public.world_weak_shop(p_shop)$q$]);

select pg_temp.yh_fix('world_create_character_v2', array[
$q$    when 'scout'      then '{"ammo_arrow":100}'$q$,
$q$    when 'scout'      then '{}'$q$,
$q$jsonb_build_object('ammo_arrow', 100, 'pet_food', (pr ->> 'first_food')::int)$q$,
$q$jsonb_build_object('pet_food', (pr ->> 'first_food')::int)$q$]);

delete from public.world_shop_stock where item_id in ('ammo_arrow', 'ammo_dart', 'ammo_bolt');
delete from public.world_shop_catalog where item_id in ('ammo_arrow', 'ammo_dart', 'ammo_bolt');
delete from public.world_crafting_recipes where output_item in ('ammo_dart', 'ammo_bolt');

update public.world_item_catalog set description = '퀘스트에만 쓰이는 물품입니다(화살을 깎아 건네는 보조·직업 퀘스트). 3.8.5부터 원거리 공격은 화살 대신 탄약을 쓰므로 따로 만들어 둘 필요가 없습니다.'
 where item_id = 'ammo_arrow';
update public.world_item_catalog set description = '이제 쓰지 않는 편전. 3.8.5부터 원거리 공격은 편전 대신 탄약을 씁니다.' where item_id = 'ammo_dart';
update public.world_item_catalog set description = replace(description, '영력·기력', '영력·기력·탄약')
 where description like '%영력·기력%' and description not like '%영력·기력·탄약%';
update public.world_crafting_recipes set description = '퀘스트에만 쓰이는 화살을 깎습니다(전투에서는 쓰이지 않습니다).' where output_item = 'ammo_arrow';

update public.world_quest_steps set reward = jsonb_set(reward, '{items}', (reward -> 'items') - 'ammo_arrow' || '{"spirit_tea": 4}'::jsonb)
 where reward -> 'items' ? 'ammo_arrow' and (reward -> 'items' ->> 'ammo_arrow')::int >= 60;
update public.world_quest_steps set reward = jsonb_set(reward, '{items}', (reward -> 'items') - 'ammo_arrow' || '{"spirit_tea": 1}'::jsonb)
 where reward -> 'items' ? 'ammo_arrow';

do $r$
declare x record; keep int; v_gil int; n_a int; n_d int; n_b int;
begin
  for x in select c.owner_id, c.inventory, s.items st from public.world_characters c left join public.world_storage s on s.owner_id = c.owner_id
            where c.inventory ?| array['ammo_arrow', 'ammo_dart', 'ammo_bolt'] or s.items ?| array['ammo_arrow', 'ammo_dart', 'ammo_bolt'] loop
    keep := case when exists (select 1 from public.world_quest_progress p where p.owner_id = x.owner_id and p.quest_id = 'sq_bone_market_2' and p.done_at is null) then 3 else 0 end;
    n_a := coalesce((x.inventory ->> 'ammo_arrow')::int, 0) + coalesce((x.st ->> 'ammo_arrow')::int, 0);
    n_d := coalesce((x.inventory ->> 'ammo_dart')::int, 0) + coalesce((x.st ->> 'ammo_dart')::int, 0);
    n_b := coalesce((x.inventory ->> 'ammo_bolt')::int, 0) + coalesce((x.st ->> 'ammo_bolt')::int, 0);
    keep := least(keep, coalesce((x.inventory ->> 'ammo_arrow')::int, 0));
    v_gil := (n_a - keep) * 2 + n_d * 3 + n_b * 3;
    update public.world_characters set inventory = (inventory - 'ammo_arrow' - 'ammo_dart' - 'ammo_bolt') || case when keep > 0 then jsonb_build_object('ammo_arrow', keep) else '{}'::jsonb end,
      gil = gil + v_gil, updated_at = now() where owner_id = x.owner_id;
    update public.world_storage set items = items - 'ammo_arrow' - 'ammo_dart' - 'ammo_bolt', updated_at = now() where owner_id = x.owner_id;
    if v_gil > 0 then
      insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details)
      values (x.owner_id, 'ammo_refund', v_gil, false, jsonb_build_object('arrow', n_a - keep, 'dart', n_d, 'bolt', n_b));
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (x.owner_id, 'guide', '화살·편전을 전으로 돌려드렸습니다',
        '원거리 공격이 화살·편전 대신 「탄약」(기력·영력처럼 공격마다 2, 영력 회복약으로 채움)을 쓰게 되어, 가방·창고에 있던 '
        || concat_ws(' · ', case when n_a - keep > 0 then '화살 ' || (n_a - keep) || '발' end, case when n_d > 0 then '편전 ' || n_d || '발' end, case when n_b > 0 then '쇠뇌살 ' || n_b || '발' end)
        || '을 시세대로 ' || v_gil || '전으로 돌려드렸습니다.', jsonb_build_object('tip', 'ammo_refund', 'gil', v_gil));
    end if;
  end loop;
end $r$;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size)
select x.item_id, x.item_name, 'furniture', x.tier, x.desc, false, '{}'::jsonb, 1, x.traits, true, x.price, 1
  from jsonb_to_recordset($J$[{"item_id": "hp_clean_white", "item_name": "흰 회벽", "tier": 1, "price": 100, "traits": {"hk": "clean_white", "cat": "벽지", "kind": "paper", "grade": 1}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_clean_greige", "item_name": "잿빛 회벽", "tier": 1, "price": 100, "traits": {"hk": "clean_greige", "cat": "벽지", "kind": "paper", "grade": 1}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_panel_grey", "item_name": "연회색 널벽", "tier": 2, "price": 270, "traits": {"hk": "panel_grey", "cat": "벽지", "kind": "paper", "grade": 2}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_subway_white", "item_name": "흰 사기 벽", "tier": 2, "price": 270, "traits": {"hk": "subway_white", "cat": "벽지", "kind": "paper", "grade": 2}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_concrete", "item_name": "잿돌 벽", "tier": 3, "price": 470, "traits": {"hk": "concrete", "cat": "벽지", "kind": "paper", "grade": 3}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_slat_walnut", "item_name": "호두나무 살벽", "tier": 3, "price": 470, "traits": {"hk": "slat_walnut", "cat": "벽지", "kind": "paper", "grade": 3}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_dots_pink", "item_name": "물방울 무늬", "tier": 2, "price": 270, "traits": {"hk": "dots_pink", "cat": "벽지", "kind": "paper", "grade": 2}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_gingham_berry", "item_name": "딸기 우유 격자무늬", "tier": 2, "price": 270, "traits": {"hk": "gingham_berry", "cat": "벽지", "kind": "paper", "grade": 2}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_little_stars", "item_name": "작은 별 벽지", "tier": 2, "price": 270, "traits": {"hk": "little_stars", "cat": "벽지", "kind": "paper", "grade": 2}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_leaves_green", "item_name": "나뭇잎 벽지", "tier": 2, "price": 270, "traits": {"hk": "leaves_green", "cat": "벽지", "kind": "paper", "grade": 2}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_shore_mural", "item_name": "바닷가 벽화", "tier": 3, "price": 470, "traits": {"hk": "shore_mural", "cat": "벽지", "kind": "paper", "grade": 3}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_deep_sea", "item_name": "깊은 바닷속", "tier": 3, "price": 470, "traits": {"hk": "deep_sea", "cat": "벽지", "kind": "paper", "grade": 3}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_forest_mural", "item_name": "숲 벽화", "tier": 3, "price": 470, "traits": {"hk": "forest_mural", "cat": "벽지", "kind": "paper", "grade": 3}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_clear_sky", "item_name": "맑은 하늘", "tier": 3, "price": 470, "traits": {"hk": "clear_sky", "cat": "벽지", "kind": "paper", "grade": 3}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_sunset_sky", "item_name": "노을 하늘", "tier": 3, "price": 470, "traits": {"hk": "sunset_sky", "cat": "벽지", "kind": "paper", "grade": 3}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_starry_night", "item_name": "별 밤", "tier": 3, "price": 470, "traits": {"hk": "starry_night", "cat": "벽지", "kind": "paper", "grade": 3}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_pillar_wall", "item_name": "기둥 벽", "tier": 3, "price": 470, "traits": {"hk": "pillar_wall", "cat": "벽지", "kind": "paper", "grade": 3}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_pillar_red", "item_name": "붉은 기둥 벽", "tier": 4, "price": 720, "traits": {"hk": "pillar_red", "cat": "벽지", "kind": "paper", "grade": 4}, "desc": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_white_wood", "item_name": "흰 원목 마루", "tier": 1, "price": 90, "traits": {"hk": "white_wood", "cat": "바닥재", "kind": "ground", "grade": 1}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_oak_herring", "item_name": "원목 빗살 마루", "tier": 2, "price": 200, "traits": {"hk": "oak_herring", "cat": "바닥재", "kind": "ground", "grade": 2}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_big_tile", "item_name": "넓은 사기판 바닥", "tier": 2, "price": 200, "traits": {"hk": "big_tile", "cat": "바닥재", "kind": "ground", "grade": 2}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_smooth_cement", "item_name": "매끈한 잿돌 바닥", "tier": 2, "price": 200, "traits": {"hk": "smooth_cement", "cat": "바닥재", "kind": "ground", "grade": 2}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_terrazzo", "item_name": "알돌 바닥", "tier": 3, "price": 840, "traits": {"hk": "terrazzo", "cat": "바닥재", "kind": "ground", "grade": 3}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_pink_check", "item_name": "분홍 바둑판 바닥", "tier": 2, "price": 200, "traits": {"hk": "pink_check", "cat": "바닥재", "kind": "ground", "grade": 2}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_dots_floor", "item_name": "물방울 바닥", "tier": 2, "price": 200, "traits": {"hk": "dots_floor", "cat": "바닥재", "kind": "ground", "grade": 2}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_sand_floor", "item_name": "모래 바닥", "tier": 2, "price": 200, "traits": {"hk": "sand_floor", "cat": "바닥재", "kind": "ground", "grade": 2}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_pebble_floor", "item_name": "조약돌 바닥", "tier": 2, "price": 200, "traits": {"hk": "pebble_floor", "cat": "바닥재", "kind": "ground", "grade": 2}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_water_floor", "item_name": "물빛 바닥", "tier": 3, "price": 840, "traits": {"hk": "water_floor", "cat": "바닥재", "kind": "ground", "grade": 3}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_grass_floor", "item_name": "잔디", "tier": 2, "price": 200, "traits": {"hk": "grass_floor", "cat": "바닥재", "kind": "ground", "grade": 2}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_moss_stone", "item_name": "이끼 돌바닥", "tier": 3, "price": 840, "traits": {"hk": "moss_stone", "cat": "바닥재", "kind": "ground", "grade": 3}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_cloud_floor", "item_name": "구름 바닥", "tier": 3, "price": 840, "traits": {"hk": "cloud_floor", "cat": "바닥재", "kind": "ground", "grade": 3}, "desc": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}]$J$::jsonb) x(item_id text, item_name text, tier int, price int, traits jsonb, "desc" text)
on conflict (item_id) do nothing;

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool_tier, description, minimum_level, recipe_difficulty, quality_bonus, required_skill_rank, craft_field)
select x.recipe_id, x.name, x.out, 1, x.ing, 1, x.desc, x.lv, x.diff, 0, 1, x.field
  from jsonb_to_recordset($J$[{"recipe_id": "r_hp_clean_white", "name": "흰 회벽 만들기", "out": "hp_clean_white", "ing": {"seal_paper": 4}, "lv": 1, "diff": 1, "field": "sealing", "desc": "별채에 놓을 흰 회벽을(를) 만든다."}, {"recipe_id": "r_hp_clean_greige", "name": "잿빛 회벽 만들기", "out": "hp_clean_greige", "ing": {"seal_paper": 4}, "lv": 1, "diff": 1, "field": "sealing", "desc": "별채에 놓을 잿빛 회벽을(를) 만든다."}, {"recipe_id": "r_hp_panel_grey", "name": "연회색 널벽 만들기", "out": "hp_panel_grey", "ing": {"cinnabar": 1, "fine_paper": 2}, "lv": 8, "diff": 2, "field": "sealing", "desc": "별채에 놓을 연회색 널벽을(를) 만든다."}, {"recipe_id": "r_hp_subway_white", "name": "흰 사기 벽 만들기", "out": "hp_subway_white", "ing": {"cinnabar": 1, "fine_paper": 2}, "lv": 8, "diff": 2, "field": "sealing", "desc": "별채에 놓을 흰 사기 벽을(를) 만든다."}, {"recipe_id": "r_hp_concrete", "name": "잿돌 벽 만들기", "out": "hp_concrete", "ing": {"inkstone": 1, "fine_paper": 3, "sealing_ink": 2}, "lv": 15, "diff": 3, "field": "sealing", "desc": "별채에 놓을 잿돌 벽을(를) 만든다."}, {"recipe_id": "r_hp_slat_walnut", "name": "호두나무 살벽 만들기", "out": "hp_slat_walnut", "ing": {"inkstone": 1, "fine_paper": 3, "sealing_ink": 2}, "lv": 15, "diff": 3, "field": "sealing", "desc": "별채에 놓을 호두나무 살벽을(를) 만든다."}, {"recipe_id": "r_hp_dots_pink", "name": "물방울 무늬 만들기", "out": "hp_dots_pink", "ing": {"cinnabar": 1, "fine_paper": 2}, "lv": 8, "diff": 2, "field": "sealing", "desc": "별채에 놓을 물방울 무늬을(를) 만든다."}, {"recipe_id": "r_hp_gingham_berry", "name": "딸기 우유 격자무늬 만들기", "out": "hp_gingham_berry", "ing": {"cinnabar": 1, "fine_paper": 2}, "lv": 8, "diff": 2, "field": "sealing", "desc": "별채에 놓을 딸기 우유 격자무늬을(를) 만든다."}, {"recipe_id": "r_hp_little_stars", "name": "작은 별 벽지 만들기", "out": "hp_little_stars", "ing": {"cinnabar": 1, "fine_paper": 2}, "lv": 8, "diff": 2, "field": "sealing", "desc": "별채에 놓을 작은 별 벽지을(를) 만든다."}, {"recipe_id": "r_hp_leaves_green", "name": "나뭇잎 벽지 만들기", "out": "hp_leaves_green", "ing": {"cinnabar": 1, "fine_paper": 2}, "lv": 8, "diff": 2, "field": "sealing", "desc": "별채에 놓을 나뭇잎 벽지을(를) 만든다."}, {"recipe_id": "r_hp_shore_mural", "name": "바닷가 벽화 만들기", "out": "hp_shore_mural", "ing": {"inkstone": 1, "fine_paper": 3, "sealing_ink": 2}, "lv": 15, "diff": 3, "field": "sealing", "desc": "별채에 놓을 바닷가 벽화을(를) 만든다."}, {"recipe_id": "r_hp_deep_sea", "name": "깊은 바닷속 만들기", "out": "hp_deep_sea", "ing": {"inkstone": 1, "fine_paper": 3, "sealing_ink": 2}, "lv": 15, "diff": 3, "field": "sealing", "desc": "별채에 놓을 깊은 바닷속을(를) 만든다."}, {"recipe_id": "r_hp_forest_mural", "name": "숲 벽화 만들기", "out": "hp_forest_mural", "ing": {"inkstone": 1, "fine_paper": 3, "sealing_ink": 2}, "lv": 15, "diff": 3, "field": "sealing", "desc": "별채에 놓을 숲 벽화을(를) 만든다."}, {"recipe_id": "r_hp_clear_sky", "name": "맑은 하늘 만들기", "out": "hp_clear_sky", "ing": {"inkstone": 1, "fine_paper": 3, "sealing_ink": 2}, "lv": 15, "diff": 3, "field": "sealing", "desc": "별채에 놓을 맑은 하늘을(를) 만든다."}, {"recipe_id": "r_hp_sunset_sky", "name": "노을 하늘 만들기", "out": "hp_sunset_sky", "ing": {"inkstone": 1, "fine_paper": 3, "sealing_ink": 2}, "lv": 15, "diff": 3, "field": "sealing", "desc": "별채에 놓을 노을 하늘을(를) 만든다."}, {"recipe_id": "r_hp_starry_night", "name": "별 밤 만들기", "out": "hp_starry_night", "ing": {"inkstone": 1, "fine_paper": 3, "sealing_ink": 2}, "lv": 15, "diff": 3, "field": "sealing", "desc": "별채에 놓을 별 밤을(를) 만든다."}, {"recipe_id": "r_hp_pillar_wall", "name": "기둥 벽 만들기", "out": "hp_pillar_wall", "ing": {"inkstone": 1, "fine_paper": 3, "sealing_ink": 2}, "lv": 15, "diff": 3, "field": "sealing", "desc": "별채에 놓을 기둥 벽을(를) 만든다."}, {"recipe_id": "r_hp_pillar_red", "name": "붉은 기둥 벽 만들기", "out": "hp_pillar_red", "ing": {"inkstone": 1, "fine_paper": 4, "sealing_ink": 2, "cinnabar": 2}, "lv": 25, "diff": 4, "field": "sealing", "desc": "별채에 놓을 붉은 기둥 벽을(를) 만든다."}, {"recipe_id": "r_hg_white_wood", "name": "흰 원목 마루 만들기", "out": "hg_white_wood", "ing": {"wood": 5}, "lv": 1, "diff": 1, "field": "carpentry", "desc": "별채에 놓을 흰 원목 마루을(를) 만든다."}, {"recipe_id": "r_hg_oak_herring", "name": "원목 빗살 마루 만들기", "out": "hg_oak_herring", "ing": {"ore": 2, "lumber": 3}, "lv": 8, "diff": 2, "field": "carpentry", "desc": "별채에 놓을 원목 빗살 마루을(를) 만든다."}, {"recipe_id": "r_hg_big_tile", "name": "넓은 사기판 바닥 만들기", "out": "hg_big_tile", "ing": {"ore": 2, "lumber": 3}, "lv": 8, "diff": 2, "field": "carpentry", "desc": "별채에 놓을 넓은 사기판 바닥을(를) 만든다."}, {"recipe_id": "r_hg_smooth_cement", "name": "매끈한 잿돌 바닥 만들기", "out": "hg_smooth_cement", "ing": {"ore": 2, "lumber": 3}, "lv": 8, "diff": 2, "field": "carpentry", "desc": "별채에 놓을 매끈한 잿돌 바닥을(를) 만든다."}, {"recipe_id": "r_hg_terrazzo", "name": "알돌 바닥 만들기", "out": "hg_terrazzo", "ing": {"lumber": 2, "reinforced_lumber": 2}, "lv": 15, "diff": 3, "field": "carpentry", "desc": "별채에 놓을 알돌 바닥을(를) 만든다."}, {"recipe_id": "r_hg_pink_check", "name": "분홍 바둑판 바닥 만들기", "out": "hg_pink_check", "ing": {"ore": 2, "lumber": 3}, "lv": 8, "diff": 2, "field": "carpentry", "desc": "별채에 놓을 분홍 바둑판 바닥을(를) 만든다."}, {"recipe_id": "r_hg_dots_floor", "name": "물방울 바닥 만들기", "out": "hg_dots_floor", "ing": {"ore": 2, "lumber": 3}, "lv": 8, "diff": 2, "field": "carpentry", "desc": "별채에 놓을 물방울 바닥을(를) 만든다."}, {"recipe_id": "r_hg_sand_floor", "name": "모래 바닥 만들기", "out": "hg_sand_floor", "ing": {"ore": 2, "lumber": 3}, "lv": 8, "diff": 2, "field": "carpentry", "desc": "별채에 놓을 모래 바닥을(를) 만든다."}, {"recipe_id": "r_hg_pebble_floor", "name": "조약돌 바닥 만들기", "out": "hg_pebble_floor", "ing": {"ore": 2, "lumber": 3}, "lv": 8, "diff": 2, "field": "carpentry", "desc": "별채에 놓을 조약돌 바닥을(를) 만든다."}, {"recipe_id": "r_hg_water_floor", "name": "물빛 바닥 만들기", "out": "hg_water_floor", "ing": {"lumber": 2, "reinforced_lumber": 2}, "lv": 15, "diff": 3, "field": "carpentry", "desc": "별채에 놓을 물빛 바닥을(를) 만든다."}, {"recipe_id": "r_hg_grass_floor", "name": "잔디 만들기", "out": "hg_grass_floor", "ing": {"ore": 2, "lumber": 3}, "lv": 8, "diff": 2, "field": "carpentry", "desc": "별채에 놓을 잔디을(를) 만든다."}, {"recipe_id": "r_hg_moss_stone", "name": "이끼 돌바닥 만들기", "out": "hg_moss_stone", "ing": {"lumber": 2, "reinforced_lumber": 2}, "lv": 15, "diff": 3, "field": "carpentry", "desc": "별채에 놓을 이끼 돌바닥을(를) 만든다."}, {"recipe_id": "r_hg_cloud_floor", "name": "구름 바닥 만들기", "out": "hg_cloud_floor", "ing": {"lumber": 2, "reinforced_lumber": 2}, "lv": 15, "diff": 3, "field": "carpentry", "desc": "별채에 놓을 구름 바닥을(를) 만든다."}]$J$::jsonb) x(recipe_id text, name text, out text, ing jsonb, lv int, diff int, field text, "desc" text)
on conflict (recipe_id) do nothing;

insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max)
select x.shop_id, x.item_id, x.price, 0, 10
  from jsonb_to_recordset($J$[{"shop_id": "capital_market", "item_id": "hp_clean_white", "price": 100}, {"shop_id": "river_market", "item_id": "hp_clean_white", "price": 100}, {"shop_id": "capital_market", "item_id": "hp_clean_greige", "price": 100}, {"shop_id": "river_market", "item_id": "hp_clean_greige", "price": 100}, {"shop_id": "capital_market", "item_id": "hp_panel_grey", "price": 270}, {"shop_id": "capital_market", "item_id": "hp_subway_white", "price": 270}, {"shop_id": "capital_market", "item_id": "hp_dots_pink", "price": 270}, {"shop_id": "capital_market", "item_id": "hp_gingham_berry", "price": 270}, {"shop_id": "capital_market", "item_id": "hp_little_stars", "price": 270}, {"shop_id": "capital_market", "item_id": "hp_leaves_green", "price": 270}, {"shop_id": "capital_market", "item_id": "hg_white_wood", "price": 90}, {"shop_id": "river_market", "item_id": "hg_white_wood", "price": 90}, {"shop_id": "capital_market", "item_id": "hg_oak_herring", "price": 200}, {"shop_id": "capital_market", "item_id": "hg_big_tile", "price": 200}, {"shop_id": "capital_market", "item_id": "hg_smooth_cement", "price": 200}, {"shop_id": "capital_market", "item_id": "hg_pink_check", "price": 200}, {"shop_id": "capital_market", "item_id": "hg_dots_floor", "price": 200}, {"shop_id": "capital_market", "item_id": "hg_sand_floor", "price": 200}, {"shop_id": "capital_market", "item_id": "hg_pebble_floor", "price": 200}, {"shop_id": "capital_market", "item_id": "hg_grass_floor", "price": 200}]$J$::jsonb) x(shop_id text, item_id text, price int)
on conflict do nothing;

update public.world_patch_notes set body = body || E'\n- [원거리] 월궁 사수·조련사(활·쇠뇌·취관)는 이제 화살·편전 대신 「탄약」을 씁니다. 근접의 기력처럼 공격마다 2를 쓰고, 영초 차·청령단 같은 영력 회복약과 쉬기로 채웁니다. 원정에서는 다른 직업처럼 따로 쓰지 않습니다.'
  || E'\n- [원거리] 가방·창고에 있던 화살·편전은 시세대로 전으로 돌려드렸습니다(알림으로 안내). 상점에서 화살·편전을 더 팔지 않고, 편전 제작법은 없앴습니다. 화살 제작법은 화살을 깎는 퀘스트에만 쓰이도록 남겨 두었습니다.'
  || E'\n- [퀘스트] 월궁 사수·조련사 첫 직업 퀘스트 등에서 주던 화살은 영초 차로 바꿨습니다.'
  || E'\n- [별채] 벽지 18가지·바닥재 13가지를 더했습니다 — 깔끔한 회벽·널벽, 사기 벽·잿돌 벽·살벽 같은 요즘 벽, 물방울·격자·별 무늬, 바닷가·바닷속·숲·하늘·노을·별 밤 벽화, 기둥을 그려 넣은 벽과 원목·사기판·알돌·모래·조약돌·물빛·잔디·이끼·구름 바닥입니다. 1단계는 상점에서 팔고, 모두 봉인 공예(벽지)·목공(바닥재)으로 만들 수 있습니다.'
where note_id = '3.8.0' and position('[원거리] 월궁 사수·조련사(활·쇠뇌·취관)는 이제' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261130100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
