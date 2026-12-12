import json
import sys
from collections import defaultdict, Counter

MARKS = [10, 30, 50, 100, 150, 200]
POL = {'best': '정석', 'half': '절반', 'none': '무시'}


def load(paths):
    rows = []
    for p in paths:
        for l in open(p):
            rows.append(json.loads(l))
    return rows


def slow(e):
    return (e.get('turns') or 0) * 8 + (e.get('floors') or 0) * 30


def table(rows, title):
    g = defaultdict(list)
    for d in rows:
        g[(d['name'], d['pol'])].append(d)
    out = [f'### {title}', '',
           '| 조합 | 정책 | 판 | 첫 입장 도달 층(평균/최소/최대) | ' + ' | '.join(f'{m}층' for m in MARKS) + ' | 바닥까지 입장 수(평균/최대) | 행동 수(합) | 시간(빠름~느림) | 징표 | 징표/시간 | 회복품 | 쓰러짐 |',
           '|' + '---|' * (12 + len(MARKS))]
    order = sorted(g, key=lambda k: (k[0].split('_')[0] != 'solo', k[0].split('_')[0] != 'duo', k[0], ['best', 'half', 'none'].index(k[1])))
    for k in order:
        ds = g[k]
        first = [d['entries'][0].get('reached') or 0 for d in ds]
        surv = [sum(1 for x in first if x >= m) for m in MARKS]
        ent = [len(d['entries']) if d['entries'][-1].get('result') == 'bottom' else None for d in ds]
        okent = [x for x in ent if x]
        turns = [sum(e.get('turns') or 0 for e in d['entries']) for d in ds]
        fast = [sum(e.get('secs') or 0 for e in d['entries']) for d in ds]
        sl = [sum(slow(e) for e in d['entries']) for d in ds]
        tok = [sum(e.get('tokens') or 0 for e in d['entries']) / len(d['idx']) for d in ds]
        items = [sum(e.get('items_used') or 0 for e in d['entries']) for d in ds]
        deaths = sum(len(e.get('deaths') or []) for d in ds for e in d['entries'])
        n = len(ds)
        avg = lambda xs: sum(xs) / len(xs) if xs else 0
        tph = avg([t / (s / 3600) for t, s in zip(tok, fast) if s]), avg([t / (s / 3600) for t, s in zip(tok, sl) if s])
        out.append(f'| {k[0]} | {POL[k[1]]} | {n} | {avg(first):.0f} / {min(first)} / {max(first)} | '
                   + ' | '.join(f'{s}/{n}' for s in surv)
                   + f' | {avg(okent):.1f} / {max(okent) if okent else "-"}' + ('' if len(okent) == n else f' (못 닿음 {n - len(okent)})')
                   + f' | {avg(turns):.0f} | {avg(fast) / 3600:.1f}~{avg(sl) / 3600:.1f}시간 | {avg(tok):.0f} | {tph[1]:.0f}~{tph[0]:.0f} | {avg(items):.0f} | {deaths} |')
    return '\n'.join(out)


def deaths(rows):
    c = Counter()
    boss = 0
    tot = 0
    lines = []
    for d in rows:
        for i, e in enumerate(d['entries']):
            for x in e.get('deaths') or []:
                tot += 1
                if x.get('boss'):
                    boss += 1
                for m in x.get('mechs') or []:
                    c[m] += 1
                lines.append(f"| {d['name']} | {POL[d['pol']]} | {d['seed']} | {i + 1} | {e.get('start_floor')} | {x['floor']} | {x['job']} | {'우두머리' if x.get('boss') else ''} | {', '.join(x.get('mechs') or [])} | {e.get('items_used')} |")
    return tot, boss, c, lines


def main():
    rows = load(sys.argv[2:])
    print(table(rows, sys.argv[1]))
    tot, boss, c, lines = deaths(rows)
    print()
    print(f'쓰러짐 {tot}번 · 우두머리 층 {boss}번')
    print()
    print('| 수법 | 쓰러진 층에 걸려 있던 횟수 |')
    print('|---|---|')
    for k, v in c.most_common():
        print(f'| {k} | {v} |')
    print()
    print('| 조합 | 정책 | 씨앗 | 입장 | 시작 층 | 쓰러진 층 | 직업 | | 걸린 수법 | 그 입장에서 쓴 회복품 |')
    print('|---|---|---|---|---|---|---|---|---|---|')
    for l in lines:
        print(l)


main()
