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
