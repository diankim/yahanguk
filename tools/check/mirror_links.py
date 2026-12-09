import json, collections, sys, os
here = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'supabase', 'gen_400', 'world')
sys.path.insert(0, here)
import data_world as D
G = json.load(open(os.path.join(here, 'ref', 'mainland_graph.json')))
madj = collections.defaultdict(set)
for k, v in G.items():
    for n in v[8]:
        if n in G:
            madj[k].add(n); madj[n].add(k)
R = {r['id']: r for r in D.REGIONS}
M = D.MIRROR
hadj = collections.defaultdict(set)
for r in D.REGIONS:
    for n in r['nb']:
        if n in R:
            hadj[r['id']].add(n); hadj[n].add(r['id'])
def bfs(adj, a):
    d = {a: 0}; q = [a]
    for x in q:
        for n in adj[x]:
            if n not in d:
                d[n] = d[x] + 1; q.append(n)
    return d
ids = [a for a in R if a in M]
bad = []
for a in ids:
    hd, md = bfs(hadj, a), bfs(madj, M[a])
    for b in ids:
        if b > a:
            g = hd.get(b, 99) - md.get(M[b], 99)
            if g >= 2:
                bad.append((g, R[a]['name'], R[b]['name'], G[M[a]][0], G[M[b]][0]))
for x in sorted(bad, reverse=True):
    print(f"+{x[0]} {x[1]} ↔ {x[2]} (본토 {x[3]} ↔ {x[4]})")
print(f"거울 길 어긋남(2구간 이상 더 돎) {len(bad)}건")
sys.exit(1 if bad else 0)
