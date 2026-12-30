import hashlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'jobs'))
import data as D
import data_60 as W
import gear_50 as G10
import weapons60 as WP

errors, warns = [], []
LIVE = json.load(open(os.path.join(HERE, 'ref', 'live.json')))
HFISH = json.load(open(os.path.join(HERE, '..', 'world', 'ref', 'hanul_fish.json')))['fish']
J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
REG = {r['id']: r for r in W.REGIONS}

src = open(os.path.join(HERE, '..', '..', 'gen_500', 'mzt', 'gen.py')).read()
ns = {}
exec(src[:src.index('items, recipes, lines = [], [], []')], ns)
MZT10 = {r[2]: r for r in ns['ITEMS'] if r[0] == 10}
MZT_REC = ns['rec']

KEEP = G10.KEEP | {'req_line', 'life_slot'}


def scale(tr, power=None):
    out = {}
    for k, v in tr.items():
        if k in KEEP or not isinstance(v, (int, float)) or k.startswith('mz_') or k in ('named_wt', 'req_rank'):
            out[k] = v
        elif k == 'power':
            out[k] = power
        else:
            x = v * D.MUL
            out[k] = round(x) if abs(x) >= 10 else round(x * 2) / 2
            if out[k] == int(out[k]): out[k] = int(out[k])
    return out


G10_BY = {g['id']: g for g in G10.GEAR}
T10_BY = {t['id']: t for t in G10.TOOLS}
mat_ids = {i[0] for i in W.ITEMS} | set(LIVE['ids'])
named_ids = {f[0] for f in HFISH if f[6]} | {f[0] for f in W.NAMED_FISH}
place = REG[D.PLACE]['name']

items, recipes, drows, tool_lines, mz_items, mz_recipes, mz_lines = [], [], [], [], [], [], []


def chk_mats(owner, mats):
    for m, n in mats.items():
        if m not in mat_ids: errors.append(f'{owner}: 재료 없음 {m}')
        if m in named_ids: errors.append(f'{owner}: 일반 장비에 명어 재료 {m}(4.1.4o)')
        if not (isinstance(n, int) and n > 0): errors.append(f'{owner}: 재료 수 {m}={n}')


for old, new, nm, desc, field, mats in D.GEAR:
    o = G10_BY.get(old)
    if not o:
        errors.append(f'10단계 짝 없음: {old}')
        continue
    tr = scale(o['traits'], D.POWER if 'power' in o['traits'] else None)
    items.append(dict(item_id=new, item_name=nm, category=o['cat'], tier=D.TIER, description=desc, minimum_level=D.LV, equipment_traits=tr, prev=old))
    recipes.append(dict(recipe_id='r_' + new, recipe_name=nm + ' 만들기', output_item=new, output_qty=1, ingredients=mats, required_location=place,
                        description=nm + '을(를) 만든다.', minimum_level=D.LV, recipe_difficulty=D.DIFF_GEAR, craft_field=field))
    if field != o['field']: warns.append(f'{new}: 제작 분야가 10단계({o["field"]})와 다름 → {field}')
    chk_mats(new, mats)
    for mk in o['drop']:
        boss = mk == 'boss'
        drows.append(dict(item_id=new, mechanic_key=mk, chance_normal=0 if boss else D.DROP['normal'], chance_elite=D.DROP['boss_elite'] if boss else D.DROP['elite']))
for old, new, nm, desc, field, mats in D.TOOLS:
    o = T10_BY.get(old)
    if not o:
        errors.append(f'10단계 도구 짝 없음: {old}')
        continue
    tr = scale(o['traits'])
    tr['req_rank'] = D.TOOL_RANK
    if o['kind'] == 'rod': tr['req_line'] = 'fishing'
    items.append(dict(item_id=new, item_name=nm, category='tool', tier=D.TIER, description=desc, minimum_level=D.LV, equipment_traits=tr, prev=old))
    recipes.append(dict(recipe_id='r_' + new, recipe_name=nm + ' 만들기', output_item=new, output_qty=1, ingredients=mats, required_location=place,
                        description=desc, minimum_level=D.LV, recipe_difficulty=D.DIFF_TOOL, craft_field=field))
    tool_lines.append(dict(item_id=new, line=o['kind']))
    chk_mats(new, mats)

rod11 = next(i for i in items if i['item_id'] == 'lt_rod_t11')['equipment_traits']
SKILL = ns['SKILL']
for slot, old, new, nm, field, kind, land, ex, over, desc, line in D.MZ:
    o = MZT10.get(old)
    if not o:
        errors.append(f'10단계 명장품 짝 없음: {old}')
        continue
    cat = o[1]
    tr = scale(o[8])
    if 'req_rank' in tr: tr['req_rank'] = D.TOOL_RANK
    plus = over.pop('rod_plus', None) if isinstance(over, dict) else None
    tr.update(over)
    if plus:
        for k in ('fish_bite_pct', 'fish_rare_pct', 'fish_size_pct'):
            tr[k] = rod11[k] + plus
    ser = [D.SERIN[k] for k in kind] if isinstance(kind, list) else D.SERIN[kind]
    ns['TIER'][11] = dict(lv_acc=D.MZ_LV['acc'], lv_tool=D.MZ_LV['tool'], loc=place, common=D.COMMON)
    mats = MZT_REC(slot, 11, field, ser, land, ex)
    lv = D.MZ_LV['tool'] if cat == 'tool' else D.MZ_LV['acc']
    mz_items.append(dict(item_id=new, item_name=nm, category=cat, tier=D.TIER, description=desc, minimum_level=lv, equipment_traits=tr, prev=old))
    mz_recipes.append(dict(recipe_id='r_' + new, recipe_name=nm, output_item=new, ingredients=mats, required_location=place, description=desc,
                           minimum_level=lv, recipe_difficulty=D.TIER, craft_field=field, required_skill=SKILL[field]))
    if line and line != 'night': mz_lines.append(dict(item_id=new, line=line))
    for m in mats:
        if m not in mat_ids and m not in D.SERIN.values(): errors.append(f'{new}: 재료 없음 {m}')
        if m in named_ids: errors.append(f'{new}: 명어 재료')
if len(mz_items) != len(MZT10): errors.append(f'명장품 수 {len(mz_items)} ≠ 10단계 {len(MZT10)}')

serin_rows = [dict(item_id=W_[7][0], item_name=W_[7][1], description=D.SERIN_DESC[W_[7][0]]) for W_ in W.MEISHO]
mei_rows = []
phases = {}
for mid, mname, kind, rid, node, ph, (w1, w2), (sid, sname) in W.MEISHO:
    nodes = W.NODES.get(rid) or []
    hit = [(h, i) for h, row in enumerate(nodes) for i, n in enumerate(row) if n == node]
    if len(hit) != 1:
        errors.append(f'명소 {mid}: 답사 지점 「{node}」를 {rid}에서 {len(hit)}번 찾음')
        continue
    h, i = hit[0]
    nid = 'h6land/node/' + '/'.join([rid, str(h), str(i)])
    sort, desc = D.MEISHO_EXTRA[mid]
    phases[ph] = phases.get(ph, 0) + 1
    mei_rows.append(dict(meisho_id=mid, meisho_name=mname, region_id=rid, node_key=nid, kind=kind, phase=ph, weather=w1, weather2=w2, min_level=REG[rid]['lv'], description=desc, sort=sort))
if phases.get('night'): errors.append('명소 ⑥에 삼경')

fish_rows, goods, rub_rows, baits = [], [], [], {}
furn = open(os.path.join(ROOT, 'assets', 'js', 'housing', 'furniture.js')).read()
for k, (fid, nm, rid, hab, ph, wk) in enumerate(W.NAMED_FISH):
    smin, smax, desc, bl = D.NAMED_EXTRA[fid]
    fish_rows.append(dict(fish_id=fid, fish_name=nm, habitat=hab, phase=ph, weather=wk, min_level=D.NAMED_LEVEL[rid], size_min=smin, size_max=smax,
                          description=desc, ground=rid, n=k + 1))
    ok = [b for b in bl if any(f[0] == b and f[1] == hab and not f[6] and f[2] in ('common', 'uncommon', 'rare') for f in HFISH)]
    if len(ok) < 3: errors.append(f'명어 {fid}: 같은 물 갈래 범·양·진 미끼 셋 아래 {ok}')
    for b in bl: baits.setdefault(b, []).append(fid)
    if ph == 'night': errors.append(f'명어 {fid} 삼경')
    if 'rubbing_' + fid not in furn: warns.append(f'탁본 그림 없음: rubbing_{fid} (furniture.js) — 탁본 액자는 그림이 생긴 뒤 넣음')
for iid, nm, fid, fx, desc, field, mats in D.NAMED_GOODS:
    m = dict({fid: 1}, **mats)
    for x in mats:
        if x not in mat_ids: errors.append(f'명어 요리 {iid}: 재료 없음 {x}')
    goods.append(dict(item_id=iid, item_name=nm, description=desc, use_fx=fx, recipe=m, field=field))

taken_names = set(LIVE['items']) | {i[1] for i in W.ITEMS} | {WP.name_of(j, k, t) for j in WP.FORMS60 for k in (0, 1) for t in range(11)}
taken_ids = set(LIVE['ids']) | {i[0] for i in W.ITEMS}
seen_n, seen_i = set(), set()
for x in items + mz_items + serin_rows + [dict(item_id=g['item_id'], item_name=g['item_name']) for g in goods]:
    if x['item_name'] in taken_names or x['item_name'] in seen_n: errors.append(f'이름 겹침: {x["item_name"]}')
    if x['item_id'] in taken_ids or x['item_id'] in seen_i: errors.append(f'id 겹침: {x["item_id"]}')
    seen_n.add(x['item_name']); seen_i.add(x['item_id'])
for f in fish_rows:
    if f['fish_name'] in LIVE['fish']: errors.append(f'어종 이름 겹침 {f["fish_name"]}')
for x in items + mz_items:
    if x['minimum_level'] != D.LV: errors.append(f'장비 레벨 {x["item_id"]} {x["minimum_level"]}')
for c in D.T60:
    if not re.fullmatch(r'[a-z_]+', c): errors.append('t60 계열 키 ' + c)
t60_names = list(D.T60.values())
if len(set(t60_names)) != len(t60_names): errors.append('t60 이름 겹침')

out = []
w = out.append
w("""create or replace function pg_temp.yh_fix_all(p_fn regprocedure, p_old text, p_new text, p_n int) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_fn); n int;
begin
  n := (length(d) - length(replace(d, p_old, ''))) / length(p_old);
  if n <> p_n then raise exception 'yh_fix_all % : % 번 나옴(기대 %) — %', p_fn, n, p_n, left(p_old, 60); end if;
  execute replace(d, p_old, p_new);
end $f$;
create or replace function pg_temp.yh_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
  plpg boolean := (select l.lanname = 'plpgsql' from pg_proc p join pg_language l on l.oid = p.prolang where p.oid = p_fn);
begin
  execute replace(src, body, case when plpg then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;""")
w(f"select pg_temp.yh_setjson('public.world_level_rules()'::regprocedure, public.world_level_rules() || {J(D.LEVEL)});")
w(f"""select pg_temp.yh_setjson('public.world_weapon_rank_rules()'::regprocedure, jsonb_build_object('steps', (public.world_weapon_rank_rules() -> 'steps') || {J([D.WEAPON_RANK])}));
select pg_temp.yh_setjson('public.world_tool_rank_rules()'::regprocedure, jsonb_set(public.world_tool_rank_rules(), '{{steps,10}}', '{D.TOOL_RANK}'));
select pg_temp.yh_setjson('public.world_armor_rules()'::regprocedure, public.world_armor_rules() || jsonb_build_object('levels', (public.world_armor_rules() -> 'levels') || '[{D.ARMOR_LEVEL}]'::jsonb));
select pg_temp.yh_fix_all('public.world_normalize_item_rarity()'::regprocedure, 'else 0.012 end', 'when 10 then 0.012 else {D.DROP_MOD} end', 1);""")
cap = D.SKILL_CAP
t60 = [dict(skill_id=f'{c}_t{cap}', skill_name=n, category=c) for c, n in D.T60.items() if c not in D.T60_JOB_LINES]
w(f"""select pg_temp.yh_fix_all('public.world_skill_line_rank(integer)'::regprocedure, 'generate_series(30, 55)', 'generate_series(30, {cap})', 1);
select pg_temp.yh_fix_all('public.world_skill_add(jsonb,text,integer,jsonb)'::regprocedure, 'least(55, ', 'least({cap}, ', 1);
select pg_temp.yh_fix_all('public.world_craft_item(text)'::regprocedure, 'least({D.CRAFT_LINE_BASE[0]}, public.world_line_base(', 'least({D.CRAFT_LINE_BASE[1]}, public.world_line_base(', 1);
insert into public.world_skill_catalog(skill_id, skill_name, category, description, passive_effect, unlock_rank, slot)
select x.skill_id, x.skill_name, x.category, {J(D.T60_DESC)} #>> '{{}}', '{{}}'::jsonb, {cap}, 'base'
  from jsonb_to_recordset({J(t60)}) as x(skill_id text, skill_name text, category text)
 where exists (select 1 from public.world_skill_catalog s where s.category = x.category and s.slot = 'base')
on conflict (skill_id) do update set skill_name = excluded.skill_name, description = excluded.description, unlock_rank = excluded.unlock_rank;
delete from public.world_skill_catalog where skill_id in (select jsonb_array_elements_text({J([f'{c}_t{cap}' for c in D.T60_JOB_LINES])}));
update public.world_skill_catalog t set passive_effect = coalesce(g.fx, '{{}}'::jsonb)
  from (select b.category, jsonb_object_agg(b.k, b.v) fx
          from (select s.category, e.key k, round(sum(e.value::numeric) * 0.1, 1) v
                  from public.world_skill_catalog s, jsonb_each_text(s.passive_effect) e
                 where s.slot = 'base' and s.unlock_rank < {cap} and e.value ~ '^-?[0-9.]+$'
                 group by 1, 2) b where b.v <> 0 group by 1) g
 where t.skill_id = g.category || '_t{cap}';
do $c$ begin
  if public.world_skill_line_rank(public.world_skill_line_xp({cap})) <> {cap} then raise exception '기술 {cap} 셈이 어긋남'; end if;
  if public.world_skill_line_rank(999999) <> {cap} then raise exception '기술 상한이 {cap}이 아님'; end if;
  if (public.world_level_rules() ->> 'cap')::int <> {D.LEVEL['cap']} then raise exception '레벨 상한'; end if;
end $c$;""")

strip = lambda xs: [{k: v for k, v in x.items() if k != 'prev'} for x in xs]
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size)
select x.item_id, x.item_name, 'material', 11, x.description, true, '{{}}', 1, 'legendary', 5, 0.01, '{{}}', true, ceil(f.reference_price * 1.15), 50
  from jsonb_to_recordset({J(serin_rows)}) as x(item_id text, item_name text, description text)
  join public.world_item_catalog f on f.item_id = 'mz_herb_ho'
on conflict (item_id) do nothing;""")
w(f"""insert into public.world_meisho(meisho_id, meisho_name, region_id, node_id, kind, phase, weather, weather2, min_level, description, sort, active)
select x.meisho_id, x.meisho_name, x.region_id, md5(x.node_key)::uuid, x.kind, x.phase, x.weather, x.weather2, x.min_level, x.description, x.sort, true
  from jsonb_to_recordset({J(mei_rows)}) as x(meisho_id text, meisho_name text, region_id text, node_key text, kind text, phase text, weather text, weather2 text, min_level int, description text, sort int)
on conflict (meisho_id) do nothing;
select pg_temp.yh_setjson('public.world_meisho_rules()'::regprocedure, jsonb_set(jsonb_set(public.world_meisho_rules(), '{{flow,by}}',
  (public.world_meisho_rules() -> 'flow' -> 'by') || {J({m['meisho_id']: next(x[7][0] for x in W.MEISHO if x[0] == m['meisho_id']) for m in mei_rows})}),
  '{{flow,territory}}', (public.world_meisho_rules() -> 'flow' -> 'territory') || '["ahop"]'::jsonb));""")
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size)
select x.item_id, x.item_name, x.category, x.tier, x.description, false, '{{}}', x.minimum_level, 'legendary', 5, 1, x.equipment_traits, true, 0, 1
  from jsonb_to_recordset({J(strip(items + mz_items))}) as x(item_id text, item_name text, category text, tier int, description text, minimum_level int, equipment_traits jsonb)
on conflict (item_id) do update set item_name = excluded.item_name, description = excluded.description, equipment_traits = excluded.equipment_traits, minimum_level = excluded.minimum_level;""")
w(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool_tier, required_location, description, minimum_level,
  recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select x.recipe_id, x.recipe_name, x.output_item, x.output_qty, x.ingredients, 1, x.required_location, x.description, x.minimum_level, x.recipe_difficulty, 0, null, 1, x.craft_field
  from jsonb_to_recordset({J(recipes)}) as x(recipe_id text, recipe_name text, output_item text, output_qty int, ingredients jsonb, required_location text, description text,
       minimum_level int, recipe_difficulty int, craft_field text)
on conflict (recipe_id) do update set ingredients = excluded.ingredients, recipe_name = excluded.recipe_name, required_location = excluded.required_location, minimum_level = excluded.minimum_level;
insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool_tier, required_location, description, minimum_level,
  recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select x.recipe_id, x.recipe_name, x.output_item, 1, x.ingredients, 1, x.required_location, x.description, x.minimum_level, x.recipe_difficulty, 0, x.required_skill, {D.MZ_SKILL_RANK}, x.craft_field
  from jsonb_to_recordset({J(mz_recipes)}) as x(recipe_id text, recipe_name text, output_item text, ingredients jsonb, required_location text, description text,
       minimum_level int, recipe_difficulty int, craft_field text, required_skill text)
on conflict (recipe_id) do nothing;
insert into public.world_tool_lines(item_id, line) select x.item_id, x.line from jsonb_to_recordset({J(tool_lines + mz_lines)}) as x(item_id text, line text)
 where not exists (select 1 from public.world_tool_lines t where t.item_id = x.item_id);
insert into public.world_gear_drops(item_id, mechanic_key, level_min, level_max, chance_normal, chance_elite, chance_guardian)
select x.item_id, x.mechanic_key, {D.DROP['lo']}, {D.DROP['hi']}, x.chance_normal, x.chance_elite, {D.DROP['guardian']} from jsonb_to_recordset({J(drows)}) as x(item_id text, mechanic_key text, chance_normal numeric, chance_elite numeric)
on conflict (item_id, mechanic_key) do nothing;""")
gear_ids = [i['item_id'] for i in items]
w(f"""update public.world_item_catalog i set reference_price = greatest(
    ceil(1.2 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)),
    coalesce(ceil(1.15 * (select max(f.reference_price) from public.world_item_catalog f where f.tier = 10 and f.category = i.category and f.base_item_id is null
      and f.item_id not like 'raid%' and f.item_id not like '%mz%' and f.equipment_traits::text !~ '"mz_' and coalesce((f.equipment_traits ->> 'life_slot'), '') = coalesce((i.equipment_traits ->> 'life_slot'), ''))), 0))
 where i.item_id in (select jsonb_array_elements_text({J(gear_ids)}));""")
pairs = [{'id': m['item_id'], 'prev': m['prev']} for m in mz_items]
w(f"""update public.world_item_catalog i set reference_price = greatest(
    ceil(1.2 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)),
    ceil(1.15 * (select f.reference_price from public.world_item_catalog f where f.item_id = p.prev)))
  from jsonb_to_recordset({J(pairs)}) as p(id text, prev text) where i.item_id = p.id;""")
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size, use_fx)
select x.item_id, x.item_name, 'consumable', 5, x.description, true, '{{}}', {D.NAMED_GOODS_LV}, 'legendary', 5, 1, '{{}}', true, 1800, 50, x.use_fx
  from jsonb_to_recordset({J([{k: v for k, v in g.items() if k not in ('recipe', 'field')} for g in goods])}) as x(item_id text, item_name text, description text, use_fx jsonb)
on conflict (item_id) do nothing;
insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool_tier, required_location, description, minimum_level,
  recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_' || x.item_id, x.item_name || ' 만들기', x.item_id, 2, x.recipe, 1, null, x.item_name || '을(를) 만든다.', {D.NAMED_GOODS_LV}, 4, 0, null, 1, x.field
  from jsonb_to_recordset({J([dict(item_id=g['item_id'], item_name=g['item_name'], recipe=g['recipe'], field=g['field']) for g in goods])}) as x(item_id text, item_name text, recipe jsonb, field text)
on conflict (recipe_id) do nothing;""")
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size)
select x.fish_id, x.fish_name, 'material', 5, '이름을 지킨 물고기, 명어(名魚). ' || x.description, true, '{{}}', 1, 'legendary', 5, 1, '{{}}', true, {D.NAMED_PRICE}, 1
  from jsonb_to_recordset({J(fish_rows)}) as x(fish_id text, fish_name text, description text)
on conflict (item_id) do nothing;
insert into public.world_fish_species(fish_id, fish_name, habitat, rarity, min_level, phase, weather, size_min, size_max, description, sort, active, grounds, bait_for, named)
select x.fish_id, x.fish_name, x.habitat, 'legendary', x.min_level, x.phase, x.weather, x.size_min, x.size_max, '이름을 지킨 물고기, 명어(名魚). ' || x.description,
       (select coalesce(max(sort), 0) from public.world_fish_species) + x.n, true, array[x.ground], '{{}}'::text[], true
  from jsonb_to_recordset({J(fish_rows)}) as x(fish_id text, fish_name text, habitat text, min_level int, phase text, weather text, size_min numeric, size_max numeric, description text, ground text, n int)
on conflict (fish_id) do nothing;
update public.world_fish_species s set bait_for = array(select distinct unnest(s.bait_for || array(select jsonb_array_elements_text({J(baits)} -> s.fish_id))) order by 1)
 where s.fish_id in (select jsonb_object_keys({J(baits)}));
do $c$ begin
  if exists (select 1 from public.world_fish_species n where n.named and (select count(*) from public.world_fish_species b where n.fish_id = any (b.bait_for) and b.rarity in ('common', 'uncommon', 'rare')) < 3) then
    raise exception '명어마다 미끼가 셋 이상이어야 합니다';
  end if;
end $c$;""")
hq = gear_ids + [m['item_id'] for m in mz_items] + [g['item_id'] for g in goods]
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, required_job, required_faction, minimum_level,
  rarity, acquisition_difficulty, drop_rate_modifier, equipment_traits, crafting_specialization, tradeable, reference_price, stack_size, base_item_id, quality_grade, use_fx)
select i.item_id || '_hq', i.item_name || ' (우수)', i.category, i.tier, i.description || ' ' || public.world_item_hq_note(i.item_id, i.category), i.stackable,
  i.required_stats, i.required_job, i.required_faction, i.minimum_level, i.rarity, i.acquisition_difficulty, i.drop_rate_modifier, public.world_item_hq_traits(i.equipment_traits),
  i.crafting_specialization, i.tradeable, ceil(coalesce(i.reference_price, 0) * 1.3), i.stack_size, i.item_id, 1, i.use_fx
  from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text({J(hq)}))
on conflict (item_id) do nothing;""")
w("""do $c$ begin
  if exists (select 1 from public.world_item_catalog where tier = 11 and category in ('weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask', 'tool') and minimum_level <> 60 and item_id not like 'raid%') then
    raise exception '11단계 장비 레벨이 60이 아님'; end if;
end $c$;""")

od = os.path.join(ROOT, 'supabase', 'gen_60', 'out', 'lv60')
os.makedirs(od, exist_ok=True)
open(os.path.join(od, 'a_lv60.sql'), 'w').write('\n'.join(out) + '\n')

rep = ['# lv60 검사 보고', '', f'오류 {len(errors)} · 알림 {len(warns)}', '']
rep += ['## 오류'] + [f'- {e}' for e in errors] + ['', '## 알림'] + [f'- {x}' for x in warns] + ['', '## 11단계 장비·도구 (10단계 → 11단계 수치)', '',
        '| id | 이름 | 칸 | 분야 | 11단계 수치 | 재료 |', '|---|---|---|---|---|---|']
nm = {i[0]: i[1] for i in W.ITEMS}
mat = lambda d: ' · '.join(f'{nm.get(k, k)} {v}' for k, v in d.items())
for it, rc in zip(items, recipes):
    t = {k: v for k, v in it['equipment_traits'].items() if k not in KEEP}
    rep.append(f"| {it['item_id']} | {it['item_name']} | {it['category']} | {rc['craft_field']} | `{json.dumps(t, ensure_ascii=False)}` | {mat(rc['ingredients'])} |")
rep += ['', '## 11단계 명장품', '', '| id | 이름 | 수치 | 재료 |', '|---|---|---|---|']
snm = {r['item_id']: r['item_name'] for r in serin_rows}
for it, rc in zip(mz_items, mz_recipes):
    t = {k: v for k, v in it['equipment_traits'].items() if k not in KEEP}
    rep.append(f"| {it['item_id']} | {it['item_name']} | `{json.dumps(t, ensure_ascii=False)}` | {' · '.join(f'{snm.get(k, nm.get(k, k))} {v}' for k, v in rc['ingredients'].items())} |")
rep += ['', '## 명소 ⑥', ''] + [f"- {m['meisho_name']} ({m['kind']}, {REG[m['region_id']]['name']} Lv{m['min_level']}, {m['phase']}, {m['weather']}·{m['weather2']}) → {snm[next(x[7][0] for x in W.MEISHO if x[0] == m['meisho_id'])]}" for m in mei_rows]
rep += ['', '## 명어 A안', ''] + [f"- {f['fish_name']} ({f['habitat']}, {f['ground']} Lv{f['min_level']}, {f['phase']}·{f['weather']}) 미끼 {', '.join(D.NAMED_EXTRA[f['fish_id']][3])}" for f in fish_rows]
rep += [f"- 요리 {g['item_name']}: {mat(g['recipe'])} → {json.dumps(g['use_fx'], ensure_ascii=False)}" for g in goods]
rep += ['', '## 기술 60 갈무리 둘째', '', ', '.join(f'{k} {v}' for k, v in D.T60.items())]
open(os.path.join(od, 'check.md'), 'w').write('\n'.join(rep) + '\n')
print(f'장비 {len(items)} · 명장품 {len(mz_items)} · 서린 재료 {len(serin_rows)} · 명소 {len(mei_rows)} · 명어 {len(fish_rows)} · 명어 요리 {len(goods)} · 갈무리 둘째 {len(t60)}')
print(f'오류 {len(errors)} · 알림 {len(warns)}')
for e in errors: print('  오류', e)
for x in warns: print('  알림', x)
sys.exit(1 if errors else 0)
