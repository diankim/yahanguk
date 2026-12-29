import itertools
import json
import os
import random
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ENG = os.path.dirname(HERE)
OUT = os.path.join(ENG, '..', 'out')
DB = sys.argv[1] if len(sys.argv) > 1 else 'yh60_content'
PSQL = ['sudo', '-u', 'postgres', 'psql', '-X', '-q', '-v', 'ON_ERROR_STOP=1', '-d', DB]


def psql(sql, at=False):
    r = subprocess.run(PSQL + (['-At'] if at else []), input=sql, capture_output=True, text=True)
    if r.returncode:
        sys.exit('psql 실패: ' + r.stderr[-2000:])
    return r.stdout


def fresh():
    subprocess.run(['sudo', '-u', 'postgres', 'dropdb', '--if-exists', DB], check=True)
    subprocess.run(['sudo', '-u', 'postgres', 'createdb', DB], check=True)


a_lines = open(os.path.join(ENG, 'a_lines.sql')).read()
cut = a_lines.index('do $f$\ndeclare src text; f text; n int;')
fresh()
psql(open(os.path.join(HERE, 'stub.sql')).read())
old = open(os.path.join(HERE, 'old_lines_for.sql')).read()
psql(old.replace('public.world_quest_lines_for(', 'public.yh_old_lines_for(', 1) + ';\n' + old + ';\n')
psql(a_lines[:cut])

FACS = sorted({x.get('fac') or x.get('fac_not') for _, _, ls in json.load(open(os.path.join(HERE, 'live_grp_steps.json'))) for x in ls if 'fac' in x or 'fac_not' in x})


def ok(x, job, affil, rd):
    if 'job' in x and x['job'] != job: return False
    if 'affil' in x and x['affil'] != affil: return False
    if 'fac' in x:
        if rd.get('fac') != x['fac'] or rd.get('rank') is None: return False
        if 'rank' in x and not (x['rank'][0] <= rd['rank'] <= x['rank'][1]): return False
    elif 'fac_not' in x:
        if not (rd.get('fac') != x['fac_not'] or rd.get('rank') is None): return False
    if 'kin' in x and rd.get('kin') != x['kin']: return False
    if 'rg' in x:
        n = (rd.get('rg') or {}).get(x['rg']['npc'], 0)
        if not (x['rg'].get('min', 0) <= n <= x['rg'].get('max', 5)): return False
    return True


def expect(lines, rd):
    flags = [ok(x, None, None, rd) for x in lines]
    ms, ma = {}, {}
    for x, f in zip(lines, flags):
        if f and 'grp' in x:
            g = str(x['grp'])
            ms[g] = min(ms.get(g, 99), x['spec'])
    for x, f in zip(lines, flags):
        if f and 'grp' in x and 'alt' in x and x['spec'] == ms[str(x['grp'])]:
            g = str(x['grp'])
            ma[g] = min(ma.get(g, 99), x['alt'])
    res = []
    for x, f in zip(lines, flags):
        if not f: continue
        if 'grp' in x:
            g = str(x['grp'])
            if x['spec'] != ms[g]: continue
            if 'alt' in x and x['alt'] != ma.get(g): continue
        y = {k: v for k, v in x.items() if k not in ('grp', 'spec', 'alt', 'rg', 'kin')}
        if '{등급}' in y.get('t', ''): y['t'] = y['t'].replace('{등급}', rd.get('rank_name') or '조사원')
        res.append(y)
    return res


cases = []
epi = json.load(open(os.path.join(OUT, 'epi60.json')))
fac_readers = [{}] + [{'fac': f, 'rank': r, 'rank_name': '조사원'} for f in FACS for r in (None, 1, 2, 3, 4, 5)]
epi_steps = 0
for s in epi['steps']:
    lines = s['lines']
    if not any('grp' in x for x in lines): continue
    epi_steps += 1
    npcs = sorted({x.get('kin') or x['rg']['npc'] for x in lines if 'kin' in x or 'rg' in x})
    has_fac = any('fac' in x or 'fac_not' in x for x in lines)
    if len(npcs) <= 2:
        combos = list(itertools.product(range(6), repeat=len(npcs)))
    else:
        rnd = random.Random(60)
        combos = [tuple(v if j == i else 0 for j in range(len(npcs))) for i in range(len(npcs)) for v in range(6)]
        combos += [tuple(rnd.randrange(6) for _ in npcs) for _ in range(300)] + [(5,) * len(npcs)]
    for ns in combos:
        kins = [None] + [n for n, v in zip(npcs, ns) if v == 5]
        for kin in kins:
            for fr in (fac_readers if has_fac else [{}]):
                rd = dict(fr, rg=dict(zip(npcs, ns)), kin=kin)
                cases.append(dict(id=len(cases), src=f"{s['quest']}:{s['step']}", lines=lines, reader=rd, old=False))
live = json.load(open(os.path.join(HERE, 'live_grp_steps.json')))
for q, st, lines in live:
    for fr in fac_readers:
        cases.append(dict(id=len(cases), src=f'{q}:{st}', lines=lines, reader=fr, old=True))

psql('create table public.yh_cases(id int, src text, lines jsonb, reader jsonb, old boolean);\n'
     'insert into public.yh_cases select * from jsonb_to_recordset($J$' + json.dumps(cases, ensure_ascii=False) + '$J$::jsonb) as x(id int, src text, lines jsonb, reader jsonb, old boolean);')
raw = psql("select json_agg(json_build_array(id, public.world_quest_lines_for(lines, null, null, reader), case when old then public.yh_old_lines_for(lines, null, null, reader) end) order by id) from public.yh_cases;", at=True)
got = json.loads(raw)
bad_new, bad_old, n_new, n_old = [], [], 0, 0
empty_groups = 0
for (cid, new, oldr), c in zip(got, cases):
    if c['old']:
        n_old += 1
        if new != oldr: bad_old.append(c['src'])
        if new != expect(c['lines'], c['reader']): bad_new.append(('live', c['src']))
    else:
        n_new += 1
        if new != expect(c['lines'], c['reader']): bad_new.append((c['src'], c['reader']))

uids = {'a': '00000000-0000-0000-0000-00000000000a', 'b': '00000000-0000-0000-0000-00000000000b', 'c': '00000000-0000-0000-0000-00000000000c'}
psql(f"""insert into public.world_quest_progress values
 ('{uids['a']}', 'rg_hanseol_1', now()), ('{uids['a']}', 'rg_hanseol_2', now()), ('{uids['a']}', 'rg_hanseol_3', null), ('{uids['a']}', 'rg_hisu_5', now()),
 ('{uids['b']}', 'rg_hanseol_5', now()), ('{uids['b']}', 'rg_hanseol_4', now()), ('{uids['b']}', 'rgx_hanseol_9', now()), ('{uids['b']}', 'mq_red_seal', now());
insert into public.world_kin values ('{uids['b']}', 'hanseol', null), ('{uids['c']}', 'daon', now());""")
rg = json.loads(psql(f"select json_build_array(public.world_reader_rg('{uids['a']}'), public.world_reader_rg('{uids['b']}'), public.world_reader_rg('{uids['c']}'))", at=True))
want = [{'rg': {'hanseol': 2, 'hisu': 5}, 'kin': None}, {'rg': {'hanseol': 5}, 'kin': 'hanseol'}, {'rg': {}, 'kin': None}]
rg_ok = rg == want

priv = psql("select string_agg(r, ',' order by r) from (select r from unnest(array['anon','authenticated','fn_owner_field','service_role']) r where has_function_privilege(r, 'public.world_reader_rg(uuid)', 'execute')) z", at=True).strip()
print(f'epi 갈래 장면 {epi_steps} · 읽는 이 경우 {n_new} · 틀림 {len([b for b in bad_new if b[0] != "live"])}')
print(f'운영 갈래 장면 {len(live)} × 읽는 이 {len(fac_readers)} = {n_old} · 옛 함수와 다름 {len(bad_old)} · 기대와 다름 {len([b for b in bad_new if b[0] == "live"])}')
print('world_reader_rg', '맞음' if rg_ok else f'틀림 {rg}')
print('실행 권한', priv)
for b in (bad_new + bad_old)[:10]: print('  ', b)
sys.exit(0 if not bad_new and not bad_old and rg_ok and priv == 'fn_owner_field,service_role' else 1)
