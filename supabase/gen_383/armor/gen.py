import json, os, subprocess, sys
from plan import LINES, ORDER, LEVEL, STEP, NOUN, SLOTS, MZ, MZ_FX, MZ_DEF, SUBTXT

HERE = os.path.dirname(os.path.abspath(__file__))
DSN = os.environ.get('YH_DSN', '-h /var/lib/postgresql/yhrep/sock -p 5433 -U postgres -d yh_tn').split()
JOB = {'artificer': '호위 무사', 'bloodknight': '혈기사', 'spearman': '여명 창객', 'analyst': '암영 검객', 'exorcist': '퇴마관',
       'sealmaster': '봉인술사', 'medic': '의무관', 'formation': '진법가', 'scout': '월궁 사수', 'tamer': '조련사'}


def q(sql):
    out = subprocess.run(['psql', *DSN, '-At', '-c', sql], capture_output=True, text=True)
    if out.returncode:
        sys.exit(out.stderr)
    return out.stdout


def T(s):
    return 'null' if s is None else "'" + str(s).replace("'", "''") + "'"


def J(o):
    return T(json.dumps(o, ensure_ascii=False)) + '::jsonb'


def rows(sql):
    return [json.loads(x) for x in q(sql).splitlines() if x.strip()]


cat = {r['item_id']: r for r in rows("select to_jsonb(i) from world_item_catalog i where category='armor' and base_item_id is null")}
names = set(q("select item_name from world_item_catalog").splitlines())
rec = {r['output_item']: r for r in rows("select to_jsonb(r) from world_crafting_recipes r join world_item_catalog i on i.item_id = r.output_item where i.category='armor'")}
drops = {}
for r in rows("select to_jsonb(g) from world_gear_drops g join world_item_catalog i on i.item_id = g.item_id where i.category='armor'"):
    drops.setdefault(r['item_id'], []).append(r)

errors = []


def scale(key, v8, t):
    s = STEP[key]
    return round(v8 * s[t - 1] / s[7], 1)


def traits(line, form, t, mz=False, keep=None):
    L = LINES[line]
    tr = {'trait': '방호', 'defense': round(L['def'] * STEP['defense'][t - 1] / 60 * (MZ_DEF if mz else 1), 1),
          'jobs': L['jobs'], 'armor_line': line, 'armor_form': 'mz' if mz else form}
    for k, v in L[form].items():
        tr[k] = scale(k, v, t)
    if mz:
        tr.update(MZ_FX[t])
    for k, v in (keep or {}).items():
        if k in ('look', 'hk'):
            tr[k] = v
    return tr


def desc(line, form, noun, mz=False):
    L = LINES[line]
    who = '·'.join(JOB[j] for j in L['jobs'])
    subs = [SUBTXT[k](v) for k, v in L[form].items() if SUBTXT[k](v)]
    tail = ' 명소 재료로 지어, 비장도를 펼칠 때 비장고가 더 잘 열린다.' if mz else ''
    cop = '이다' if (ord(noun[-1]) - 0xAC00) % 28 else '다'
    return f"{who}만 입는 {noun}{cop}. {', '.join(subs)}.{tail}".replace('., ', ', ')


def tpl_id(t, line):
    return f"a{t}_{LINES[line]['tpl']}"


slots = []
for t in range(1, 9):
    for line in ORDER:
        for form in ('a', 'b'):
            s = SLOTS[t][(line, form)]
            if s.startswith('+'):
                slots.append(dict(t=t, line=line, form=form, id=f'ar{t}_{line}_{form}', name=s[1:], new=True, mz=False))
            else:
                if s not in cat:
                    errors.append(f'없는 방어구 {s}')
                slots.append(dict(t=t, line=line, form=form, id=s, name=cat[s]['item_name'], new=False, mz=False))
    if t in MZ:
        for line in ORDER:
            s = MZ[t][line]
            if s.startswith('+'):
                slots.append(dict(t=t, line=line, form='a', id=f'ar{t}_{line}_mz', name=s[1:], new=True, mz=True))
            else:
                slots.append(dict(t=t, line=line, form='a', id=s, name=cat[s]['item_name'], new=False, mz=True))

used_old = {s['id'] for s in slots if not s['new']}
left = set(cat) - used_old - {k for k in cat if cat[k]['tier'] == 9}
if left:
    errors.append('자리 없는 옛 방어구: ' + ', '.join(sorted(left)))
for s in slots:
    if s['new'] and s['name'] in names:
        errors.append(f"이름 겹침 {s['name']}")
if len({s['name'] for s in slots}) != len(slots):
    errors.append('계획 안 이름 겹침')
if errors:
    sys.exit('\n'.join(errors))

out = []
w = out.append
ICOLS = ['item_id', 'item_name', 'category', 'tier', 'rarity', 'description', 'stackable', 'tradeable', 'reference_price', 'stack_size',
         'minimum_level', 'required_stats', 'required_job', 'required_faction', 'equipment_traits', 'drop_rate_modifier', 'acquisition_difficulty',
         'crafting_specialization', 'market_only', 'quality_grade', 'base_item_id']


def V(vals, c):
    x = vals.get(c)
    if c in ('required_stats', 'equipment_traits'):
        return J(x) if x is not None else 'null'
    if isinstance(x, bool):
        return 'true' if x else 'false'
    if isinstance(x, (int, float)):
        return str(x)
    return T(x)


mz_tpl = {7: 'a_mz_robe', 8: 'a_mzl_will'}
new_ids = []
for s in slots:
    t, line, form = s['t'], s['line'], s['form']
    noun = NOUN[(line, 'a' if s['mz'] else form)]
    keep = cat[s['id']]['equipment_traits'] if not s['new'] else None
    tr = traits(line, form, t, s['mz'], keep)
    d = desc(line, 'a' if s['mz'] else form, noun, s['mz'])
    s['traits'] = tr
    if not s['new']:
        w(f"update public.world_item_catalog set description = {T(d)}, equipment_traits = {J(tr)}, required_stats = '{{}}'::jsonb, minimum_level = {LEVEL[t - 1]} where item_id = {T(s['id'])};")
        continue
    src = cat[mz_tpl[t] if s['mz'] else tpl_id(t, line)]
    vals = {**src, 'item_id': s['id'], 'item_name': s['name'], 'description': d, 'equipment_traits': tr, 'required_stats': {},
            'minimum_level': LEVEL[t - 1], 'base_item_id': None, 'quality_grade': 0}
    w(f"insert into public.world_item_catalog({', '.join(ICOLS)}) values ({', '.join(V(vals, c) for c in ICOLS)}) on conflict (item_id) do nothing;")
    new_ids.append(s['id'])

RC = ['recipe_id', 'recipe_name', 'description', 'output_item', 'output_qty', 'ingredients', 'craft_field', 'minimum_level', 'required_location',
      'required_tool', 'required_tool_tier', 'required_skill', 'required_skill_rank', 'required_job', 'recipe_difficulty', 'quality_bonus']
tier_rec = {}
for oid, r in rec.items():
    tier_rec.setdefault(cat[oid]['tier'], []).append(r) if oid in cat else None
new_rec = 0
for s in slots:
    if s['id'] in rec:
        continue
    t, line = s['t'], s['line']
    if s['mz']:
        src = rec[mz_tpl[t]]
    else:
        src = rec.get(tpl_id(t, line)) or next((rec[x] for x in (f'a{t}_light', f'a{t}_robe', f'a{t}_iron', f'a{t}_shade') if x in rec), None) or tier_rec[t][0]
    field = LINES[line]['field']['a' if s['mz'] else s['form']]
    r = {**src, 'recipe_id': 'r_' + s['id'], 'recipe_name': s['name'] + ' 만들기', 'description': s['name'] + '을(를) 만든다.', 'output_item': s['id'],
         'craft_field': field, 'minimum_level': LEVEL[t - 1], 'required_job': None}
    if s['mz']:
        r['required_skill'] = field
    def RV(c):
        x = r.get(c)
        if c == 'ingredients':
            return J(x)
        if isinstance(x, (int, float)) and not isinstance(x, bool):
            return str(x)
        return T(x)
    w(f"insert into public.world_crafting_recipes({', '.join(RC)}) values ({', '.join(RV(c) for c in RC)}) on conflict (recipe_id) do nothing;")
    new_rec += 1

w("delete from public.world_gear_drops g using public.world_item_catalog i where i.item_id = g.item_id and i.category = 'armor' and i.tier <= 8;")
pool = {}
for s in [x for x in slots if not x['mz']]:
    src = drops.get(s['id']) or drops.get(tpl_id(s['t'], s['line'])) or []
    for g in src:
        pool.setdefault((s['t'], g['mechanic_key'], g['level_min'], g['level_max']), {'items': [], 'old': None})['items'].append(s['id'])
old_sum = {}
for iid, gs in drops.items():
    if cat.get(iid, {}).get('tier', 9) > 8:
        continue
    for g in gs:
        k = (cat[iid]['tier'], g['mechanic_key'], g['level_min'], g['level_max'])
        a = old_sum.setdefault(k, [0, 0, 0])
        a[0] += g['chance_normal']; a[1] += g['chance_elite']; a[2] += g['chance_guardian']
nd = 0
for k, v in pool.items():
    n = len(v['items'])
    cn, ce, cg = (round(x / n, 5) for x in old_sum.get(k, [0, 0, 0]))
    for iid in v['items']:
        w(f"insert into public.world_gear_drops(item_id, mechanic_key, level_min, level_max, chance_normal, chance_elite, chance_guardian) values ({T(iid)}, {T(k[1])}, {k[2]}, {k[3]}, {cn}, {ce}, {cg});")
        nd += 1

w("set local yh.hq_sync = 'off';")
w(f"""insert into public.world_item_catalog({', '.join(ICOLS)})
select i.item_id || '_hq', i.item_name || ' (우수)', i.category, i.tier, i.rarity, i.description || ' ' || public.world_item_hq_note(i.item_id, i.category), i.stackable, i.tradeable, ceil(coalesce(i.reference_price, 0) * 1.3), i.stack_size, i.minimum_level, i.required_stats, i.required_job, i.required_faction, public.world_item_hq_traits(i.equipment_traits), i.drop_rate_modifier, i.acquisition_difficulty, i.crafting_specialization, i.market_only, 1, i.item_id
  from public.world_item_catalog i where i.item_id = any(array[{', '.join(T(s['id']) for s in slots)}]) on conflict (item_id) do nothing;""")
w("set local yh.hq_sync = 'on';")

boxes = []
for t in range(1, 9):
    boxes.append((f'ar_box_{t}', f'{t}단계 방어구 상자', t, False))
for t in MZ:
    boxes.append((f'ar_box_mz{t}', f'{t}단계 명장 방어구 상자', t, True))
for bid, bname, t, mz in boxes:
    ids = [s['id'] for s in slots if s['t'] == t and s['mz'] == mz]
    price = round(sum(cat.get(i, {}).get('reference_price') or 0 for i in ids if i in cat) / max(1, len([i for i in ids if i in cat])))
    d = (f"방어구가 직업 갈래로 나뉘며 옛 방어구를 바꿔 담은 상자다. 열면 지금 직업이 입는 {t}단계 "
         + ("명장 방어구를 받는다." if mz else "방어구 두 벌 가운데 하나를 골라 받는다."))
    vals = {'item_id': bid, 'item_name': bname, 'category': 'consumable', 'tier': t, 'rarity': None, 'description': d, 'stackable': True,
            'tradeable': True, 'reference_price': price, 'stack_size': 50, 'minimum_level': 1, 'required_stats': {}, 'required_job': None,
            'required_faction': None, 'equipment_traits': {'armor_box': t, 'mz': mz}, 'drop_rate_modifier': 1, 'acquisition_difficulty': 1,
            'crafting_specialization': None, 'market_only': False, 'quality_grade': 0, 'base_item_id': None}
    w(f"insert into public.world_item_catalog({', '.join(ICOLS)}) values ({', '.join(V(vals, c) for c in ICOLS)}) on conflict (item_id) do nothing;")
    hq = {**vals, 'item_id': bid + '_hq', 'item_name': bname + ' (우수)', 'description': d.replace('받는다.', '우수품으로 받는다.'),
          'reference_price': round(price * 1.3), 'quality_grade': 1, 'base_item_id': bid}
    w(f"insert into public.world_item_catalog({', '.join(ICOLS)}) values ({', '.join(V(hq, c) for c in ICOLS)}) on conflict (item_id) do nothing;")

amap = [{'id': s['id'], 't': s['t'], 'line': s['line'], 'form': 'mz' if s['mz'] else s['form'],
         'box': f"ar_box_mz{s['t']}" if s['mz'] else f"ar_box_{s['t']}"} for s in slots]
json.dump(amap, open(os.path.join(HERE, 'armor_map.json'), 'w'), ensure_ascii=False)
with open(os.path.join(HERE, 'table.md'), 'w') as f:
    f.write('| 단계 | 계열 | 가 | 나 |\n|---|---|---|---|\n')
    for t in range(1, 9):
        for line in ORDER:
            a = next(s for s in slots if s['t'] == t and s['line'] == line and s['form'] == 'a' and not s['mz'])
            b = next(s for s in slots if s['t'] == t and s['line'] == line and s['form'] == 'b')
            f.write(f"| {t} | {LINES[line]['name']} | {a['name']}{' *' if a['new'] else ''} | {b['name']}{' *' if b['new'] else ''} |\n")
    for t in MZ:
        for line in ORDER:
            m = next(s for s in slots if s['t'] == t and s['line'] == line and s['mz'])
            f.write(f"| {t} 명장 | {LINES[line]['name']} | {m['name']}{' *' if m['new'] else ''} | |\n")
print(f'방어구 {len(slots)} (새 {len(new_ids)}) · 새 제작법 {new_rec} · 떨어뜨림 {nd} · 상자 {len(boxes)}', file=sys.stderr)

amap_j = json.dumps(amap, ensure_ascii=False)
rules = {'lines': {k: {'name': LINES[k]['name'], 'jobs': LINES[k]['jobs'], 'def': LINES[k]['def'], 'a': LINES[k]['a'], 'b': LINES[k]['b']} for k in ORDER},
         'mz_fx': {str(k): v for k, v in MZ_FX.items()}, 'levels': LEVEL, 'sp_save_cap': 50}
out.append("create or replace function public.world_armor_rules() returns jsonb language sql immutable set search_path to 'pg_catalog', 'public' as $R$ select " + T(json.dumps(rules, ensure_ascii=False)) + "::jsonb $R$;")
out.append("select pg_temp.yh_share('public.world_armor_rules()');")
mig = [open(os.path.join(HERE, '..', 'head.sql')).read(), '\n'.join(out),
       open(os.path.join(HERE, 'c_move.sql')).read().replace(":'amap'", '$AM$' + amap_j + '$AM$'),
       open(os.path.join(HERE, 'b_rules.sql')).read(), open(os.path.join(HERE, 'd_acc.sql')).read(), open(os.path.join(HERE, 'e_stat.sql')).read(), open(os.path.join(HERE, '..', 'f_quest.sql')).read(), open(os.path.join(HERE, '..', 'patch_note.sql')).read()]
tail = """insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261129000000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
select public.world_quest_label_refresh();
"""
open(os.path.join(HERE, '..', '..', 'migrations', '20261129000000_world_3_8_3_gear_lines.sql'), 'w').write('\n'.join(mig) + '\n' + tail)
