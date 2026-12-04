lock table public.world_item_catalog, public.world_crafting_recipes in share row exclusive mode;

update public.world_item_catalog set minimum_level = 10
where coalesce(base_item_id, item_id) in ('w_blood3_b','thunder_glaive','star_bow','w_medic3_b','star_mirror','w_guard3_a','w_seal3_b');

update public.world_item_catalog set minimum_level = 5
where coalesce(base_item_id, item_id) in ('w_blood2_b','moon_blade');

update public.world_crafting_recipes set minimum_level = 10, recipe_difficulty = 3
where output_item in ('w_blood3_b','thunder_glaive','star_bow','w_medic3_b','star_mirror','w_guard3_a','w_seal3_b');

update public.world_crafting_recipes set minimum_level = 5, recipe_difficulty = 2
where output_item in ('w_blood2_b','moon_blade');

update public.world_crafting_recipes r set minimum_level = i.minimum_level
from public.world_item_catalog i
where i.item_id = r.output_item and r.output_item in ('scale_vest','spirit_mail','bronze_charm')
  and r.minimum_level <> i.minimum_level;

update public.world_crafting_recipes set recipe_difficulty = 3 where output_item = 'spirit_mail';

do $$
declare bad text;
begin
  select string_agg(i.item_id || ':' || i.minimum_level, ', ') into bad
  from public.world_item_catalog i
  where i.category in ('weapon','armor','hat','shoes','norigae','amulet','mask')
    and i.item_id not like 'exg\_%' and coalesce(i.base_item_id, i.item_id) not in ('raid_norigae','raid_amulet','raid_mask','n5_lighthouse')
    and i.minimum_level <> (array[1,5,10,15,20,32,42,47,53])[i.tier];
  if bad is not null then raise exception 'gear level mismatch: %', bad; end if;
  select string_agg(r.recipe_id, ', ') into bad
  from public.world_crafting_recipes r join public.world_item_catalog i on i.item_id = r.output_item
  where i.category in ('weapon','armor','hat','shoes','norigae','amulet','mask') and r.minimum_level <> i.minimum_level;
  if bad is not null then raise exception 'recipe level mismatch: %', bad; end if;
end $$;

update public.world_patch_notes set body = body || $pn$
- [장비] 같은 단계인데 장착 레벨이 다르게 적혀 있던 무기를 바로잡았습니다. 3단계 뇌문 대검·뇌철 언월도·성진 단궁·은침 침통·천문 방울·청강 등패와 환도·청강 봉인 사슬은 장착 Lv14 → Lv10(직업 기술 10단계 → 5단계), 2단계 청동 대검·월식 등패와 환도는 Lv2 → Lv5입니다. 위력과 보조 수치는 그대로이고, 제작법 레벨도 함께 맞췄습니다. 이미 끼고 있는 무기는 그대로 씁니다.
- [제작] 비늘 흉갑·영사 법의·청동 호신패의 제작법 레벨을 장착 레벨과 같게 맞췄습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204070000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
