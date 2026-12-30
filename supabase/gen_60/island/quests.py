import importlib.util, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SUP = os.path.join(HERE, '..', '..')


def _load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


I = _load('isle_data', os.path.join(HERE, 'data.py'))
D = _load('isle_land', os.path.join(SUP, 'gen_60', 'world', 'data_isle.py'))
REF = json.load(open(os.path.join(SUP, 'gen_500', 'world', 'ref', 'existing_names.json'), encoding='utf-8'))

NPCS = {'갯순': ('q:isle_gaetsun', '갯순', '맏섬 물참 나루 국밥집 할머니. 섬 토박이로 옛이야기를 많이 안다.'),
        '도래': ('q:isle_dorae', '도래', '맏섬 젊은이. 나루 일과 장작, 짝솔 끈 매기를 맡는다.'),
        '툰': ('q:isle_tun', '툰', '아우섬 갯마당 나루의 노인. 흰 산호 염주를 늘 굴린다.'),
        '미루': ('q:isle_miru', '미루', '아우섬 잠수꾼. 너울끝섬에서 건너와 산호 두드리는 법을 배웠다.')}
META = {'솔둔덕의 짝솔': ('isle_1', 'isle_mulcham', None, ['nrq_15'], '맏섬 솔둔덕의 짝솔에 새 끈을 맨다.'),
        '물참 장': ('isle_2', 'isle_mulcham', 1, ['isle_1'], '썰물 때 잇갯벌 말뚝 장터에 두 섬 장이 선다.'),
        '산호 틈 샘': ('isle_3', 'isle_gaet', 3, ['isle_2'], '아우섬 산호 틈 샘물을 다시 살린다.'),
        '짝바위': ('isle_4', 'isle_mulcham', 4, ['isle_3'], '집안에 내려온 반쪽 조개를 짝봉우리로 가져간다.')}
REWARD = {'gil': 300, 'isle_xp': 200}
LAST_ITEM = 'hf_isle_shell_set'
REGIONS = {v: k for k, v in D.NAMES.items()}
ITEMS = {i['name']: i['id'] for i in I.ITEMS}
MONS = {m[1]: (m[0], rid) for rid, ms in D.MONSTERS.items() for m in ms}
POOL = {rid: {i for c in p.values() for i in c} for rid, p in D.POOL.items()}
FISHG = {g[0] for g in D.FISH_GROUNDS}
GROUNDS = set(getattr(D, 'GROUNDS', {}).keys())
errors = []
T = lambda s: 'null' if s is None else "'" + str(s).replace("'", "''") + "'"
J = lambda o: T(json.dumps(o, ensure_ascii=False)) + '::jsonb'


def region_of(text):
    for n in sorted(REGIONS, key=len, reverse=True):
        if n in text:
            return REGIONS[n]
    return None


def task(p, ctx, qid):
    r = region_of(p) or ctx
    body = p
    for n in REGIONS:
        body = body.replace(n + '에서', '').replace(n + '에', '')
    body = body.strip()
    if body == '도착':
        return {'t': 'travel', 'r': [r], 'n': 1}
    if body == '쉬기':
        return {'t': 'rest', 'r': [r], 'n': 1}
    m = re.match(r'^(탐색|낚시|원정|토벌)\s*(\d+)$', body)
    if m:
        k = {'탐색': 'search', '낚시': 'fish', '원정': 'expedition', '토벌': 'win'}[m.group(1)]
        if k == 'fish' and r not in FISHG:
            errors.append(f'{qid}: 낚시터 없는 곳 {r}')
        if k == 'expedition' and r not in GROUNDS:
            errors.append(f'{qid}: 원정지 없는 곳 {r}')
        return {'t': k, 'r': [r], 'n': int(m.group(2))}
    m = re.match(r'^요리\s*(\d+)\s*만들기$', body)
    if m:
        return {'t': 'craft', 'field': 'cooking', 'n': int(m.group(1))}
    m = re.match(r'^(.+?)\s*(\d+)\s*넘기기$', body)
    if m:
        iid = ITEMS.get(m.group(1).strip())
        if not iid:
            errors.append(f'{qid}: 넘길 물품 모름 {m.group(1)}')
        return {'give': [iid, int(m.group(2))]}
    m = re.match(r'^(.+?)\s*(\d+)\s*(모으기|처치)$', body)
    if not m:
        errors.append(f'{qid}: 할 일을 못 읽음 — {p}')
        return None
    name, n, verb = m.group(1).strip(), int(m.group(2)), m.group(3)
    if verb == '모으기':
        iid = ITEMS.get(name)
        if not iid:
            errors.append(f'{qid}: 물품 모름 {name}')
        elif iid not in POOL.get(r, ()):
            errors.append(f'{qid}: {r} 채집터에 {name} 없음')
        return {'t': 'gather', 'items': [iid], 'r': [r], 'n': n}
    mon = MONS.get(name)
    if not mon:
        errors.append(f'{qid}: 요괴 모름 {name}')
        return None
    if mon[1] != r:
        errors.append(f'{qid}: {name}은(는) {r}에 안 나옴')
    return {'t': 'win', 'm': [mon[0]], 'n': n}


def parse(path):
    qs, cur, sc = [], None, None
    for line in open(path, encoding='utf-8'):
        line = line.rstrip('\n')
        h = re.match(r'^### 섬 이야기 \d 「(.+?)」', line)
        if h:
            qid, reg, stage, after, summ = META[h.group(1)]
            cur = dict(id=qid, title=h.group(1), region=reg, stage=stage, after=after, summary=summ, scenes=[])
            qs.append(cur)
            continue
        s = re.match(r'^####\s+장면\s*\d+\s*·\s*(.+?)\s*\((받기|보고)\s*:\s*(.+?)\)\s*$', line)
        if s and cur:
            pl = region_of(s.group(3))
            if not pl:
                errors.append(f"{cur['id']}: 장면 곳 모름 {s.group(3)}")
            sc = dict(title=s.group(1), place=pl, lines=[], todo=None)
            cur['scenes'].append(sc)
            continue
        l = re.match(r'^-\s+([^:]+?):\s*(.+)$', line)
        if not (l and sc):
            continue
        who, text = l.group(1).strip(), l.group(2).strip()
        if who == '할 일':
            sc['todo'] = text
        elif who == '서술':
            sc['lines'].append({'s': None, 't': text})
        elif who in NPCS:
            sc['lines'].append({'s': NPCS[who][0], 't': text})
        else:
            errors.append(f"{cur['id']}: 말하는 이 모름 {who}")
    return qs


BAN = [(r'^(그런데|그러나|그러자|그리고|하지만)', '서술 첫머리 접속사'), (r'라는 것이었다|라고 일러|라고 일렀다', '남의 말 서술'),
       (r'형님|누님|오빠|언니|아저씨|아가씨', '주인공 호칭'), (r'침을 묻', '침을 묻'), (r'[가-힣]\.$', None)]


def lint(qs):
    for q in qs:
        for s in q['scenes']:
            for ln in s['lines']:
                t = ln['t']
                for pat, why in BAN[:4]:
                    if (ln['s'] is None or why == '주인공 호칭') and re.search(pat, t) and not (why == '주인공 호칭' and ln['s']):
                        errors.append(f"{q['id']}: {why} — {t[:30]}")
                if ln['s'] is None and re.search(r'[가-힣]+이었다\.$|다\.$|했다\.$', t) is None and not t.endswith(('다.', '다!', '요.')):
                    errors.append(f"{q['id']}: 서술 끝맺음 확인 — {t[-20:]}")
                if ln['s'] is None and re.search(r'"', t):
                    errors.append(f"{q['id']}: 서술 속 큰따옴표 — {t[:30]}")


def build(qs):
    out = []
    w = out.append
    for k, name, bio in NPCS.values():
        if name in REF.get('npc_names', []):
            errors.append(f'인물 이름 겹침 {name}')
        w(f"insert into public.world_quest_npcs(npc_key, npc_name, bio) values ({T(k)}, {T(name)}, {T(bio)}) on conflict (npc_key) do update set npc_name = excluded.npc_name, bio = excluded.bio;")
    for i, q in enumerate(qs):
        sc = q['scenes']
        steps = []
        for k, s in enumerate(sc):
            need = {'at': [s['place']]}
            goal = s['title']
            if k:
                prev = sc[k - 1]['todo']
                if not prev:
                    errors.append(f"{q['id']}: 장면 {k} 끝에 할 일이 없음")
                else:
                    ts = [x for x in (task(p.strip(), sc[k - 1]['place'], q['id']) for p in prev.split('·')) if x]
                    gv = {x['give'][0]: x['give'][1] for x in ts if 'give' in x}
                    for iid, n in gv.items():
                        nm = next((a for a, b in ITEMS.items() if b == iid), '')
                        if not any(re.search(r'에서 ' + re.escape(nm) + r' (\d+) 모으기', x['todo'] or '') and int(re.search(r'에서 ' + re.escape(nm) + r' (\d+) 모으기', x['todo']).group(1)) >= n for x in sc[:k]):
                            errors.append(f"{q['id']}: {iid} 넘기기 앞에 어디서 모을지(모으기 할 일)가 없음")
                    need['tasks'] = [x for x in ts if 'give' not in x]
                    if gv:
                        need['give'] = gv
            steps.append((s['title'], goal, need, s['lines']))
        if sc[-1]['todo']:
            errors.append(f"{q['id']}: 마지막 장면에 할 일이 있음")
        req = {'project': I.PROJECT, 'stage': q['stage']} if q['stage'] else None
        w(f"""insert into public.world_quests(quest_id, kind, cat, title, summary, region_id, min_level, after, chapter_id, sort, epilogue, active, job_key, faction_key, open_req)
values ({T(q['id'])}, 'side', '쌍둥이섬', {T(q['title'])}, {T(q['summary'])}, {T(q['region'])}, {I.LV}, {T('{' + ','.join(q['after']) + '}')}::text[], null, {6100 + i}, '[]'::jsonb, true, null, null, {J(req) if req else 'null'})
on conflict (quest_id) do update set cat = excluded.cat, title = excluded.title, summary = excluded.summary, region_id = excluded.region_id, min_level = excluded.min_level, after = excluded.after, sort = excluded.sort, active = true, open_req = excluded.open_req;""")
        w(f"delete from public.world_quest_steps where quest_id = {T(q['id'])} and step > {len(steps)};")
        for k, (title, goal, need, ls) in enumerate(steps):
            rw = dict(REWARD) if k == len(steps) - 1 else {}
            if rw and q['id'] == 'isle_4':
                rw['items'] = {LAST_ITEM: 1}
            w(f"""insert into public.world_quest_steps(quest_id, step, title, goal, need, lines, reward) values ({T(q['id'])}, {k + 1}, {T(title)}, {T(goal)}, {J(need)}, {J(ls)}, {J(rw)})
on conflict (quest_id, step) do update set title = excluded.title, goal = excluded.goal, need = excluded.need, lines = excluded.lines, reward = excluded.reward;""")
    w('select public.world_quest_label_refresh();')
    return '\n'.join(out) + '\n'


qs = parse(os.path.join(HERE, 'script_isle.md'))
lint(qs)
sql = build(qs)
if __name__ == '__main__':
    if errors:
        print('\n'.join(errors))
        sys.exit(1)
    os.makedirs(os.path.join(SUP, 'gen_60', 'out', 'island'), exist_ok=True)
    open(os.path.join(SUP, 'gen_60', 'out', 'island', 'f_quests.sql'), 'w', encoding='utf-8').write(sql)
    print(f"섬 이야기 {len(qs)}편 · 장면 {sum(len(q['scenes']) for q in qs)} · 오류 0")
