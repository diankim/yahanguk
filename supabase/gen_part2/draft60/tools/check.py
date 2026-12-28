import json, sys, re, collections
sys.path.insert(0,'.'); import data60 as D
B='/home/user/wt60/supabase/'
r4=json.load(open(B+'gen_400/world/ref/existing_names.json')); r5=json.load(open(B+'gen_500/world/ref/existing_names.json'))
sys.path.insert(0,B+'gen_500/world'); sys.path.insert(0,B+'gen_400/world')
import data_land as L
have=collections.defaultdict(set)
for ref in (r4,r5):
    for k,v in ref.items():
        if isinstance(v,list): have[k]|=set(v)
have['regions']|={r['name'] for r in L.REGIONS}; have['region_ids']|={r['id'] for r in L.REGIONS}
have['nodes']|={n for v in L.NODES.values() for row in v for n in row}
have['monsters']|={m[1] for v in L.MONSTERS.values() for m in v}
have['grounds']|={g for v in L.GROUNDS.values() for g,_ in v}
have['fish_grounds']|={f[2] for f in L.FISH}
have['sites']|={s[1] for v in L.SITES.values() for s in v}
have['items']|={i[1] for i in L.ITEMS}; have['item_ids']|={i[0] for i in L.ITEMS}
have['spots']|={e[0] for e in L.ENTRY_SPOT.values()}
mz=open(B+'gen_500/mzt/gen.py').read()
have['meisho']|=set(re.findall(r"'([^'a-z_]{4,}?)'", mz))
alln=set().union(*have.values())
errs=[]
def chk(kind,names,label):
    seen=set()
    for n in names:
        if n in have[kind]: errs.append(f'{label} 겹침(같은 갈래): {n}')
        elif n in alln: errs.append(f'{label} 다른 갈래와 같은 이름: {n}')
        if n in seen: errs.append(f'{label} 안에서 겹침: {n}')
        seen.add(n)
chk('regions',[r['name'] for r in D.R],'지역'); chk('region_ids',[r['id'] for r in D.R],'지역 id')
nodes=[n for v in D.NODES.values() for row in v for n in row]
chk('nodes',nodes,'답사 지점')
chk('monsters',[m[0] for v in D.MON.values() for m in v],'요괴')
chk('grounds',[g for v in D.GROUNDS.values() for g in v],'원정지')
chk('fish_grounds',[f[2] for f in D.FISHG],'낚시터')
chk('sites',[s for v in D.SITES.values() for s in v],'조사 지점')
chk('items',[i[1] for i in D.ITEMS],'물품'); chk('item_ids',[i[0] for i in D.ITEMS],'물품 id')
chk('spots',[e[0] for e in D.ENTRY.values()],'어귀 채집터')
chk('meisho',[m[0] for m in D.MEISHO],'명소')
chk('territories',[t[0] for t in D.TERR],'영역 키')
print('검사 이름 수', len(nodes), sum(len(v) for v in D.MON.values()))
print('\n'.join(errs) or '겹침 0')
print(collections.Counter(m[2] for v in D.MON.values() for m in v))
for r in D.R:
    n=sum(len(x) for x in D.NODES[r['id']]); print(r['id'], n)
