import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'

dump = subprocess.run(['node', '--input-type=module', '-e', """
const m = await import(process.argv[1]);
const out = {};
for (const [k, v] of Object.entries(m.LV_FUR)) out[k] = { name: v.name, grade: v.grade, W: v.W, D: v.D, top: v.top || 0, pet: v.pet || null, layer: v.layer, cat: v.cat };
console.log(JSON.stringify(out));
""", os.path.join(ROOT, 'assets', 'js', 'housing', 'living_furn.js')], capture_output=True, text=True)
if dump.returncode:
    print(dump.stderr)
    sys.exit(1)
DEFS = json.loads(dump.stdout)

SHOPS = ['capital_market', 'astral_market', 'frontier_market', 'night_office_store', 'north_market', 'river_market', 'south_market', 'underworld_market']
LV = {1: 1, 2: 8, 3: 15}
ITEMS = [
    ('lv_jangchim', 'weaving', {'silk': 1, 'river_reed': 3}, 'shop'),
    ('lv_long_bench', 'carpentry', {'wood': 6, 'resin': 1}, 'shop'),
    ('lv_baduk', 'carpentry', {'wood': 4, 'resin': 1, 'ore': 2}, 'shop'),
    ('lv_yut', 'weaving', {'river_reed': 4, 'wood': 1}, 'shop'),
    ('lv_tea', 'artifice', {'wood': 3, 'lacquer': 1, 'ore': 2}, 'shop'),
    ('lv_longtable', 'carpentry', {'wood': 6, 'resin': 2}, 'shop'),
    ('lv_soban_meal', 'cooking', {'hf_soban': 1, 'dish_chestnut_rice': 1, 'dish_greens': 1, 'dish_mushroom_soup': 1}, None),
    ('lv_boryo', 'weaving', {'silk': 3, 'river_reed': 4}, 'drop_normal'),
    ('lv_gyoui', 'carpentry', {'lumber': 3, 'lacquer': 1, 'silk': 1}, 'drop_normal'),
    ('lv_mungap', 'carpentry', {'lumber': 4, 'lacquer': 2, 'iron_ingot': 1}, 'drop_normal'),
    ('lv_shelf', 'carpentry', {'lumber': 4, 'lacquer': 1}, 'drop_normal'),
    ('lv_geomungo', 'carpentry', {'lumber': 3, 'lacquer': 1, 'spirit_thread': 1}, 'drop_normal'),
    ('lv_embroider', 'weaving', {'lumber': 1, 'silk': 2, 'spirit_thread': 1}, 'drop_normal'),
    ('lv_longtable_cloth', 'weaving', {'hf_lv_longtable': 1, 'silk': 2}, None),
    ('lv_duriban', 'carpentry', {'lumber': 5, 'lacquer': 2}, 'drop_normal'),
    ('lv_sunrug', 'weaving', {'river_reed': 6, 'silk': 1}, 'drop_normal'),
    ('lv_sabang', 'carpentry', {'lumber': 3, 'reinforced_lumber': 2, 'lacquer': 1}, 'drop_guardian'),
    ('lv_clock', 'artifice', {'reinforced_lumber': 1, 'iron_ingot': 3, 'mirror_shard': 1}, 'drop_guardian'),
    ('lv_mirror', 'artifice', {'lacquer': 3, 'mirror_shard': 1, 'reinforced_lumber': 1}, 'drop_guardian'),
    ('lv_sabangdeung', 'artifice', {'reinforced_lumber': 1, 'fine_paper': 2, 'spirit_dust': 2}, 'drop_guardian'),
    ('lv_duriban_cloth', 'weaving', {'hf_lv_duriban': 1, 'silk': 3, 'talisman_thread': 1}, None),
    ('lv_duriban_feast', 'cooking', {'hf_lv_duriban_cloth': 1, 'dish_chestnut_rice': 4, 'dish_minari_pancake': 2, 'dish_lotus_braise': 2, 'dish_potato_braise': 2}, None),
    ('lv_longtable_feast', 'cooking', {'hf_lv_longtable_cloth': 1, 'dish_sweet_candy': 2, 'dish_chestnut_rice': 2, 'dish_mushroom_soup': 2, 'dish_potato_braise': 2}, None),
]

errors = []
if set(k for k, *_ in ITEMS) != set(DEFS):
    errors.append('그림과 목록이 다릅니다: ' + str(set(DEFS) ^ set(k for k, *_ in ITEMS)))
items, recipes, fsrc, shops = [], [], [], []
si = 0
for key, field, mats, src in ITEMS:
    df = DEFS[key]
    g = df['grade']
    lv = LV[g]
    tr = {'hk': key, 'kind': df['layer'], 'w': df['W'], 'd': df['D'], 'cat': df['cat'], 'grade': g}
    if df['top']:
        tr['top'] = df['top']
    if df['pet']:
        tr['pet'] = df['pet']
    if df['W'] * df['D'] < 4:
        tr['cabin'] = True
    iid = 'hf_' + key
    items.append(dict(item_id=iid, item_name=df['name'], category='furniture', tier=g,
                      description=f'별채 가구 · {df["cat"]}. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.',
                      stackable=False, minimum_level=lv, equipment_traits=tr, tradeable=True, reference_price=0, stack_size=1))
    base = next((m for m in mats if m.startswith('hf_')), None)
    desc = f'{df["name"]}을(를) 만든다.' if not base else f'{DEFS[base[3:]]["name"] if base[3:] in DEFS else "개다리소반"}을(를) 꾸며 {df["name"]}을(를) 만든다.'
    recipes.append(dict(recipe_id='r_' + iid, recipe_name=df['name'] + ' 만들기', output_item=iid, output_qty=1, ingredients=mats, required_location=None,
                        description=desc, minimum_level=lv, recipe_difficulty=g, craft_field=field))
    if src == 'drop_normal':
        fsrc.append(dict(source='drop_normal', item_id=iid, chance=1))
    elif src == 'drop_guardian':
        fsrc.append(dict(source='drop_guardian', item_id=iid, chance=1))
        fsrc.append(dict(source='expedition', item_id=iid, chance=1))
    elif src == 'shop':
        for _ in range(2):
            shops.append(dict(shop_id=SHOPS[si % len(SHOPS)], item_id=iid))
            si += 1

if errors:
    print('\n'.join('오류: ' + e for e in errors))
    sys.exit(1)

out = []
w = out.append
cols = ['item_id', 'item_name', 'category', 'tier', 'description', 'stackable', 'minimum_level', 'equipment_traits', 'tradeable', 'reference_price', 'stack_size']
typ = {'tier': 'int', 'stackable': 'boolean', 'minimum_level': 'int', 'equipment_traits': 'jsonb', 'tradeable': 'boolean', 'reference_price': 'bigint', 'stack_size': 'int'}
w(f"""insert into public.world_item_catalog({', '.join(cols)}, required_stats, rarity, acquisition_difficulty, drop_rate_modifier)
select {', '.join('x.' + c for c in cols)}, '{{}}'::jsonb, case x.tier when 1 then 'common' when 2 then 'uncommon' else 'rare' end, least(5, x.tier), 1
  from jsonb_to_recordset({J(items)}) as x({', '.join(c + ' ' + typ.get(c, 'text') for c in cols)})
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, minimum_level = excluded.minimum_level,
  equipment_traits = excluded.equipment_traits, tradeable = excluded.tradeable;""")
rc = ['recipe_id', 'recipe_name', 'output_item', 'output_qty', 'ingredients', 'required_location', 'description', 'minimum_level', 'recipe_difficulty', 'craft_field']
rt = {'output_qty': 'int', 'ingredients': 'jsonb', 'minimum_level': 'int', 'recipe_difficulty': 'int'}
w(f"""insert into public.world_crafting_recipes({', '.join(rc)}, required_tool_tier, quality_bonus, required_skill, required_skill_rank)
select {', '.join('x.' + c for c in rc)}, 1, 0, null, 1
  from jsonb_to_recordset({J(recipes)}) as x({', '.join(c + ' ' + rt.get(c, 'text') for c in rc)})
on conflict (recipe_id) do update set recipe_name = excluded.recipe_name, ingredients = excluded.ingredients, required_location = excluded.required_location,
  minimum_level = excluded.minimum_level, description = excluded.description, recipe_difficulty = excluded.recipe_difficulty, craft_field = excluded.craft_field;""")
ids = [i['item_id'] for i in items]
for _ in range(3):
    w(f"""update public.world_item_catalog i set reference_price = greatest(1,
    ceil(1.1 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)))
 where i.item_id in (select jsonb_array_elements_text({J(ids)}));""")
w(f"""insert into public.world_furniture_sources(source, item_id, chance) select x.source, x.item_id, x.chance from jsonb_to_recordset({J(fsrc)}) as x(source text, item_id text, chance numeric)
 where not exists (select 1 from public.world_furniture_sources s where s.source = x.source and s.item_id = x.item_id);""")
w(f"""insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select x.shop_id, x.item_id, (select greatest(1, i.reference_price) from public.world_item_catalog i where i.item_id = x.item_id), 0, 10, null
  from jsonb_to_recordset({J(shops)}) as x(shop_id text, item_id text)
on conflict (shop_id, item_id) do update set base_price = excluded.base_price;""")
w(f"""do $c$ begin
  if exists (select 1 from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x where cr.recipe_id like 'r\\_hf\\_lv\\_%' and not exists (select 1 from public.world_item_catalog m where m.item_id = x.key)) then raise exception '거실 가구 재료가 없습니다'; end if;
  if exists (select 1 from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text({J(ids)})) and i.reference_price < 1) then raise exception '거실 가구 시세'; end if;
end $c$;""")

dst = os.path.join(HERE, '..', 'out', 'l_living.sql')
open(dst, 'w').write('\n'.join(out) + '\n')
print('썼음', dst, len(items), '물품 ·', len(recipes), '제작법 ·', len(shops), '상점 줄 ·', len(fsrc), '떨굼 줄')
