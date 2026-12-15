import hashlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import data_land as L

SCRIPTS = os.path.join(HERE, '..', '..', 'gen_part2', 'scripts_50', 'v5')
ARC = '수결전'
CAT = '외전·' + ARC
QID = 'nrq_'
LV = 55
AFTER_FIRST = ['hwq_15']
TEASER = {6: '갈무리 터에 남은 기록을 맞춰 방 안의 존재가 무엇인지 알아보기로 했다.', 15: '바다 건너에서 온 짐배는 아직 큰 고 매듭 밖에 닻을 내리고 있었다.'}


def teaser(s, n=24):
    out = ''
    for p in re.split(r'(?<=[.?!」])\s+', (s or '').strip()):
        out = (out + ' ' + p).strip()
        if len(out) >= n:
            break
    return out
SORT = 1700
GIL = lambda lv: 20 + 10 * lv
STORAGE = {3: 3, 6: 3, 9: 3, 12: 3, 15: 3}

FACTIONS = {'정통파': 'night_office', '적월': 'red_moon_cult', '흑련': 'black_lotus', '북령': 'north_league',
            '수향': 'river_alliance', '남명': 'southern_remnant', '천명': 'mandate_court'}

KNOWN = {
    '서술': None, '한설': 'night_office:han', '모가람': 'night_office:mo', '강두철': 'night_office:kang', '희수': 'q:mk_hisu', '문수': 'q:dh_munsu',
    '연서희': 'q:m_yeon', '청파': 'q:sn_cheongpa', '갈매': 'southern_remnant:galmae', '소이': 'southern_remnant:soi', '복례': 'q:sn_bokrye',
    '쇠불': 'q:sn_soebul', '서하람': 'q:r71_seoharam', '높새': 'q:hw_nopsae', '온결': 'q:hw_ongyeol', '바랑': 'q:hw_barang', '물꼬': 'q:hw_mulkko',
    '기술자': 'q:hw_bamul',
}
NEW_NPCS = {
    '알금': ('q:nr_algeum', '붉은바람벌 대상의 길잡이. 큰 요괴가 앞서 다져 놓은 모래를 따라 구름성 짐 수레를 끌어 왔다.'),
    '바위손': ('q:nr_bawison', '너울끝섬 바깥 물목의 오래된 방벽을 손으로 떠받치고 있는 이. 온결이 오래 불러 온 이름이다.'),
    '물보라': ('q:nr_mulbora', '물돌이목 곁 바람 드는 집에서 물길이 갈라지는 곳과 보낼 물의 양을 적는 사람.'),
    '순라 반수': ('q:nr_banjang', '본부 정청 문간을 지키는 순라군의 반수. 말을 가리지 않는다.'),
    '젊은 순라': ('q:nr_sunra', '본부 정청의 젊은 순라군. 반수 곁에 서 있곤 한다.'),
    '관측 담당자': ('q:nr_gwanchuk', '구름성 관측소의 담당자. 어린 높새를 기억한다.'),
    '나루 담당자': ('q:nr_naru', '해오름성 돌계단 나루에서 짐을 받고 장부를 적는 사람.'),
    '물지기': ('q:nr_mulji', '대추샘 대상 숙소에서 물독을 채우는 사람.'),
    '대상 짐꾼': ('q:nr_daesang_jim', '비친낯 골에 갇혔던 대상의 짐꾼.'),
    '대상 상인': ('q:nr_daesang', '대추샘에 머무는 대상 상인.'),
    '물짐꾼': ('q:nr_muljim', '밤울림골에서 멜대로 물통을 져 나르는 사람.'),
    '종지기': ('q:nr_jongji', '밤울림골 굽이의 종을 돌보는 사람.'),
    '짐꾼': ('q:nr_jimkkun', '잔불촌에서 바다 건너로 갈 짐을 꾸리는 짐꾼.'),
    '선창 뱃사람': ('q:nr_seonchang', '파도너울성 장대 다리 선창의 뱃사람.'),
    '섬 뱃사람': ('q:nr_seom_bae', '너울끝섬의 뱃사람.'),
    '섬 배목수': ('q:nr_seom_moksu', '너울끝섬 선창 뒤 헛간에서 배를 짓는 목수.'),
    '섬 아낙': ('q:nr_seom_anak', '아들의 배를 두 해째 기다리는 너울끝섬의 늙은 아낙.'),
    '섬 아들': ('q:nr_seom_adeul', '두 해 만에 너울끝섬에 돌아온 아랫집 아들.'),
    '섬 사람': ('q:nr_seom_saram', '너울끝섬 바위 밑 물가에 사는 사람.'),
    '섬 아이': ('q:nr_seom_ai', '너울끝섬 쉼터에서 지내는 아이.'),
    '창고지기': ('q:nr_changgo', '너울끝섬 물가 창고를 지키는 머리 희끗한 어르신.'),
    '윗집 아낙': ('q:nr_witjip', '배가 끊겨 섬을 떠났다가 식구들과 돌아온 너울끝섬 윗집 아낙.'),
    '사공': ('q:nr_sagong', '너울끝섬에 소금 상자를 싣고 오는 짐배 사공.'),
}

PLACE = {r['name']: r['id'] for r in L.REGIONS}
PLACE.update({'본부 정청': 'hq_yard', '잔불촌': 'ember_village', '남문 수로 선착': 'deungdo_landing', '수경루': 'mirror_pavilion', '첫 관상대': 'first_observatory',
              '해오름성': 'ho_city', '연밥 둑': 'ho_outer', '첫볕 물가': 'ho_coast', '파도너울성': 'pd_city', '바람 재는 누각': 'gr_pavilion'})
ITEM = {i[1]: i[0] for i in L.ITEMS}
ITEM.update({'연밥': 'lotus_seed', '노정 건량': 'travel_ration', '연밥 죽': 'hw_lotus_porridge'})
FISH = {f[1]: f[0] for f in L.FISH_NEW}
MON = {m[1]: m[0] for ms in L.MONSTERS.values() for m in ms}
MON.update({'갯바위 게 떼': 'hw_coast_1'})
FIELD = {'단조': 'smithing', '목공': 'carpentry', '법구 공예': 'artifice', '봉인 공예': 'sealing', '직조': 'weaving', '가죽 공예': 'leatherwork', '연금': 'alchemy', '요리': 'cooking'}
BOSS = {'천형수와 싸우기(이야기판)': 'cx', '수계자 쓰러뜨리기(이야기판)': 'sg'}

REWARD = {
    1: {'sp_haeoreum_1': 2, 'travel_ration': 3},
    2: {'sp_gureum_1': 2, 'hw_butter_tea': 2},
    3: {'sp_gureum_2': 1, 'hw_highland_dumpling': 2},
    4: {'sp_pulbaram_1': 2, 'hw_flatbread': 3},
    5: {'hw_spice_milk_tea': 2, 'hw_turmeric_broth': 2},
    6: {'sp_pulbaram_2': 1, 'repair_kit': 2},
    7: {'dish_great_table': 1, 'sp_pulbaram_1': 1},
    8: {'sp_bamul_1': 2, 'hw_rice_cookie': 2},
    9: {'dish_ginger_tea': 2, 'ward_talisman': 3},
    10: {'sp_bamul_2': 1, 'hw_lantern_skewer': 2},
    11: {'sp_neoul_1': 2, 'hw_goby_crisp': 2},
    12: {'hw_rice_noodle': 2, 'pd_tide_charm': 1},
    13: {'sp_neoul_2': 1, 'hw_coconut_fish': 2},
    14: {'hw_leaf_rice': 2, 'repair_kit': 2},
    15: {'hw_tuna_feast': 1, 'hw_lotus_porridge': 3},
}

errors = []


def place(nm):
    if nm not in PLACE:
        errors.append('장소 이름 모름: ' + nm)
        return nm
    return PLACE[nm]


def task(piece, ch, sc):
    p = piece.strip()
    at = f'{ch}장 장면 {sc}'
    m = re.match(r'^(.+?)에 도착$', p)
    if m: return {'t': 'travel', 'r': [place(m.group(1))], 'n': 1}
    m = re.match(r'^(.+?)에서 탐색해 실마리 (\d+)$', p)
    if m: return {'t': 'clue', 'r': [place(m.group(1))], 'n': int(m.group(2))}
    m = re.match(r'^(.+?)에서 탐색 (\d+)$', p)
    if m: return {'t': 'search', 'r': [place(m.group(1))], 'n': int(m.group(2))}
    m = re.match(r'^(.+?)에서 낚시 (\d+)$', p)
    if m: return {'t': 'fish', 'r': [place(m.group(1))], 'n': int(m.group(2))}
    m = re.match(r'^(.+?)에서 (.+?) (\d+) 낚기$', p)
    if m:
        if m.group(2) not in FISH: errors.append(f'{at} 어종 모름: {m.group(2)}')
        return {'t': 'fish', 'r': [place(m.group(1))], 'f': [FISH.get(m.group(2), m.group(2))], 'n': int(m.group(3))}
    m = re.match(r'^(.+?)에서 (.+?) (\d+) 모으기$', p)
    if m:
        if m.group(2) not in ITEM: errors.append(f'{at} 물품 모름: {m.group(2)}')
        return {'t': 'gather', 'r': [place(m.group(1))], 'items': [ITEM.get(m.group(2), m.group(2))], 'n': int(m.group(3))}
    m = re.match(r'^(.+?)에서 (.+?) 토벌 (\d+)$', p)
    if m:
        if m.group(2) not in MON: errors.append(f'{at} 요괴 모름: {m.group(2)}')
        return {'t': 'win', 'r': [place(m.group(1))], 'm': [MON.get(m.group(2), m.group(2))], 'n': int(m.group(3))}
    m = re.match(r'^(.+?) 원정 다녀오기$', p)
    if m: return {'t': 'expedition', 'r': [place(m.group(1))], 'n': 1}
    m = re.match(r'^(.+?)에서 쉬기$', p)
    if m: return {'t': 'rest', 'r': [place(m.group(1))], 'n': 1}
    m = re.match(r'^(.+?)에서 팔기$', p)
    if m:
        place(m.group(1))
        return {'t': 'sell', 'n': 1}
    m = re.match(r'^(.+?)에서 (.+?) (\d+) 넘기기$', p)
    if m:
        place(m.group(1))
        k = ITEM.get(m.group(2)) or FISH.get(m.group(2))
        if not k: errors.append(f'{at} 넘길 물품 모름: {m.group(2)}')
        return {'give': {k or m.group(2): int(m.group(3))}}
    m = re.match(r'^(.+?) (\d+) 만들어 넘기기$', p)
    if m:
        if m.group(1) not in ITEM: errors.append(f'{at} 물품 모름: {m.group(1)}')
        k = ITEM.get(m.group(1), m.group(1))
        return {'t': 'craft', 'items': [k], 'n': int(m.group(2)), '_give': {k: int(m.group(2))}}
    m = re.match(r'^(.+?)(?:으로|로) (\d+)개 만들기$', p)
    if m:
        if m.group(1) not in FIELD: errors.append(f'{at} 제작 분야 모름: {m.group(1)}')
        return {'t': 'craft', 'field': FIELD.get(m.group(1), m.group(1)), 'n': int(m.group(2))}
    m = re.match(r'^자율 활동 「(수련|조사|정비|휴식)」 끝까지 마치기$', p)
    if m: return {'t': 'idle', 'k': IDLE[m.group(1)], 'n': 1}
    m = re.match(r'^(.+?)에서 (\d+)전 보태기$', p)
    if m: return {'gil': int(m.group(2)), '_r': place(m.group(1))}
    m = re.match(r'^(.+?)에서 등불 편지 (\d+) 띄우기$', p)
    if m: return {'t': 'lantern', 'r': [place(m.group(1))], 'n': int(m.group(2))}
    m = re.match(r'^(.+?)에서 교역품 (\d+) 팔기$', p)
    if m: return {'t': 'tradesale', 'r': [place(m.group(1))], 'n': int(m.group(2))}
    m = re.match(r'^큰 짐승에게 먹이 주기$', p)
    if m: return {'t': 'beast', 'k': 'feed', 'n': 1}
    m = re.match(r'^큰 짐승 타고 가기$', p)
    if m: return {'t': 'beast', 'k': 'ride', 'n': 1}
    m = re.match(r'^큰 짐승 동무 유치원에 동무 맡기기$', p)
    if m: return {'t': 'beast', 'k': 'kinder', 'n': 1}
    m = re.match(r'^동무 마실 보내기$', p)
    if m: return {'t': 'masil', 'n': 1}
    m = re.match(r'^깊은 우물에 들어가기$', p)
    if m: return {'t': 'well', 'n': 1}
    m = re.match(r'^마을 일 돕기$', p)
    if m: return {'t': 'village', 'n': 1}
    m = re.match(r'^나루 잔칫상에 요리 (\d+) 올리기$', p)
    if m: return {'t': 'hfeast', 'n': int(m.group(1))}
    m = re.match(r'^(.+?) 잔칫상에 요리 (\d+) 올리기$', p)
    if m:
        if int(m.group(2)) > 3: errors.append(f'{at} 잔칫상 한 사람 셋까지: {p}')
        return {'t': 'hfeast', 'r': [place(m.group(1))], 'n': int(m.group(2))}
    m = re.match(r'^(.+?)에서 (.+)$', p)
    if m and m.group(2) in BOSS:
        return {'t': BOSS[m.group(2)], 'mode': 'story', 'n': 1, '_r': place(m.group(1))}
    errors.append(f'{at} 할 일 문법 모름: {p}')
    return None


NPCS = {}
IDLE = {'수련': 'training', '조사': 'research', '정비': 'maintenance', '휴식': 'rest'}


def speaker(sp):
    if sp in KNOWN:
        return KNOWN[sp]
    if sp in NEW_NPCS:
        k, bio = NEW_NPCS[sp]
        NPCS[k] = (sp, bio)
        return k
    k = 'q:nr_x' + hashlib.md5(sp.encode()).hexdigest()[:6]
    NPCS[k] = (sp, '건넛누리 이야기에 나오는 사람.')
    errors.append('대본에 새 말하는 이(NEW_NPCS에 더할 것): ' + sp)
    return k


def parse_tag(tag):
    tag = tag.strip()
    m = re.match(r'^(\S+) 밖$', tag)
    if m and m.group(1) in FACTIONS:
        return {'fac_not': FACTIONS[m.group(1)], 'spec': 2}
    m = re.match(r'^(\S+) (\d)(?:~(\d))?$', tag)
    if m and m.group(1) in FACTIONS:
        return {'fac': FACTIONS[m.group(1)], 'rank': [int(m.group(2)), int(m.group(3) or m.group(2))], 'spec': 0}
    if tag in FACTIONS:
        return {'fac': FACTIONS[tag], 'spec': 1}
    return None


def parse_chapter(path):
    ch = None
    out = None
    scene = None
    grp, in_grp = 0, False
    for raw in open(path, encoding='utf-8').read().splitlines():
        line = raw.rstrip()
        m = re.match(r'^# (\d+)장 「(.+?)」\s*$', line)
        if m:
            ch = int(m.group(1))
            out = dict(no=ch, title=m.group(2), summary='', scenes=[])
            continue
        if out is None:
            continue
        if line.startswith('## '):
            scene = None
            continue
        if line.startswith('> ') and not out['scenes']:
            out['summary'] = line[2:].strip()
            continue
        m = re.match(r'^### 장면 (\d+) · (.+?) \((받기|보고): (.+?)\)\s*$', line)
        if m:
            scene = dict(no=int(m.group(1)), title=m.group(2), kind=m.group(3), place=m.group(4).strip(), lines=[], task=None)
            out['scenes'].append(scene)
            grp, in_grp = 0, False
            continue
        if scene is None or not line.startswith('- '):
            if line.strip(): in_grp = False
            continue
        m = re.match(r'^- 할 일: (.+)$', line)
        if m:
            scene['task'] = m.group(1).strip()
            in_grp = False
            continue
        m = re.match(r'^- 장면: (.+)$', line)
        if m:
            parts = [x.strip() for x in m.group(1).split('|')]
            if len(parts) != 3: errors.append(f'{ch}장 장면 전환 줄 모양: {line}')
            scene['lines'].append({'s': None, 'cut': parts, 't': ' · '.join(parts)})
            in_grp = False
            continue
        m = re.match(r'^- (?:\[([^\]]+)\] )?([^:\[\]()]+?)(?:\(([^)]+)\))?: (.+)$', line)
        if m:
            tag, sp, via, text = m.group(1), m.group(2).strip(), m.group(3), m.group(4)
            d = {'s': speaker(sp), 't': text}
            if via: d['via'] = via
            if tag:
                k = parse_tag(tag)
                if k is None:
                    errors.append(f'{ch}장 갈래 표식 모름: {tag}')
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
    return out


def need_of(at, text, ch, sc):
    need = {'at': [at]}
    if not text or text.startswith('('):
        return need
    tasks, give = [], {}
    for piece in text.split(' · '):
        t = task(piece, ch, sc)
        if t is None:
            continue
        if 'gil' in t:
            if t['_r'] != at: errors.append(f'{ch}장 장면 {sc} 전은 보고하는 곳에서만: {piece}')
            need['gil'] = need.get('gil', 0) + t['gil']
            continue
        if 'give' in t:
            for k, v in t['give'].items(): give[k] = give.get(k, 0) + v
            continue
        t.pop('_r', None)
        for k, v in t.pop('_give', {}).items(): give[k] = give.get(k, 0) + v
        tasks.append(t)
    if tasks: need['tasks'] = tasks
    if give: need['give'] = give
    return need


def build():
    quests, steps = [], []
    chapters = [parse_chapter(os.path.join(SCRIPTS, f'script_50_{c}.md')) for c in range(1, 16)]
    for c, C in enumerate(chapters, 1):
        if C is None or C['no'] != c:
            errors.append(f'{c}장 머리 줄을 못 읽음')
            continue
        qid = QID + str(c)
        sc = C['scenes']
        if not sc or sc[0]['kind'] != '받기':
            errors.append(f'{c}장 첫 장면이 받기가 아님')
        for k, s in enumerate(sc):
            if [x['no'] for x in sc] != list(range(1, len(sc) + 1)):
                errors.append(f'{c}장 장면 번호가 어긋남')
                break
        last = sc[-1] if sc else None
        if last and last['task'] and not last['task'].startswith('('):
            errors.append(f'{c}장 마지막 장면에 할 일이 남음: {last["task"]}')
        quests.append(dict(id=qid, cat=CAT, title=C['title'], L=LV, region=place(sc[0]['place']) if sc else None,
                           after=AFTER_FIRST if c == 1 else [QID + str(c - 1)], summary=TEASER.get(c) or teaser(C['summary']), items=REWARD[c]))
        for k, s in enumerate(sc):
            prev = sc[k - 1]['task'] if k else None
            need = need_of(place(s['place']), prev, c, s['no'])
            goal = prev.replace(' · ', ', ') if prev else f'{s["place"]}에서 {s["title"]}'
            steps.append(dict(quest=qid, step=k + 1, title=s['title'], goal=goal, need=need, lines=[dict(x) for x in s['lines']]))
    return quests, steps


if __name__ == '__main__':
    q, s = build()
    print(f'퀘스트 {len(q)} · 장면 {len(s)} · 할 일 {sum(len(x["need"].get("tasks", [])) for x in s)} · 넘기기 {sum(1 for x in s if x["need"].get("give"))} · 새 인물 {len(NPCS)} · 장면 전환 {sum(1 for x in s for l in x["lines"] if "cut" in l)}')
    for e in errors: print('오류', e)
    if '-v' in sys.argv:
        for x in s:
            print(x['quest'], x['step'], json.dumps(x['need'], ensure_ascii=False))
