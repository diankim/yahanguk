BASE_PETS = ['baby_crow', 'baby_croc', 'little_ferret', 'dragonfly']
import importlib.util
import os

E = '#2a1a14'; I = '#ffffff'
SKINS = []


def skin(**kw):
    SKINS.append(kw)


KF = {'a': '#2a6eb0', 'h': '#4ac4e0', 'w': '#f4f0e6', 'o': '#e8863a', 'd': '#2a2420', 'n': '#e05a3a', 'e': E, 'i': I}
skin(key='wl_kingfisher', pet='baby_crow', name='두레박 물총새',
     desc='까마귀 새끼를 닮았지만 깃이 물빛인 물총새입니다. 두레박 줄에 앉아 기다리다가 우물 물에 비친 제 그림자를 보고 쏜살같이 뛰어듭니다. 길고 검은 부리 끝에는 늘 물방울이 맺혀 있습니다.',
     baby=dict(pal=KF, idle='''
.......a.a...
......aaaa...
.....aaaaaa..
....awwaiea..
....aaaaeeddd
aa..ahhaaaw..
.aahhhhaoooo.
..ahhhaoooo..
....aaoooo...
.....n.n.....''', step_tail='''
....aaoooo...
......nn.....''', sleep='''
.......a.a...
......aaaa...
.....aaaaaa..
....aaakkaddd
aa..ahhaaaw..
.aahhhhaoooo.
..aaaaoooo...'''),
     adult=dict(pal=KF, idle='''
.........aaa....
........aaaaa...
.......awwiea...
.......aaaaeeddd
......aaaaaaw...
......ahhhaoooo.
aa..aahhhhaoooo.
.aaaahhhhhaoooo.
...aaahhhaoooo..
.......aaooo....
........n..n....
.......nn.nn....''', step_tail='''
.........nn.....
........nn.n....''', sleep='''
.........aaa....
........aaaaa...
.......aaakkaddd
......aaaaaaw...
......ahhhaoooo.
aa..aahhhhaoooo.
.aaaahhhhhaoooo.
...aaaaaaaoooo..'''))

OLM = {'a': '#f2c8c0', 'b': '#d8a098', 'c': '#fbe4dc', 'r': '#e0505a', 'e': '#5a3a3a', 'i': I}
skin(key='wl_olm', pet='baby_croc', name='우물 바닥 흰 영원',
     desc='새끼 악어처럼 길쭉하지만 볕을 본 적이 없어 온몸이 젖빛 분홍인 동굴 영원입니다. 머리 양옆의 붉은 아가미 깃이 숨 쉴 때마다 하늘하늘 흔들리고, 눈이 작아 앞보다 물결로 길을 찾습니다.',
     baby=dict(pal=OLM, idle='''
...........r.r..
..........aaaaa.
bbaaaaaaaaaieaar
..aaccccccaaaaa.
...a.a....a.a...''', step_tail='''
....a.a..a.a....''', sleep='''
...........r.r..
..........aaaaa.
bbaaaaaaaaakkaar
..aacccccccaaaa.
..aaaaaaaaaaa...'''),
     adult=dict(pal=OLM, idle='''
..............r.r...
.............aaaaa..
...........aaaaieaar
bbbaaaaaaaaaaaaaaaa.
...aaaaaaaaaaaaaaar.
...accccccccccaaaa..
....aa.aa....aa.aa..''', step_tail='''
.....aa.aa..aa.aa...''', sleep='''
..............r.r...
.............aaaaa..
...........aaaakkaar
bbbaaaaaaaaaaaaaaaa.
...accccccccccaaaa..
...aaaaaaaaaaaaaaa..'''))

MK = {'a': '#d8b888', 'b': '#6a5038', 'c': '#f0e0c0', 'd': '#4a3828', 'n': '#3a2a20', 'e': '#0c0806', 'i': I, 'p': '#e8a0a0'}
skin(key='wl_meerkat', pet='little_ferret', name='물길 지킴이 미어캣',
     desc='족제비처럼 몸이 길지만 모래빛 털에 눈가가 까만 미어캣입니다. 카레즈 물길 어귀에 서서 고개를 빳빳이 들고 망을 보다가, 수상한 기척이 나면 짧게 짹 하고 알립니다.',
     baby=dict(pal=MK, idle='''
......c.....c
......aaaaaaa
......dieadie
......deeadee
......pccnccp
b.aababaacccc
bbaaaaaaaaccc
.bb.aaaaaaaa.
...bb.....bb.''', step_tail='''
....bb...bb..''', sleep='''
......c.....c
......aaaaaaa
......dkkadkk
bb....pccnccp
babababaccccc
.bbaaaaaaaaa.'''),
     adult=dict(pal=MK, idle='''
...........c.....c
...........aaaaaaa
...........dieadie
...........deeadee
...........pccnccp
b.........aacccca.
bb...aaaaaaaacccc.
.bb.abababababccc.
..bbaaaaaaaaaaaaa.
....bb.bb...bb.bb.''', step_tail='''
.....bb.bb.bb.bb..''', sleep='''
...........c.....c
...........aaaaaaa
...........dkkadkk
b..........pccnccp
bb...aaaaaaaacccc.
.bbbabababaaaaccca
..aaaaaaaaaaaaaaa.'''))


def _dragonfly():
    here = os.path.dirname(os.path.abspath(__file__))
    spec = importlib.util.spec_from_file_location('pet_data', os.path.join(here, 'data.py'))
    d = importlib.util.module_from_spec(spec); spec.loader.exec_module(d)
    return next(p for p in d.PETS if p['id'] == 'dragonfly')


def _band(rows):
    out, n = [], 0
    for r in rows.split('\n'):
        if r.strip('.') == 'a':
            r = r.replace('a', 'ab'[n % 2]); n += 1
        out.append(r)
    return '\n'.join(out)


DF = {'a': '#3a9ad8', 'b': '#1e3e6a', 'w': '#eef8fc', 'v': '#9ad8ee', 'e': E, 'i': I, 'p': '#9ae0f0'}
_base = _dragonfly()
skin(key='wl_damselfly', pet='dragonfly', name='깊은 물빛 실잠자리',
     desc='고추잠자리보다 몸이 가늘고 깊은 우물 물빛을 띤 실잠자리입니다. 바닥까지 내려갔다 온 이의 어깨에만 내려앉는다는 말이 있고, 꼬리에 감긴 푸른 마디가 등불처럼 차례로 빛납니다.',
     baby={**{k: _band(v) if isinstance(v, str) else v for k, v in _base['baby'].items()}, 'pal': DF},
     adult={**{k: _band(v) if isinstance(v, str) else v for k, v in _base['adult'].items()}, 'pal': DF})
