import importlib.util, os

_s = importlib.util.spec_from_file_location('pet_data', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'data.py'))
_d = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_d)
BASE = {p['id']: p for p in _d.PETS}

SKINS = []
FRAMES = ('idle', 'step', 'step_tail', 'sleep', 'blink')


def skin(**kw):
    SKINS.append(kw)


def derive(pet, form, pal, edit=None):
    src = BASE[pet][form]
    out = {k: v for k, v in src.items() if k not in FRAMES and k != 'pal'}
    out['pal'] = {**src['pal'], **pal}
    for fr in FRAMES:
        if fr not in src:
            continue
        rows = [r for r in src[fr].strip('\n').split('\n')]
        if edit:
            rows = [''.join(edit(x, y, ch, fr) for x, ch in enumerate(r)) for y, r in enumerate(rows)]
        out[fr] = '\n' + '\n'.join(rows)
    return out


def toad_edit(x, y, ch, fr):
    if ch == 'a' and x < 7 and (x * 3 + y * 5) % 11 == 0:
        return 'b'
    return ch


TOAD = {'a': '#d8a04a', 'b': '#9a3a2a', 'c': '#f6e4bc', 'm': '#8a5a2a', 'g': '#f0c870', 'y': '#f8f4ea', 'h': '#bfe8f0'}
skin(key='ug_breath_toad', pet='little_toad', name='숨결 두꺼비',
     desc='볼을 한껏 부풀려 숨을 참았다가 후 하고 내쉬는 사막 두꺼비입니다. 등에는 대상 깔개 같은 마름모 무늬가 앉았고, 내쉰 숨은 작은 구름 방울이 되어 한참 동안 입가에 떠 있습니다.',
     baby=derive('little_toad', 'baby', TOAD, toad_edit), adult=derive('little_toad', 'adult', TOAD, toad_edit))


def haetae_edit(x, y, ch, fr):
    if ch == 'a' and y >= 7 and (x + y) % 3 == 0:
        return 'b'
    return ch


HAETAE = {'a': '#ece4d4', 'b': '#b8aa90', 'c': '#faf6ec', 'm': '#2a7a86', 'n': '#7ef0e2', 'h': '#faf6ec', 'y': '#e8fffa', 'q': '#3a2a20'}
skin(key='ug_wall_haetae', pet='baby_haetae', name='방벽 해태',
     desc='온몸이 흰 산호석을 차곡차곡 쌓은 담장처럼 된 아기 해태입니다. 갈기는 석호 빛 돌이고, 목에 단 매듭이 빛줄기처럼 환하게 빛납니다. 누가 문 앞을 지나가면 꼭 한 번 막아서서 이름을 물어봅니다.',
     baby=derive('baby_haetae', 'baby', HAETAE, haetae_edit), adult=derive('baby_haetae', 'adult', HAETAE, haetae_edit))

MOTH = {'w': '#d8f6f2', 'l': '#5fd8cc', 'n': '#7ef0e2', 'g': '#e8fffa', 'b': '#c8eee8'}
skin(key='ug_light_silkmoth', pet='bj_silkmoth', name='빛줄기 누에나방',
     desc='고치를 빛줄기로 지은 누에에서 나온 아기 나방입니다. 날개에 가는 빛 무늬가 비치고, 더듬이 끝이 실 한 가닥처럼 환합니다. 앉은 자리마다 반짝이는 실을 조금씩 남겨 두어서, 어디를 다녀갔는지 금방 알 수 있습니다.',
     baby=derive('bj_silkmoth', 'baby', MOTH), adult=derive('bj_silkmoth', 'adult', MOTH))


def hare_edit(x, y, ch, fr):
    if ch == 'a' and y >= 7 and (x + y * 2) % 5 == 0:
        return 'b'
    return ch


HARE = {'a': '#d8b07a', 'b': '#c0844e', 'x': '#9a3a2a', 'c': '#f6ead0', 'n': '#8a4a30', 'p': '#f0b8a0'}
skin(key='ug_sand_hare', pet='hare', name='모래 산토끼',
     desc='붉은바람벌 모래 언덕에서 내려온 산토끼입니다. 털빛이 바람에 쓸린 모래 같고, 등에는 모래물결 같은 줄이 앉았습니다. 귀 끝만 붉은 모래에 물든 것처럼 붉어서, 모래밭에 엎드리면 귀만 보입니다.',
     baby=derive('hare', 'baby', HARE, hare_edit), adult=derive('hare', 'adult', HARE, hare_edit))


def jar_edit(x, y, ch, fr):
    if ch == 'a' and (x + y * 2) % 5 == 0 and y >= 5:
        return 'w'
    return ch


JAR = {'a': '#2a7a86', 'b': '#1c5860', 'c': '#3fb0b0', 'l': '#d8a84a', 'm': '#9a7230', 'y': '#f2c860', 'e': '#ffd070', 'w': '#e6dcc4'}
skin(key='cx_gold_jar', pet='cracked_jar', name='금줄 갈무리 단지',
     desc='갈무리 터 보관실 선반 맨 끝에 있던 단지에 깃든 정령입니다. 금 간 자리를 금줄로 이어 붙여서, 깨졌던 곳이 오히려 가장 반짝입니다. 숨을 쉴 때마다 놋쇠 뚜껑이 들썩들썩 들렸다 내려앉습니다.',
     baby=derive('cracked_jar', 'baby', JAR, jar_edit), adult=derive('cracked_jar', 'adult', JAR, jar_edit))
