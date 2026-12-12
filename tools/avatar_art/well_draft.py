TOPS = {
    'well_jacket': ('우물 탐사대 야전 상의', {'a': '#8a7a50', 'b': '#6e6040', 'c': '#d8cfa8', 'd': '#3a2a1a', 'e': '#c9a24a'}, [
        "................",
        "....xacccab.....",
        "..bxaddaaaaaby..",
        "..bxeadaeaaaby..",
        "..bxaaadaaaaby..",
        "...ddddddddedd..",
        "...xaaaadaaab...",
        "...xaaaaadaab...",
        "...ybbbbbbbby...",
    ]),
    'well_waterseller': ('물장수 수놓은 조끼', {'a': '#2a4a7a', 'b': '#1e3860', 'c': '#f2ece0', 'd': '#c03a3a', 'e': '#e0b43a'}, [
        "................",
        "....xacccab.....",
        "..cxeaaccaaebc..",
        "..cxaeaccaeabc..",
        "..cxeaaccaaebc..",
        "...dddddddddd...",
        "...xeaaccaaeb...",
        "...xaeaccaeab...",
        "...ybbbccbbby...",
    ]),
}
BOTTOMS = {
    'well_jodhpur': ('승마 바지와 긴 장화', 'boots', '#7a6a48', '#5e5038', '#2a2420', '#c9a24a'),
    'well_shalwar': ('샬와르 바지와 붉은 신', 'baggy', '#e8dcc8', '#c8baa0', '#a83a2a', '#e0b43a'),
}
ACC = {
    'well_helmet': ('헤드램프 탐사모', {'a': '#d8c89a', 'b': '#a89870', 'c': '#f6e27a', 'd': '#5a4a30'}, 3, 1, [
        ".......aaaaaaaa.......",
        ".....aaaaaaaaaaaa.....",
        "....aaaaaaccaaaaaa....",
        "...aaaaaaaccaaaaaaa...",
        "...dddddddddddddddd...",
        "bbbbbbbbbbbbbbbbbbbbbb",
    ]),
    'well_goggles': ('탐사 고글', {'a': '#5e6450', 'b': '#3e4436', 'c': '#9aaab0', 'd': '#e0eaee', 's': '#4a5040'}, 3, 14, [
        "..aaaaaaaaaaaaaaaaaa..",
        "sbaddccccccccccccccabs",
        "sbadcccccccccccccccabs",
        "sbaccccccccccccccccabs",
        "sbaccccccccccccccccabs",
        "..accccccaaaacccccca..",
        "...aaaaaa....aaaaaa...",
    ]),
    'well_fez': ('술 달린 붉은 모자', {'a': '#b02a2a', 'b': '#801c1c', 'c': '#1a1a1a'}, 9, 0, [
        "..aaaaaa.",
        ".aaaaaaac",
        ".aaaaaaac",
        ".aaaaaaa.",
        "bbbbbbbbb",
    ]),
    'well_dallah': ('놋 물주전자', {'a': '#d8a83a', 'b': '#a87a20', 'c': '#f6e0a0'}, 20, 23, [
        "..a..",
        ".aaa.",
        "acaab",
        ".aaaa",
        "aaaaa",
        ".bbb.",
    ]),
}
SETS = [('근현대 · 우물 탐사대', 'well_jacket', 'well_jodhpur', ['well_helmet', 'well_goggles'], ['야전 상의(가죽 멜빵)', '승마 바지와 긴 장화', '헤드램프 탐사모', '탐사 고글']),
        ('서아시아 · 물장수', 'well_waterseller', 'well_shalwar', ['well_fez', 'well_dallah'], ['수놓은 조끼(붉은 허리띠)', '샬와르 바지와 붉은 신', '술 달린 붉은 모자', '놋 물주전자'])]


def _w(rows, w):
    for r in rows:
        assert len(r) == w, (r, len(r), w)
    return rows


TOPS.update({
    'well_dancer': ('물길 무희 수놓은 윗옷', {'a': '#c8406a', 'b': '#a02c52', 'c': '#f6e0b0', 'd': '#e0b43a', 'e': '#f2a0b8'}, _w([
        "................",
        "....xacccab.....",
        "..exaaccccaabe..",
        "..exadaccadabe..",
        "..exaaccccaabe..",
        "...dedededede...",
        "...eeeeeeeeee...",
        "...xeeeeeeeeb...",
        "...yeeeeeeeey...",
    ], 16)),
    'well_tile_top': ('얽힘 무늬 윗옷', {'a': '#1e4a8a', 'b': '#163a6e', 'c': '#f2ece0', 'd': '#3aa8a8', 'e': '#e0b43a'}, _w([
        "................",
        "....xacccab.....",
        "..bxdadcdadaby..",
        "..bxadacadadby..",
        "..bxdadcdadaby..",
        "...eeeeeeeeeee..",
        "...xadacadadb...",
        "...xdadcdadab...",
        "...yddddddddy...",
    ], 16)),
    'well_tile_cape': ('얽힘 무늬 망토', {'a': '#3aa8a8', 'b': '#2a8080', 'c': '#f2ece0', 'd': '#1e4a8a', 'e': '#e0b43a'}, _w([
        "................",
        "..cccccccccccc..",
        ".cccccceecccccc.",
        ".xadadaeeadaday.",
        "xadadadeeadadady",
        "xdadadbbbbdadady",
        "xadadabdbbadaday",
        "xdadadbbbbdadady",
        "cccccbbbbbbccccc",
    ], 16)),
    'well_diver': ('잠수복 윗옷', {'a': '#7a8088', 'b': '#5e646c', 'c': '#c9a24a', 'd': '#a87a20', 'e': '#3a3e44'}, _w([
        "................",
        "...cccccccccc...",
        "..bcdccccccdcb..",
        "..bxaaaaaaaaby..",
        "..bxaaaaaaaaby..",
        "...eeeeceeeee...",
        "...xaaaaaaaab...",
        "...xaaaaaaaab...",
        "...ybbbbbbbby...",
    ], 16)),
    'well_royal': ('금실 장포', {'a': '#5a2a6a', 'b': '#44204f', 'c': '#e0b43a', 'd': '#f2ece0', 'e': '#b02a2a'}, _w([
        "................",
        "....xacccab.....",
        "..bxaacccaaaby..",
        "..bxacaeacaaby..",
        "..bxaacccaaaby..",
        "...cccccecccc...",
        "...xaaacaaaab...",
        "..xaaaacaaaaab..",
        "..xaaaacaaaaab..",
        "..ycccccccccccy.",
    ], 16)),
})
BOTTOMS.update({
    'well_dancer': ('물길 무희 발목 바지', 'gather', '#f2a0b8', '#d0809a', '#e0b43a', '#e0b43a'),
    'well_tile': ('얽힘 무늬 바지', 'stripe', '#1e4a8a', '#163a6e', '#2a2228', '#3aa8a8'),
    'well_diver': ('잠수복 바지와 납 장화', 'boots', '#7a8088', '#5e646c', '#3a3e44', '#c9a24a'),
    'well_royal': ('비단 너른 바지', 'wide', '#d8c8e8', '#b8a8c8', '#e0b43a', '#5a2a6a'),
})


def _helmet():
    rows = []
    for y in range(22):
        r = ''
        for x in range(22):
            d = ((x - 10.5) ** 2 + (y - 11) ** 2) ** .5
            w = ((x - 10.5) ** 2 + (y - 15) ** 2) ** .5
            if d > 11:
                r += '.'
            elif w < 5.6:
                r += '.'
            elif w < 6.8:
                r += 'c'
            elif d > 10:
                r += 'b'
            elif (x, y) in ((3, 9), (18, 9), (5, 4), (16, 4), (10, 1)):
                r += 'd'
            else:
                r += 'a'
        rows.append(r)
    return rows


MASK = [
    "....aaaaaaaaaa....",
    "..aaaaaaaaaaaaaa..",
    ".aaaaaaaaaaaaaaaa.",
    ".aaaaaaaaaaaaaaaa.",
    "aaaaaaaaaaaaaaaaaa",
    "aaaaaaaaaaaaaaaaaa",
    "aakkkkkaaaakkkkkaa",
    "aaakkkaaaaaakkkaaa",
    "aaaaaaaabbaaaaaaaa",
    ".aaaaaaaaaaaaaaaa.",
    "..aaaammmmmmaaaa..",
    "....aaaaaaaaaa....",
]


def _mask(marks):
    rows = [list(r) for r in MASK]
    for x, y, ch in marks:
        if rows[y][x] == 'a':
            rows[y][x] = ch
    return _w([''.join(r) for r in rows], 18)


def _pts(s, ch):
    return [(x, y, ch) for y, r in enumerate(s) for x, c in enumerate(r) if c == '#']


WAVE = ["", "", "..#...#...#...#...", ".#.#.#.#.#.#.#.#.#"]
SWIRL = ["", "", "......####........", ".....#....#.......", "......##..#......."]
SHINE = ["", "...##.............", "..##..............", ".##..............."]
FANG = ["", "", "", "", "", "", "", "", "", "", "....#.#....#.#....", ".....#......#....."]
CRACK = ["", "", "......#...........", ".......#..........", "......#.#.........", "..........#.......", "...........#......"]
HORN = ["#................#", ".#..............#.", "..#....####....#..", "........##........"]

ACC.update({
    'well_coinveil': ('동전 머리 장식', {'c': '#f6e0b0', 'd': '#e0b43a', 'e': '#f2a0b8'}, 3, 9, _w([
        "..dcdcdcdcdcdcdcdcdc..",
        "..d................d..",
        "..e................e..",
        "..e................e..",
        "..e................e..",
    ], 22)),
    'well_faceveil': ('입가리개 베일', {'c': '#f6e0b0', 'd': '#e0b43a', 'e': '#f2a0b8'}, 7, 19, _w([
        "dddddddddddddd",
        "eeeeeeeeeeeeee",
        ".eeeeeeeeeeee.",
        "..eeeeeeeeee..",
        "....dcdcdc....",
    ], 14)),
    'well_divehelm': ('놋 잠수 투구', {'a': '#c9a24a', 'b': '#8a6a2a', 'c': '#5a4a2a', 'd': '#f2e2a0'}, 3, 1, _w(_helmet(), 22)),
    'well_diveknife': ('잠수 칼', {'a': '#5a4630', 'b': '#c9d6e0', 'c': '#c9a24a'}, 21, 22, _w([
        "..b",
        ".b.",
        "cac",
        ".a.",
        ".a.",
    ], 3)),
    'well_turban': ('보석 터번', {'a': '#f2ece0', 'b': '#d8cfb8', 'c': '#e0b43a', 'd': '#2a8a5a', 'e': '#b02a2a'}, 3, 0, _w([
        "..........e...........",
        "........aaebaa........",
        ".....aaaababaaaaa.....",
        "...aaabaaaaaaabaaaa...",
        "..aaaaaabacdcabaaaaa..",
        ".aabaaaaaabcbaaaaabaa.",
        "aaaaabaaaaaaaaaabaaaaa",
        "bbbbbbbbbbbbbbbbbbbbbb",
    ], 22)),
    'well_jambiya': ('보석 단검', {'a': '#e0b43a', 'c': '#c03a3a'}, 13, 25, _w([
        ".cc",
        "aa.",
        "a..",
    ], 3)),
    'well_mask_water': ('물귀 탈', {'a': '#3a7aa8', 'b': '#2a5a80', 'k': '#101418', 'm': '#2a5a80', 'c': '#cfeaf2'}, 5, 11, _mask(_pts(WAVE, 'c'))),
    'well_mask_mist': ('안개 탈', {'a': '#e8e6e0', 'b': '#c8c4bc', 'k': '#2a2a30', 'm': '#9a96a0', 'c': '#a8b0c0'}, 5, 11, _mask(_pts(SWIRL, 'c'))),
    'well_mask_mirror': ('거울 탈', {'a': '#a8b4bc', 'b': '#7a868e', 'k': '#1a1e24', 'm': '#5a6670', 'c': '#f2f6f8'}, 5, 11, _mask(_pts(SHINE, 'c'))),
    'well_mask_venom': ('독기 탈', {'a': '#4a8a3a', 'b': '#2e6226', 'k': '#141c10', 'm': '#1e2a18', 'c': '#f2ece0'}, 5, 11, _mask(_pts(FANG, 'c'))),
    'well_mask_stone': ('바위 탈', {'a': '#8a8478', 'b': '#6a6458', 'k': '#1c1a18', 'm': '#4a4640', 'c': '#3a3630'}, 5, 11, _mask(_pts(CRACK, 'c'))),
    'well_mask_floor': ('바닥 탈', {'a': '#26222c', 'b': '#3a3442', 'k': '#f2c45a', 'm': '#e0b43a', 'c': '#e0b43a'}, 5, 11, _mask(_pts(HORN, 'c'))),
})

SETS = [
    {'name': '근현대 · 우물 탐사대', 'full': [['well_jacket', 'well_jodhpur', 'well_helmet'], ['well_jacket', 'well_jodhpur', 'well_goggles']],
     'items': [['top', 'well_jacket'], ['bottom', 'well_jodhpur'], ['acc', 'well_helmet'], ['acc', 'well_goggles']]},
    {'name': '서아시아 · 물장수', 'full': [['well_waterseller', 'well_shalwar', 'well_fez'], ['well_waterseller', 'well_shalwar', 'well_dallah']],
     'items': [['top', 'well_waterseller'], ['bottom', 'well_shalwar'], ['acc', 'well_fez'], ['acc', 'well_dallah']]},
    {'name': '물길 무녀 · 페르시아 무희', 'full': [['well_dancer', 'well_dancer', 'well_coinveil'], ['well_dancer', 'well_dancer', 'well_faceveil']],
     'items': [['top', 'well_dancer'], ['bottom', 'well_dancer'], ['acc', 'well_coinveil'], ['acc', 'well_faceveil']]},
    {'name': '얽힘 무늬 · 서아시아 타일', 'full': [['well_tile_top', 'well_tile', None], ['well_tile_cape', 'well_tile', None]],
     'items': [['top', 'well_tile_top'], ['top', 'well_tile_cape'], ['bottom', 'well_tile']]},
    {'name': '깊은 물빛 · 근대 잠수복', 'full': [['well_diver', 'well_diver', 'well_divehelm'], ['well_diver', 'well_diver', 'well_diveknife']],
     'items': [['top', 'well_diver'], ['bottom', 'well_diver'], ['acc', 'well_divehelm'], ['acc', 'well_diveknife']]},
    {'name': '바닥의 옷 · 서아시아 왕실 예복', 'full': [['well_royal', 'well_royal', 'well_turban'], ['well_royal', 'well_royal', 'well_jambiya']],
     'items': [['top', 'well_royal'], ['bottom', 'well_royal'], ['acc', 'well_turban'], ['acc', 'well_jambiya']]},
    {'name': '우두머리 탈 · 가면극', 'full': [],
     'items': [['acc', k] for k in ('well_mask_water', 'well_mask_mist', 'well_mask_mirror', 'well_mask_venom', 'well_mask_stone', 'well_mask_floor')]},
]

DYES = {'water': ('물빛', '#3a8ab8'), 'moss': ('이끼', '#5e7e3c'), 'ink': ('바닥 먹', '#34303c'), 'lamp': ('등불 금', '#d0a040')}
DYE_PIECES = [f'{s}:{k}' for st in SETS for s, k in st['items']]


def dye_letters(slot, pal, rows):
    if slot in ('top', 'bottom'):
        return ['a', 'b']
    got = [c for c in ('a', 'b') if c in pal]
    if got:
        return got
    cnt = {}
    for r in rows:
        for ch in r:
            if ch in pal:
                cnt[ch] = cnt.get(ch, 0) + 1
    return [max(cnt, key=cnt.get)]
