TOPS = {
    'well_vest': ('마른 우물 탐사꾼 가죽 조끼', {'a': '#7a5236', 'b': '#5e3e28', 'c': '#e8dfc8', 'd': '#c8a46a', 'e': '#8a6a3a'}, [
        "................",
        "....xacccab.....",
        "..cxaaaccaaabc..",
        "..cxbaaccaabbc..",
        "..cxaaaccaaabc..",
        "...dedddddedd...",
        "...xabaccabab...",
        "...xaaaccaaab...",
        "...ybbbccbbby...",
    ]),
    'well_karez': ('카레즈 수로꾼 흙빛 겉옷', {'a': '#a8865a', 'b': '#8a6a42', 'c': '#e8dcc0', 'd': '#3a6a8a', 'e': '#6a4a2a'}, [
        "................",
        "....xacccab.....",
        "..bxaaaccaaaby..",
        "..bxaaaaaaaaby..",
        "..bxaaaaaaaaby..",
        "...dddddeddddd..",
        "...xaaaaaaaaab..",
        "..xaaaaaaaaaab..",
        "..xaaaaaaaaaab..",
        "..yeeeeeeeeeey..",
    ]),
}
BOTTOMS = {
    'well_wrap': ('무릎 감개 바지', 'wrap', '#5a5248', '#463f37', '#3a2a1e', '#c8a46a'),
    'well_karez': ('발목 묶은 너른 바지', 'gather', '#d8ccb0', '#b8aa8e', '#6a4a32', '#3a6a8a'),
}
HOOD = [
    ".......abbbbaa........",
    ".....aaabbaaaaaa......",
    "...aaaaaaaaaaaaaaaa...",
    "..aaaaaaaacdcaaaaaaa..",
    ".aaaaaaaaaacaaaaaaaaa.",
    "aaaaaaaaaaaaaaaaaaaaaa",
    "bbbbbbbbbbbbbbbbbbbbbb",
    "....................aa",
    ".....................a",
]
ACC = {
    'well_hood': ('등불 두건', {'a': '#6a5a48', 'b': '#4e4234', 'c': '#f2c45a', 'd': '#e07a2a'}, 3, 1, HOOD),
    'well_lamp': ('허리 손등잔', {'a': '#5a4630', 'b': '#3a2c20', 'c': '#f2c45a', 'd': '#fff2b0'}, 21, 24, [
        ".a.",
        "aba",
        "ccc",
        "cdc",
        "aaa",
    ]),
    'well_scarf': ('흙빛 머릿수건', {'a': '#c8b48a', 'b': '#a8946a', 'c': '#3a6a8a', 'd': '#e8dcc0'}, 3, 1, HOOD),
    'well_jar': ('물 항아리 노리개', {'a': '#b8643a', 'b': '#7a4a2a', 'c': '#3a8aaa'}, 21, 24, [
        ".bb.",
        "aaaa",
        "acca",
        "aaaa",
        ".aa.",
    ]),
}
SETS = [('마른 우물 탐사꾼', 'well_vest', 'well_wrap', ['well_hood', 'well_lamp']),
        ('카레즈 수로꾼', 'well_karez', 'well_karez', ['well_scarf', 'well_jar'])]
