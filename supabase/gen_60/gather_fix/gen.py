import collections
import hashlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
REF = json.load(open(os.path.join(HERE, 'ref', 'live.json')))

RULES = {
    'min_items': {'main': 3, 'hanul': 3},
    'deep': {'hl': 5, 'min_items': {'hanul': 4}},
    'max_items': {'main': 6, 'hanul': 5},
    'spread': {
        'terrs': ['capital', 'east', 'frontier', 'heavenward', 'north', 'south', 'underworld', 'abyss'],
        'min_terrs': 3,
        'low_band': 5,
        'low_terrs': 2,
        'share': 0.5,
        'per_terr_min': 4,
        'per_terr_max': 12,
    },
}

ITEMS = REF['items']
SPOTS = [s for s in REF['spots'] if s['act']]
BY_ID = {s['id']: s for s in SPOTS}
OLD = {s['id']: list(s['loot']) for s in SPOTS}
NEW = {s['id']: list(s['loot']) for s in SPOTS}
errors, warns, notes = [], [], []
H = lambda *a: hashlib.md5('|'.join(map(str, a)).encode()).hexdigest()


def spread_candidates():
    T = set(RULES['spread']['terrs'])
    by = collections.defaultdict(list)
    for s in SPOTS:
        if s['realm'] == 'main' and s['terr'] in T and not s['safe']:
            for it in s['loot']:
                by[it].append(s)
    out = []
    for it, ss in by.items():
        meta = ITEMS.get(it)
        if not meta or meta[1] != 'material' or it.startswith('fd_') or it not in REF['recipe_lv']:
            continue
        out.append((it, ss))
    return out


def terr_levels(ss):
    d = collections.defaultdict(list)
    for s in ss:
        d[s['terr']].append(s['lv'])
    return d


def even(xs, k):
    if k <= 0 or not xs:
        return []
    if k >= len(xs):
        return list(xs)
    return [xs[round(i * (len(xs) - 1) / (k - 1))] if k > 1 else xs[len(xs) // 2] for i in range(k)]


def spread():
    R = RULES['spread']
    T = set(R['terrs'])
    pool = [s for s in SPOTS if s['realm'] == 'main' and s['terr'] in T and not s['safe']]
    rows = []
    for it, ss in sorted(spread_candidates()):
        tl = terr_levels(ss)
        lo, hi = min(s['lv'] for s in ss), max(s['lv'] for s in ss)
        cats = {s['cat'] for s in ss}
        low = sorted(t for t, lvs in tl.items() if min(lvs) <= lo + R['low_band'])
        need = max(0, R['min_terrs'] - len(tl))
        need_low = max(0, R['low_terrs'] - len(low))
        if not need and not need_low:
            continue
        cand = collections.defaultdict(list)
        for s in pool:
            if s['terr'] in tl or s['cat'] not in cats or not (lo <= s['lv'] <= hi) or it in NEW[s['id']]:
                continue
            if len(set(NEW[s['id']])) >= RULES['max_items']['main']:
                continue
            cand[s['terr']].append(s)
        lowc = {t for t, l in cand.items() if any(x['lv'] <= lo + R['low_band'] for x in l)}
        order = sorted(cand, key=lambda t: (t not in lowc, -len(cand[t]), H(it, t)))
        pick = []
        for t in order:
            if len(pick) >= max(need, need_low):
                break
            if need_low and len([p for p in pick if p in lowc]) < need_low and t not in lowc and len(pick) >= need:
                continue
            pick.append(t)
        per = round(len(ss) / len(tl) * R['share'])
        per = max(R['per_terr_min'], min(R['per_terr_max'], per))
        got = []
        for t in pick:
            m = min(len(set(NEW[s['id']])) for s in cand[t])
            cs = sorted([s for s in cand[t] if len(set(NEW[s['id']])) <= m + 1], key=lambda s: (s['lv'], H(it, s['id'])))
            lows = [s for s in cs if s['lv'] <= lo + R['low_band']]
            chosen = even(lows, max(1, per // 2)) if t in lowc else []
            for s in even([s for s in cs if s not in chosen], per - len(chosen)):
                chosen.append(s)
            for s in chosen:
                NEW[s['id']].append(it)
            got.append((t, len(chosen), min(s['lv'] for s in chosen), max(s['lv'] for s in chosen)))
        after = len(tl) + len(pick)
        low_after = len(low) + len([t for t in pick if t in lowc])
        if after < R['min_terrs'] or low_after < R['low_terrs']:
            warns.append(f'퍼뜨림 모자람 {it} {ITEMS[it][0]}: 땅 {after}/{R["min_terrs"]} · 낮은 띠 {low_after}/{R["low_terrs"]} (맞는 채집터가 없음)')
        rows.append(dict(item=it, name=ITEMS[it][0], cats=sorted(cats), lo=lo, hi=hi, before=sorted(tl), low_before=low, added=got))
    return rows


def fill_counts():
    by_rc = collections.defaultdict(collections.Counter)
    by_tc = collections.defaultdict(collections.Counter)
    by_mc = collections.defaultdict(collections.Counter)
    terrs = collections.defaultdict(set)
    for s in SPOTS:
        for it in s['loot']:
            by_rc[(s['reg'], s['cat'])][it] += 1
            by_tc[(s['terr'], s['cat'])][it] += 1
            by_mc[(s['realm'], s['cat'])][it] += 1
            k = (s['realm'], s['cat'], it)
            REALM_LV[k] = min(REALM_LV.get(k, 999), s['lv'])
            terrs[k].add(s['terr'])
    for k, v in terrs.items():
        REALM_T[k] = len(v)
    added = collections.Counter()
    short = collections.Counter()
    for s in sorted(SPOTS, key=lambda s: s['id']):
        realm = s['realm']
        if realm not in RULES['min_items']:
            continue
        want = RULES['min_items'][realm]
        if s['hl'] >= RULES['deep']['hl']:
            want = max(want, RULES['deep']['min_items'].get(realm, want))
        cur = NEW[s['id']]
        if len(set(cur)) >= want:
            continue
        lvmax = s['lv']
        for src in (by_rc[(s['reg'], s['cat'])], by_tc[(s['terr'], s['cat'])], by_mc[(s['realm'], s['cat'])]):
            opts = [it for it in src if it not in cur and it in ITEMS and not (it.startswith('fd_') and src is not by_rc[(s['reg'], s['cat'])])]
            if src is by_tc[(s['terr'], s['cat'])]:
                opts = [it for it in opts if lvmin(it, s['terr']) <= lvmax]
            elif src is by_mc[(s['realm'], s['cat'])]:
                opts = [it for it in opts if REALM_LV[(s['realm'], s['cat'], it)] <= lvmax and ITEMS[it][1] == 'material' and REALM_T[(s['realm'], s['cat'], it)] >= 3]
            opts.sort(key=lambda it: (src[it] + added[(s['reg'], it)], H(s['id'], it)))
            while len(set(cur)) < want and opts:
                it = opts.pop(0)
                cur.append(it)
                added[(s['reg'], it)] += 1
            if len(set(cur)) >= want:
                break
        if len(set(cur)) < want:
            short[(s['realm'], s['reg'], s['cat'])] += 1
    for (rl, rg, ct), n in sorted(short.items()):
        warns.append(f'채울 재료 모자람 {rl} {rg} {ct}: {n}곳은 그 갈래에 그 레벨로 나는 재료가 둘뿐이라 둘로 둠')


LVMIN = {}
REALM_LV = {}
REALM_T = {}


def lvmin(it, terr):
    k = (it, terr)
    if k not in LVMIN:
        LVMIN[k] = min([s['lv'] for s in SPOTS if s['terr'] == terr and it in s['loot']] or [999])
    return LVMIN[k]


spread_rows = spread()
fill_counts()

changed = [i for i in NEW if NEW[i] != OLD[i]]
for i in changed:
    if not set(OLD[i]) <= set(NEW[i]) or NEW[i][:len(OLD[i])] != OLD[i]:
        errors.append(f'재료가 빠지거나 순서가 바뀜 {i}')
    if len(set(NEW[i][len(OLD[i]):])) != len(NEW[i]) - len(OLD[i]) or set(NEW[i][len(OLD[i]):]) & set(OLD[i]):
        errors.append(f'같은 재료 둘 {i}')
    cap = RULES['max_items'].get(BY_ID[i]['realm'], 6)
    if len(set(NEW[i])) > max(cap, len(set(OLD[i]))):
        errors.append(f'재료 상한 넘음 {i} {len(NEW[i])}')

src_before = {it for s in SPOTS for it in OLD[s['id']]}
src_after = {it for s in SPOTS for it in NEW[s['id']]}
if src_before - src_after:
    errors.append('얻는 곳이 사라진 재료: ' + ', '.join(sorted(src_before - src_after)))

need_items = collections.Counter()
for qt in REF['quest_gather'] + REF['faction_gather']:
    for it in qt['items']:
        need_items[it] += 1
proj = set(REF['project_gather'])


def share(ids, it, loot, w=1):
    ps = [loot[i].count(it) * w / (len(loot[i]) + loot[i].count(it) * (w - 1)) for i in ids if it in loot[i]]
    return sum(ps) / len(ps) if ps else 0


dilute = []
for it in sorted(set(need_items) | proj):
    ids = [i for i in changed if it in OLD[i]]
    if not ids:
        continue
    b, a = share(ids, it, OLD), share(ids, it, NEW)
    if a < b * 0.67:
        dilute.append((it, ITEMS.get(it, [it])[0], len(ids), b, a, 'quest' if it in need_items else 'project', share(ids, it, OLD, 3), share(ids, it, NEW, 3)))
for qt in REF['quest_gather']:
    for it in qt['items']:
        regs = set(qt['r'])
        have = [s for s in SPOTS if it in NEW[s['id']] and (not regs or s['reg'] in regs)]
        if not have and [s for s in SPOTS if it in OLD[s['id']] and (not regs or s['reg'] in regs)]:
            errors.append(f'퀘스트 할 일 채집 물품이 그 지역에서 사라짐 {qt["q"]} {it}')

prof_add = collections.defaultdict(set)
for i in changed:
    s = BY_ID[i]
    for it in NEW[i]:
        if it not in OLD[i] and it not in REF['profiles'].get(s['reg'], []):
            prof_add[s['reg']].add(it)

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
rows = [dict(id=i, old=OLD[i], new=NEW[i]) for i in sorted(changed)]
prows = [dict(r=r, add=sorted(v)) for r, v in sorted(prof_add.items())]
sql = f"""do $g$
declare n int;
begin
  update public.world_gathering_spots g set loot_items = array(select jsonb_array_elements_text(x.new))
    from jsonb_to_recordset({J(rows)}) as x(id uuid, old jsonb, new jsonb)
   where g.spot_id = x.id and g.loot_items = array(select jsonb_array_elements_text(x.old));
  get diagnostics n = row_count;
  if n <> {len(rows)} then raise exception '채집터 재료 고르기: % 줄 바꿈(기대 {len(rows)}) — 채집터가 생성기 기준과 다름', n; end if;
  update public.world_region_profiles p set signature_resources = array(select distinct z from unnest(p.signature_resources || array(select jsonb_array_elements_text(x.add))) z order by 1)
    from jsonb_to_recordset({J(prows)}) as x(r text, add jsonb) where p.region_id = x.r;
end $g$;"""

od = os.path.join(ROOT, 'supabase', 'gen_60', 'out', 'gather_fix')
os.makedirs(od, exist_ok=True)
open(os.path.join(od, 'a_gather_fix.sql'), 'w').write(sql + '\n')


def stats(loot):
    d = collections.defaultdict(list)
    for s in SPOTS:
        band = s['realm'] if s['realm'] != 'main' else 'main'
        d[(band, s['lv'] // 10 * 10)].append(len(set(loot[s['id']])))
    return d


sb, sa = stats(OLD), stats(NEW)
rep = ['# 채집터 재료 고르기 (gather_fix)', '', f'바탕 DB db_version {REF["version"]} · 채집터 {len(SPOTS)} · 바뀌는 채집터 {len(changed)} · 더한 재료 칸 {sum(len(NEW[i]) - len(OLD[i]) for i in changed)}',
       f'오류 {len(errors)} · 알림 {len(warns)}', ''] + [f'- 오류 {e}' for e in errors] + [f'- 알림 {w}' for w in warns]
rep += ['', '## 규칙', '', '```', json.dumps(RULES, ensure_ascii=False, indent=1), '```', '', '## 땅·레벨 띠별 채집터 재료 가짓수 (같은 재료가 두 칸이면 한 가지로 셈 — 본토는 겹쳐 적어 무게를 줌)', '',
        '| 땅 | 띠 | 채집터 | 전 평균 | 뒤 평균 | 전 1·2개 | 뒤 1·2개 | 뒤 5개↑ |', '|---|---|---|---|---|---|---|---|']
for k in sorted(sb):
    b, a = sb[k], sa[k]
    rep.append(f'| {k[0]} | {k[1]} | {len(b)} | {sum(b) / len(b):.2f} | {sum(a) / len(a):.2f} | {sum(x <= 2 for x in b)} | {sum(x <= 2 for x in a)} | {sum(x >= 5 for x in a)} |')
rep += ['', '## 본토 재료 퍼뜨림 (한 땅·두 땅에만 나던 재료)', '', '| 재료 | 갈래 | 레벨 | 전 땅 | 전 낮은 띠 땅 | 더한 땅(채집터 수·레벨) |', '|---|---|---|---|---|---|']
for r in spread_rows:
    rep.append(f"| {r['name']} ({r['item']}) | {','.join(r['cats'])} | {r['lo']}~{r['hi']} | {','.join(r['before'])} | {','.join(r['low_before'])} | "
               + ', '.join(f'{t} {n}곳 Lv{a}~{b}' for t, n, a, b in r['added']) + ' |')
rep += ['', '## 퀘스트·사업 재료가 묽어지는 곳 (그 재료가 든 바뀐 채집터에서 한 번 채집할 때 그 재료가 나올 몫, 평균)', '',
        '| 재료 | 쓰임 | 바뀐 채집터 | 전 | 뒤 | 퀘스트 중(×3) 전 | 뒤 |', '|---|---|---|---|---|---|---|']
for it, nm, n, b, a, k, bw, aw in dilute:
    rep.append(f'| {nm} ({it}) | {k} | {n} | {b:.0%} | {a:.0%} | {bw:.0%} | {aw:.0%} |')
rep += ['', '## 바뀌는 줄 (채집터 id · 전 → 뒤)', '']
for i in sorted(changed, key=lambda i: (BY_ID[i]['realm'], BY_ID[i]['reg'], BY_ID[i]['cat'], i)):
    s = BY_ID[i]
    rep.append(f"- {s['realm']} {s['reg']} {s['cat']} Lv{s['lv']} `{i}`: {', '.join(OLD[i])} → + {', '.join(x for x in NEW[i] if x not in OLD[i])}")
open(os.path.join(od, 'check.md'), 'w').write('\n'.join(rep) + '\n')
print(f'채집터 {len(SPOTS)} · 바뀜 {len(changed)} · 퍼뜨린 재료 {len(spread_rows)} · 묽어짐 {len(dilute)} / 오류 {len(errors)} · 알림 {len(warns)}')
for e in errors:
    print('오류', e)
for w in warns:
    print('알림', w)
if errors:
    sys.exit(1)
