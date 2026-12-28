import os, importlib.util

SKINS = []

_ART = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..', 'tools', 'pet_art'))
_spec = importlib.util.spec_from_file_location('pet_data', os.path.join(_ART, 'data.py'))
_d = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_d)
BASE = {p['id']: p for p in _d.PETS}

ACC = {
    'lotus': (['.L.L.', 'LLYLL', '.LLL.'], {'L': '#f4a0c0', 'Y': '#f6d860'}),
    'flower': (['.F.', 'FYF', '.F.'], {'F': '#e8505a', 'Y': '#f6d860'}),
    'tea': (['..G', '.GG', 'GG.'], {'G': '#4aa04a'}),
    'sprout': (['G.G', '.G.'], {'G': '#6ac04a'}),
    'gem': (['.B.', 'BWB', '.B.'], {'B': '#2a5ad0', 'W': '#cfe2ff'}),
    'crown': (['Y.Y.Y', 'YYYYY'], {'Y': '#f0c840'}),
    'star': (['.S.', 'SSS', '.S.'], {'S': '#f6d860'}),
    'drop': (['.U.', 'UWU', '.U.'], {'U': '#5ab0e8', 'W': '#e0f4ff'}),
    'palm': (['G.G.G', '.GGG.', '..T..'], {'G': '#4aa04a', 'T': '#8a5a32'}),
    'bell': (['.Y.', 'YYY', 'YOY'], {'Y': '#f0c840', 'O': '#a87a20'}),
    'ember': (['.E.', 'EYE'], {'E': '#f08a30', 'Y': '#ffe070'}),
    'cloud': (['.CC.', 'CCCC'], {'C': '#f4f6fb'}),
    'shell': (['.H.', 'HWH'], {'H': '#f4b8a8', 'W': '#fff0e8'}),
    'moon': (['.MM', 'M..', '.MM'], {'M': '#f6e8a0'}),
}

def _norm(s):
    r = [l.rstrip() for l in s.strip('\n').split('\n')]
    W = max(len(x) for x in r)
    return [x.ljust(W, '.') for x in r]

def _frames(form):
    idle = _norm(form['idle'])
    if 'step' in form:
        step = _norm(form['step'])
    else:
        tail = _norm(form['step_tail'])
        step = idle[:len(idle) - len(tail)] + tail
    W = max(max(len(x) for x in idle), max(len(x) for x in step))
    out = {'idle': [x.ljust(W, '.') for x in idle], 'step': [x.ljust(W, '.') for x in step], 'sleep': _norm(form['sleep'])}
    if 'blink' in form: out['blink'] = _norm(form['blink'])
    return out

def _hit(mode, x, y, g, on):
    H, W = len(g), len(g[0])
    def inn(xx, yy): return 0 <= xx < W and 0 <= yy < H and g[yy][xx] in on
    interior = all(inn(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    if mode == 'spots': return interior and y % 2 == 0 and (x + (y // 2) * 2) % 4 == 1
    if mode == 'bigspots': return interior and x % 5 in (1, 2) and y % 4 in (1, 2)
    if mode == 'stripe': return interior and x % 3 == 0
    if mode == 'hstripe': return interior and y % 3 == 1
    if mode == 'diag': return interior and (x + y) % 4 == 0
    if mode == 'patch': return ((x // 3) + (y // 2)) % 3 == 0 and (x + y) % 5 != 0
    if mode == 'check': return ((x // 2) + (y // 2)) % 2 == 0
    if mode == 'edge':
        return any(not (0 <= x + dx < W and 0 <= y + dy < H) or g[y + dy][x + dx] == '.' for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    if mode.startswith('bottom'): return y >= H - int(mode[6:])
    if mode.startswith('top'):
        n = int(mode[3:]); col = [yy for yy in range(H) if g[yy][x] in on]
        return y in col[:n]
    if mode in ('half', 'halfr'):
        xs = [xx for row in g for xx, ch in enumerate(row) if ch != '.']
        mid = (min(xs) + max(xs)) / 2
        return x < mid if mode == 'half' else x > mid
    raise SystemExit(mode)

def _apply_ops(rows, ops):
    g = [list(r) for r in rows]
    for on, new, mode in ops:
        src = [r[:] for r in g]
        for y in range(len(g)):
            for x in range(len(g[0])):
                if src[y][x] in on and _hit(mode, x, y, src, on):
                    g[y][x] = new
    return [''.join(r) for r in g]

def _bbox(rows):
    xs = [x for r in rows for x, ch in enumerate(r) if ch != '.']
    return min(xs), max(xs)

def _eye_x(rows, chars):
    xs = [x for r in rows for x, ch in enumerate(r) if ch in chars]
    return sum(xs) / len(xs) if xs else None

def _place(rows, art, cx):
    aw, ah = len(art[0]), len(art)
    W = len(rows[0])
    x0 = int(round(cx - (aw - 1) / 2))
    x0 = max(0, min(W - aw, x0))
    tops = []
    for x in range(x0, x0 + aw):
        col = [y for y in range(len(rows)) if rows[y][x] != '.']
        if col: tops.append(col[0])
    top = min(tops) if tops else len(rows)
    y0 = top - ah + 1
    g = [list(r) for r in rows]
    if y0 < 0:
        g = [['.'] * W for _ in range(-y0)] + g; y0 = 0
    for j, ar in enumerate(art):
        for i, ch in enumerate(ar):
            if ch != '.': g[y0 + j][x0 + i] = ch
    return [''.join(r) for r in g], ah

def _make(form, pal, ops, acc, eyes):
    fr = _frames(form)
    out = {}
    for k, v in fr.items(): out[k] = _apply_ops(v, ops)
    p = dict(form['pal']); p.update(pal)
    if acc:
        art, apal = ACC[acc]; p.update(apal)
        ex = _eye_x(out['idle'], eyes)
        if ex is None: ex = sum(_bbox(out['idle'])) / 2
        right = _bbox(out['idle'])[1]
        off = right - ex
        new = {}
        for k in ('idle', 'step', 'blink'):
            if k in out: new[k], _ = _place(out[k], art, ex)
        H = max(len(new['idle']), len(new['step']))
        for k in ('idle', 'step', 'blink'):
            if k in new and len(new[k]) < H:
                new[k] = [('.' * len(new[k][0]))] * (H - len(new[k])) + new[k]
        sx = _eye_x(out['sleep'], 'k')
        if sx is None: sx = _bbox(out['sleep'])[1] - off
        new['sleep'], _ = _place(out['sleep'], art, sx)
        out.update(new)
    res = {'pal': p}
    for key in ('lid', 'line', 'eyes', 'noline'):
        if key in form: res[key] = form[key]
    for k, v in out.items(): res[k] = '\n' + '\n'.join(v)
    return res

def S(key, pet, name, desc, how, pal=None, ops=(), acc=None, bpal=None, apal=None):
    b = BASE[pet]
    eyes = b['baby'].get('eyes', 'ei')
    pal = pal or {}
    SKINS.append(dict(key=key, pet=pet, name=name, desc=desc, how=how,
        baby=_make(b['baby'], {**pal, **(bpal or {})}, ops, acc, eyes),
        adult=_make(b['adult'], {**pal, **(apal or {})}, ops, acc, b['adult'].get('eyes', 'ei'))))

DARK_EYE = {'e': '#f2c94c', 'i': '#ffffff'}

S('ah_lotus_baektaek', 'baby_baektaek', '연잎 갈기 백택',
  '물레터 저수지에 핀 연꽃 밭을 지나오며 갈기가 연분홍으로 물든 백택입니다. 머리에 꽂힌 연꽃 한 송이는 아무리 뛰어도 떨어지지 않습니다.',
  'title:6.0 본편 14장을 마친 칭호', pal={'m': '#f4b0c8', 'c': '#f0d0dc', 'g': '#fff0f6'}, acc='lotus')
S('ah_perahera_lion', 'bj_bukcheong_lion', '등불 행렬 북청사자',
  '두 세계 사람이 함께 여는 물레터 등불 행렬에서 앞장서는 쪽빛 사자입니다. 갈기 사이사이 금실이 줄줄이 박혀 걸을 때마다 반짝입니다.',
  'tally:물레터 나눔 잔칫상 함께하기 10번', pal={'m': '#3a5ab8', 'n': '#2a3e8a', 'X': '#f0c840'}, ops=[('m', 'X', 'hstripe')])
S('ah_moonstone_bear', 'ug_lantern_bear', '달돌 반달곰',
  '옛 저수지 돌계단 앞에 놓인 반달 모양 문지방돌을 닮은 곰입니다. 털은 젖은 돌처럼 푸르스름하고, 가슴 반달무늬는 달빛처럼 희게 빛납니다.',
  'ug:6.0 무용담 교환', pal={'n': '#566078', 'm': '#eef2ff', 'd': '#3a4258'})
S('ah_sand_snowman', 'nm_snow_baby', '모래 눈사람',
  '재받이 담에 눈 대신 쌓인 고운 모래를 굴려 만든 눈사람입니다. 바람이 불면 몸에서 모래가 사르르 흘러내려 늘 조금씩 작아졌다가, 밤사이 다시 통통해집니다.',
  'tally:재받이 담 탐색 200번', pal={'a': '#f0dcae', 'b': '#c8a872', 'w': '#fff4d8', 'r': '#2a9a8a', 'R': '#1a6a60'}, acc='palm')
S('ah_cinnamon_puppy', 'nureong_puppy', '계피빛 강아지',
  '계피 껍질처럼 붉은 갈색 털을 가진 강아지입니다. 몸에서 늘 달큰한 향이 나서, 누렁 강아지를 데리고 있는 사람이면 누구나 이 모습으로 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#b8683a', 'b': '#8a4422', 'c': '#f0c8a0', 'd': '#3a8a4a', 'y': '#f0c840'})

S('ah_sapphire_wolf', 'bj_rose_wolf', '청옥 늑대',
  '저수지 바닥에서 나는 푸른 돌의 빛이 털에 옮아 붙은 늑대입니다. 이마에 박힌 작은 청옥은 물가에 서면 물빛과 똑같이 일렁입니다.',
  'craft:11단계 법구 공예 장신구를 처음 만들기', pal={'a': '#a8c0ec', 'b': '#6a88c8', 'c': '#eef4ff', 'r': '#4a6ad8'}, acc='gem')
S('ah_ninewater_tadpole', 'ug_ink_tadpole', '갈래물 올챙이',
  '아홉 갈래 물길을 하나씩 다 헤엄쳐 본 올챙이입니다. 몸에 물방울 무늬가 점점이 앉아 있어, 물속에서는 어디까지가 몸이고 어디부터 물인지 모릅니다.',
  'tally:아홉물굽이 낚시터 낚시 300번', pal={'a': '#2a6a7a', 'h': '#3a8a9a', 't': '#18404a', 'X': '#9ae0ec'}, ops=[('a', 'X', 'spots')])
S('ah_batik_cat', 'spotted_cat', '납염 무늬 고양이',
  '밀랍으로 그림을 그린 뒤 물들인 천처럼, 몸에 가는 빗금 무늬가 촘촘히 박힌 고양이입니다. 얼룩 고양이를 데리고 있는 사람이면 누구나 이 모습으로 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#f2e2c4', 'o': '#a84a2a', 'd': '#2a3a6a', 'X': '#d8b888'}, ops=[('a', 'X', 'diag')])
S('ah_dusk_cheese', 'cheese_cat', '저녁놀 줄고양이',
  '해 멈춘 아랫마을의 끝나지 않는 저녁놀을 너무 오래 쬐어 털이 산호빛이 된 고양이입니다. 그림자가 같은 자리에 머무는 마을이라 낮잠 자리를 옮길 필요가 없었습니다.',
  'tally:해 멈춘 아랫마을 땅거미 탐색 100번', pal={'a': '#f08a6a', 'o': '#c0506a', 'c': '#ffe4d0'})

S('ah_blue_mandarin', 'bj_mandarin_duck', '물빛 원앙',
  '물레터 물바퀴가 튀기는 물보라 속에서 자란 원앙입니다. 초록이던 깃이 물빛 파랑으로, 주홍 깃은 노랗게 바래 마치 물에 비친 원앙 같습니다.',
  'quest:6.0 보조 퀘스트(물레터)', pal={'g': '#3a8ad8', 'm': '#2a5a9a', 'r': '#f0d040', 'v': '#4ac0c0'})
S('ah_goldline_penguin', 'ug_go_penguin', '금줄 바둑 펭귄',
  '배의 바둑판 줄이 금실로 바뀐 펭귄입니다. 겉옷은 밤하늘 같은 보랏빛이라, 금줄 위에 바둑돌을 올리면 별자리처럼 보입니다.',
  'ug:6.0 무용담 교환', pal={'n': '#3e2e66', 'l': '#e8c060'})
S('ah_tea_sparrow', 'sparrow', '찻잎 참새',
  '물레터 둑 비탈의 차밭에서 찻잎을 물어 나르던 참새입니다. 깃이 어린 찻잎 빛으로 물들었고, 머리에는 늘 갓 딴 잎 하나가 꽂혀 있습니다. 참새를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#5a7a3a', 'b': '#8ab05a', 'd': '#3a4a22'}, acc='tea')
S('ah_white_magpie', 'magpie', '흰 까치',
  '쌍둥이섬 하늘에만 드물게 내려앉는다는 하얀 까치입니다. 검어야 할 깃이 모두 눈처럼 희고, 날개 끝에만 옅은 하늘빛이 남아 있습니다.',
  'title:쌍둥이섬 소환작 칭호', pal={'a': '#e8e6f0', 'b': '#b8c8e8', 'w': '#ffffff', 'n': '#a8a8b8', 'h': '#c8c8d8'})

S('ah_ebony_doll', 'wooden_doll', '흑단 인형 정령',
  '식은 쇳골 폐갱의 흑단 버팀목을 깎아 만든 인형이 깨어났습니다. 검고 단단한 몸에 금박 잎사귀가 돋았고, 두 눈은 잉걸불처럼 따뜻합니다.',
  'craft:11단계 목공 가구를 처음 만들기', pal={'a': '#5a463c', 'b': '#3a2c26', 'c': '#7a6456', 'l': '#e8c050', 'm': '#a88a2a', **DARK_EYE})
S('ah_twofold_jangseung', 'little_jangseung', '겹빛 장승',
  '포갠 궁터 어귀에 선 장승입니다. 한쪽은 본토 나무 결, 다른 쪽은 건넛누리 청록 칠로 반반 칠해져 있어, 어느 쪽에서 보느냐에 따라 다른 장승처럼 보입니다.',
  'quest:6.0 보조 퀘스트(포갠 궁터)', pal={'X': '#5ab0a0', 'Z': '#2e7a70'}, ops=[('a', 'X', 'halfr'), ('b', 'Z', 'halfr')])
S('ah_moss_marten', 'bj_pink_marten', '물이끼 담비',
  '뿌리물 굽이 젖은 뿌리 사이를 쏘다니다 털에 물이끼가 내려앉은 담비입니다. 귀 옆에는 이끼 사이에서 핀 작은 붉은 꽃이 달려 있는데, 쓰다듬으면 간지러운지 몸을 비틉니다.',
  'tally:뿌리물 굽이 채집 300번', pal={'a': '#9ac88a', 't': '#6aa060', 'b': '#5a9050', 'c': '#f0f6d8', 'w': '#e0f0d0'}, acc='flower')
S('ah_coconut_squirrel', 'squirrel', '야자 다람쥐',
  '야자나무 꼭대기를 오르내리며 자란 다람쥐입니다. 털은 야자 껍질처럼 짙은 갈색이고, 머리 위 야자잎은 어디서 주워 왔는지 아무도 모릅니다. 다람쥐를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#7a5234', 'f': '#a07048', 't': '#d8b088', 'c': '#f4ead8', 'b': '#4a3020'}, acc='palm')
S('ah_mocha_rabbit', 'white_rabbit', '모카 점박이 토끼',
  '흰 털에 우유 탄 커피 같은 점이 군데군데 찍힌 토끼입니다. 점 개수가 날마다 달라 보인다는 사람이 있지만, 토끼는 가만히 있었을 뿐입니다. 흰 토끼를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'X': '#c8a07a'}, ops=[('a', 'X', 'patch')])

S('ah_bronze_helm', 'empty_helm', '청동 투구 정령',
  '포갠 궁터 무너진 겹 벽 아래에서 나온 옛 청동 투구에 깃든 정령입니다. 투구 꼭대기의 술은 청록으로 바래 있고, 걸을 때마다 텅 빈 속이 웅 하고 울립니다.',
  'boss:6.0 깊은 판 처치 5번', pal={'a': '#c08a4a', 'b': '#8a5a2a', 'r': '#3aa0a0'})
S('ah_obsidian_horseshoe', 'bj_horseshoe_crab', '물빛 테 투구게',
  '가운뎃물 굽이의 굳어 가던 물빛을 등에 지고 나온 투구게입니다. 검은 등딱지 가장자리에만 맑은 물빛 테가 둘려 있어, 어두운 데서는 테만 둥실 떠 보입니다.',
  'tally:가운뎃물 굽이 탐색 200번', pal={'a': '#4a4a5a', 'h': '#7a7a90', 'c': '#3a3a48', 'r': '#2a2a36', 't': '#1e1e28', 'n': '#2a2a36', 'X': '#8ae8f0', **DARK_EYE}, ops=[('ahc', 'X', 'edge')])
S('ah_star_turtle', 'baby_turtle', '별등 아기 거북',
  '등딱지 칸마다 노란 별이 퍼진 무늬를 가진 아기 거북입니다. 건넛누리 마른 숲에서 이런 거북을 보면 그해 비가 넉넉하다고들 합니다. 새끼 거북을 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'s': '#3a2a1e', 'h': '#e8c860', 'r': '#22180e'})
S('ah_blue_crab', 'baby_crab', '푸른 꽃게',
  '삶기 전의 꽃게처럼 짙은 파란 등딱지를 가진 아기 게입니다. 물레터 물가 돌 틈에서 집게를 번쩍 들고 지나가는 발마다 인사를 합니다. 아기 게를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#4a7ad8', 'c': '#7aa8ec', 'b': '#2a4a9a'})

S('ah_ninewater_dragon', 'little_cheongryong', '아홉물 꼬마 용',
  '새 순환이 처음 돌던 날 아홉 갈래 물길을 한 바퀴 돌아 나온 꼬마 용입니다. 비늘이 청록으로 바뀌었고 이마에 맺힌 물방울은 말라도 금세 다시 맺힙니다.',
  'title:6.0 본편 14장을 마친 칭호', pal={'a': '#2aa0a0', 'b': '#1a7070', 'f': '#a0f0e0', 'n': '#104848'}, acc='drop')
S('ah_sunset_jelly', 'ug_vortex_jelly', '노을 해파리',
  '해 멈춘 아랫마을 물시계 못에 저녁놀이 비쳐 물든 해파리입니다. 소용돌이 무늬가 주홍과 분홍으로 감겨, 천천히 돌 때마다 하늘이 도는 것 같습니다.',
  'tally:물시계 못 낚시 200번', pal={'a': '#ffd4b8', 'b': '#f4a888', 's': '#e0607a', 't': '#f8d070', 'u': '#e08a3a'})
S('ah_ink_goldfish', 'goldfish', '먹빛 금붕어',
  '먹을 풀어 놓은 듯 온몸이 까만 금붕어입니다. 지느러미 끝만 은빛이 돌아, 어항 속에서 헤엄치면 은실이 흘러가는 것처럼 보입니다. 금붕어를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'o': '#3a3a48', 'f': '#b8bcd0', 'r': '#22222c'})
S('ah_flower_otter', 'baby_otter', '꽃 꽂은 수달',
  '물레터 물풀밭에서 노는 얼굴 흰 수달입니다. 물에서 나올 때마다 귀 옆에 꽃 한 송이를 꽂고 나오는데, 어디서 꺾어 오는지는 아무도 모릅니다. 새끼 수달을 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#6a5040', 'b': '#4a3628', 'c': '#f6eee0'}, acc='flower')

S('ah_lotuslamp_butterfly', 'gwiheo_butterfly', '연등 나비',
  '두 세계 사람이 함께 띄운 연등 불빛을 따라 날아온 나비입니다. 날개가 연등 종이처럼 분홍과 자줏빛으로 비치고, 날갯짓마다 작은 불티가 흩어집니다.',
  'ug:6.0 무용담 교환', pal={'d': '#5a2a6a', 'b': '#c060a0', 't': '#f8c0e0', 'g': '#fff0f8', 's': '#f8d0e8'})
S('ah_tea_egg_ghost', 'egg_ghost', '찻물 달걀귀신',
  '찻물에 오래 담가 둔 달걀처럼 껍데기에 갈색 실금 무늬가 번진 달걀귀신입니다. 가까이 가면 은은한 차 향이 나서, 무섭기는커녕 배가 고파집니다.',
  'tally:요리 300번', pal={'a': '#d8b088', 'b': '#9a7048', 'c': '#c09a70', 'X': '#8a5a32'}, ops=[('a', 'X', 'diag')])
S('ah_sunhalo_spirit', 'bj_moon_halo', '해무리 혼령',
  '해돋이 무렵 해 둘레에 서는 무리를 닮은 혼령입니다. 달무리 혼령과 같은 몸이지만 빛이 따뜻한 주홍이라, 곁에 있으면 손끝이 조금 데워집니다.',
  'tally:해돋이에 탐색 300번', pal={'a': '#fff4d8', 'b': '#f0d090', 'y': '#e86a3a'})
S('ah_lotuscrown_wisp', 'ug_crown_wisp', '연잎 관 넋',
  '금관 대신 연잎을 접어 쓴 꼬마 넋입니다. 저수지 둑에서 만난 아이가 씌워 준 것이라며, 잎이 시들까 봐 하루에 한 번 물에 머리를 담급니다.',
  'quest:6.0 보조 퀘스트(뿌리물 굽이)', pal={'y': '#6ac06a', 'o': '#3a8a4a', 'r': '#f0a0c0'})
S('ah_violet_fire', 'dokkaebi_fire', '보랏빛 도깨비불',
  '푸른 불 대신 보랏빛으로 타는 도깨비불입니다. 가까이 가도 하나도 뜨겁지 않고 오히려 서늘합니다. 도깨비불을 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'f': '#a06ae0', 'c': '#d0b0ff', 'w': '#f4ecff', 'd': '#6a3ab0', 's': '#e0c8ff'})
S('ah_indigo_paperdoll', 'paper_doll', '쪽빛 무늬 종이 인형',
  '쪽물 들인 무늬 종이로 다시 접은 종이 인형입니다. 몸에 바둑무늬가 들어가 있어 바람에 펄럭일 때마다 무늬가 출렁입니다. 종이 인형 혼령을 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#f4e8c8', 'r': '#2a6aa8', 'X': '#a8c4e4'}, ops=[('a', 'X', 'check')])

S('ah_blue_dokkaebi', 'little_dokkaebi', '푸른 꼬마 도깨비',
  '물빠짐 여울 물안개 속에서 놀다 살갗이 파랗게 질린 꼬마 도깨비입니다. 본인은 시원해서 좋다고 하는데, 남들은 감기 들까 봐 자꾸 이불을 덮어 줍니다.',
  'quest:6.0 보조 퀘스트(물빠짐 여울)', pal={'a': '#6a9ae0', 'b': '#3a6ab0'})
S('ah_sand_mirage', 'bj_mirage_cat', '모래 신기루 고양이',
  '재받이 담 뜨거운 모래 위에서 아른거리는 신기루 고양이입니다. 털빛이 모래와 노을 사이를 오가서, 멀리서 보면 있다가 가까이 가면 또 저만치 있습니다.',
  'tally:재받이 담 채집 200번', pal={'a': '#f4e4c4', 's': '#e0a060', 'q': '#d07a5a', 'r': '#e8c070'})
S('ah_water_hanji', 'ug_hanji_chameleon', '물빛 한지 카멜레온',
  '물에 적셨다 말린 한지처럼 몸에 물빛 얼룩이 번진 카멜레온입니다. 물레터 물바퀴 곁에 붙어 있으면 물보라와 구분이 안 됩니다.',
  'ug:6.0 무용담 교환', pal={'a': '#e0f2f6', 'b': '#9ad0dc', 'l': '#6ab0c4', 'X': '#b0dce8'}, ops=[('a', 'X', 'spots')])
S('ah_moon_tapir', 'baby_tapir', '달그림자 아기 맥',
  '꿈을 먹는다는 맥이 달빛 꿈만 골라 먹다가 털빛이 푸른 밤색이 되었습니다. 아기 맥을 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', bpal={'a': '#5a5a82', 'c': '#e4e4fa', 'd': '#3e3e60'}, apal={'a': '#3e3e5e', 'w': '#e8e8ff', 'n': '#22223a', **DARK_EYE})
S('ah_snow_raccoon', 'little_raccoon', '눈꽃 너구리',
  '털이 눈처럼 하얗게 센 너구리입니다. 눈가 검은 무늬만은 그대로라 언제나 장난꾸러기 같은 얼굴입니다. 꼬마 너구리를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#e8e4e0', 'c': '#ffffff', 't': '#c8c4c0'})

S('ah_white_samjogo', 'samjogo_chick', '흰 삼족오 새끼',
  '쌍둥이섬 하늘 끝에서 해를 마주하고 자란 하얀 삼족오입니다. 검던 깃이 모두 흰빛으로 바뀌었고, 세 발과 깃 끝만 금빛으로 남았습니다.',
  'twin:쌍둥이섬 소환작 교환', pal={'a': '#f2f0f8', 'h': '#d0cce4', 'e': '#3a2a1a', 'i': '#ffffff'})
S('ah_silver_wingwolf', 'golden_wingwolf', '은빛 날개늑대',
  '금빛 날개늑대가 달빛만 받고 자라면 이런 모습이 된다고 합니다. 날개깃은 서리 앉은 은빛이고, 밤길을 날 때는 날개 끝이 별처럼 반짝입니다.',
  'boss:6.0 깊은 판 처치 10번', pal={'a': '#d0d4e0', 'b': '#a0a6b8', 'c': '#f4f6fb', 'w': '#6a7088', 'v': '#c0c8dc', 'x': '#3a3e50', 'e': '#2a3a6a'})
S('ah_coral_afghan', 'silver_afghan', '산호빛 아프간 하운드',
  '너울끝섬 바닷바람에 긴 털을 말리다 털빛이 산호처럼 물든 하운드입니다. 달릴 때 귀털이 날개처럼 펄럭이는 것은 은빛일 때와 똑같습니다.',
  'tally:너울끝섬·물레터 뱃길 항해 20번', pal={'h': '#ffe4d0', 'a': '#f0b090', 's': '#d08060', 't': '#e09a78'})
S('ah_teal_phoenix', 'bj_phoenix', '물빛 봉황',
  '쌍둥이섬 큰 적을 처음 물리친 날, 섬 위로 날아오른 물빛 봉황입니다. 붉던 깃이 깊은 물빛으로, 꼬리 끝 다섯 빛깔은 그대로 남았습니다.',
  'twin:쌍둥이섬 소환 최종 보스 처치', pal={'a': '#3a8ad8', 'h': '#9ae0f0', 'c': '#e0f8ff', 'r': '#2a5ab0', 'b': '#1a4a8a', 'n': '#5ab0d0'})
S('ah_sun_rabbit', 'moon_rabbit', '해토끼',
  '달토끼와 짝을 이룬다는 해토끼입니다. 털이 햇살 빛으로 따뜻하고, 정수리에는 별처럼 생긴 햇빛 조각이 하나 붙어 있습니다.',
  'title:6.0 외전 칭호', pal={'a': '#fff0d0', 'c': '#f0c890', 'n': '#d07a3a'}, acc='star')
S('ah_starry_glider', 'spotted_glider', '별점 하늘다람쥐',
  '땅거미 하늘을 미끄러져 날다 몸에 별이 묻어 온 하늘다람쥐입니다. 검던 점박이 무늬는 밤하늘처럼 짙푸르게 바뀌었고, 흰 털에는 금빛 별점이 콕콕 박혔습니다.',
  'tally:땅거미에 탐색 300번', pal={'d': '#3e3e72', 'c': '#c8c8e4', 'X': '#e8c040'}, ops=[('a', 'X', 'spots')])

S('ah_obsidian_lizard', 'bj_rainbow_lizard', '흑옥 무지개 도마뱀',
  '몸이 검은 흑옥처럼 바뀌어서 등의 무지개 무늬가 더 또렷이 빛나는 도마뱀입니다. 어둠 속에서는 무지개만 떠서 기어가는 것 같습니다.',
  'ug:6.0 무용담 교환', pal={'a': '#3e3e50', 'b': '#2a2a38', 'c': '#6a6a84', **DARK_EYE})
S('ah_sapphire_bead_snake', 'ug_bead_snake', '청옥 구슬 뱀',
  '주판알 대신 저수지 바닥의 푸른 돌을 꿰어 몸이 된 꼬마 뱀입니다. 구슬마다 물빛이 달라서 천천히 기어갈 때 물결이 흐르는 것처럼 보입니다.',
  'craft:11단계 법구 공예 재료를 처음 만들기', pal={'a': '#a0c8f0', 'q': '#3a6ab0', 'o': '#c0dcf8', 'b': '#6a9ad0'})
S('ah_strawberry_frog', 'tree_frog', '딸기 독개구리',
  '빨간 몸에 까만 점이 박힌 작은 개구리입니다. 독이 있다고 겁을 주는 빛깔이지만, 이 녀석이 품은 것은 딸기 향뿐입니다. 청개구리를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#e0404a', 'b': '#a02a30', 'X': '#2a1a20'}, ops=[('a', 'X', 'spots')])
S('ah_chanterelle', 'poison_mushroom', '꾀꼬리 버섯',
  '꾀꼬리 깃처럼 노란 갓을 쓴 꼬마 버섯입니다. 독버섯이라기엔 너무 밝은 빛깔이라 다들 먹어도 되는지 묻는데, 버섯은 대답 대신 갓을 흔듭니다. 꼬마 독버섯을 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#f0c040', 'b': '#c08a20'})

S('ah_orchid_mantis', 'mantis', '난초 사마귀',
  '해 멈춘 아랫마을 난초 화분에 숨어 살던 분홍 사마귀입니다. 몸빛이 꽃잎과 똑같아서, 화분에 물을 주다가 꽃이 고개를 돌리면 그게 이 녀석입니다.',
  'tally:해 멈춘 아랫마을 채집 200번', pal={'a': '#f8d0e8', 'b': '#e8a0c8', 'c': '#fff0f8'})
S('ah_iron_ant', 'ug_ledger_ant', '식은 쇳골 일개미',
  '식은 쇳골 광맥 부스러기를 나르다 몸이 쇳빛으로 바뀐 일개미입니다. 들고 다니던 장부는 녹슨 쇠판으로 바뀌었는데, 셈은 여전히 정확합니다.',
  'tally:식은 쇳골 채굴 300번', pal={'a': '#6a6a78', 'b': '#44444e', 'c': '#c8a040', 'n': '#2a2a32'})
S('ah_yellow_ladybug', 'ladybug', '노랑 무당벌레',
  '빨간 대신 노란 등딱지를 가진 무당벌레입니다. 등에 앉은 점은 그대로라 멀리서 보면 작은 꽃술 같습니다. 무당벌레를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#f0c030', 'b': '#c09018'})
S('ah_gold_beetle', 'rhino_beetle', '금빛 장수풍뎅이',
  '등딱지가 금박을 입힌 듯 번쩍이는 장수풍뎅이입니다. 볕 아래 서면 눈이 부셔서, 다들 이 녀석이 지나갈 때는 눈을 찡그립니다. 장수풍뎅이를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#c89a3a', 'h': '#f0d070', 'n': '#5a3a10'})

S('ah_white_sangun', 'baby_sangun', '흰 산군',
  '백 년에 한 번 난다는 흰 범의 새끼입니다. 주황 털 대신 눈빛 털에 먹빛 줄무늬가 선명해서, 한 번 본 사람은 줄무늬 개수를 세다가 날이 저뭅니다.',
  'boss:6.0 깊은 판 처치 10번', pal={'a': '#f4f2ee', 'c': '#ffffff', 'd': '#3a3a4a'})
S('ah_stormcloud_dragon', 'little_hongryong', '먹구름 꼬마 용',
  '쌍둥이섬 폭풍 속에서 태어난 먹구름 빛 꼬마 용입니다. 붉던 비늘이 검푸르게 바뀌었고, 화가 나면 갈기 끝에서 보랏빛 번개가 튑니다.',
  'twin:쌍둥이섬 소환작 교환', pal={'a': '#3a3448', 'b': '#2a2434', 'f': '#a060e0', 'r': '#c080ff', 'o': '#e0c0ff', 'h': '#d0b0ff', **DARK_EYE})
S('ah_white_goat', 'bj_black_goat', '흰 산양',
  '검은 산양과 꼭 닮았지만 털이 눈처럼 흰 산양입니다. 가파른 재받이 담 벼랑을 거침없이 오르는데, 내려올 때는 겁을 먹고 누가 안아 주길 기다립니다.',
  'tally:재받이 담 토벌 200번', pal={'a': '#ece8e4', 'h': '#d4cec8', 'c': '#c0b8b0', 'f': '#8a8078', 'e': '#6a4a1a', 'i': '#ffffff'})
S('ah_rust_rhino', 'ug_chain_rhino', '녹슨 사슬 코뿔소',
  '식은 쇳골 버려진 쇠사슬을 몸에 감고 나온 코뿔소입니다. 사슬이 붉게 녹슬어 걸을 때마다 쇳가루가 조금씩 떨어지고, 쓰다듬으면 손바닥이 주황빛이 됩니다.',
  'tally:식은 쇳골 토벌 200번', pal={'a': '#c08060', 'b': '#8a5a40', 'm': '#e0b090', 'u': '#e07a3a', 'd': '#a86a4a', 'c': '#f4dcc8'})
S('ah_blossom_piglet', 'baby_boar', '꽃분홍 새끼 멧돼지',
  '물레터 꽃밭에서 뒹굴다 털이 꽃분홍으로 물든 새끼 멧돼지입니다. 귀 옆에 꽂힌 꽃은 누가 꽂아 준 것이 아니라 뒹굴다 걸린 것인데, 본인은 무척 마음에 들어 합니다. 아기 멧돼지를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#e8a0ae', 'c': '#f6ccd4', 'd': '#c87888', 'n': '#8a3a4a'}, acc='flower')
S('ah_holstein_calf', 'ox_calf', '얼룩 송아지',
  '흰 바탕에 까만 얼룩이 박힌 송아지입니다. 얼룩 모양이 하나같이 구름처럼 생겼다고 자랑하는데, 아무리 봐도 그냥 얼룩입니다. 새끼 황소를 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#f4f0ea', 'b': '#c8c0b4', 'X': '#2a2628'}, ops=[('a', 'X', 'patch')])

S('ah_ember_bulgasari', 'baby_bulgasari', '잉걸 불가사리',
  '식은 쇳골 화덕에 남은 잉걸불을 주워 먹은 불가사리입니다. 몸은 식은 무쇠처럼 검어졌지만, 등의 가시 끝마다 아직 꺼지지 않은 불씨가 깜빡입니다.',
  'tally:식은 쇳골 탐색 300번', pal={'a': '#4a4448', 'b': '#2e2a2e', 'c': '#6a5e60', 'n': '#f0a040', **DARK_EYE})
S('ah_obsidian_goat', 'onehorn_goat', '흑요 외뿔염소',
  '외뿔 팔족염소가 가운뎃물 굽이의 굳은 물빛을 밟고 지나가다 털이 흑요석처럼 검어졌습니다. 뿔만은 금빛으로 남아, 어둠 속에서 뿔만 앞장서 걸어갑니다.',
  'boss:6.0 깊은 판 처치 5번', pal={'a': '#3a3640', 'c': '#5a5460', 'h': '#e8c060', 'f': '#22202a', **DARK_EYE})
S('ah_tank_mountain_turtle', 'bj_mountain_turtle', '저수지 산거북',
  '옛 저수지 한가운데 섬처럼 떠 있던 거북입니다. 등에 이고 있던 산은 물에 잠겨 돌계단과 물빛만 남았고, 그 위에 연꽃 한 송이가 피었습니다.',
  'project:물레터 공동 사업 5단계', pal={'h': '#9ac4c8', 's': '#6a9aa4', 'd': '#4a7480', 'g': '#5ab0b0'}, acc='lotus')
S('ah_snow_mammoth', 'ug_seal_mammoth', '눈빛 매머드',
  '털이 눈처럼 희게 센 아기 매머드입니다. 긴 털 끝마다 서리가 맺혀 있어서, 몸을 털면 작은 눈보라가 입니다.',
  'ug:6.0 무용담 교환', pal={'a': '#ece8e0', 'b': '#c8c0b4', 'f': '#fff8f0'})
S('ah_white_elephant', 'baby_elephant', '흰 아기 코끼리',
  '건넛누리에서 상서로운 짐승으로 여기는 하얀 아기 코끼리입니다. 이마에 작은 청옥 하나를 달고 있는데, 물레터 사람들은 이 코끼리가 지나간 길에 꽃을 뿌려 줍니다.',
  'quest:6.0 보조 퀘스트(물레터)', pal={'a': '#ece8ec', 'b': '#c8c2cc', 'c': '#f8f4f8'}, acc='gem')
S('ah_honey_bear', 'baby_white_bear', '꿀빛 아기 곰',
  '꿀단지에 머리를 박고 놀다 털이 꿀빛으로 물든 아기 곰입니다. 흰 털이었던 시절을 본인도 기억 못 합니다. 아기 흰곰을 데리고 있는 사람이면 누구나 바꿔 줄 수 있습니다.',
  'pet', pal={'a': '#e0aa68', 'h': '#c08a48', 's': '#9a6028'})
