import heapq
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SUP = os.path.join(HERE, '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(SUP, 'gen_400', 'world'))
sys.path.insert(0, os.path.join(SUP, 'gen_500', 'world'))
import data_60 as L
import data_world as D4
import data_land as L5

REF = json.load(open(os.path.join(SUP, 'gen_500', 'world', 'ref', 'existing_names.json'), encoding='utf-8'))
G = json.load(open(os.path.join(SUP, 'gen_400', 'world', 'ref', 'mainland_graph.json'), encoding='utf-8'))
VOCAB = json.load(open(os.path.join(HERE, 'ref', 'region_vocab.json'), encoding='utf-8'))
SCRIPTS = os.path.join(SUP, 'gen_part2', 'scripts_60', 'v7')
errors, warns = [], []
R = L.REGIONS
RID = {r['id']: r for r in R}
OLD = {r['id']: r for r in D4.REGIONS}
OLD.update({r['id']: r for r in L5.REGIONS})

L5_NAMES = {
    'regions': [r['name'] for r in L5.REGIONS],
    'region_ids': [r['id'] for r in L5.REGIONS],
    'nodes': [n for v in L5.NODES.values() for row in v for n in row],
    'monsters': [m[1] for v in L5.MONSTERS.values() for m in v],
    'monster_ids': [m[0] for v in L5.MONSTERS.values() for m in v],
    'grounds': [g for v in L5.GROUNDS.values() for g, _ in v],
    'fish_grounds': [f[2] for f in L5.FISH],
    'sites': [s[1] for v in L5.SITES.values() for s in v],
    'items': [i[1] for i in L5.ITEMS],
    'item_ids': [i[0] for i in L5.ITEMS],
    'fish': [f[1] for f in L5.FISH_NEW],
    'fish_ids': [f[0] for f in L5.FISH_NEW],
    'spots': [e[0] for e in L5.ENTRY_SPOT.values()],
}
HAVE = {k: set(REF.get(k, [])) | set(L5_NAMES.get(k, [])) for k in set(REF) | set(L5_NAMES)}

MIRROR = dict(D4.MIRROR)
MIRROR.update(L5.TWIN)
MIRROR.update(L.TWIN)
back = {v: k for k, v in MIRROR.items()}
built = set(OLD) | set(RID)
for r in R:
    tw = L.TWIN.get(r['id'])
    nb = set()
    if tw:
        m = G[tw]
        r['x'], r['y'] = D4.MIRROR_X - m[2], m[3]
        nb = {back[n] for n in m[8] if n in back and back[n] in built} | {back[k] for k, v in G.items() if tw in v[8] and k in back and back[k] in built}
    else:
        r['x'], r['y'] = L.POS[r['id']]
    r['nb'] = sorted(nb | set(L.CROSS.get(r['id'], [])))
for r in R:
    for n in r['nb']:
        if n in RID and r['id'] not in RID[n]['nb']:
            RID[n]['nb'] = sorted(set(RID[n]['nb']) | {r['id']})
NEW_EDGES = sorted({(r['id'], n) for r in R for n in r['nb'] if n not in RID})
for a, b in NEW_EDGES:
    if b not in OLD:
        errors.append(f'없는 이웃 지역: {a} → {b}')


def fresh(kind, names, label):
    seen, have = set(), HAVE.get(kind, set())
    for n in names:
        if n in have or n in seen:
            errors.append(f'{label} 이름 겹침: {n}')
        seen.add(n)


fresh('regions', [r['name'] for r in R], '지역')
fresh('region_ids', list(RID), '지역 id')
fresh('nodes', [n for v in L.NODES.values() for row in v for n in row], '답사 지점')
fresh('monsters', [m[1] for v in L.MONSTERS.values() for m in v], '요괴')
fresh('monster_ids', [m[0] for v in L.MONSTERS.values() for m in v], '요괴 id')
fresh('grounds', [g for v in L.GROUNDS.values() for g, _ in v], '원정지')
fresh('fish_grounds', [f[2] for f in L.FISH], '낚시터')
fresh('sites', [s[1] for v in L.SITES.values() for s in v], '조사 지점')
fresh('items', [i[1] for i in L.ITEMS] + [m[7][1] for m in L.MEISHO], '물품')
fresh('item_ids', [i[0] for i in L.ITEMS] + [m[7][0] for m in L.MEISHO], '물품 id')
fresh('fish', [f[1] for f in L.NAMED_FISH], '어종')
fresh('fish_ids', [f[0] for f in L.NAMED_FISH], '어종 id')
fresh('spots', [e[0] for e in L.ENTRY_SPOT.values()], '어귀 채집터')
all_names = {}
for kind in ('regions', 'nodes', 'monsters', 'grounds', 'fish_grounds', 'sites', 'items', 'spots'):
    for n in HAVE.get(kind, ()):
        all_names.setdefault(n, kind)
for m in L.MEISHO:
    if m[1] in all_names:
        errors.append(f'명소 이름 겹침: {m[1]} ({all_names[m[1]]})')
for t in L.TERRS:
    if t in REF.get('territories', []) or t in D4.TERRS:
        errors.append('영역 키 겹침: ' + t)

items = set(REF['item_ids']) | set(L5_NAMES['item_ids']) | {i[0] for i in L.ITEMS}
used = set()
for rid, cats in L.SPOT_POOL.items():
    for c, pool in cats.items():
        if c not in D4.SPOT_NOUN:
            errors.append(f'채집터 갈래 모름: {rid} {c}')
        if len(pool) not in (5, 6) or len(set(pool)) != len(pool):
            errors.append(f'채집터 재료가 다섯·여섯이 아님: {rid} {c}')
        for it in pool:
            used.add(it)
            if it not in items:
                errors.append(f'없는 물품: {rid} {c} {it}')
for rid, ms in L.MONSTERS.items():
    for m in ms:
        for it in m[7]:
            if it not in items:
                errors.append(f'없는 전리품: {m[1]} {it}')
            used.add(it)
for rid, ss in L.SITES.items():
    for s in ss:
        for it in s[2] + s[3]:
            if it not in items:
                errors.append(f'없는 조사 물품: {s[1]} {it}')
            used.add(it)
for i in L.ITEMS:
    if i[0] not in used:
        warns.append('얻는 곳 없는 새 물품: ' + i[1])

types, themes = set(VOCAB['types']), set(VOCAB['themes'])
for r in R:
    rid = r['id']
    if r['type'] not in types:
        errors.append(f"지역 종류 없음: {r['name']} {r['type']}")
    if r['theme'] not in themes:
        errors.append(f"풍경 테마 없음: {r['name']} {r['theme']}")
    if r['terr'] not in L.TERRS and r['terr'] not in D4.TERRS and r['terr'] not in L5.TERRS:
        errors.append(f"영역 없음: {r['name']} {r['terr']}")
    if rid not in L.NODES:
        errors.append('답사 지점 없음: ' + rid)
    shape = [len(x) for x in L.NODES.get(rid, [])]
    want = [1, 2] if r.get('safe') else [1, 2, 4, 6, 8]
    if shape != want:
        errors.append(f'답사 지점 꼴이 {want}가 아님: {rid} {shape}')
    for t, nm in ((L.ENTRY_SPOT, 'ENTRY_SPOT'), (L.SPOT_POOL, 'SPOT_POOL'), (L.PROFILES, 'PROFILES'), (L.LORE, 'LORE'), (L.SPOT_ADJ, 'SPOT_ADJ')):
        if rid not in t:
            errors.append(f'빠진 표 {nm}: {rid}')
    if not r.get('safe'):
        for t, nm in ((L.MONSTERS, 'MONSTERS'), (L.GROUNDS, 'GROUNDS'), (L.SITES, 'SITES')):
            if rid not in t:
                errors.append(f'바깥 지역 빠진 표 {nm}: {rid}')
        if len(L.SPOT_ADJ.get(rid, [])) < 11:
            errors.append('채집터 꾸밈말 모자람: ' + rid)
        roles = [m[3] for m in L.MONSTERS.get(rid, [])]
        if sorted(roles) != ['common', 'common', 'guardian', 'main', 'main']:
            errors.append(f'요괴 짜임(흔함 2·주 2·우두머리 1)이 아님: {rid} {roles}')
        if len(L.GROUNDS.get(rid, [])) != 3:
            errors.append('원정지 셋이 아님: ' + rid)
    else:
        if not r.get('rest') or not r.get('shop'):
            errors.append('안전지대 쉼터·상점 없음: ' + rid)
    if rid in L.ENTRY_SPOT and L.ENTRY_SPOT[rid][1] not in L.SPOT_POOL.get(rid, {}):
        errors.append(f'어귀 채집터 갈래가 SPOT_POOL에 없음: {rid}')

kinds = {}
for ms in L.MONSTERS.values():
    for m in ms:
        kinds[m[4]] = kinds.get(m[4], 0) + 1
if kinds != L.KIND_COUNT_PLAN:
    errors.append(f'요괴 갈래 수가 계획과 다름: {kinds}')
for k, n in kinds.items():
    if n < 2:
        errors.append(f'요괴 갈래 둘 아래: {k}')
MECH = {'aerial', 'armored', 'spectral', 'seal_breaker', 'toxic', 'warded', 'reflect', 'ambush', 'swarm', 'tide', 'boss'}
for ms in L.MONSTERS.values():
    for m in ms:
        if m[5] not in MECH:
            errors.append(f'수법 결 모름: {m[1]} {m[5]}')
        if (m[3] == 'guardian') != (m[5] == 'boss'):
            errors.append(f'우두머리와 boss 결이 맞지 않음: {m[1]}')

names = {r['name']: r['id'] for r in R}
order = {}
for ch in range(1, 16):
    path = os.path.join(SCRIPTS, f'script_60_{ch}.md')
    if not os.path.exists(path):
        warns.append(f'대본 없음: {ch}장')
        continue
    sc = 0
    for line in open(path, encoding='utf-8'):
        if line.startswith('### 장면'):
            sc += 1
            m = re.search(r'\((?:받기|보고): ([^)]+)\)', line)
            if m and m.group(1).strip() in names:
                order.setdefault(names[m.group(1).strip()], (ch, sc))
        if line.startswith('- 할 일:'):
            for nm, rid in names.items():
                if re.search(re.escape(nm) + r'(에|에서| 원정| 요괴)', line):
                    order.setdefault(rid, (ch, sc))
for r in R:
    if r['id'] not in order:
        nbo = [order[n] for n in r['nb'] if n in order]
        order[r['id']] = min(nbo) if nbo else (99, 1)
        warns.append(f"대본 장면·할 일에 안 나오는 지역(이웃과 함께 엶): {r['name']}")


def gate(rid):
    c, k = order[rid]
    if c >= 99:
        return None
    return f'{L.QID}{c}:{k - 1}' if k > 1 else (f'{L.QID}{c - 1}' if c > 1 else L.PREV_LAST)


for a, b in L.OPEN_WITH.items():
    if order[b] < order[a]:
        order[a] = order[b]
nbs = {r['id']: [n for n in r['nb'] if n in RID] for r in R}
start = [r['id'] for r in R if any(n not in RID for n in r['nb'])]
for dest in sorted(RID, key=lambda x: order[x]):
    g = order[dest]
    dist, prev, pq = {s: (0 if order[s] <= g else 1) for s in start}, {}, []
    for s0 in start:
        heapq.heappush(pq, (dist[s0], s0))
    while pq:
        d, u = heapq.heappop(pq)
        if d > dist.get(u, 1e9):
            continue
        for v in nbs[u]:
            nd = d + (0 if order[v] <= g else 1)
            if nd < dist.get(v, 1e9):
                dist[v] = nd
                prev[v] = u
                heapq.heappush(pq, (nd, v))
    if dest not in dist:
        errors.append('들어갈 길이 없는 지역: ' + dest)
        continue
    u = dest
    while u in prev:
        u = prev[u]
        if order[u] > g:
            warns.append(f'지나가야 해서 함께 엶: {RID[u]["name"]} ← {RID[dest]["name"]}')
            order[u] = g
REGION_OPEN = {rid: gate(rid) for rid in RID}


def lv_allowed(ch):
    if ch in L.LEVEL_STEPS:
        return {L.LEVEL_STEPS[ch]}
    lo = max((c for c in L.LEVEL_STEPS if c < ch), default=None)
    hi = min((c for c in L.LEVEL_STEPS if c > ch), default=None)
    return {L.LEVEL_STEPS[c] for c in (lo, hi) if c is not None}


for r in R:
    c = order[r['id']][0]
    if c < 99:
        ok = lv_allowed(c)
        if r['lv'] not in ok:
            errors.append(f"레벨 띠: {r['name']} Lv{r['lv']} — {c}장에 열리면 {sorted(ok)}")
    if not 56 <= r['lv'] <= 60:
        errors.append(f"레벨 띠 56~60 밖: {r['name']} {r['lv']}")


def mon_levels(role, lv):
    if role == 'common':
        return lv, lv + 1
    if role == 'main':
        return lv, lv + 1
    return lv + 2, lv + 2


for rid, ms in L.MONSTERS.items():
    for m in ms:
        lo, hi = mon_levels(m[3], RID[rid]['lv'])
        if hi > L.MON_CAP:
            errors.append(f'요괴 레벨 상한 {L.MON_CAP} 넘음: {m[1]} {hi}')

if __name__ == '__main__':
    def nm(x):
        return RID[x]['name'] if x in RID else (OLD[x]['name'] if x in OLD else x)
    for r in R:
        c, k = order[r['id']]
        print(f"{r['terr']:9} {r['name']:10} Lv{r['lv']} {'안전' if r.get('safe') else '    '} ({r['x']},{r['y']}) {c}장 {k} 열림 {REGION_OPEN[r['id']]} 이웃 {', '.join(nm(n) for n in r['nb'])}")
    print('땅 사이 길:', ', '.join(f'{nm(a)}↔{nm(b)}' for a, b in NEW_EDGES))
    for w in warns:
        print('알림:', w)
    for e in errors:
        print('오류:', e)
