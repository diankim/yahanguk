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


def turtle_edit(x, y, ch, fr):
    if ch in 'sh' and (x - y) % 4 == 0:
        return 'g'
    return ch


TURTLE = {'s': '#e0d8c4', 'h': '#faf6ea', 'r': '#a8987c', 'a': '#c8b48a', 'c': '#f2e8d0', 'g': '#7ef0e2'}
skin(key='ug_wall_turtle', pet='baby_turtle', name='방벽 거북',
     desc='등딱지가 흰 산호석 담장처럼 차곡차곡 쌓인 아기 거북입니다. 돌 틈으로 가는 빛줄기가 비스듬히 지나가서, 밤이면 등에 실 한 가닥이 켜진 것처럼 보입니다. 누가 밀어도 그 자리에서 꿈쩍하지 않는 것을 자랑으로 압니다.',
     baby=derive('baby_turtle', 'baby', TURTLE, turtle_edit), adult=derive('baby_turtle', 'adult', TURTLE, turtle_edit))


CRAB = {'a': '#f2b4a0', 'b': '#c87a68', 'c': '#7ef0e2'}
skin(key='ug_anchor_crab', pet='baby_crab', name='빛줄기 집게',
     desc='석호 모래밭에서 자란 연분홍 아기 게입니다. 두 집게발 끝이 빛줄기처럼 환하게 빛나서, 무엇이든 한번 집으면 놓지 않고 꼭 붙들고 있습니다. 놓아 달라고 하면 한참 망설이다가 살짝 풀어 줍니다.',
     baby=derive('baby_crab', 'baby', CRAB), adult=derive('baby_crab', 'adult', CRAB))

LIZARD = {'a': '#d8b070', 'b': '#a8844a', 'c': '#f6ecd0', 'r': '#c8643a', 'o': '#e0a070', 'y': '#f2d8a8', 'g': '#d8b070', 'u': '#b8804a', 'v': '#8a5a36'}
skin(key='ug_sand_lizard', pet='bj_rainbow_lizard', name='모래 도마뱀',
     desc='등줄기 무지개가 바람에 쓸린 모래 언덕 빛으로 바랜 꼬마 도마뱀입니다. 붉은 모래·흰 모래·금모래가 물결처럼 겹쳐 있어서, 모래밭에 납작 엎드리면 어디 있는지 아무도 모릅니다.',
     baby=derive('bj_rainbow_lizard', 'baby', LIZARD), adult=derive('bj_rainbow_lizard', 'adult', LIZARD))


def jar_edit(x, y, ch, fr):
    if ch == 'a' and (x + y * 2) % 5 == 0 and y >= 5:
        return 'w'
    return ch


JAR = {'a': '#2a7a86', 'b': '#1c5860', 'c': '#3fb0b0', 'l': '#d8a84a', 'm': '#9a7230', 'y': '#f2c860', 'e': '#ffd070', 'w': '#e6dcc4'}
skin(key='cx_gold_jar', pet='cracked_jar', name='금줄 갈무리 단지',
     desc='갈무리 터 보관실 선반 맨 끝에 있던 단지에 깃든 정령입니다. 금 간 자리를 금줄로 이어 붙여서, 깨졌던 곳이 오히려 가장 반짝입니다. 숨을 쉴 때마다 놋쇠 뚜껑이 들썩들썩 들렸다 내려앉습니다.',
     baby=derive('cracked_jar', 'baby', JAR, jar_edit), adult=derive('cracked_jar', 'adult', JAR, jar_edit))
