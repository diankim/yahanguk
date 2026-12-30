import importlib.util
import itertools
import hashlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SUP = os.path.join(HERE, '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(SUP, 'gen_400', 'world'))
import data_isle as D
import data_world as D4


def _load(name, path):
    sp = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


I = _load('isle_data', os.path.join(SUP, 'gen_60', 'island', 'data.py'))
REF = json.load(open(os.path.join(SUP, 'gen_500', 'world', 'ref', 'existing_names.json'), encoding='utf-8'))
errors, warns, report = [], [], []
out = []
w = out.append
J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
U = lambda *k: 'h6isle/' + '/'.join(k)
TA = lambda c: f"array(select jsonb_array_elements_text(x.{c}))"
RARITY = {1: 'common', 2: 'uncommon', 3: 'rare', 4: 'epic'}
NODE_DESC = {
    1: '지역에 막 들어선 곳입니다. 탐색하면 안쪽으로 이어지는 길을 찾을 수 있습니다.',
    2: '지역의 바깥 권역입니다. 탐색을 이어가면 더 안쪽 구역을 찾을 수 있습니다.',
    3: '권역 안쪽의 구역입니다. 요괴의 흔적이 짙어지고 채집터가 드러납니다.',
    4: '깊숙한 곳입니다. 쓸 만한 채집터가 숨어 있지만 위험도 커집니다.',
    5: '가장 깊은 지점입니다. 희귀한 자원과 강한 요괴가 함께 있습니다.',
}
MECH_DESC = {
    'tide': '물살로 끌어당겨 발을 묶는다. 거리를 두고 싸우거나 묶이기 전에 끊어라.', 'aerial': '하늘에서 내리꽂는다. 원거리 사격이 잘 듣는다.',
    'spectral': '몸이 반쯤 비친다. 물리 공격이 덜 듣고 술법이 잘 듣는다.', 'armored': '껍질이 단단하다. 방어를 무시하는 공격이나 술법이 낫다.',
    'reflect': '공격의 일부를 되돌린다. 원거리 사격이나 봉인 제압을 써라.', 'warded': '결계를 두른다. 결계를 깨는 한 방을 모아 두어라.',
    'ambush': '숨어 있다 먼저 친다. 낌새를 살피고 방어를 섞어라.',
    'boss': '우두머리급 위협. 세 번째 행동마다 광역급 강공격을 하므로 방어 태세를 섞어라.',
}
SITE_DESC = {'supply': '탐사와 제작에 필요한 물자가 남아 있는 곳이다.', 'medical': '약과 고약을 찾을 수 있는 곳이다.', 'relic': '옛 기록과 봉인 재료가 남은 곳이다.'}
SITE_CAT = {'supply': ('materials', ['supply', 'craft_material']), 'medical': ('recovery', ['healing', 'medical_material']), 'relic': ('relics', ['clue', 'seal_material', 'rare_material'])}
L4_KIDS = [2, 1, 2, 1]
L5_KIDS = [2, 1, 1, 2, 1, 1]

REG = {r['id']: r for r in I.REGIONS}
ITEM_IDS = {i['id'] for i in I.ITEMS} | set(REF['item_ids'])
ZONE_OF = {z['region']: z for z in I.ZONES}


def gate_of(rid):
    z = ZONE_OF.get(rid)
    if rid == 'isle_gaet':
        z = ZONE_OF['isle_coral']
    if not z or (z['stage'] == 0 and z['enter'] == 0):
        return None
    return f"isle:{z['stage']}:{z['enter']}"


def check():
    if set(D.NAMES) != set(REG):
        errors.append('땅 표와 섬 규칙 표의 지역이 다름')
    for rid, nm in D.NAMES.items():
        if REG[rid]['name'] != nm:
            errors.append(f'지역 이름 다름: {rid}')
    for rid, ls in D.LINKS.items():
        for n in ls:
            if rid not in D.LINKS.get(n, []):
                errors.append(f'길이 한쪽만: {rid} → {n}')
    for rid, o in D.OUTER.items():
        if o not in REF['region_ids']:
            errors.append(f'바깥 길 지역 없음: {o}')
    g = {r: set(v) for r, v in D.LINKS.items()}
    seen, q = {'isle_mulcham'}, ['isle_mulcham']
    for x in q:
        for n in g[x]:
            if n not in seen:
                seen.add(n)
                q.append(n)
    if seen != set(D.LINKS):
        errors.append('섬 길이 끊김')
    for rid, levels in D.NODES.items():
        want = [1, 2] if REG[rid]['safe'] else [1, 2, 4, 6, 8]
        if [len(x) for x in levels] != want:
            errors.append(f'답사 지점 꼴: {rid} {[len(x) for x in levels]}')
        flat = [n for row in levels for n in row]
        if len(set(flat)) != len(flat):
            errors.append(f'지역 안 답사 지점 이름 겹침: {rid}')
    for rid, cats in D.POOL.items():
        for c, pool in cats.items():
            if c not in D4.SPOT_NOUN:
                errors.append(f'채집 갈래 없음: {c}')
            for it in pool:
                if it not in ITEM_IDS:
                    errors.append(f'채집 재료 없음: {it}')
    heads = {(h['zone'], I.KIND[h['kind']]) for h in I.HEADS}
    for rid, ms in D.MONSTERS.items():
        z = REG[rid]['zone']
        kinds = {m[4] for m in ms}
        for hz, hk in heads:
            if hz == z and hk not in kinds:
                errors.append(f'{rid}: 부르는 갈래 {hk} 요괴가 없음')
        if [m[3] for m in ms].count('common') != 2 or [m[3] for m in ms].count('guardian') != 1:
            errors.append(f'{rid}: 요괴 짜임(흔함 2·주 2·우두머리 1)')
        for m in ms:
            for it in m[7]:
                if it not in ITEM_IDS:
                    errors.append(f'{m[0]} 전리품 없음: {it}')
            if m[5] not in MECH_DESC:
                errors.append(f'{m[0]}: 수법 결 없음 {m[5]}')
    hunt_ids = {gid for gid, _ in I.HUNT['guards'].values()}
    if set(D.WARDEN) != hunt_ids:
        errors.append('상자 지기 요괴가 숨바꼭질 표와 다름')
    names = [D.NAMES[r] for r in D.NAMES] + [m[1] for ms in D.MONSTERS.values() for m in ms] + [v[2] for v in D.WARDEN.values()] + \
        [g[0] for gs in D.GROUNDS.values() for g in gs] + [f['name'] for f in D.FISH] + [D.NAMED['name'], D.NAMED['rubbing'][1]] + [e[0] for e in D.ENTRY.values()] + \
        [fg[2] for fg in D.FISH_GROUNDS]
    dup = {n for n in names if names.count(n) > 1}
    if dup:
        errors.append(f'섬 땅 안 이름 겹침: {dup}')
    pools = {'monsters': [m[1] for ms in D.MONSTERS.values() for m in ms] + [v[2] for v in D.WARDEN.values()],
             'grounds': [g[0] for gs in D.GROUNDS.values() for g in gs], 'fish': [f['name'] for f in D.FISH] + [D.NAMED['name']],
             'fish_grounds': [fg[2] for fg in D.FISH_GROUNDS], 'items': [D.NAMED['rubbing'][1]]}
    for k, vs in pools.items():
        for v in vs:
            if v in REF.get(k, []):
                errors.append(f'이름 겹침(5.0 사전 {k}): {v}')
    for k in ['monster_ids', 'fish_ids', 'item_ids']:
        for v in [m[0] for ms in D.MONSTERS.values() for m in ms] + list(D.WARDEN) + [f['id'] for f in D.FISH] + [D.NAMED['id'], D.NAMED['rubbing'][0]]:
            if v in REF[k]:
                errors.append(f'id 겹침({k}): {v}')
    grades = {}
    for f in D.FISH:
        grades.setdefault(f['hab'], set()).add(f['rar'])
        if f['phase'] == 'night':
            errors.append(f'{f["id"]}: 삼경 어종(0-6)')
        if abs(f['lv'] - D.LV) > 4:
            errors.append(f'{f["id"]}: 레벨이 낚시터와 4 넘게 벌어짐')
    for h, gs in grades.items():
        if gs != {'common', 'uncommon', 'rare', 'epic', 'legendary'}:
            errors.append(f'낚시터 {h} 다섯 등급 모자람: {gs}')
    baits = [f for f in D.FISH if f.get('bait')]
    if len(baits) < 3:
        errors.append('명어 미끼가 셋 아래')
    ph = [f['phase'] for f in D.FISH] + [D.NAMED['phase']]
    report.append('섬 어종 시간대: ' + ' · '.join(f'{k} {ph.count(k)}' for k in ('dawn', 'noon', 'dusk', 'night')) + ' · 아무때 ' + str(ph.count(None)))
    if sum(D.CLIMATE.values()) != 100:
        errors.append('섬 기후 합 100 아님')


def bulk(table, rows, cols, conflict, upd, conv=None):
    if not rows:
        return
    conv = conv or {}
    ins = [c for c, _ in cols]
    sel = ', '.join(conv.get(c, 'x.' + c) for c in ins)
    w(f"""insert into public.{table}({', '.join(ins)})
select {sel} from jsonb_to_recordset({J(rows)}) as x({', '.join(c + ' ' + t for c, t in cols)})
on conflict ({conflict}) do {('update set ' + ', '.join(f'{u} = excluded.{u}' for u in upd)) if upd else 'nothing'};""")


def emit():
    w("alter table public.world_fish_species drop constraint if exists world_fish_species_realm_check;")
    w("alter table public.world_fish_species add constraint world_fish_species_realm_check check (realm = any (array['main', 'hanul', 'isle']));")
    rows = []
    for rid in D.NAMES:
        r = REG[rid]
        nb = list(D.LINKS[rid]) + ([D.OUTER[rid]] if rid in D.OUTER else [])
        rest = D.REST.get(rid) or ('임시 야영지', 'field_camp', 2, 1)
        shop = D.SHOP.get(rid) or (None, None)
        x, y = D.POS[rid]
        rows.append(dict(region_id=rid, territory_id=D.TERR, territory_name=I.DOMAIN['name'], region_name=D.NAMES[rid], region_type=D.TYPE[rid], danger_level=D.DANGER[rid],
                         min_level=D.LV, description=D.DESC[rid], travel_from=nb, faction_control='무주 금역', world_x=x, world_y=y, elevation=D.EL[rid],
                         terrain_cost=0.8 if r['safe'] else 1, rest_spot_type=rest[1], rest_spot_name=rest[0], rest_quality=rest[3], rest_fee=rest[2],
                         rest_risk=0 if r['safe'] else 30, is_safe_zone=bool(r['safe']), shop_id=shop[0], shop_name=shop[1]))
    bulk('world_map_regions', rows, [('region_id', 'text'), ('territory_id', 'text'), ('territory_name', 'text'), ('region_name', 'text'), ('region_type', 'text'), ('danger_level', 'int'),
         ('min_level', 'int'), ('description', 'text'), ('travel_from', 'jsonb'), ('gather_nodes', 'jsonb'), ('faction_control', 'text'), ('is_starting_area', 'boolean'), ('active', 'boolean'),
         ('world_x', 'int'), ('world_y', 'int'), ('elevation', 'int'), ('terrain_cost', 'numeric'), ('rest_spot_type', 'text'), ('rest_spot_name', 'text'), ('rest_quality', 'int'), ('rest_fee', 'int'),
         ('rest_risk', 'int'), ('is_safe_zone', 'boolean'), ('shop_id', 'text'), ('shop_name', 'text'), ('has_stable', 'boolean'), ('contested', 'boolean')],
         'region_id', ['travel_from', 'description', 'min_level', 'danger_level', 'world_x', 'world_y', 'rest_fee', 'shop_id', 'shop_name', 'active', 'territory_id', 'territory_name'],
         {'travel_from': TA('travel_from'), 'gather_nodes': "'{}'::text[]", 'is_starting_area': 'false', 'active': 'true', 'has_stable': 'false', 'contested': 'false'})
    bulk('world_region_theme', [dict(region_id=r, theme=D.THEME[r]) for r in D.NAMES], [('region_id', 'text'), ('theme', 'text')], 'region_id', ['theme'])
    for rid, o in D.OUTER.items():
        w(f"update public.world_map_regions set travel_from = array_append(travel_from, '{rid}') where region_id = '{o}' and not ('{rid}' = any (travel_from));")
    w(f"insert into public.world_weather_climate(territory_id, weights) values ('{D.TERR}', {J(D.CLIMATE)}) on conflict (territory_id) do update set weights = excluded.weights;")
    w(f"""do $d$ declare r jsonb := public.world_weak_safe_rules(); begin
  r := (select coalesce(jsonb_agg(distinct v), '[]'::jsonb) from jsonb_array_elements_text(r || {J([r for r in D.NAMES if REG[r].get('weak')])}) v);
  execute format('create or replace function public.world_weak_safe_rules() returns jsonb language sql immutable as %L', format('select %L::jsonb', r::text));
end $d$;""")
    w(f"""do $d$ declare r jsonb := public.world_mount_realm_rules(); begin
  r := jsonb_set(r, '{{names}}', (r -> 'names') || {J({D.REALM: I.DOMAIN['name']})});
  r := jsonb_set(r, '{{mounts}}', (r -> 'mounts') || {J({k: D.REALM for k in D.ISLE_MOUNTS})});
  execute format('create or replace function public.world_mount_realm_rules() returns jsonb language sql immutable as %L', format('select %L::jsonb', r::text));
end $d$;""")

    rows = []
    for rid, (bn, fs, clue, ev, hz, vis) in D.PROFILES.items():
        loot = [i for c in D.POOL[rid].values() for i in c]
        sig = list(dict.fromkeys(reversed(loot)))[:3]
        rows.append(dict(region_id=rid, biome_key=D.THEME[rid], biome_name=bn, faction_style=fs, signature_clue=clue, signature_event=ev, signature_items=sig,
                         survival_hazard=hz, visual_identity=vis, signature_resources=sorted(set(loot)), investigation_reward='쌍둥이섬의 옛이야기'))
    bulk('world_region_profiles', rows, [('region_id', 'text'), ('biome_key', 'text'), ('biome_name', 'text'), ('faction_style', 'text'), ('signature_clue', 'text'), ('signature_event', 'text'),
         ('signature_items', 'jsonb'), ('survival_hazard', 'text'), ('visual_identity', 'text'), ('signature_resources', 'jsonb'), ('investigation_reward', 'text')], 'region_id',
         ['biome_name', 'faction_style', 'signature_clue', 'signature_event', 'signature_items', 'survival_hazard', 'visual_identity', 'signature_resources'],
         {'signature_items': TA('signature_items'), 'signature_resources': TA('signature_resources')})
    bulk('world_region_lore', [dict(region_id=rid, lines=[{'s': None, 't': t} for t in ls]) for rid, ls in D.LORE.items()], [('region_id', 'text'), ('lines', 'jsonb')], 'region_id', ['lines'])

    spot_names = set(REF['spots'])
    seq = {}

    def spot_name(rid, cat, k):
        adj, nouns = D.SPOT_ADJ[rid], D4.SPOT_NOUN[cat]
        for i in range(len(adj) * len(nouns)):
            nm = f'{adj[(k + i) % len(adj)]} {nouns[(k * 3 + i) % len(nouns)]}'
            if nm not in spot_names:
                spot_names.add(nm)
                return nm
        errors.append(f'채집터 이름 모자람: {rid} {cat}')
        return f'{rid} {cat} {k}'

    def spot_loot(rid, cat):
        pool = list(dict.fromkeys(D.POOL[rid][cat]))
        combos = [c for n in (2, 3) for c in itertools.combinations(pool, n)]
        combos.sort(key=lambda c: hashlib.md5((rid + cat + '|'.join(c)).encode()).hexdigest())
        k = seq.get((rid, cat), 0)
        seq[(rid, cat)] = k + 1
        return list(combos[k % len(combos)])

    nrows, srows = [], []
    for rid, levels in D.NODES.items():
        ids2 = [[U('node', rid, str(h), str(i)) for i in range(len(row))] for h, row in enumerate(levels)]
        parents = {}
        if len(levels) > 1:
            for i in range(len(levels[1])):
                parents[(1, i)] = ids2[0][0]
        if len(levels) > 2:
            for i in range(len(levels[2])):
                parents[(2, i)] = ids2[1][i // 2]
        if len(levels) > 3:
            k = 0
            for p, n in enumerate(L4_KIDS):
                for _ in range(n):
                    parents[(3, k)] = ids2[2][p]
                    k += 1
        if len(levels) > 4:
            k = 0
            for p, n in enumerate(L5_KIDS):
                for _ in range(n):
                    parents[(4, k)] = ids2[3][p]
                    k += 1
        cats = list(D.POOL[rid].keys())
        sk = 0
        for h, row in enumerate(levels):
            for i, nm in enumerate(row):
                nid, hl = ids2[h][i], h + 1
                nrows.append(dict(node_id=nid, region_id=rid, parent_node_id=parents.get((h, i)), hierarchy_level=hl, node_name=nm, min_level=D.LV, sort_order=i))
                if hl == 1:
                    en, ec = D.ENTRY[rid]
                    if en in spot_names:
                        errors.append(f'어귀 채집터 이름 겹침: {en}')
                    spot_names.add(en)
                    srows.append(dict(spot_id=U('spot', rid, 'entry'), node_id=nid, spot_name=en, category=ec, loot_items=spot_loot(rid, ec), min_level=D.LV, yield_min=1, yield_max=2, difficulty=1))
                    continue
                for j in range(2):
                    cat = cats[(sk + j) % len(cats)]
                    srows.append(dict(spot_id=U('spot', rid, str(h), str(i), str(j)), node_id=nid, spot_name=spot_name(rid, cat, sk + j), category=cat, loot_items=spot_loot(rid, cat),
                                      min_level=D.LV, yield_min=1, yield_max=2 if hl <= 3 else 3, difficulty=10 + hl))
                sk += 2
    ND = "(" + J({str(k): v for k, v in NODE_DESC.items()}) + " ->> x.hierarchy_level::text)"
    bulk('world_exploration_nodes', sorted(nrows, key=lambda x: x['hierarchy_level']), [('node_id', 'text'), ('region_id', 'text'), ('parent_node_id', 'text'), ('hierarchy_level', 'smallint'),
         ('node_name', 'text'), ('description', 'text'), ('min_level', 'int'), ('sort_order', 'int')], 'node_id', ['node_name', 'parent_node_id', 'min_level'],
         {'node_id': 'md5(x.node_id)::uuid', 'parent_node_id': 'md5(x.parent_node_id)::uuid', 'description': ND})
    bulk('world_gathering_spots', srows, [('spot_id', 'text'), ('node_id', 'text'), ('spot_name', 'text'), ('category', 'text'), ('loot_items', 'jsonb'), ('min_level', 'int'),
         ('yield_min', 'int'), ('yield_max', 'int'), ('difficulty', 'int'), ('active', 'boolean')], 'spot_id', ['spot_name', 'loot_items', 'min_level'],
         {'spot_id': 'md5(x.spot_id)::uuid', 'node_id': 'md5(x.node_id)::uuid', 'loot_items': TA('loot_items'), 'active': 'true'})
    gathered = {it for s in srows for it in s['loot_items']}
    for it in I.ITEMS:
        if it['cat'] == 'material' and it['id'] not in gathered and it['id'] not in ('isle_ridge_scale', 'isle_pair_pearl'):
            errors.append(f'채집터에 안 들어간 섬 재료: {it["id"]}')

    rows = []
    s = D.LV
    for rid, ms in D.MONSTERS.items():
        for mid, nm, ty, role, kind, mech, desc, drops in ms:
            if role == 'common':
                hp, atk, wt, dr, lo, hi = 70 + 14 * s, round(8 + 1.1 * s), 14, 2, s, s
            elif role == 'main':
                hp, atk, wt, dr, lo, hi = 150 * s, round(7.5 * s), 15, 5, s, s
            else:
                hp, atk, wt, dr, lo, hi = round((70 + 14 * s) * 1.5), round((8 + 1.1 * s) * 1.4), 12, 10, s, s
            rows.append(dict(monster_id=mid, region_id=rid, monster_name=nm, monster_type=ty, min_level=lo, max_level=hi, hp=hp, attack_power=atk, spawn_weight=wt, description=desc,
                             drops=drops, difficulty_rank=dr, mechanic_key=mech, mechanic_description=MECH_DESC[mech], role=role, kind=kind))
    for mid, (rid, kind, nm, desc, drops) in D.WARDEN.items():
        rows.append(dict(monster_id=mid, region_id=rid, monster_name=nm, monster_type='보물 지키는 것', min_level=s, max_level=s + 1, hp=round((70 + 14 * s) * 1.6),
                         attack_power=round((8 + 1.1 * s) * 1.25), spawn_weight=0, description=desc, drops=drops, difficulty_rank=6, mechanic_key='ambush',
                         mechanic_description=MECH_DESC['ambush'], role='warden', kind=kind))
    bulk('world_region_monsters', rows, [('monster_id', 'text'), ('region_id', 'text'), ('monster_name', 'text'), ('monster_type', 'text'), ('min_level', 'int'), ('max_level', 'int'),
         ('hp', 'int'), ('attack_power', 'int'), ('spawn_weight', 'int'), ('description', 'text'), ('drops', 'jsonb'), ('difficulty_rank', 'int'), ('mechanic_key', 'text'),
         ('mechanic_description', 'text'), ('role', 'text'), ('kind', 'text')], 'monster_id',
         ['monster_name', 'description', 'drops', 'min_level', 'max_level', 'hp', 'attack_power', 'mechanic_key', 'kind', 'role'])

    rows = []
    for rid, gs in D.GROUNDS.items():
        for d, (gn, gd) in enumerate(gs, 1):
            rows.append(dict(ground_id=rid + '_' + str(d), region_id=rid, ground_name=gn, description=gd, depth=d, danger=min(10, D.DANGER[rid] + d - 1), min_level=D.LV, unlock_progress=[0, 30, 70][d - 1]))
    bulk('world_expedition_grounds', rows, [('ground_id', 'text'), ('region_id', 'text'), ('ground_name', 'text'), ('description', 'text'), ('depth', 'int'), ('danger', 'int'), ('min_level', 'int'),
         ('unlock_progress', 'int')], 'ground_id', ['ground_name', 'description', 'min_level'])
    bulk('world_fish_grounds', [dict(region_id=rid, habitat=h, ground_name=gn, description=gd) for rid, h, gn, gd in D.FISH_GROUNDS],
         [('region_id', 'text'), ('habitat', 'text'), ('ground_name', 'text'), ('description', 'text')], 'region_id, habitat', ['ground_name', 'description'])

    fish = []
    for i, f in enumerate(D.FISH + [D.NAMED]):
        named = f is D.NAMED
        fish.append(dict(fish_id=f['id'], fish_name=f['name'], habitat=f['hab'], rarity=f['rar'], min_level=f['lv'], phase=f['phase'], weather=f['weather'],
                         size_min=f['size'][0], size_max=f['size'][1], description=f['desc'], sort=9000 + i, grounds=[f['ground']] if named else [],
                         bait_for=[D.NAMED['id']] if f.get('bait') else [], named=named))
    tier = {'common': 1, 'uncommon': 2, 'rare': 3, 'epic': 4, 'legendary': 4}
    price = {'common': 40, 'uncommon': 90, 'rare': 180, 'epic': 320, 'legendary': 520}
    items = [dict(item_id=f['id'], item_name=f['name'], category='material', tier=tier[f['rar']], description=f['desc'], stackable=True, required_stats={}, minimum_level=1,
                  rarity=f['rar'], acquisition_difficulty=tier[f['rar']], drop_rate_modifier=1, equipment_traits={}, tradeable=True, reference_price=price[f['rar']] * (3 if f is D.NAMED else 1),
                  stack_size=50) for f in D.FISH + [D.NAMED]]
    rb, rbn = D.NAMED['rubbing']
    items.append(dict(item_id=rb, item_name=rbn, category='furniture', tier=4, description='별채 가구 · 벽 장식. 짝눈 가자미를 먹에 찍어 표구한 탁본입니다.', stackable=False,
                      required_stats={}, minimum_level=1, rarity='epic', acquisition_difficulty=4, drop_rate_modifier=1,
                      equipment_traits={'hk': 'rubbing_isle_named_flounder', 'kind': 'wall', 'ww': 1, 'wh': 1}, tradeable=True, reference_price=2200, stack_size=1))
    bulk('world_item_catalog', items, [('item_id', 'text'), ('item_name', 'text'), ('category', 'text'), ('tier', 'int'), ('description', 'text'), ('stackable', 'boolean'), ('required_stats', 'jsonb'),
         ('minimum_level', 'int'), ('rarity', 'text'), ('acquisition_difficulty', 'int'), ('drop_rate_modifier', 'numeric'), ('equipment_traits', 'jsonb'), ('tradeable', 'boolean'),
         ('reference_price', 'bigint'), ('stack_size', 'int')], 'item_id', ['item_name', 'tier', 'description', 'reference_price', 'equipment_traits'])
    bulk('world_fish_species', fish, [('fish_id', 'text'), ('fish_name', 'text'), ('habitat', 'text'), ('rarity', 'text'), ('min_level', 'int'), ('phase', 'text'), ('weather', 'text'),
         ('size_min', 'numeric'), ('size_max', 'numeric'), ('description', 'text'), ('sort', 'int'), ('active', 'boolean'), ('grounds', 'jsonb'), ('bait_for', 'jsonb'), ('named', 'boolean'), ('realm', 'text')],
         'fish_id', ['fish_name', 'habitat', 'rarity', 'min_level', 'phase', 'weather', 'description', 'grounds', 'bait_for', 'named', 'realm'],
         {'grounds': TA('grounds'), 'bait_for': TA('bait_for'), 'active': 'true', 'realm': f"'{D.REALM}'"})
    alt = [dict(fish=f['id'], fname=f['name'], base=f['recipe'][0], old=f['recipe'][1], lv=f['lv']) for f in D.FISH]
    w(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description,
  minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select regexp_replace(b.recipe_id, '__.*$', '') || '__' || x.fish, case when b.recipe_name ~ '\(.*\)$' then regexp_replace(b.recipe_name, '\([^()]*\)$', '(' || x.fname || ')') else b.recipe_name || '(' || x.fname || ')' end, b.output_item, b.output_qty,
       (b.ingredients - x.old) || jsonb_build_object(x.fish, (b.ingredients ->> x.old)::int), b.required_tool, b.required_tool_tier, b.required_location, b.description,
       greatest(b.minimum_level, x.lv), b.required_job, b.recipe_difficulty, b.quality_bonus, b.required_skill, b.required_skill_rank, b.craft_field
  from jsonb_to_recordset({J(alt)}) as x(fish text, fname text, base text, old text, lv int)
  join public.world_crafting_recipes b on b.recipe_id = x.base and b.ingredients ? x.old
on conflict (recipe_id) do update set recipe_name = excluded.recipe_name, ingredients = excluded.ingredients, minimum_level = excluded.minimum_level;""")
    w(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description,
  minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_{rb}', b.recipe_name || '', '{rb}', 1, jsonb_build_object('fine_paper', 2, 'sealing_ink', 2, '{D.NAMED['id']}', 1), b.required_tool, b.required_tool_tier, b.required_location,
       '짝눈 가자미를 먹에 찍어 탁본을 뜹니다.', 55, b.required_job, b.recipe_difficulty, b.quality_bonus, b.required_skill, b.required_skill_rank, b.craft_field
  from public.world_crafting_recipes b where b.recipe_id = 'r_hf_rubbing_hw_named_tuna'
on conflict (recipe_id) do nothing;
update public.world_crafting_recipes set recipe_name = '{rbn}' where recipe_id = 'r_{rb}';""")

    rows = []
    for rid, sites in D.SITES.items():
        for k, (ty, nm, loot, rare) in enumerate(sites):
            lc, lcs = SITE_CAT[ty]
            rows.append(dict(site_id=rid + '_s' + str(k + 1), region_id=rid, site_name=nm, site_type=ty, bonus_item=loot[0], loot_table=loot,
                             rare_bonus={'items': rare, 'chance': 0.2, 'remote_bonus': True, 'distance_from_headquarters': 900}, description=SITE_DESC[ty], bonus_chance=18, loot_category=lc, loot_categories=lcs))
    bulk('world_region_sites', rows, [('site_id', 'text'), ('region_id', 'text'), ('site_name', 'text'), ('site_type', 'text'), ('bonus_item', 'text'), ('loot_table', 'jsonb'), ('rare_bonus', 'jsonb'),
         ('description', 'text'), ('bonus_chance', 'int'), ('loot_category', 'text'), ('loot_categories', 'jsonb'), ('active', 'boolean')], 'site_id', ['site_name', 'loot_table', 'rare_bonus', 'active'],
         {'loot_categories': TA('loot_categories'), 'active': 'true'})
    idl = ', '.join(f"'{r}'" for r in D.NAMES)
    w(f"""insert into public.world_gathering_discoveries(owner_id, spot_id)
select c.owner_id, gs.spot_id from public.world_characters c
  cross join public.world_gathering_spots gs join public.world_exploration_nodes n on n.node_id = gs.node_id and n.hierarchy_level = 1 and n.region_id in ({idl})
on conflict do nothing;""")
    report.append(f"섬 지역 {len(D.NAMES)} · 답사 지점 {len(nrows)} · 채집터 {len(srows)} · 요괴 {sum(len(v) for v in D.MONSTERS.values())} + 상자 지기 {len(D.WARDEN)} · "
                  f"원정지 {sum(len(v) for v in D.GROUNDS.values())} · 낚시터 {len(D.FISH_GROUNDS)} · 어종 {len(D.FISH)} + 명어 1 · 조사 지점 {sum(len(v) for v in D.SITES.values())}")


check()
emit()
GATES = {rid: gate_of(rid) for rid in D.NAMES if gate_of(rid)}

if __name__ == '__main__':
    for s in report:
        print(s)
    for x in warns:
        print('알림:', x)
    for e in errors:
        print('오류:', e)
    if errors:
        sys.exit(1)
    d = os.path.join(HERE, '..', 'out', 'island')
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, 'e_land.sql'), 'w', encoding='utf-8').write('\n'.join(out) + '\n')
    print('썼음 out/island/e_land.sql', sum(len(x) for x in out), '바이트')
