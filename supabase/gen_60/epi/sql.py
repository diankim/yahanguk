import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'out')
sys.path.insert(0, HERE)
import meta as EM
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
import data_60 as W

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
T = lambda s: "'" + str(s).replace("'", "''") + "'"
REF = json.load(open(os.path.join(HERE, 'ref_epi.json')))
for r in W.REGIONS: REF['regions'].setdefault(r['name'], [r['id'], r['lv']])
data = json.load(open(os.path.join(OUT, 'epi60.json')))
errors = []
order = {r[0]: i for i, r in enumerate(EM.ROWS)}
out = []
w = out.append
for q in data['quests']:
    reg = REF['regions'].get(q['at'])
    if not reg:
        errors.append(f"{q['id']}: 받는 곳 지역 없음 {q['at']}")
        continue
    w(f"""insert into public.world_quests(quest_id, kind, cat, title, summary, region_id, min_level, after, chapter_id, sort, epilogue, active, job_key, faction_key)
values ({T(q['id'])}, 'side', {T(q['cat'])}, {T(q['title'])}, {T(q['summary'])}, {T(reg[0])}, {EM.LV}, {T('{' + ','.join(q['after']) + '}')}::text[], null, {EM.SORT0 + order[q['id']]}, '[]'::jsonb, true, null, null)
on conflict (quest_id) do update set cat = excluded.cat, title = excluded.title, summary = excluded.summary, region_id = excluded.region_id, min_level = excluded.min_level, after = excluded.after, sort = excluded.sort, active = true;""")
by = {}
for s in data['steps']:
    by.setdefault(s['quest'], []).append(s)
for qid, ss in by.items():
    w(f"delete from public.world_quest_steps where quest_id = {T(qid)} and step > {len(ss)};")
    for s in ss:
        w(f"""insert into public.world_quest_steps(quest_id, step, title, goal, need, lines, reward) values ({T(qid)}, {s['step']}, {T(s['title'])}, {T(s.get('goal') or s['title'])}, {J(s['need'])}, {J(s['lines'])}, {J(s['reward'])})
on conflict (quest_id, step) do update set title = excluded.title, goal = excluded.goal, need = excluded.need, lines = excluded.lines, reward = excluded.reward;""")
w("select public.world_quest_label_refresh();")
os.makedirs(os.path.join(OUT, 'epi60'), exist_ok=True)
open(os.path.join(OUT, 'epi60', 'b_epi60.sql'), 'w').write('\n'.join(out) + '\n')
grp = sum(1 for s in data['steps'] if any('grp' in x for x in s['lines']))
print(f"편 {len(data['quests'])} · 장면 {len(data['steps'])} · 갈래 장면 {grp} · 오류 {len(errors)}")
for e in errors: print('  오류', e)
sys.exit(1 if errors else 0)
