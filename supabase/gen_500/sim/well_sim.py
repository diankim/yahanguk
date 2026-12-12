import json
import subprocess
import sys
import threading
import queue

DBS = sys.argv[1].split(',')
PLAN = sys.argv[2]
OUT = sys.argv[3]
MAX_ENTRIES = 1 if PLAN in ('v2', 'v3', 'v4') else 12

COMPS = {
    'main': [
        ('solo_tank', [1]), ('solo_heal', [2]), ('solo_exo', [3]), ('solo_scout', [4]), ('solo_spear', [6]), ('solo_tamer', [10]), ('solo_form', [8]),
        ('duo_tank_dps', [1, 3]), ('duo_dps_dps', [4, 6]), ('duo_heal_dps', [2, 7]),
        ('quad_tank', [1, 2, 3, 4]), ('quad_notank', [6, 7, 9, 8]),
    ],
    'weak': [
        ('solo_tank', [1]), ('solo_heal', [2]), ('solo_exo', [3]), ('solo_spear', [6]), ('solo_form', [8]),
        ('duo_dps_dps', [4, 6]), ('duo_heal_dps', [2, 7]), ('quad_notank', [6, 7, 9, 8]),
    ],
    'best2': [('solo_tank', [1]), ('solo_heal', [2]), ('solo_spear', [6]), ('solo_tamer', [10]), ('solo_form', [8])],
    'real': [(f'real{i}', [i]) for i in range(1, 10)],
    'real34': [('real3', [3]), ('real4', [4])],
    'v2': [('quad_tank', [1, 2, 3, 4]), ('duo_tank_dps', [1, 3]), ('solo_exo', [3]), ('quad_tank', [1, 2, 3, 4]), ('solo_exo', [3])],
    'v4': [('duo_tank_dps', [1, 3]), ('duo_dps_dps', [4, 6]), ('quad_tank', [1, 2, 3, 4])],
    'v3': [('quad_tank', [1, 2, 3, 4]), ('duo_tank_dps', [1, 3]), ('solo_exo', [3])],
}
V3_POL = ['none', 'best', 'best']
V4_POL = ['best', 'best', 'none']
V2_POL = ['best', 'best', 'best', 'none', 'none']
SEEDS = {'v4': [0.31, 0.47, 0.63], 'v3': [0.31, 0.47], 'v2': [0.31, 0.47], 'real34': [0.31], 'best2': [0.31, 0.47, 0.63], 'main': [0.31, 0.47, 0.63], 'weak': [0.31, 0.47], 'real': [0.31]}
POLS = {'v4': [], 'v3': [], 'v2': [], 'real34': ['best', 'none'], 'best2': ['best', 'half'], 'main': ['best', 'half', 'none'], 'weak': ['best', 'none'], 'real': ['best', 'none']}


def psql(db, sql):
    r = subprocess.run(['psql', '-d', db, '-Atq', '-v', 'ON_ERROR_STOP=1', '-c', sql], capture_output=True, text=True)
    return r.returncode, r.stdout.strip(), r.stderr.strip()


def last_run(db, tag):
    rc, out, err = psql(db, f"select row_to_json(x) from (select * from yh_w_runs where tag = '{tag}' order by id desc limit 1) x")
    return json.loads(out) if out else {'error': err}


def job(db, name, idx, pol, seed, lock):
    tag = f'{name}|{pol}|{seed}'
    entries = []
    for e in range(MAX_ENTRIES):
        fresh = 'true' if e == 0 else 'false'
        rc, out, err = psql(db, f"call yh_w_go(array{idx}, '{pol}', {seed + e * 0.001}, {fresh}, '{tag}')")
        row = last_run(db, tag)
        row['notice'] = err[-600:]
        entries.append(row)
        if row.get('result') == 'bottom' or 'error' in row or (row.get('info') or {}).get('error'):
            break
    with lock:
        with open(OUT, 'a') as f:
            f.write(json.dumps({'name': name, 'idx': idx, 'pol': pol, 'seed': seed, 'entries': entries}, ensure_ascii=False) + '\n')
        last = entries[-1]
        print(tag, len(entries), [x.get('reached') for x in entries], last.get('result'), flush=True)


def main():
    done = set()
    try:
        for l in open(OUT):
            d = json.loads(l)
            done.add((d['name'], d['pol'], d['seed']))
    except FileNotFoundError:
        pass
    q = queue.Queue()
    seeds = SEEDS[PLAN]
    pols = POLS[PLAN]
    for s in seeds:
        for i, (name, idx) in enumerate(COMPS[PLAN]):
            for p in ([V2_POL[i]] if PLAN == 'v2' else [V3_POL[i]] if PLAN == 'v3' else [V4_POL[i]] if PLAN == 'v4' else pols):
                if (name, p, s) not in done:
                    q.put((name, idx, p, s))
    lock = threading.Lock()

    def worker(db):
        while True:
            try:
                a = q.get_nowait()
            except queue.Empty:
                return
            job(db, *a, lock)

    ts = [threading.Thread(target=worker, args=(d,)) for d in DBS]
    for t in ts:
        t.start()
    for t in ts:
        t.join()


main()
