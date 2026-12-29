import glob
import hashlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SUP = os.path.join(HERE, '..', '..')
DRAFT = os.path.join(SUP, 'gen_part2', 'draft60', 'realm_bond')
sys.path.insert(0, os.path.join(SUP, 'gen_400', 'world'))
sys.path.insert(0, os.path.join(SUP, 'gen_400', 'realm_bond'))
sys.path.insert(0, os.path.join(SUP, 'gen_500', 'world'))
import gen_rb as RB4
from xp_rule import side_xp
import data_land as L5

LIVE = json.load(open(os.path.join(HERE, 'ref', 'live.json')))
NEW = [
    ('gureum', '구름성', ['gureum'], ['hill_felt', 'star_iron_flake', 'fd_hw_walnut']),
    ('pulbaram', '붉은바람벌', ['pulbaram'], ['red_salt', 'mirror_glass_shard', 'fd_hw_saffron']),
    ('bamul', '밤울림골', ['bamul'], ['echo_clay', 'glow_pebble', 'fd_hw_raisin']),
    ('neoul', '너울끝섬', ['neoul'], ['coral_stone', 'white_thread_grass', 'fd_hw_dried_tuna']),
]
OPEN_AFTER = {k: 'nrq_15' for k, *_ in NEW}
QUEST_LV = 55
SORT0 = LIVE['rb_sort_max'] + 1
NAME_STYLE = {'gureum': 1054, 'pulbaram': 1055, 'bamul': 1056, 'neoul': 1057}
ART_READY = False
ALL10 = [
    dict(key='rb_all10_neighbor', name='두 바다 사이의 이웃', grade=4, rule=dict(realm_bond='realms', stage=3, n=10),
         desc='건넛누리 열 권역 어디를 가도 문을 두드릴 집이 있습니다.', cond='열 권역 모두 권역 인연 3단계(이웃)에 닿는다'),
    dict(key='rb_all10_kin', name='건넛누리 열 집의 식구', grade=5, rule=dict(realm_bond='realms', stage=5, n=10),
         desc='건넛누리 열 권역이 모두 제 식구 자리를 비워 둡니다.', cond='열 권역 모두 권역 인연 5단계(한식구)에 닿는다'),
]
OLD_ALL = {'rb_all_neighbor': ('건넛누리 권역 여섯 곳 어디를 가도 아는 얼굴이 있습니다.', '권역 여섯 곳이 권역 인연 3단계(이웃)에 닿는다'),
           'rb_all_kin': ('건넛누리 권역 여섯 곳이 모두 제 집처럼 문을 열어 줍니다.', '권역 여섯 곳이 권역 인연 5단계(한식구)에 닿는다')}
BAN = ['라는 것이었다', '라고 일렀다', '라고 일러', '침을 묻']
BAN_SAID = ['형님', '누님', '오빠', '언니', '아저씨', '아가씨']
CONJ = ('그런데', '그러나', '그러자', '그리고', '하지만')
SOUND_END = re.compile(r'[.!?…]\s*(탁|쾅|휘익|털썩|후두둑|쿵|딸랑|철썩|뚝|똑|찰랑|드르륵|탁탁|쨍|퍽)[.!]?$')
NOUN_END = re.compile(r'[가-힣]$')

errors, warns = [], []
J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'

R = [r for r in L5.REGIONS]
RID = {r['id'] for r in R}
rules = {'realms': {}, 'order': [k for k, *_ in NEW], 'regions': {}, 'requests': {}, 'vault': [], 'vault_titles': [], 'quests': {}}
for k, nm, terrs, specials in NEW:
    mine = [r for r in R if r['terr'] in terrs]
    hubs = [r['id'] for r in mine if r.get('safe')]
    regs = [r['id'] for r in mine if not r.get('safe')]
    if not hubs: errors.append(f'{k}: 안전지대 없음')
    for r in mine: rules['regions'][r['id']] = k
    for it in specials:
        if it not in LIVE['items']: errors.append(f'{k}: 특산 없음 {it}')
    rules['realms'][k] = dict(name=nm, terrs=terrs, hubs=hubs, regions=regs, ports=[], specials=specials)
    rules['requests'][k] = [dict(key='hunt', title='권역 토벌', tasks=[dict(t='win', n=4, r=regs)]),
                            dict(key='gather', title='권역 채집', tasks=[dict(t='gather', n=4, r=regs)]),
                            dict(key='deliver', title='특산 납품', tasks=[], pick=specials, give_n=RB4.DELIVER_N),
                            dict(key='exped', title='권역 원정', tasks=[dict(t='expedition', n=1, r=regs)])]
    for o, (kind, iid, st, price, label, _) in enumerate(RB4.VAULT):
        rules['vault'].append(dict(id=iid.format(k=k, ns=NAME_STYLE[k]), realm=k, kind=kind, stage=st, price=price, name=label.format(n=nm),
                                   ready=(kind == 'title') or ART_READY, sort=o + 1))
    rules['vault_titles'].append(dict(key=f'rb_{k}_guest', name=f'{nm}의 손님', realm=k))
    for s in range(2, 6): rules['quests'][f'rb_{k}_{s}'] = [k, s]
kin = [dict(key=f'rb_{k}_kin', name=f'{nm}의 한식구', grade=3, rule=dict(realm_bond='stage', realm=k, n=5),
            desc=f'{nm} 사람들이 집안 식구처럼 맞아 줍니다.', cond=f'{nm} 권역 인연 5단계(한식구)에 닿는다') for k, nm, *_ in NEW]
for t in kin + ALL10:
    if t['key'] in LIVE.get('title_keys', []): errors.append(f'칭호 키 겹침 {t["key"]}')
STAGE_NEED = {n: need for n, _, need in RB4.STAGES}


def npc_key(name):
    return 'q:rb_' + hashlib.md5(name.encode()).hexdigest()[:6]


def lines_of(text, speakers):
    out, task = [], None
    for raw in text.strip().splitlines():
        line = raw.strip()
        if not line: continue
        if line.startswith('- 할 일:'):
            task = line[7:].strip()
            continue
        if ': ' in line:
            sp, t = line.split(': ', 1)
            if sp in speakers:
                out.append({'s': speakers[sp], 't': t})
                continue
        out.append({'s': None, 't': line})
    return out, task


def task_names(t):
    if t['t'] in ('gather', 'craft'): return [LIVE['items'].get(i, '?' + i) for i in t.get('items', [])]
    if t['t'] == 'win': return [LIVE['mons'][m][0] for m in t.get('m', []) if m in LIVE['mons']]
    if t['t'] == 'fish': return [LIVE['fish'][f][0] for f in t.get('f', []) if f in LIVE['fish']]
    return []


RNAME = {r['id']: r['name'] for r in R}
npcs, quests = {}, []
for f in sorted(glob.glob(os.path.join(DRAFT, 'script_*.md'))):
    k = os.path.basename(f)[7:-3]
    if k not in rules['realms']:
        errors.append(f'파일 이름이 권역 키가 아님 {f}')
        continue
    n, qs = RB4.parse_script(f, k, None, errors)
    for nm in n:
        if nm in npcs: errors.append(f'인물 이름 겹침 {nm}')
    npcs.update(n)
    quests += qs
miss = sorted(set(rules['quests']) - {q['id'] for q in quests})
if miss: errors.append('이야기 빠짐 ' + ', '.join(miss))
speakers = {n: npc_key(n) for n in npcs}
qrows, srows, stat = [], [], dict(lines=0, said=0, scenes=0)
for i, q in enumerate(sorted(quests, key=lambda x: (rules['order'].index(rules['quests'][x['id']][0]), x['id']))):
    k, s = rules['quests'][q['id']]
    rv = rules['realms'][k]
    steps = []
    for j, st in enumerate(q['steps']):
        lines, task = lines_of('\n'.join(x for x in st['text'] if not x.startswith('---')), speakers)
        where = f"{q['id']} 장면 {j + 1}"
        if j + 1 < len(q['steps']) and not task: errors.append(f'{where}: 할 일 줄 없음')
        if j + 1 == len(q['steps']) and task: errors.append(f'{where}: 마지막 장면에 할 일 줄')
        if j > 0 and not st['need'].get('tasks') and not st['need'].get('give'): errors.append(f'{where}: need에 할 일 없음')
        if st['need'].get('at') != [rv['hubs'][0]]: warns.append(f'{where}: 보고 곳 {st["need"].get("at")} (거점 {rv["hubs"][0]} 아님)')
        prev = None
        for ln in lines:
            t = ln['t']
            stat['lines'] += 1
            if ln['s'] is None:
                if RB4.SPEAKER_LIKE.match(t): errors.append(f'{where}: 말하는 이로 안 잡힌 줄 — {t[:24]}')
                if t.startswith(CONJ): errors.append(f'{where}: 서술 첫머리 접속사 — {t[:20]}')
                if '"' in t or '“' in t: errors.append(f'{where}: 서술 안 큰따옴표 대사 — {t[:24]}')
                body = re.sub(r'[\s」』)]+$', '', t)
                if body and body[-1] not in '.!?…' : errors.append(f'{where}: 서술 끝 문장부호 없음 — {t[-20:]}')
                last = re.split(r'[\s]', re.sub(r'[.!?…]+$', '', body))[-1] if body else ''
                if last and not last.endswith(('다', '요', '까', '지', '네', '오', '죠', '나', '라', '고', '야', '어', '아')) and not last.endswith('」'):
                    errors.append(f'{where}: 서술 명사 끝맺음? — {t[-24:]}')
            else:
                stat['said'] += 1
                for b in BAN_SAID:
                    if b in t: errors.append(f'{where}: 대사에 주인공을 부를 수 있는 호칭 「{b}」 — {t[:24]}')
                if SOUND_END.search(t): errors.append(f'{where}: 대사 끝 소리 흉내 — {t[-20:]}')
                if prev is not None and prev['s'] != ln['s'] and prev['s'] is not None:
                    warns.append(f'{where}: 말하는 이가 바뀌는데 사이 서술 없음 — {t[:20]}')
            for b in BAN:
                if b in t: errors.append(f'{where}: 금지 표현 「{b}」 — {t[:24]}')
            prev = ln
        for tk in st['need'].get('tasks', []):
            for rg in tk.get('r', []):
                if rg not in RID: errors.append(f'{where}: 지역 없음 {rg}')
                elif rules['regions'].get(rg) != k: errors.append(f'{where}: 다른 권역 지역 {rg}')
            for it in tk.get('items', []):
                if it not in LIVE['items']: errors.append(f'{where}: 물품 없음 {it}')
                if tk['t'] == 'gather' and not set(tk.get('r', [])) & set(LIVE['gather_at'].get(it, [])): errors.append(f'{where}: {it}이 그 지역 채집터에 없음')
                if tk['t'] == 'craft' and it not in LIVE['crafted']: errors.append(f'{where}: 제작법 없음 {it}')
            for m in tk.get('m', []):
                if m not in LIVE['mons'] or LIVE['mons'][m][1] not in tk.get('r', []): errors.append(f'{where}: 요괴 {m}')
            if tk['t'] == 'fish' and not set(tk.get('r', [])) <= set(LIVE['fish_grounds']): errors.append(f'{where}: 낚시터 없음 {tk.get("r")}')
            if tk['t'] == 'expedition' and not set(tk.get('r', [])) <= set(LIVE['exp_grounds']): errors.append(f'{where}: 원정지 없음 {tk.get("r")}')
        prevtask = q['steps'][j - 1] if j else None
        if j and prevtask is not None:
            ptxt = next((x[7:].strip() for x in prevtask['text'] if x.startswith('- 할 일:')), '')
            for tk in st['need'].get('tasks', []):
                for nm in task_names(tk):
                    if nm not in ptxt: errors.append(f'{where}: 앞 장면 할 일 줄에 「{nm}」 없음 — {ptxt}')
                for rg in tk.get('r', []):
                    if RNAME.get(rg, rg) not in ptxt and tk['t'] not in ('craft',): warns.append(f'{where}: 앞 장면 할 일 줄에 지역 「{RNAME.get(rg, rg)}」 없음')
            for it in st['need'].get('give', {}):
                if it not in LIVE['items']: errors.append(f'{where}: 넘길 물품 없음 {it}')
                elif LIVE['items'][it] not in ptxt: errors.append(f'{where}: 앞 할 일 줄에 넘길 「{LIVE["items"][it]}」 없음')
        steps.append(dict(step=j + 1, title=st['title'], goal=st['title'], need=st['need'], lines=lines))
        stat['scenes'] += 1
    task_steps = [x['step'] for x in steps if x['need'].get('tasks') or x['need'].get('give')]
    per = side_xp(QUEST_LV) // max(1, len(task_steps))
    qrows.append(dict(quest_id=q['id'], cat=RB4.QUEST_CAT + rv['name'], title=q['title'], summary=q['summary'], region_id=rv['hubs'][0], min_level=QUEST_LV,
                      after=[OPEN_AFTER[k]] + ([f'rb_{k}_{s - 1}'] if s > 2 else []), sort=SORT0 + i, epilogue=[], open_req={'realm_bond': k, 'pts': STAGE_NEED[s]}))
    for x in steps:
        rw = {'xp': per} if x['step'] in task_steps else {}
        if x['step'] == len(steps): rw['gil'] = 5 + 4 * QUEST_LV
        srows.append(dict(quest_id=q['id'], step=x['step'], title=x['title'], goal=x['goal'], need=x['need'], lines=x['lines'], reward=rw))

old_titles = [dict(key=f'rb_{k}_kin', name=f'{nm}의 한식구', grade=3, rule=dict(realm_bond='stage', realm=k, n=5),
                   desc=f'{nm} 사람들이 집안 식구처럼 맞아 줍니다.', cond=f'{nm} 권역 인연 5단계(한식구)에 닿는다') for k, nm in
              [('pado', '파도너울성'), ('bulssi', '불씨들녘'), ('jaebit', '잿빛그늘숲'), ('nunmaru', '눈마루'), ('dalmaji', '달맞이성'), ('haeoreum', '해오름성')]]
old_titles += [dict(key='rb_all_neighbor', name='건넛누리의 이웃', grade=3, rule=dict(realm_bond='realms', stage=3, n=6), desc=OLD_ALL['rb_all_neighbor'][0], cond=OLD_ALL['rb_all_neighbor'][1]),
               dict(key='rb_all_kin', name='건넛누리 한식구', grade=4, rule=dict(realm_bond='realms', stage=5, n=6), desc=OLD_ALL['rb_all_kin'][0], cond=OLD_ALL['rb_all_kin'][1])]
titles = old_titles + kin + ALL10
ADD = dict(rules, titles=titles)

out = [f"""do $$
declare j jsonb := public.world_realm_bond_rules(); a jsonb := {J(ADD)};
begin
  if j -> 'realms' ? 'gureum' then return; end if;
  j := j || jsonb_build_object('realms', (j -> 'realms') || (a -> 'realms'), 'order', (j -> 'order') || (a -> 'order'), 'regions', (j -> 'regions') || (a -> 'regions'),
    'requests', jsonb_set(j -> 'requests', '{{list}}', (j -> 'requests' -> 'list') || (a -> 'requests')), 'vault', (j -> 'vault') || (a -> 'vault'),
    'vault_titles', (j -> 'vault_titles') || (a -> 'vault_titles'), 'quests', (j -> 'quests') || (a -> 'quests'), 'titles', a -> 'titles');
  execute format('create or replace function public.world_realm_bond_rules() returns jsonb language plpgsql immutable set search_path to '''' as %L',
                 'begin return ' || quote_literal(j::text) || '::jsonb; end');
end $$;"""]
bt = open(os.path.join(SUP, 'gen_400', 'realm_bond', 'b_tables.sql'), encoding='utf-8').read()
ins = re.findall(r'insert into public\.world_title_catalog.*?grade = excluded\.grade;', bt, re.S)
if len(ins) != 2: errors.append(f'b_tables.sql 칭호 넣기 둘을 못 찾음 ({len(ins)})')
out += ins
rows = [dict(npc_key=speakers[n], npc_name=n, bio=b) for n, b in npcs.items()]
out.append(f"""insert into public.world_quest_npcs(npc_key, npc_name, bio) select x.npc_key, x.npc_name, x.bio from jsonb_to_recordset({J(rows)}) as x(npc_key text, npc_name text, bio text)
on conflict (npc_key) do update set npc_name = excluded.npc_name, bio = excluded.bio;
insert into public.world_quests(quest_id, kind, cat, title, summary, region_id, min_level, after, sort, epilogue, active, open_req)
select x.quest_id, 'side', x.cat, x.title, x.summary, x.region_id, x.min_level, array(select jsonb_array_elements_text(x.after)), x.sort, x.epilogue, true, x.open_req
from jsonb_to_recordset({J(qrows)}) as x(quest_id text, cat text, title text, summary text, region_id text, min_level int, after jsonb, sort int, epilogue jsonb, open_req jsonb)
on conflict (quest_id) do update set cat = excluded.cat, title = excluded.title, summary = excluded.summary, region_id = excluded.region_id, min_level = excluded.min_level,
  after = excluded.after, sort = excluded.sort, epilogue = excluded.epilogue, active = excluded.active, open_req = excluded.open_req;
insert into public.world_quest_steps(quest_id, step, title, goal, need, lines, reward)
select x.quest_id, x.step, x.title, x.goal, x.need, x.lines, x.reward from jsonb_to_recordset({J(srows)}) as x(quest_id text, step int, title text, goal text, need jsonb, lines jsonb, reward jsonb)
on conflict (quest_id, step) do update set title = excluded.title, goal = excluded.goal, need = excluded.need, lines = excluded.lines, reward = excluded.reward;
select public.world_quest_label_refresh();""")
od = os.path.join(SUP, 'gen_60', 'out', 'realm_bond60')
os.makedirs(od, exist_ok=True)
open(os.path.join(od, 'a_realm_bond60.sql'), 'w').write('\n'.join(out) + '\n')
print(f"권역 {len(NEW)} · 이야기 {len(qrows)}편 {stat['scenes']}장면 · 줄 {stat['lines']}(대사 {stat['said']}) · 인물 {len(npcs)} · 칭호 새 {len(kin) + len(ALL10)}+비고 {len(rules['vault_titles'])} · 비고 품목 {len(rules['vault'])}(지금 열림 {sum(v['ready'] for v in rules['vault'])})")
print(f'오류 {len(errors)} · 알림 {len(warns)}')
for e in errors: print('  오류', e)
for w_ in warns: print('  알림', w_)
sys.exit(1 if errors else 0)
