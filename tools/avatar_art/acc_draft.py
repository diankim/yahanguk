def _w(rows, w):
    for r in rows:
        assert len(r) == w, (r, len(r), w)
    return rows


def _canvas(w, h, marks):
    g = [['.'] * w for _ in range(h)]
    for ch, pts in marks:
        for x, y in pts:
            g[y][x] = ch
    return [''.join(r) for r in g]


GOG = [
    "..aaaaaaaaaaaaaaaaaa..",
    "sbaddccccccccccccccabs",
    "sbadcccccccccccccccabs",
    "sbaccccccccccccccccabs",
    "sbaccccccccccccccccabs",
    "..accccccaaaacccccca..",
    "...aaaaaa....aaaaaa...",
]
RAIN = [r.replace('c', l) if i else r for i, (r, l) in enumerate(zip(GOG, 'cpqrtuu'))]

UP = _w([
    "......aaaaaa....aaaaaa....",
    "ssssbadcccabaabadcccabssss",
    "ssssbaccccabaabaccccabssss",
    "......aaaaaa....aaaaaa....",
], 26)


def _patch():
    strap = [(2 + i, 13 - i // 4) for i in range(0)]
    up = [(12, 14), (13, 13), (14, 13), (15, 12), (16, 12), (17, 11), (18, 11), (19, 10), (20, 10), (21, 9), (22, 9), (23, 8), (24, 8), (25, 7)]
    left = [(2, 13), (3, 13), (4, 14), (5, 14)]
    pad = [(x, y) for x in range(6, 12) for y in range(14, 19) if not ((x in (6, 11)) and y in (14, 18))]
    hi = [(7, 15)]
    return _canvas(28, 20, [('s', up + left), ('a', pad), ('c', hi)])[7:]


def _masq():
    band = [(x, y) for y in range(14, 20) for x in range(4, 24)]
    keep = []
    for x, y in band:
        hole = (7 <= x <= 11 and 16 <= y <= 18) or (16 <= x <= 20 and 16 <= y <= 18)
        edge_cut = (y == 14 and (x < 6 or x > 21)) or (y == 19 and (x < 7 or x > 20 or 12 <= x <= 15))
        if not hole and not edge_cut:
            keep.append((x, y))
    trim = [(x, y) for x, y in keep if y == 14 or (y == 19) or (x, y) in {(6, 15), (21, 15)}]
    ring = [(x, 15) for x in range(7, 12)] + [(x, 15) for x in range(16, 21)]
    gem = [(13, 15), (14, 15)]
    plume = [(23, 13), (24, 12), (24, 11), (25, 10), (25, 9), (26, 8), (26, 7), (25, 6)]
    plume2 = [(22, 12), (23, 11), (23, 10), (24, 9), (24, 8), (25, 7), (24, 6)]
    body = [p for p in keep if p not in trim and p not in ring and p not in gem]
    return _canvas(28, 20, [('a', body), ('d', trim + ring), ('g', gem), ('e', plume), ('f', plume2)])[6:]


SIDE = _w([
    "..bbbb..",
    ".baaaab.",
    "baaaaaab",
    "bkaaaakb",
    "akkaakka",
    "aaaaaaaa",
    "bpaaaapb",
    ".bakkab.",
    "..bbbb..",
], 8)
FOX = _w([
    "b......b",
    "bb....bb",
    "baaaaaab",
    "aaaaaaaa",
    "appaappa",
    "aaaaaaaa",
    ".aaaaaa.",
    "..aka...",
    "...a....",
], 8)

GPAL = {
    'well_goggles_brass': ('놋 고글', {'a': '#a87a20', 'b': '#7a5414', 'c': '#f2c45a', 'd': '#fff4c8', 's': '#5a3a10'}),
    'well_goggles_sky': ('하늘 고글', {'a': '#eceae4', 'b': '#bab6ae', 'c': '#7ac8e8', 'd': '#f0fbff', 's': '#8a8680'}),
    'well_goggles_peach': ('복숭아 고글', {'a': '#e88aa8', 'b': '#c0607e', 'c': '#f6bccc', 'd': '#fff2f6', 's': '#a04a66'}),
}

ACC = {k: (n, p, 3, 14, _w(GOG, 22)) for k, (n, p) in GPAL.items()}
ACC.update({
    'well_goggles_rainbow': ('물무지개 고글', {'a': '#26242c', 'b': '#141218', 'd': '#ffffff', 's': '#3a3840',
                                         'c': '#c07ae0', 'p': '#9a7ae8', 'q': '#6a9ae8', 'r': '#4ac8c8', 't': '#6ad890', 'u': '#e8d070'}, 3, 14, _w(RAIN, 22)),
    'well_upgog_teal': ('이마 고글 · 청록', {'a': '#a87a20', 'b': '#7a5414', 'c': '#4ac8c8', 'd': '#e8ffff', 's': '#5a3a24'}, 1, 8, UP),
    'well_upgog_ember': ('이마 고글 · 주홍', {'a': '#2a2830', 'b': '#141218', 'c': '#e8683a', 'd': '#ffe0c8', 's': '#3a3840'}, 1, 8, UP),
    'well_monocle': ('외알 안경', {'d': '#e0b43a', 'e': '#ffffff'}, 15, 14, _w([
        ".ddddd..",
        "de....d.",
        "d.....d.",
        "d.....d.",
        "d.....d.",
        ".ddddd..",
        "......d.",
        ".......d",
        ".......d",
        "......d.",
    ], 8)),
    'well_eyepatch': ('외눈 안대', {'a': '#1c1a20', 'c': '#4a4650', 's': '#2a2630'}, 0, 7, _patch()),
    'well_masque': ('깃털 반가면', {'a': '#5a2a6a', 'd': '#e0b43a', 'g': '#3ac0a8', 'e': '#f2a0b8', 'f': '#f6e0b0'}, 0, 6, _masq()),
    'well_side_hahoe': ('옆으로 쓴 하회탈', {'a': '#f2e6c8', 'b': '#c8b48a', 'k': '#3a2a1a', 'p': '#e0806a'}, 19, 3, SIDE),
    'well_side_fox': ('옆으로 쓴 여우탈', {'a': '#f6f2ea', 'b': '#c03a3a', 'k': '#1c1a18', 'p': '#c03a3a'}, 19, 3, FOX),
    'well_sprout': ('정수리 새싹', {'g': '#6ac04a', 'h': '#3e8a2e', 's': '#5a8a2e'}, 10, 0, _w([
        "gg...gg",
        "ghg.ghg",
        ".gg.gg.",
        "...s...",
        "...s...",
    ], 7)),
})

SETS = [{'name': '장신구 더 · 고글', 'full': [], 'items': [['acc', k] for k in ('well_goggles', 'well_goggles_brass', 'well_goggles_sky', 'well_goggles_peach', 'well_goggles_rainbow', 'well_upgog_teal', 'well_upgog_ember')]},
        {'name': '장신구 더 · 얼굴·머리', 'full': [], 'items': [['acc', k] for k in ('well_monocle', 'well_eyepatch', 'well_masque', 'well_side_hahoe', 'well_side_fox', 'well_sprout')]}]
