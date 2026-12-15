import glob
import hashlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
import data_land as L
import data_quests as Q

LV = 55
GIL = 5 + 4 * LV
SORT = 1760
REF = json.load(open(os.path.join(HERE, 'ref_ids.json'), encoding='utf-8'))
errors = []

for nm, rid in REF['regions'].items():
    Q.PLACE.setdefault(nm, rid)
for nm, iid in REF['items'].items():
    Q.ITEM.setdefault(nm, iid)
for nm, mid in REF['monsters'].items():
    Q.MON.setdefault(nm, mid)
for nm, fid in REF['fish'].items():
    Q.FISH.setdefault(nm, fid)
for r, rid, n1, _, _, n2, _, _ in L.SPECIALS:
    Q.ITEM[n1] = f'sp_{r}_1'
    Q.ITEM[n2] = f'sp_{r}_2'

SAFE = {'gr_city', 'rb_spring', 'bu_town', 'nk_isle', 'pd_city', 'ho_city', 'bs_town', 'jb_village', 'nm_village', 'dm_city'}

REWARD = {
    'nrs_gr_song': {'hill_felt': 3, 'thin_reed': 2},
    'nrs_gr_floor': {'sp_gureum_1': 2, 'ridge_stone_lichen': 2},
    'nrs_gr_salt': {'fd_hw_pomegranate': 3, 'fd_hw_walnut': 3},
    'nrs_ledge_cairn': {'hill_felt': 2, 'ridge_stone_lichen': 2},
    'nrs_ledge_wing': {'hill_felt': 3, 'sp_gureum_1': 1},
    'nrs_ridge_clock': {'star_iron_flake': 2, 'thin_reed': 2},
    'nrs_ridge_honey': {'ridge_stone_lichen': 3, 'fd_hw_walnut': 2},
    'nrs_cliff_mark': {'star_iron_flake': 3, 'sp_gureum_2': 1},
    'nrs_spring_rug': {'fd_hw_saffron': 3, 'red_salt': 2},
    'nrs_spring_fish': {'sp_pulbaram_1': 2, 'fd_hw_saffron': 2},
    'nrs_spring_late': {'sp_pulbaram_2': 1, 'red_salt': 3},
    'nrs_salt_stakes': {'red_salt': 3, 'dry_stalk': 2},
    'nrs_glass_read': {'mirror_glass_shard': 3, 'fd_hw_flat_wheat': 2},
    'nrs_glass_pond': {'mirror_glass_shard': 2, 'sp_pulbaram_1': 1},
    'nrs_shrine_names': {'shrine_incense_ash': 3, 'red_salt': 2},
    'nrs_iron_season': {'unfaded_twig': 2, 'dry_stalk': 3},
    'nrs_vault_name': {'unfaded_twig': 2, 'sp_pulbaram_2': 1},
    'nrs_bu_noodle': {'fd_hw_flat_wheat': 3, 'sp_bamul_1': 1},
    'nrs_bu_grape': {'fd_hw_raisin': 3, 'sp_bamul_2': 1},
    'nrs_bend_bell': {'echo_clay': 3, 'path_moss': 2},
    'nrs_bend_string': {'echo_clay': 2, 'sp_bamul_1': 1},
    'nrs_ledge_mark': {'glow_pebble': 3, 'breath_mushroom': 2},
    'nrs_lab_iron': {'barrier_plate_shard': 2, 'glow_pebble': 2},
    'nrs_isle_stone': {'coral_stone': 3, 'fd_hw_island_lime': 2},
    'nrs_isle_tuna': {'fd_hw_dried_tuna': 3, 'sp_neoul_1': 1},
    'nrs_isle_hammock': {'white_thread_grass': 3, 'fd_hw_breadfruit': 2},
    'nrs_reed_stone': {'white_thread_grass': 3, 'coral_stone': 2},
    'nrs_band_wipe': {'coral_stone': 2, 'wall_scale': 2},
    'nrs_turn_catfish': {'sp_neoul_2': 1, 'fd_hw_island_lime': 2},
    'nrs_wall_guard': {'wall_scale': 3, 'scour_sand': 2},
}


ALIAS = {'단비': 'red_moon_cult:danbi', '여운비': 'north_league:yeo', '여섯째': 'black_lotus:six', '구슬': 'black_lotus:guseul', '수련생': 'q:sx_ep_trainee'}


def npc_key(qid, name):
    if name in ALIAS:
        return ALIAS[name]
    if name in Q.KNOWN and Q.KNOWN[name]:
        return Q.KNOWN[name]
    if name in Q.NEW_NPCS:
        return Q.NEW_NPCS[name][0]
    if name in REF['npcs']:
        return REF['npcs'][name]
    return 'q:' + qid.split('_')[0] + '_' + hashlib.md5(name.encode()).hexdigest()[:6]


def people(text):
    out = {}
    for part in re.split(r' · ', text):
        m = re.match(r'^(.+?)(?:\((.+)\))?$', part.strip())
        if m:
            out[m.group(1).strip()] = (m.group(2) or '').strip()
    return out


def parse_file(path):
    quests = []
    cur, scene = None, None
    grp, in_grp = 0, False
    for raw in open(path, encoding='utf-8').read().splitlines():
        line = raw.rstrip()
        m = re.match(r'^## 「(.+?)」 · ([a-z0-9_]+)\s*$', line)
        if m:
            cur = dict(id=m.group(2), title=m.group(1), cat=None, at=None, after=[], cast={}, summary='', scenes=[], file=os.path.basename(path))
            quests.append(cur)
            scene = None
            continue
        if cur is None:
            continue
        if line.startswith('### 새로 정한') or line.startswith('---'):
            scene = None
            continue
        m = re.match(r'^- 분야: (.+?) · 받는 곳: (.+?) · 열림: (.+)$', line)
        if m and not cur['scenes']:
            cur['cat'], cur['at'] = m.group(1).strip(), m.group(2).strip()
            cur['after'] = re.findall(r'\b((?:nrq|nrs|nrc|rg|hwq|mdq|mkq|gq)_[a-z0-9_]+)', m.group(3))
            continue
        m = re.match(r'^- 인물: (.+)$', line)
        if m and not cur['scenes']:
            cur['cast'] = people(m.group(1))
            continue
        if line.startswith('> ') and not cur['scenes']:
            cur['summary'] = (cur['summary'] + ' ' + line[2:].strip()).strip()
            continue
        m = re.match(r'^### 장면 (\d+) · (.+?) \((받기|보고): (.+?)\)\s*$', line)
        if m:
            scene = dict(no=int(m.group(1)), title=m.group(2), kind=m.group(3), place=m.group(4).strip(), lines=[], task=None)
            cur['scenes'].append(scene)
            grp, in_grp = 0, False
            continue
        if scene is None or not line.startswith('- '):
            continue
        m = re.match(r'^- 할 일: (.+)$', line)
        if m:
            scene['task'] = m.group(1).strip()
            continue
        m = re.match(r'^- 서술: (.+)$', line)
        if m:
            scene['lines'].append({'s': None, 't': m.group(1).strip()})
            in_grp = False
            continue
        m = re.match(r'^- (?:\[([^\]]+)\] )?([^:\[\]()]+?)(?:\(([^)]+)\))?: (.+)$', line)
        if m:
            tag, sp, via, text = m.group(1), m.group(2).strip(), m.group(3), m.group(4)
            d = {'s': ('?', sp), 't': text}
            if via: d['via'] = via
            if tag:
                k = Q.parse_tag(tag)
                if k is None:
                    errors.append(f"{cur['id']} 갈래 표식 모름: {tag}")
                else:
                    if not in_grp:
                        grp += 1
                        in_grp = True
                    d.update(k)
                    d['grp'] = grp
            else:
                in_grp = False
            scene['lines'].append(d)
            continue
        scene['lines'].append({'s': None, 't': line[2:].strip()})
        in_grp = False
    return quests


BAD = ('라는 것이었다', '라고 일러', '라고 일렀다', '형님', '누님', '침을 묻', '본토', '한편')


def build():
    files = sorted(glob.glob(os.path.join(HERE, 'script_side_*.md')))
    quests, steps, npcs = [], [], {}
    seen = set()
    for f in files:
        for q in parse_file(f):
            qid = q['id']
            if qid in seen: errors.append(f'{qid} 겹침')
            seen.add(qid)
            if not q['cat'] or not q['at']: errors.append(f'{qid} 머리 줄(분야·받는 곳·열림) 없음')
            if not q['after']: errors.append(f'{qid} 여는 조건 없음')
            sc = q['scenes']
            if not sc or sc[0]['kind'] != '받기': errors.append(f'{qid} 첫 장면이 받기가 아님')
            if [x['no'] for x in sc] != list(range(1, len(sc) + 1)): errors.append(f'{qid} 장면 번호 어긋남')
            if sc and sc[-1]['task']: errors.append(f'{qid} 마지막 장면에 할 일')
            for s in sc[:-1]:
                if not s['task']: errors.append(f"{qid} 장면 {s['no']} 할 일 없음")
            names = {}
            for nm, bio in q['cast'].items():
                k = npc_key(qid, nm)
                names[nm] = k
                if k.startswith('q:nrs_') or k.startswith('q:nrc_'):
                    npcs[k] = (nm, bio or f"{q['at']} 사람.")
            parts = q['cat'].split('·') if q['cat'] else ['']
            cat = q['cat'] if parts[0] == '연담' else (parts[0] + '·' + parts[-1])
            region = Q.place(q['at'])
            quests.append(dict(id=qid, cat=cat, title=q['title'], summary=Q.teaser(q['summary']), region=region, after=q['after'], items=REWARD.get(qid, {})))
            if qid not in REWARD and not qid.startswith('nrc_'): errors.append(f'{qid} 보상 표 없음')
            for k, s in enumerate(sc):
                for ln in s['lines']:
                    if isinstance(ln['s'], tuple):
                        sp = ln['s'][1]
                        if sp in names: ln['s'] = names[sp]
                        elif sp in ALIAS: ln['s'] = ALIAS[sp]
                        elif sp in Q.KNOWN and Q.KNOWN[sp]: ln['s'] = Q.KNOWN[sp]
                        elif sp in Q.NEW_NPCS: ln['s'] = Q.NEW_NPCS[sp][0]
                        elif sp in REF['npcs']: ln['s'] = REF['npcs'][sp]
                        else:
                            errors.append(f"{qid} 장면 {s['no']} 말하는 이 모름(인물 줄에 없음): {sp}")
                            ln['s'] = None
                    if ln['s'] is None:
                        if ln['t'][:3] in ('그런데', '그러나', '그러자', '그리고', '하지만'): errors.append(f"{qid} 장면 {s['no']} 서술 첫머리 접속사: {ln['t'][:20]}")
                    if any(b in ln['t'] for b in BAD): errors.append(f"{qid} 장면 {s['no']} 금지 표현: {ln['t'][:30]}")
                prev = sc[k - 1]['task'] if k else None
                n0 = len(Q.errors)
                need = Q.need_of(Q.place(s['place']), prev, qid, s['no'])
                errors.extend(Q.errors[n0:])
                for t in need.get('tasks', []):
                    if t['t'] in ('search', 'clue', 'win', 'expedition') and set(t.get('r', [])) & SAFE:
                        errors.append(f"{qid} 장면 {s['no']} 안전지대에서 {t['t']}")
                goal = prev.replace(' · ', ', ') if prev else f"{s['place']}에서 {s['title']}"
                steps.append(dict(quest=qid, step=k + 1, title=s['title'], goal=goal, need=need, lines=s['lines']))
    return quests, steps, npcs


def emit():
    quests, steps, npcs = build()
    J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
    items = set(REF['items'].values()) | {i[0] for i in L.ITEMS} | {f'sp_{r}_{k}' for r in ('gureum', 'pulbaram', 'bamul', 'neoul') for k in (1, 2)}
    mons = set(REF['monsters'].values()) | {m[0] for ms in L.MONSTERS.values() for m in ms}
    fish = set(REF['fish'].values()) | {f[0] for f in L.FISH_NEW}
    regions = set(REF['regions'].values()) | {r['id'] for r in L.REGIONS}
    qids = {q['id'] for q in quests}
    for q in quests:
        for a in q['after']:
            if not re.match(r'^(nrq_\d+|rg_[a-z]+_5|nrs_|nrc_)', a): errors.append(f"{q['id']} 여는 조건 모양: {a}")
            if a.startswith(('nrs_', 'nrc_')) and a not in qids: errors.append(f"{q['id']} 앞 퀘스트 없음: {a}")
        for k in q['items']:
            if k not in items: errors.append(f"{q['id']} 보상 물품 없음: {k}")
    for s in steps:
        at = f"{s['quest']}:{s['step']}"
        for t in s['need'].get('tasks', []):
            for rg in t.get('r', []):
                if rg not in regions: errors.append(f'{at} 지역 없음: {rg}')
            for k in t.get('items', []):
                if k not in items: errors.append(f'{at} 물품 없음: {k}')
            for m in t.get('m', []):
                if m not in mons: errors.append(f'{at} 요괴 없음: {m}')
            for f in t.get('f', []):
                if f not in fish: errors.append(f'{at} 어종 없음: {f}')
        for k in s['need'].get('give', {}):
            if k not in items: errors.append(f'{at} 넘길 물품 없음: {k}')
    qrows, srows = [], []
    for i, q in enumerate(quests):
        mine = [s for s in steps if s['quest'] == q['id']]
        qrows.append(dict(quest_id=q['id'], cat=q['cat'], title=q['title'], summary=q['summary'], region_id=q['region'], min_level=LV, after=q['after'], sort=SORT + i))
        for s in mine:
            rw = {'gil': GIL, 'items': q['items']} if s['step'] == len(mine) else {}
            srows.append(dict(quest_id=s['quest'], step=s['step'], title=s['title'], goal=s['goal'], need=s['need'], lines=s['lines'], reward=rw))
    nrows = [dict(k=k, n=n, b=b) for k, (n, b) in npcs.items()]
    sql = f"""do $q$ begin
  if exists (select 1 from jsonb_to_recordset({J(nrows)}) as x(k text, n text, b text)
              where exists (select 1 from public.world_quest_npcs o where o.npc_name = x.n and o.npc_key <> x.k)
                 or exists (select 1 from public.world_faction_npcs o where o.npc_name = x.n and o.npc_key <> x.k)) then
    raise exception '보조 퀘스트 새 인물 이름이 이미 있는 인물과 겹침';
  end if;
end $q$;
insert into public.world_quest_npcs(npc_key, npc_name, bio)
select x.k, x.n, x.b from jsonb_to_recordset({J(nrows)}) as x(k text, n text, b text)
on conflict (npc_key) do update set npc_name = excluded.npc_name, bio = excluded.bio;
insert into public.world_quests(quest_id, kind, cat, title, summary, region_id, min_level, after, sort, epilogue, active)
select x.quest_id, 'side', x.cat, x.title, x.summary, x.region_id, x.min_level, array(select jsonb_array_elements_text(x.after)), x.sort, '[]'::jsonb, true
  from jsonb_to_recordset({J(qrows)}) as x(quest_id text, cat text, title text, summary text, region_id text, min_level int, after jsonb, sort int)
on conflict (quest_id) do update set cat = excluded.cat, title = excluded.title, summary = excluded.summary, region_id = excluded.region_id, min_level = excluded.min_level,
  after = excluded.after, sort = excluded.sort, active = true;
insert into public.world_quest_steps(quest_id, step, title, goal, need, lines, reward)
select x.quest_id, x.step, x.title, x.goal, x.need, x.lines, x.reward
  from jsonb_to_recordset({J(srows)}) as x(quest_id text, step int, title text, goal text, need jsonb, lines jsonb, reward jsonb)
on conflict (quest_id, step) do update set title = excluded.title, goal = excluded.goal, need = excluded.need, lines = excluded.lines, reward = excluded.reward;
delete from public.world_quest_steps s where (s.quest_id like 'nrs\\_%' or s.quest_id like 'nrc\\_%')
  and not exists (select 1 from jsonb_to_recordset({J([dict(q=r['quest_id'], s=r['step']) for r in srows])}) as x(q text, s int) where x.q = s.quest_id and x.s = s.step);"""
    return sql, quests, steps, npcs


if __name__ == '__main__':
    sql, quests, steps, npcs = emit()
    print(f"퀘스트 {len(quests)} · 장면 {len(steps)} · 할 일 {sum(len(x['need'].get('tasks', [])) for x in steps)} · 넘기기 {sum(1 for x in steps if x['need'].get('give'))} · 새 인물 {len(npcs)}")
    for e in errors: print('오류', e)
    if errors: sys.exit(1)
    open(os.path.join(HERE, '..', 'out', 's_side.sql'), 'w', encoding='utf-8').write(sql + "\nselect public.world_quest_label_refresh();\n")
    if '-v' in sys.argv:
        for q in quests: print(q['id'], q['cat'], q['region'], q['after'], q['items'])
