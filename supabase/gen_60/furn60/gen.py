import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
import data as D
import data_60

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'

dump = subprocess.run(['node', '--input-type=module', '-e', """
const f = await import(process.argv[1]), all = await import(process.argv[2]);
const pick = o => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, { name: v.name, grade: v.grade, W: v.W, D: v.D, top: v.top || 0, pet: v.pet || null, petKind: v.petKind || null,
  layer: v.layer, cat: v.cat, yard: v.yard || null, use: v.use || null, glow: !!v.glow, anim: !!v.anim, tank: v.tank || 0, w: v.w, h: v.h, kind: v.kind }]));
const names = []; for (const o of [all.FUR, all.WALL, all.PAPER, all.GROUND]) for (const [k, v] of Object.entries(o)) if (!k.startsWith('f6_')) names.push(v.name);
console.log(JSON.stringify({ FUR: pick(f.F60_FUR), WALL: pick(f.F60_WALL), PAPER: pick(f.F60_PAPER), GROUND: pick(f.F60_GROUND), names }));
""", os.path.join(ROOT, 'assets', 'js', 'housing', 'furn60.js'), os.path.join(ROOT, 'assets', 'js', 'housing', 'furniture.js')], capture_output=True, text=True)
if dump.returncode:
    print(dump.stderr)
    sys.exit(1)
JS = json.loads(dump.stdout)

BASE_MATS = {'wood', 'lumber', 'resin', 'lacquer', 'silk', 'river_reed', 'ore', 'iron_ingot', 'reinforced_lumber', 'fine_paper', 'spirit_dust', 'mirror_shard', 'spirit_thread',
             'talisman_thread', 'coconut_fiber', 'turmeric_root', 'red_spice_pod', 'lotus_seed', 'palm_sugar', 'bamboo_shoot_husk', 'blue_salt', 'kelp_scale_shell', 'volcanic_glass',
             'cold_ember_filings', 'inkrain_bark', 'yak_wool', 'pooled_light_shard', 'dawn_scale', 'steel_ingot', 'herb', 'seal_paper', 'moon_moss', 'flow_essence'}
MATS60 = {x[0] for x in data_60.ITEMS}
MATS = BASE_MATS | MATS60
FIELDS = set(D.FIELD_KO)

errors, notes = [], []
tables = [('FUR', 'hf_', D.FUR), ('WALL', 'hf_', D.WALL), ('PAPER', 'hp_', D.PAPER), ('GROUND', 'hg_', D.GROUND)]
for t, _, tab in tables:
    if set(tab) != set(JS[t]):
        errors.append(f'{t} 그림과 표가 다릅니다: {sorted(set(tab) ^ set(JS[t]))}')
seen = set(JS['names'])
for t, _, _ in tables:
    for k, v in JS[t].items():
        if v['name'] in seen:
            errors.append(f'이름 겹침: {v["name"]} ({k})')
        seen.add(v['name'])

items, recipes, fsrc, shops, propose = [], [], [], [], []
si = 0
count = {}
for t, pre, tab in tables:
    for key, (src, field, lv, mats) in tab.items():
        df = JS[t].get(key)
        if not df:
            continue
        g = df['grade']
        if t == 'FUR':
            tr = {'hk': key, 'kind': df['layer'], 'w': df['W'], 'd': df['D'], 'cat': df['cat'], 'grade': g}
            if df['top']: tr['top'] = df['top']
            if df['pet']: tr['pet'] = df['pet']
            if df['tank']: tr['tank'] = df['tank']
            if df['yard']: tr['yard'] = df['yard']
            if df['W'] * df['D'] < 4 and df['layer'] != 'rug': tr['cabin'] = True
            cat = df['cat']
        elif t == 'WALL':
            tr = {'hk': key, 'kind': 'wall', 'wall': df['kind'], 'ww': df['w'], 'wh': df['h'], 'cat': df['cat'], 'grade': g}
            cat = df['cat']
        else:
            tr = {'hk': key, 'kind': 'paper' if t == 'PAPER' else 'ground', 'grade': g}
            cat = '벽지' if t == 'PAPER' else '바닥재'
        iid = pre + key
        sqlsrc = src in D.SQL_SRC
        if src not in D.SQL_SRC and src not in D.PROPOSE_SRC:
            errors.append(f'{key}: 모르는 얻는 길 {src}')
        if sqlsrc:
            if field not in FIELDS: errors.append(f'{key}: 분야 {field}')
            for m in mats:
                if m not in MATS: errors.append(f'{key}: 재료 없음 {m}')
        count[src] = count.get(src, 0) + 1
        how = {'shop': '상점에서 사거나 만듭니다.', 'shop60': '물레터 장에서 사거나 만듭니다.', 'drop_normal': '토벌에서 드물게 나오거나 만듭니다.',
               'drop_guardian': '우두머리 토벌·원정 완주에서 드물게 나오거나 만듭니다.', 'raid_world': '서버 보스 토벌 보상으로 나오거나 만듭니다.'}.get(src, '')
        items.append(dict(item_id=iid, item_name=df['name'], category='furniture', tier=g,
                          description=f'별채 가구 · {cat}. {how} 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.'.replace('  ', ' '),
                          stackable=False, minimum_level=lv, equipment_traits=tr, tradeable=sqlsrc, reference_price=0, stack_size=1))
        if not sqlsrc:
            propose.append(dict(item_id=iid, name=df['name'], src=src, why=D.PROPOSE_SRC.get(src, '')))
            continue
        recipes.append(dict(recipe_id='r_' + iid, recipe_name=df['name'] + ' 만들기', output_item=iid, output_qty=1, ingredients=mats,
                            required_location=None, description=f'별채에 놓을 {df["name"]}을(를) 만든다.', minimum_level=lv, recipe_difficulty=min(g, 4), craft_field=field))
        dom = D.DOMAINS_60 if any(m in MATS60 for m in mats) else None
        if src == 'drop_normal':
            fsrc.append(dict(source='drop_normal', item_id=iid, chance=1, domains=dom))
        elif src == 'drop_guardian':
            fsrc.append(dict(source='drop_guardian', item_id=iid, chance=1, domains=dom))
            fsrc.append(dict(source='expedition', item_id=iid, chance=1, domains=dom))
        elif src == 'raid_world':
            fsrc.append(dict(source='raid_world', item_id=iid, chance=1, domains=None))
        elif src == 'shop':
            for _ in range(2):
                shops.append(dict(shop_id=D.SHOPS[si % len(D.SHOPS)], item_id=iid, mul=1, cap=None))
                si += 1
        elif src == 'shop60':
            shops.append(dict(shop_id=D.SHOP60, item_id=iid, mul=1.3, cap=2))

fields = {}
for r in recipes:
    fields[r['craft_field']] = fields.get(r['craft_field'], 0) + 1
flag = '--check' in sys.argv
print('가구', len(items), '· 제작법', len(recipes), '· 상점 줄', len(shops), '· 떨굼 줄', len(fsrc), '· 제안(엔진 연결 따로)', len(propose))
print('얻는 길', {D.SRC_LABEL.get(k, k): v for k, v in count.items()})
print('분야', {D.FIELD_KO[k]: v for k, v in fields.items()})
if errors:
    print('\n'.join('오류: ' + e for e in errors))
    sys.exit(1)
if flag:
    sys.exit(0)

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
ids = [r['output_item'] for r in recipes]
w(f"""update public.world_item_catalog i set reference_price = greatest(1,
    ceil(1.1 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)))
 where i.item_id in (select jsonb_array_elements_text({J(ids)}));""")
allids = [it['item_id'] for it in items]
w(f"""alter table public.world_furniture_sources add column if not exists domains text[];
delete from public.world_furniture_sources where item_id ~ '^h[fpg]_f6_' and not (item_id = any(array(select jsonb_array_elements_text({J(allids)}))));
delete from public.world_shop_catalog where item_id ~ '^h[fpg]_f6_' and not (item_id = any(array(select jsonb_array_elements_text({J(allids)}))));
delete from public.world_crafting_recipes where output_item ~ '^h[fpg]_f6_' and not (output_item = any(array(select jsonb_array_elements_text({J(allids)}))));
delete from public.world_item_catalog i where i.item_id ~ '^h[fpg]_f6_' and not (i.item_id = any(array(select jsonb_array_elements_text({J(allids)}))))
  and not exists (select 1 from public.world_characters c where c.inventory ? i.item_id) and not exists (select 1 from public.world_storage s where s.items ? i.item_id);""")
w(f"""insert into public.world_furniture_sources(source, item_id, chance, domains) select x.source, x.item_id, x.chance, x.domains from jsonb_to_recordset({J(fsrc)}) as x(source text, item_id text, chance numeric, domains text[])
 where not exists (select 1 from public.world_furniture_sources s where s.source = x.source and s.item_id = x.item_id);
update public.world_furniture_sources s set domains = x.domains from jsonb_to_recordset({J(fsrc)}) as x(source text, item_id text, chance numeric, domains text[])
 where s.source = x.source and s.item_id = x.item_id and s.domains is distinct from x.domains;""")
w("""create or replace function pg_temp.yh_fix_all(p_fn regprocedure, p_old text, p_new text, p_n int) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_fn); n int;
begin
  n := (length(d) - length(replace(d, p_old, ''))) / length(p_old);
  if n <> p_n then raise exception 'yh_fix_all % : % 번 나옴(기대 %) — %', p_fn, n, p_n, left(p_old, 60); end if;
  execute replace(d, p_old, p_new);
end $f$;
do $c$ begin
  if position('furn_region' in pg_get_functiondef('public.world_housing_roll(uuid,text,numeric,text)'::regprocedure)) = 0 then
    perform pg_temp.yh_fix_all('public.world_housing_roll(uuid,text,numeric,text)'::regprocedure,
      'where source = p_source and chance > 0 order by',
      'where source = p_source and chance > 0 and (domains is null or (select r.territory_id from public.world_map_regions r where r.region_id = nullif(current_setting(''yh.furn_region'', true), '''')) = any(domains)) order by', 1);
  end if;
  if position('furn_region' in pg_get_functiondef('public.world_housing_event_trg()'::regprocedure)) = 0 then
    perform pg_temp.yh_fix_all('public.world_housing_event_trg()'::regprocedure,
      E'declare p jsonb := coalesce(new.payload, ''{}''::jsonb);\nbegin\n',
      E'declare p jsonb := coalesce(new.payload, ''{}''::jsonb);\nbegin\n  perform set_config(''yh.furn_region'', coalesce(p ->> ''region_id'', ''''), true);\n', 1);
  end if;
end $c$;""")
w(f"""insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select x.shop_id, x.item_id, (select greatest(1, ceil(i.reference_price * x.mul)) from public.world_item_catalog i where i.item_id = x.item_id), 0, 10, x.cap
  from jsonb_to_recordset({J(shops)}) as x(shop_id text, item_id text, mul numeric, cap int)
 where exists (select 1 from public.world_shop_catalog s where s.shop_id = x.shop_id)
on conflict (shop_id, item_id) do update set base_price = excluded.base_price, daily_cap = excluded.daily_cap;""")
w(f"""do $c$ begin
  if exists (select 1 from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x where cr.output_item in (select jsonb_array_elements_text({J(ids)})) and not exists (select 1 from public.world_item_catalog m where m.item_id = x.key)) then raise exception '6.0 가구 재료가 없습니다'; end if;
  if exists (select 1 from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text({J(ids)})) and i.reference_price < 1) then raise exception '6.0 가구 시세'; end if;
end $c$;""")
dst = os.path.join(HERE, '..', 'out', 'n_furn60.sql')
os.makedirs(os.path.dirname(dst), exist_ok=True)
open(dst, 'w').write('\n'.join(out) + '\n')
json.dump(propose, open(os.path.join(HERE, '..', 'out', 'n_furn60_propose.json'), 'w'), ensure_ascii=False, indent=1)
print('썼음', dst)
