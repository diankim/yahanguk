import json
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
from data import YARD, BOTH, FENCES, GROUNDS, MAIN_SHOPS, HANUL_SHOPS, RULES, TITLES

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
errors = []

dump = subprocess.run(['node', '-e', """
const out = {};
for (const f of ['draft', 'g1', 'g2', 'g3', 'g4', 'g5', 'g6', 'g7']) {
  const m = await import(process.argv[1] + '/' + f + '.js');
  for (const [k, v] of Object.entries(m.YARD)) out[k] = { name: v.name, W: v.W, D: v.D, top: v.top || 0, pet: v.pet || null, layer: v.layer || 'floor', glow: !!v.glow, sway: !!v.sway, foot: v.foot || null };
}
console.log(JSON.stringify(out));
""", '--input-type=module', os.path.join(ROOT, 'assets', 'js', 'housing', 'yard')], capture_output=True, text=True)
if dump.returncode:
    print(dump.stderr)
    sys.exit(1)
DEFS = json.loads(dump.stdout)

GRADE = lambda lv: 1 if lv <= 15 else 2 if lv <= 30 else 3 if lv <= 45 else 4
LOC = {'main': '백등 야시장', 'mix': '달맞이성', 'hanul': '달맞이성'}

items, recipes, fsrc, shops, meta = [], [], [], [], {}
shop_i = {'main': 0, 'hanul': 0}
for key, nm, grp, w, d, use, field, lv, mats, realm, src, _ in YARD:
    df = DEFS.get(key)
    if not df:
        errors.append('그림 없음: ' + key)
        continue
    if df['name'] != nm:
        errors.append(f'이름 다름: {key} {df["name"]} / {nm}')
    if (df['W'], df['D']) != (w, d):
        errors.append(f'크기 다름: {key}')
    g = GRADE(lv)
    pet = use or df['pet']
    tr = {'hk': key, 'kind': df['layer'], 'w': w, 'd': d, 'top': df['top'], 'cat': '마당', 'grade': g, 'yard': 'only'}
    if pet:
        tr['pet'] = pet
    if df.get('foot'):
        tr['foot'] = df['foot']
    iid = 'hf_' + key
    items.append(dict(item_id=iid, item_name=nm, category='furniture', tier=g,
                      description=f'마당 가구 · {grp}. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.',
                      stackable=False, minimum_level=lv, equipment_traits=tr, tradeable=True, reference_price=0, stack_size=1))
    recipes.append(dict(recipe_id='r_' + iid, recipe_name=nm + ' 만들기', output_item=iid, output_qty=1, ingredients=mats, required_location=LOC[realm],
                        description=f'별채 마당에 놓을 {nm}을(를) 만든다.', minimum_level=lv, recipe_difficulty=g, craft_field=field))
    if src == 'drop_normal':
        fsrc.append(dict(source='drop_normal', item_id=iid, chance=1))
    elif src == 'drop_guardian':
        fsrc.append(dict(source='drop_guardian', item_id=iid, chance=1))
        fsrc.append(dict(source='expedition', item_id=iid, chance=1))
    else:
        pool = HANUL_SHOPS if src == 'shop_hanul' else MAIN_SHOPS
        side = 'hanul' if src == 'shop_hanul' else 'main'
        for _ in range(2):
            shops.append(dict(shop_id=pool[shop_i[side] % len(pool)], item_id=iid))
            shop_i[side] += 1
    meta[key] = {'grade': g, 'lv': lv, 'grp': grp, **({'pet': pet} if pet and pet != df['pet'] else {})}
if len(meta) != 67:
    errors.append(f'마당 가구 수 {len(meta)}')

for kind, lst in (('paper', FENCES), ('ground', GROUNDS)):
    pre = 'hp_' if kind == 'paper' else 'hg_'
    for key, nm, scene, field, lv, mats in lst:
        iid = pre + key
        items.append(dict(item_id=iid, item_name=nm, category='furniture', tier=2,
                          description=('마당 담장' if kind == 'paper' else '마당 땅') + '. 별채 마당의 ' + ('둘레' if kind == 'paper' else '바닥') + '에 씁니다. 시간대와 날씨에 따라 빛깔이 물듭니다.',
                          stackable=False, minimum_level=lv, equipment_traits={'hk': key, 'kind': kind, 'cat': '담장' if kind == 'paper' else '마당 땅', 'grade': 2, 'yard': 'only', 'scene': scene},
                          tradeable=True, reference_price=0, stack_size=1))
        recipes.append(dict(recipe_id='r_' + iid, recipe_name=nm + ' 만들기', output_item=iid, output_qty=1, ingredients=mats, required_location=None,
                            description=f'별채 마당에 쓸 {nm}을(를) 만든다.', minimum_level=lv, recipe_difficulty=2, craft_field=field))

if errors:
    print('\n'.join('오류: ' + e for e in errors))
    sys.exit(1)

out = []
w = out.append
w(open(os.path.join(HERE, 'a_head.sql')).read())
w("""alter table public.world_housing drop constraint if exists world_housing_pet_room_check;
alter table public.world_housing add constraint world_housing_pet_room_check check (pet_room between 0 and 4);
alter table public.world_housing drop constraint if exists world_housing_look_room_check;
alter table public.world_housing add constraint world_housing_look_room_check check (look_room between 0 and 4);""")
w(f"""create or replace function public.world_housing_room_rules()
 returns jsonb language plpgsql immutable set search_path to ''
as $function$
begin
  return {J(RULES)};
end $function$;""")
w(open(os.path.join(HERE, 'b_rooms.sql')).read())
cols = ['item_id', 'item_name', 'category', 'tier', 'description', 'stackable', 'minimum_level', 'equipment_traits', 'tradeable', 'reference_price', 'stack_size']
typ = {'tier': 'int', 'stackable': 'boolean', 'minimum_level': 'int', 'equipment_traits': 'jsonb', 'tradeable': 'boolean', 'reference_price': 'bigint', 'stack_size': 'int'}
w(f"""insert into public.world_item_catalog({', '.join(cols)}, required_stats, rarity, acquisition_difficulty, drop_rate_modifier)
select {', '.join('x.' + c for c in cols)}, '{{}}'::jsonb, case x.tier when 1 then 'common' when 2 then 'uncommon' when 3 then 'rare' else 'epic' end, least(5, x.tier), 1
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
w(f"""update public.world_item_catalog i set reference_price = greatest(1,
    ceil(1.1 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)))
 where i.item_id in (select jsonb_array_elements_text({J(ids)}));""")
w(f"""insert into public.world_furniture_sources(source, item_id, chance) select x.source, x.item_id, x.chance from jsonb_to_recordset({J(fsrc)}) as x(source text, item_id text, chance numeric)
 where not exists (select 1 from public.world_furniture_sources s where s.source = x.source and s.item_id = x.item_id);""")
w(f"""insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select x.shop_id, x.item_id, (select greatest(1, round(i.reference_price * 1.3)) from public.world_item_catalog i where i.item_id = x.item_id), 1, 1, 2
  from jsonb_to_recordset({J(shops)}) as x(shop_id text, item_id text)
on conflict (shop_id, item_id) do update set base_price = excluded.base_price, daily_cap = excluded.daily_cap;""")
w(f"""update public.world_item_catalog set equipment_traits = equipment_traits || '{{"yard": true}}'::jsonb
 where item_id in (select jsonb_array_elements_text({J(['hf_' + k for k in BOTH])})) or (category = 'furniture' and equipment_traits ->> 'cat' = '동무 가구' and not equipment_traits ? 'yard');""")
w(f"""do $c$ begin
  if exists (select 1 from jsonb_array_elements_text({J(['hf_' + k for k in BOTH])}) k where not exists (select 1 from public.world_item_catalog i where i.item_id = k)) then raise exception '마당에도 놓을 가구 id가 없습니다'; end if;
  if exists (select 1 from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x where cr.recipe_id like 'r\\_hf\\_y\\_%' and not exists (select 1 from public.world_item_catalog m where m.item_id = x.key)) then raise exception '마당 가구 재료가 없습니다'; end if;
  if exists (select 1 from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text({J(ids)})) and i.reference_price < 1) then raise exception '마당 가구 시세'; end if;
end $c$;""")
w(open(os.path.join(HERE, 'c_titles.sql')).read())
w(f"""insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired)
select x.k, x.n, x.i, x.d, x.c, '{{}}'::jsonb, true, false, x.r, x.s, '별채', x.g, false from jsonb_to_recordset({J(TITLES)}) as x(k text, n text, i text, d text, c text, r jsonb, s int, g int)
on conflict (title_key) do nothing;""")
w(open(os.path.join(HERE, 'd_move.sql')).read())
w(open(os.path.join(HERE, 'e_stable.sql')).read())
w(open(os.path.join(HERE, 'f_village.sql')).read())

dst = os.path.join(HERE, '..', 'out', 'm_yard.sql')
os.makedirs(os.path.dirname(dst), exist_ok=True)
open(dst, 'w').write('\n'.join(out) + '\n')

JS = os.path.join(ROOT, 'assets', 'js', 'housing', 'yard', 'meta.js')
open(JS, 'w').write('export const YARD_META = ' + json.dumps(meta, ensure_ascii=False, separators=(',', ':')) + ';\n'
                    + 'export const YARD_BOTH = ' + json.dumps(BOTH) + ';\n'
                    + 'export const YARD_FENCES = ' + json.dumps({k: {'name': n, 'scene': s} for k, n, s, *_ in FENCES}, ensure_ascii=False) + ';\n'
                    + 'export const YARD_GROUNDS = ' + json.dumps({k: {'name': n, 'scene': s} for k, n, s, *_ in GROUNDS}, ensure_ascii=False) + ';\n')
print('썼음', dst, sum(len(x) for x in out), '바이트 ·', len(items), '물품 ·', len(recipes), '제작법 ·', len(shops), '상점 줄')
