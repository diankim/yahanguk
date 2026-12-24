create temp table yh_t1(id text primary key, field text, ing jsonb) on commit drop;
insert into yh_t1
select i.item_id,
  case when i.category = 'weapon' then case i.equipment_traits ->> 'weapon_type' when 'melee' then 'smithing' when 'ranged' then 'carpentry' else 'artifice' end
       when i.category = 'hat' then 'weaving' when i.category = 'shoes' then 'leatherwork' when i.category = 'norigae' then 'artifice'
       when i.category = 'amulet' then 'sealing' else 'carpentry' end,
  case when i.category = 'weapon' then case i.equipment_traits ->> 'weapon_type' when 'melee' then '{"ore": 2, "wood": 1}' when 'ranged' then '{"wood": 3, "herb": 1}' else '{"wood": 1, "herb": 2, "charcoal": 1}' end
       when i.category in ('hat', 'shoes') then '{"herb": 2, "wood": 1}'
       when i.category in ('norigae', 'amulet') then '{"wood": 1, "herb": 1, "charcoal": 1}'
       else '{"wood": 3}' end::jsonb
from public.world_item_catalog i
where i.tier = 1 and i.category in ('weapon', 'hat', 'shoes', 'norigae', 'amulet', 'mask') and i.item_id !~ '_hq$'
  and not exists (select 1 from public.world_crafting_recipes r where r.output_item = i.item_id);

do $c$ begin if (select count(*) from yh_t1) <> 35 then raise exception '1단계 제작법 대상이 35가 아님: %', (select count(*) from yh_t1); end if; end $c$;

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description,
  minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_' || t.id, i.item_name || ' 만들기', t.id, 1, t.ing, 'field_knife', (select required_tool_tier from public.world_crafting_recipes where recipe_id = 'r_a1_iron'), '야행국 본부 정청', i.item_name || '을(를) 만든다.',
  1, null, 1, 0, null, 1, t.field
from yh_t1 t join public.world_item_catalog i on i.item_id = t.id;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, stack_size, tradeable, minimum_level,
  required_stats, equipment_traits, reference_price, quality_grade, base_item_id)
select b.item_id || '_hq', b.item_name || ' (우수)', b.category, b.tier, b.description || ' ' || public.world_item_hq_note(b.item_id, b.category),
  false, 1, true, b.minimum_level, '{}'::jsonb, public.world_item_hq_traits(b.equipment_traits), 0, 1, b.item_id
from public.world_item_catalog b where b.item_id in (select id from yh_t1)
on conflict (item_id) do nothing;

update public.world_item_catalog set reference_price = reference_price where item_id in (select id from yh_t1);

update public.world_patch_notes set body = body || E'\n- [장비] 1단계 무기와 장신구(관모·신·노리개·호신부·탈)를 모두 제작할 수 있게 했습니다. 1단계 채집 재료로 만들고, 우수품도 나옵니다.\n- [깊은 우물] 넓은 화면에서 도구 칸이 줄 전체에 흩어지던 것을 모아 보이게 했습니다.'
where note_id = '5.0.0';

update public.world_app_meta set value = '20261224120000' where key = 'db_version';
