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
    "....aaaaaaaaaaaaaaaaaa....",
    "ssssbaddcccccccccccccabsss",
    "ssssbadccccccccccccccabsss",
    "ssssbaccccccccccccccccabss"[:26],
    "....accccccaaaacccccca....",
    ".....aaaaaa....aaaaaa.....",
], 26)


def _mir(rows):
    return [r[::-1] for r in rows]


def _mono():
    ring = [(x, 13) for x in range(16, 22)] + [(x, 20) for x in range(16, 22)] + [(14, y) for y in range(15, 19)] + [(23, y) for y in range(15, 19)] + [(15, 14), (22, 14), (15, 19), (22, 19)]
    chain = [(23, 20), (24, 21), (24, 22), (25, 23), (25, 24), (24, 25)]
    return _canvas(28, 26, [('d', ring), ('c', chain), ('e', [(16, 14), (17, 14)])])[13:]


def _patch2():
    pad = [(x, y) for x in range(5, 13) for y in range(13, 20) if (x, y) not in {(5, 13), (12, 13), (5, 19), (12, 19), (6, 19), (11, 19)}]
    up = [(13, 13), (14, 12), (15, 12), (16, 11), (17, 11), (18, 10), (19, 10), (20, 9), (21, 9), (22, 8), (23, 8), (24, 7), (25, 7)]
    left = [(2, 12), (3, 12), (4, 13)]
    return _canvas(28, 20, [('s', up + left), ('a', pad), ('c', [(6, 14), (7, 14), (6, 15)])])[7:]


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
    'well_goggles_ember': ('주홍 고글', {'a': '#2a2830', 'b': '#141218', 'c': '#e8683a', 'd': '#ffe0c8', 's': '#3a3840'}),
    'well_goggles_sky': ('하늘 고글', {'a': '#eceae4', 'b': '#bab6ae', 'c': '#7ac8e8', 'd': '#f0fbff', 's': '#8a8680'}),
    'well_goggles_peach': ('복숭아 고글', {'a': '#e88aa8', 'b': '#c0607e', 'c': '#f6bccc', 'd': '#fff2f6', 's': '#a04a66'}),
}

ACC = {k: (n, p, 3, 14, _w(GOG, 22)) for k, (n, p) in GPAL.items()}
ACC.update({
    'well_goggles_rainbow': ('물무지개 고글', {'a': '#26242c', 'b': '#141218', 'd': '#ffffff', 's': '#3a3840',
                                         'c': '#c07ae0', 'p': '#9a7ae8', 'q': '#6a9ae8', 'r': '#4ac8c8', 't': '#6ad890', 'u': '#e8d070'}, 3, 14, _w(RAIN, 22)),
    'well_goggles_black': ('검은 렌즈 고글', {'a': '#2a2830', 'b': '#141218', 'c': '#1a1a22', 'd': '#8a92a6', 's': '#3a3840'}, 3, 14, _w(GOG, 22)),
    'well_upgog_teal': ('이마 고글 · 청록', {'a': '#a87a20', 'b': '#7a5414', 'c': '#4ac8c8', 'd': '#e8ffff', 's': '#5a3a24'}, 1, 6, UP),
    'well_upgog_ember': ('이마 고글 · 주홍', {'a': '#2a2830', 'b': '#141218', 'c': '#e8683a', 'd': '#ffe0c8', 's': '#3a3840'}, 1, 6, UP),
    'well_upgog_black': ('이마 고글 · 검은 렌즈', {'a': '#2a2830', 'b': '#141218', 'c': '#1a1a22', 'd': '#8a92a6', 's': '#3a3840'}, 1, 6, UP),
    'well_monocle': ('외알 안경 · 오른눈', {'d': '#e0b43a', 'e': '#ffffff', 'c': '#c9a24a'}, 0, 13, _mono()),
    'well_monocle_l': ('외알 안경 · 왼눈', {'d': '#e0b43a', 'e': '#ffffff', 'c': '#c9a24a'}, 0, 13, _mir(_mono())),
    'well_eyepatch': ('외눈 안대 · 왼눈', {'a': '#1c1a20', 'c': '#4a4650', 's': '#2a2630'}, 0, 7, _patch2()),
    'well_eyepatch_r': ('외눈 안대 · 오른눈', {'a': '#1c1a20', 'c': '#4a4650', 's': '#2a2630'}, 0, 7, _mir(_patch2())),
    'well_masque': ('깃털 반가면', {'a': '#5a2a6a', 'd': '#e0b43a', 'g': '#3ac0a8', 'e': '#f2a0b8', 'f': '#f6e0b0'}, 0, 6, _masq()),
    'well_side_hahoe': ('옆으로 쓴 하회탈', {'a': '#f2e6c8', 'b': '#c8b48a', 'k': '#3a2a1a', 'p': '#e0806a'}, 19, 3, SIDE),
    'well_sprout': ('정수리 새싹', {'g': '#6ac04a', 'h': '#3e8a2e', 's': '#5a8a2e'}, 10, 0, _w([
        "gg...gg",
        "ghg.ghg",
        ".gg.gg.",
        "...s...",
        "...s...",
    ], 7)),
    'hw_poop': ('똥', {'a': '#2a160a', 'b': '#b0702e', 'c': '#e0a258', 'd': '#7a4418', 'y': '#f4e39a'}, 8, 0, _w([
        ".....aa....",
        "....acba...",
        "...acbyba..",
        "....abda...",
        "..acbbybda.",
        "...abbbda..",
        ".acbbbbbyda",
        "..aaaaaaaa.",
    ], 11)),
    'hw_poop_face': ('웃는 똥', {'a': '#2a160a', 'b': '#b0702e', 'c': '#e0a258', 'd': '#7a4418', 'y': '#f4e39a', 'k': '#1a0e06', 'e': '#ffffff', 'p': '#f08a8a'}, 8, 0, _w([
        ".....aa....",
        "....acba...",
        "...acbyba..",
        "....abda...",
        "..aekbbkea.",
        "...abkkba..",
        ".acpbbybpda",
        "..aaaaaaaa.",
    ], 11)),
})

SETS = [{'name': '장신구 더 · 고글', 'full': [], 'items': [['acc', k] for k in ('well_goggles', 'well_goggles_ember', 'well_goggles_sky', 'well_goggles_peach', 'well_goggles_rainbow', 'well_goggles_black', 'well_upgog_teal', 'well_upgog_ember', 'well_upgog_black')]},
        {'name': '장신구 더 · 얼굴·머리', 'full': [], 'items': [['acc', k] for k in ('well_monocle', 'well_monocle_l', 'well_eyepatch', 'well_eyepatch_r', 'well_masque', 'well_side_hahoe', 'well_sprout')]}]
