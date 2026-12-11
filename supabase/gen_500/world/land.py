import json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '../../gen_400/world'))
import data_land as L
import data_world as D4

REF = json.load(open(os.path.join(HERE, 'ref/existing_names.json')))
G = json.load(open(os.path.join(HERE, '../../gen_400/world/ref/mainland_graph.json')))
SCRIPTS = os.path.join(HERE, '../../gen_part2/scripts_50/v4')
QID = 'nrq_'
errors, warns = [], []
R = L.REGIONS
RID = {r['id']: r for r in R}

MIRROR = dict(D4.MIRROR)
MIRROR.update(L.TWIN)
back = {v: k for k, v in MIRROR.items()}
built = {r['id'] for r in D4.REGIONS} | set(RID)
for r in R:
    m = G[L.TWIN[r['id']]]
    r['x'], r['y'] = D4.MIRROR_X - m[2], m[3]
    tw = L.TWIN[r['id']]
    nb = {back[n] for n in m[8] if n in back and back[n] in built} | {back[k] for k, v in G.items() if tw in v[8] and k in back and back[k] in built}
    r['nb'] = sorted(nb) + L.CROSS.get(r['id'], [])
    r['lv'] = L.LV
NEW_EDGES = sorted({(r['id'], n) for r in R for n in r['nb'] if n not in RID})


def fresh(kind, names, label):
    seen, have = set(), set(REF.get(kind, []))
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
fresh('items', [i[1] for i in L.ITEMS], '물품')
fresh('item_ids', [i[0] for i in L.ITEMS], '물품 id')
fresh('fish', [f[1] for f in L.FISH_NEW], '어종')
fresh('spots', [e[0] for e in L.ENTRY_SPOT.values()], '어귀 채집터')
items = set(REF['item_ids']) | {i[0] for i in L.ITEMS}
used = set()
for rid, cats in L.SPOT_POOL.items():
    for c, pool in cats.items():
        for it in pool:
            used.add(it)
            if it not in items: errors.append(f'없는 물품: {rid} {c} {it}')
for rid, ms in L.MONSTERS.items():
    for m in ms:
        for it in m[7]:
            if it not in items: errors.append(f'없는 전리품: {m[1]} {it}')
            used.add(it)
for rid, ss in L.SITES.items():
    for s in ss:
        for it in s[2] + s[3]:
            if it not in items: errors.append(f'없는 조사 물품: {s[1]} {it}')
for i in L.ITEMS:
    if i[0] not in used: warns.append('얻는 곳 없는 새 물품: ' + i[1])
for r in R:
    rid = r['id']
    if rid not in L.NODES: errors.append('답사 지점 없음: ' + rid)
    if rid not in L.ENTRY_SPOT or rid not in L.SPOT_POOL or rid not in L.PROFILES or rid not in L.LORE: errors.append('빠진 표: ' + rid)
    if not r.get('safe'):
        for t in (L.MONSTERS, L.GROUNDS, L.SPOT_ADJ):
            if rid not in t: errors.append('바깥 지역 빠진 표: ' + rid)
        if len(L.SPOT_ADJ[rid]) < 11: errors.append('채집터 꾸밈말 모자람: ' + rid)

order = {}
names = {r['name']: r['id'] for r in R}
for ch in range(1, 16):
    sc = 0
    for line in open(os.path.join(SCRIPTS, f'script_50_{ch}.md')):
        if line.startswith('### '):
            sc += 1
            m = re.search(r'받기: ([^)]+)\)', line)
            if m and m.group(1).strip() in names: order.setdefault(names[m.group(1).strip()], (ch, sc))
        if line.startswith('- 할 일'):
            for nm, rid in names.items():
                if re.search(re.escape(nm) + r'(에|에서| 원정)', line.replace('방벽 안쪽', '')):
                    order.setdefault(rid, (ch, sc))
for r in R:
    if r['id'] not in order:
        nbo = [order[n] for n in r['nb'] if n in order]
        order[r['id']] = min(nbo) if nbo else (99, 1)
        warns.append(f"할 일에 안 나오는 지역(이웃과 함께 엶): {r['name']}")


def gate(rid):
    c, k = order[rid]
    if c >= 99: return None
    return f'{QID}{c}:{k - 1}' if k > 1 else (f'{QID}{c - 1}' if c > 1 else 'hwq_15')


import heapq
for a, b in L.OPEN_WITH.items():
    if order[b] < order[a]: order[a] = order[b]
nbs = {r['id']: [n for n in r['nb'] if n in RID] for r in R}
start = [r['id'] for r in R if any(n not in RID for n in r['nb'])]
for dest in sorted(RID, key=lambda x: order[x]):
    g = order[dest]
    dist, prev, pq = {s: (0 if order[s] <= g else 1) for s in start}, {}, []
    for s0 in start: heapq.heappush(pq, (dist[s0], s0))
    while pq:
        d, u = heapq.heappop(pq)
        if d > dist.get(u, 1e9): continue
        for v in nbs[u]:
            nd = d + (0 if order[v] <= g else 1)
            if nd < dist.get(v, 1e9): dist[v] = nd; prev[v] = u; heapq.heappush(pq, (nd, v))
    if dest not in dist: errors.append('들어갈 길이 없는 지역: ' + dest); continue
    u = dest
    while u in prev:
        u = prev[u]
        if order[u] > g:
            warns.append(f'지나가야 해서 함께 엶: {RID[u]["name"]} ← {RID[dest]["name"]}')
            order[u] = g
REGION_OPEN = {rid: gate(rid) for rid in RID}

if __name__ == '__main__':
    nm = lambda x: RID[x]['name'] if x in RID else next((r['name'] for r in D4.REGIONS if r['id'] == x), x)
    for r in R:
        c, k = order[r['id']]
        print(f"{r['terr']:9} {r['name']:10} {'안전' if r.get('safe') else '    '} 열림 {REGION_OPEN[r['id']]:10} 이웃 {', '.join(nm(n) for n in r['nb'])}")
    print('땅 사이 길:', ', '.join(f'{nm(a)}↔{nm(b)}' for a, b in NEW_EDGES))
    print('지점', sum(len(x) for v in L.NODES.values() for x in v), '요괴', sum(len(v) for v in L.MONSTERS.values()), '원정지', sum(len(v) for v in L.GROUNDS.values()), '새 물품', len(L.ITEMS))
    for w in warns: print('알림:', w)
    for e in errors: print('오류:', e)
