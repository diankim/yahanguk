import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SUP = os.path.join(HERE, '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(SUP, 'gen_60', 'world'))
sys.path.insert(0, os.path.join(SUP, 'gen_500', 'world'))
import meta as EM
import data_60 as L6
import data_land as L5

EPI = os.path.join(SUP, 'gen_part2', 'scripts_60', 'v7', 'epi')
FILES = ['epi_hq_1.md', 'script_a.md', 'script_b.md', 'script_c.md']
REF5 = json.load(open(os.path.join(SUP, 'gen_500', 'side', 'ref_ids.json'), encoding='utf-8'))
REFP = os.path.join(HERE, 'ref_epi.json')
REFE = json.load(open(REFP, encoding='utf-8')) if os.path.exists(REFP) else {}
errors, warns, unparsed = [], [], []

REGION = dict(REF5['regions'])
REGION.update({r['name']: r['id'] for r in L5.REGIONS})
REGION.update({r['name']: r['id'] for r in L6.REGIONS})
REGION.update({k: v[0] for k, v in REFE.get('regions', {}).items()})
REG_INFO = {v[0]: v for v in REFE.get('regions', {}).values()}
for r in L5.REGIONS + L6.REGIONS:
    REG_INFO.setdefault(r['id'], [r['id'], r.get('lv', 55), bool(r.get('safe')), False, True])
for rid, _, _, _ in L6.FISH + L5.FISH:
    REG_INFO[rid][3] = True
ITEM = dict(REF5['items'])
ITEM.update({i[1]: i[0] for i in L5.ITEMS})
ITEM.update({i[1]: i[0] for i in L6.ITEMS})
ITEM.update(REFE.get('items', {}))
RECIPE = set(REFE.get('recipes', []))
NEW_ITEMS = {i[0] for i in L6.ITEMS} | {i[0] for i in L5.ITEMS}
MON = dict(REF5['monsters'])
MON.update({m[1]: m[0] for v in L5.MONSTERS.values() for m in v})
MON.update({m[1]: m[0] for v in L6.MONSTERS.values() for m in v})
NPC = dict(REF5['npcs'])
NPC.update(REFE.get('npcs', {}))
ALIAS = {'단비': 'red_moon_cult:danbi', '여운비': 'north_league:yeo', '여섯째': 'black_lotus:six', '구슬': 'black_lotus:guseul', '수련생': 'q:sx_ep_trainee'}
ALIAS.update(REFE.get('alias', {}))
REGION_NAMES = sorted(REGION, key=len, reverse=True)
IDLE = {'수련': 'training', '조사': 'research', '정비': 'maintenance', '휴식': 'rest'}
FACTIONS = {'정통파': 'night_office', '적월': 'red_moon_cult', '흑련': 'black_lotus', '북령': 'north_league',
            '수향': 'river_alliance', '남명': 'southern_remnant', '천명': 'mandate_court'}
REALMS = {'파도너울성': 'pado', '불씨들녘': 'bulssi', '잿빛그늘숲': 'jaebit', '눈마루': 'nunmaru', '달맞이성': 'dalmaji', '해오름성': 'haeoreum',
          '구름성': 'gureum', '붉은바람벌': 'pulbaram', '밤울림골': 'bamul', '너울끝섬': 'neoul'}


def rg_npcs():
    sys.path.insert(0, os.path.join(SUP, 'gen_330'))
    import importlib.util
    out = {}
    for path in (os.path.join(SUP, 'gen_330', 'data.py'), os.path.join(SUP, 'gen_yeondam2', 'data.py')):
        spec = importlib.util.spec_from_file_location('rgdata_' + str(len(out)), path)
        mod = importlib.util.module_from_spec(spec)
        try:
            spec.loader.exec_module(mod)
        except Exception as e:
            warns.append(f'연담 인물 표를 못 읽음: {path} {e}')
            continue
        for n in getattr(mod, 'NPCS', []):
            if isinstance(n, dict) and 'short' in n and 'k' in n:
                out[n['short']] = n['k']
    return out


RG = rg_npcs()
if len(RG) != 15:
    errors.append(f'연담 인물 표가 열다섯이 아님: {len(RG)}')


def parse_tag(tag):
    tag = tag.strip()
    m = re.match(r'^(\S+) 백년지기$', tag)
    if m:
        return ('kin:' + RG.get(m.group(1), '?'), {'kin': RG.get(m.group(1)), 'spec': 0}) if m.group(1) in RG else None
    m = re.match(r'^(\S+) 연담 (\d)↑$', tag)
    if m and m.group(1) in RG and 0 <= int(m.group(2)) <= 5:
        n = int(m.group(2))
        return ('rg:' + RG[m.group(1)], {'rg': {'npc': RG[m.group(1)], 'min': n}, 'spec': 10 - n})
    m = re.match(r'^(\S+) 연담 (\d)↓$', tag)
    if m and m.group(1) in RG and 0 <= int(m.group(2)) <= 5:
        return ('rg:' + RG[m.group(1)], {'rg': {'npc': RG[m.group(1)], 'max': int(m.group(2))}, 'spec': 9})
    m = re.match(r'^(\S+) 연담 (\d)~(\d)$', tag)
    if m and m.group(1) in RG:
        n, x = int(m.group(2)), int(m.group(3))
        if 0 <= n <= x <= 5:
            return ('rg:' + RG[m.group(1)], {'rg': {'npc': RG[m.group(1)], 'min': n, 'max': x}, 'spec': 10 - n})
    m = re.match(r'^(\S+) 밖$', tag)
    if m and m.group(1) in FACTIONS:
        return ('fac', {'fac_not': FACTIONS[m.group(1)], 'spec': 2})
    m = re.match(r'^(\S+) (\d)(?:~(\d))?$', tag)
    if m and m.group(1) in FACTIONS:
        return ('fac', {'fac': FACTIONS[m.group(1)], 'rank': [int(m.group(2)), int(m.group(3) or m.group(2))], 'spec': 0})
    if tag in FACTIONS:
        return ('fac', {'fac': FACTIONS[tag], 'spec': 1})
    return None


def place(nm, at):
    if nm in REGION:
        return REGION[nm]
    errors.append(f'{at}: 장소 이름 모름 — {nm}')
    return None


def item(nm, at):
    nm = nm.strip()
    if nm in ITEM:
        return ITEM[nm]
    errors.append(f'{at}: 물품 이름 모름 — {nm}')
    return None


def task(piece, at):
    p = re.sub(r'\s*\([^)]*\)\s*$', '', piece.strip()).strip()
    m = re.match(r'^(.+?)에 도착$', p)
    if m:
        return {'t': 'travel', 'r': [place(m.group(1), at)], 'n': 1}
    m = re.match(r'^(.+?)에서 채집 (\d+)$', p)
    if m:
        return {'t': 'gather', 'r': [place(m.group(1), at)], 'n': int(m.group(2))}
    m = re.match(r'^(.+?)에서 탐색 (\d+)$', p)
    if m:
        return {'t': 'search', 'r': [place(m.group(1), at)], 'n': int(m.group(2))}
    m = re.match(r'^(.+?)에서 (.+?) (\d+) 모으기$', p)
    if m:
        r, k = place(m.group(1), at), item(m.group(2), at)
        sp = REFE.get('spots', {}).get(r)
        if k and sp is not None and k not in sp:
            errors.append(f'{at}: {m.group(1)} 채집터에 {m.group(2)}({k}) 없음')
        return {'t': 'gather', 'r': [r], 'items': [k], 'n': int(m.group(3))}
    m = re.match(r'^(.+?) 요괴 (\d+)마리 처치$', p)
    if m:
        return {'t': 'win', 'r': [place(m.group(1), at)], 'n': int(m.group(2))}
    m = re.match(r'^(.+?) 원정 (\d+)$', p)
    if m:
        return {'t': 'expedition', 'r': [place(m.group(1), at)], 'n': int(m.group(2))}
    m = re.match(r'^(.+?) 낚시 (\d+)회$', p)
    if m:
        return {'t': 'fish', 'r': [place(m.group(1), at)], 'n': int(m.group(2))}
    m = re.match(r'^(.+?)에서 쉬기$', p)
    if m:
        return {'t': 'rest', 'r': [place(m.group(1), at)], 'n': 1}
    m = re.match(r'^(.+?)에서 팔기 (\d+)$', p)
    if m:
        return {'t': 'sell', 'r': [place(m.group(1), at)], 'n': int(m.group(2))}
    m = re.match(r'^(.+?) (\d+) 만들기$', p)
    if m:
        k = item(m.group(1), at)
        if k and k in NEW_ITEMS:
            pass
        elif k and RECIPE and k not in RECIPE:
            errors.append(f'{at}: 제작법 없음 — {m.group(1)}')
        return {'t': 'craft', 'items': [k], 'n': int(m.group(2))}
    m = re.match(r'^(.+?) (\d+) 넘기기$', p)
    if m:
        return {'give': {item(m.group(1), at): int(m.group(2))}}
    m = re.match(r'^자율 활동 「(수련|조사|정비|휴식)」 마치기$', p) or re.match(r'^(수련|조사|정비|휴식) 자율 활동$', p)
    if m:
        return {'t': 'idle', 'k': IDLE[m.group(1)], 'n': 1}
    m = re.match(r'^「(.+?)」 공동 사업에 물품 넘기기$', p)
    if m:
        warns.append(f'{at}: 엔진에 없는 할 일 갈래(공동 사업 납품 — 가안 {{t: project, k: c:ahop}}) — {p}')
        return {'t': 'project', 'k': 'c:ahop', 'n': 1, '_new': True}
    m = re.match(r'^(.+?) 권역 인연 의뢰 하나 마치기$', p)
    if m:
        warns.append(f'{at}: 엔진에 없는 할 일 갈래(권역 인연 의뢰 — 가안 {{t: realmreq}}) — {p}')
        if m.group(1) not in REALMS:
            errors.append(f'{at}: 권역 이름 모름 — {m.group(1)}')
        return {'t': 'realmreq', 'realm': REALMS.get(m.group(1)), 'n': 1, '_new': True}
    unparsed.append(f'{at}: 할 일 — {piece.strip()}')
    return None


def need_of(text, at, scene_place):
    need = {'tasks': []}
    for piece in re.split(r' · ', text):
        t = task(piece, at)
        if not t:
            continue
        if 'give' in t:
            need.setdefault('give', {}).update({k: v for k, v in t['give'].items() if k})
            continue
        if None in t.get('r', []) or None in t.get('items', []):
            continue
        need['tasks'].append(t)
    if scene_place:
        need['at'] = scene_place
    return need


def parse_file(path):
    quests = []
    cur = scene = None
    gkind, grp, alt, gtag = None, 0, 0, None
    for no, raw in enumerate(open(path, encoding='utf-8').read().splitlines(), 1):
        line = raw.rstrip()
        at0 = f'{os.path.basename(path)}:{no}'
        m = re.match(r'^## (epi60_[a-z]+_\d+) 「(.+?)」 \((.+?) · 앞: (.+)\)\s*$', line)
        if m:
            cur = dict(id=m.group(1), title=m.group(2), at=m.group(3).strip(), cat=None, after=[], comp='', cast='', summary='', scenes=[], line=at0)
            quests.append(cur)
            scene = None
            continue
        if line.startswith('## '):
            cur = scene = None
            continue
        if cur is None:
            continue
        m = re.match(r'^id: (\S+) · 앞: (.+?) · 열림: (.+?) · cat: (.+?)(?: · 동행인: (.+))?\s*$', line)
        if m:
            if m.group(1) != cur['id']:
                errors.append(f"{at0}: id 줄이 머리와 다름 {m.group(1)} / {cur['id']}")
            cur['after'] = [x.strip() for x in m.group(2).split('·')]
            cur['open'] = m.group(3).strip()
            cur['cat'] = m.group(4).strip()
            cur['comp'] = (m.group(5) or '').strip()
            continue
        if line.startswith('id:'):
            unparsed.append(f'{at0}: id 줄 — {line}')
            continue
        m = re.match(r'^요약: (.+)$', line)
        if m and not cur['scenes']:
            cur['summary'] = m.group(1).strip()
            continue
        m = re.match(r'^인물: (.+)$', line)
        if m and not cur['scenes']:
            cur['cast'] = m.group(1).strip()
            continue
        m = re.match(r'^#### 장면 (\d+) · (.+?) \((받기|보고): (.+?)\)\s*$', line)
        if m:
            scene = dict(no=int(m.group(1)), title=m.group(2), kind=m.group(3), place=m.group(4).strip(), lines=[], task=None, line=at0)
            cur['scenes'].append(scene)
            gkind, grp = None, 0
            continue
        if line.startswith('#### '):
            unparsed.append(f'{at0}: 장면 머리 — {line}')
            continue
        if line.startswith('### ') or scene is None:
            continue
        if not line.startswith('- '):
            if line.strip() and not line.startswith('---'):
                unparsed.append(f'{at0}: 장면 안 낯선 줄 — {line[:60]}')
            gkind = None
            continue
        m = re.match(r'^- 할 일: (.+)$', line)
        if m:
            if scene['task']:
                errors.append(f"{at0}: 한 장면에 할 일 줄 둘")
            scene['task'] = (m.group(1).strip(), at0)
            gkind = None
            continue
        if line.startswith('- 할 일'):
            unparsed.append(f'{at0}: 할 일 메모 줄 — {line[:80]}')
            continue
        m = re.match(r'^- (?:\[([^\]]+)\] )?([^:\[\]()]+?)(?:\(([^)]+)\))?: (.+)$', line)
        if m:
            tag, sp, via, text = m.group(1), m.group(2).strip(), m.group(3), m.group(4)
            d = {'s': None if sp == '서술' else ('?', sp), 't': text, '_at': at0}
            if via:
                d['via'] = via
            if tag:
                k = parse_tag(tag)
                if k is None:
                    errors.append(f'{at0}: 갈래 표식 모름 — [{tag}]')
                    gkind = None
                else:
                    kind = k[0].replace('kin:', 'rg:')
                    if kind != gkind:
                        grp += 1
                        gkind = kind
                        alt, gtag = 0, None
                    if tag != gtag:
                        alt += 1
                        gtag = tag
                    d.update(k[1])
                    d['grp'] = grp
                    d['alt'] = alt
            else:
                gkind = None
            scene['lines'].append(d)
            continue
        unparsed.append(f'{at0}: 대사 줄 모양 — {line[:80]}')
    return quests


def rg_visible(d, st, kin):
    if 'kin' in d:
        return kin == d['kin']
    r = d['rg']
    return r.get('min', 0) <= st <= r.get('max', 5)


def check_groups(q, s):
    groups = {}
    for d in s['lines']:
        if 'grp' in d:
            groups.setdefault(d['grp'], {}).setdefault(d['alt'], []).append(d)
    for g, alts in groups.items():
        heads = [ls[0] for ls in alts.values()]
        at = heads[0]['_at']
        if any(len(ls) > 1 for ls in alts.values()):
            STATS['multi'] += 1
        if 'fac' in heads[0] or 'fac_not' in heads[0]:
            readers = [(None, 0)] + [(f, r) for f in FACTIONS.values() for r in range(1, 6)]
            def vis(d, f, r):
                return (d.get('fac') == f and (not d.get('rank') or d['rank'][0] <= r <= d['rank'][1])) or (d.get('fac_not') and d['fac_not'] != f)
        else:
            npcs = {(d.get('kin') or d['rg']['npc']) for d in heads}
            npc = npcs.pop()
            readers = [(st, None) for st in range(6)] + [(5, npc)]
            def vis(d, st, kin):
                return rg_visible(d, st, kin)
        empty = False
        for a1, a2 in readers:
            v = [d for d in heads if vis(d, a1, a2)]
            if not v:
                empty = True
                continue
            lo = min(d['spec'] for d in v)
            if sum(1 for d in v if d['spec'] == lo) > 1:
                errors.append(f'{at}: 갈래 묶음에 같은 읽는 이에게 겹치는 갈래 — {a1} {a2 or ""}')
                break
        if empty:
            STATS['optional'] += 1
            if len(heads) > 1:
                warns.append(f'{at}: 갈래 묶음에 아무 줄도 못 보는 읽는 이가 있음(기본 줄 없음)')


STATS = {'multi': 0, 'optional': 0, 'short': 0}


BAD = ('라는 것이었다', '라고 일러', '라고 일렀다', '형님', '누님', '침을 묻')
CONJ = ('그런데', '그러나', '그러자', '그리고', '하지만')


def speaker_key(sp, cast_names):
    if sp in ALIAS:
        return ALIAS[sp]
    if sp in NPC:
        return NPC[sp]
    return None


def build():
    quests = []
    for f in FILES:
        quests += parse_file(os.path.join(EPI, f))
    seen = set()
    steps = []
    new_speakers = {}
    for q in quests:
        qid = q['id']
        if qid in seen:
            errors.append(f'{qid}: id 겹침')
        seen.add(qid)
        mt = EM.META.get(qid)
        if not mt:
            errors.append(f'{qid}: meta.py에 없음')
            continue
        if q['cat'] != mt['cat'] or q['after'] != mt['after'] or q['at'] != mt['at'] or q['comp'] != mt['comp']:
            errors.append(f'{qid}: 대본 머리와 meta.py가 다름')
        if not q['cat'] or not q['cat'].startswith(EM.ARC + '·'):
            errors.append(f'{qid}: cat 「뒷이야기·…」 아님 — {q["cat"]}')
        if q.get('open') not in ('없음', None):
            warns.append(f"{qid}: 열림 조건 {q['open']} (meta.py OPEN에 옮길 것)")
        for a in q['after']:
            if a != EM.LAST_MAIN and a not in EM.META:
                errors.append(f'{qid}: 앞 퀘스트 없음 — {a}')
        if qid != EM.FIRST and EM.FIRST not in q['after']:
            errors.append(f'{qid}: 첫 편 {EM.FIRST} 뒤가 아님')
        rid = REGION.get(q['at'])
        if not rid:
            errors.append(f"{qid}: 받는 곳 모름 — {q['at']}")
        sc = q['scenes']
        if [s['no'] for s in sc] != [1, 2, 3]:
            errors.append(f'{qid}: 장면이 1·2·3이 아님 — {[s["no"] for s in sc]}')
        if sc and sc[0]['kind'] != '받기':
            errors.append(f'{qid}: 첫 장면이 받기가 아님')
        if any(s['kind'] != '보고' for s in sc[1:]):
            errors.append(f'{qid}: 장면 2·3이 보고가 아님')
        for i, s in enumerate(sc):
            at = f"{qid} 장면 {s['no']}"
            if i < 2 and not s['task']:
                errors.append(f'{at}: 할 일 없음 (장면 {s["no"] + 1} 보고 조건)')
            if i == 2 and s['task']:
                errors.append(f'{at}: 마지막 장면에 할 일')
            if len(s['lines']) < 15:
                STATS['short'] += 1
            check_groups(q, s)
            for d in s['lines']:
                if isinstance(d['s'], tuple):
                    k = speaker_key(d['s'][1], q['cast'])
                    if k:
                        d['s'] = k
                    else:
                        new_speakers.setdefault(d['s'][1], []).append(qid)
                        d['s'] = 'q:ep60_' + d['s'][1]
                elif any(d['t'].startswith(c) for c in CONJ):
                    warns.append(f"{d['_at']}: 서술 첫머리 접속사 — {d['t'][:20]}")
                if any(b in d['t'] for b in BAD):
                    warns.append(f"{d['_at']}: 금지 표현 — {d['t'][:30]}")
        for i, s in enumerate(sc):
            prev = sc[i - 1]['task'] if i else None
            need = need_of(prev[0], prev[1], REGION.get(s['place'])) if prev else {'at': REGION.get(s['place'])}
            if not REGION.get(s['place']):
                errors.append(f"{qid} 장면 {s['no']}: 보고 곳 모름 — {s['place']}")
            for t in need.get('tasks', []):
                for r in t.get('r', []):
                    info = REG_INFO.get(r)
                    if not info:
                        continue
                    if t['t'] in ('search', 'win', 'expedition', 'gather') and info[2]:
                        errors.append(f"{qid} 장면 {s['no']}: 안전지대에서 {t['t']} — {r}")
                    if t['t'] == 'fish' and not info[3]:
                        errors.append(f"{qid} 장면 {s['no']}: 낚시터 없는 곳 — {r}")
                    if info[1] > mt['lv']:
                        errors.append(f"{qid} 장면 {s['no']}: Lv{mt['lv']}보다 높은 곳 — {r} Lv{info[1]}")
            gives = set(need.get('give', {}))
            crafts = {t['items'][0] for t in need.get('tasks', []) if t['t'] == 'craft'}
            if crafts - gives:
                errors.append(f"{qid} 장면 {s['no']}: 만들기와 짝인 넘기기 없음 — {sorted(crafts - gives)}")
            lines = [{k: v for k, v in d.items() if k != '_at'} for d in s['lines']]
            rw = {'xp': 0}
            if i == 2:
                rw = {'xp': 0, 'gil': EM.GIL, 'items': dict(EM.CAKE)}
            steps.append(dict(quest=qid, step=i + 1, title=s['title'], need=need, lines=lines, reward=rw))
    for sp, qs in sorted(new_speakers.items()):
        warns.append(f'새 말하는 이(인물 표 NEW_NPCS에 더할 것): {sp} — {", ".join(sorted(set(qs)))}')
    missing = set(EM.META) - seen
    if missing:
        errors.append(f'대본에 없는 편: {sorted(missing)}')
    return quests, steps, new_speakers


def collect():
    regions, items, speakers = set(), set(), set()
    for f in FILES:
        for line in open(os.path.join(EPI, f), encoding='utf-8'):
            m = re.match(r'^- 할 일: (.+)$', line)
            if m:
                for piece in m.group(1).split(' · '):
                    p = re.sub(r'\s*\([^)]*\)\s*$', '', piece.strip())
                    for pat in (r'^(.+?)에 도착$', r'^(.+?)에서 ', r'^(.+?) 요괴 ', r'^(.+?) 원정 ', r'^(.+?) 낚시 '):
                        mm = re.match(pat, p)
                        if mm:
                            regions.add(mm.group(1))
                            break
                    mm = re.match(r'^(?:.+?에서 )?(.+?) \d+ (만들기|넘기기|모으기)$', p)
                    if mm:
                        items.add(mm.group(1))
            m = re.match(r'^#### 장면 \d+ · .+? \((?:받기|보고): (.+?)\)', line)
            if m:
                regions.add(m.group(1))
            m = re.match(r'^## epi60_\S+ 「.+?」 \((.+?) · ', line)
            if m:
                regions.add(m.group(1))
            m = re.match(r'^- (?:\[[^\]]+\] )?([^:\[\]()]+?)(?:\([^)]+\))?: ', line)
            if m and m.group(1).strip() not in ('서술', '할 일'):
                speakers.add(m.group(1).strip())
    return regions, items, speakers


if __name__ == '__main__':
    if '--names' in sys.argv:
        r, i, s = collect()
        print(json.dumps({'regions': sorted(r), 'items': sorted(i), 'speakers': sorted(s)}, ensure_ascii=False))
        sys.exit(0)
    quests, steps, new_sp = build()
    ntask = sum(len(s['need'].get('tasks', [])) for s in steps)
    print(f'편 {len(quests)} · 장면 {len(steps)} · 할 일 {ntask} · 넘기기 {sum(1 for s in steps if s["need"].get("give"))} · 새 말하는 이 {len(new_sp)} · 경험치 합 {sum(s["reward"].get("xp", 0) for s in steps)}')
    print(f"갈래 묶음 가운데 여러 줄짜리 갈래가 든 것 {STATS['multi']} · 일부 읽는 이만 보는(기본 줄 없는) 묶음 {STATS['optional']} · 15줄 아래 장면 {STATS['short']}")
    for x in warns:
        print('알림:', x)
    for x in unparsed:
        print('못 읽음:', x)
    for e in errors:
        print('오류:', e)
    if '--json' in sys.argv:
        os.makedirs(os.path.join(HERE, '..', 'out'), exist_ok=True)
        json.dump(dict(quests=[{k: v for k, v in q.items() if k != 'scenes'} for q in quests], steps=steps),
                  open(os.path.join(HERE, '..', 'out', 'epi60.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    sys.exit(1 if errors else 0)
