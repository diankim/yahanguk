LINES = {
    'guard': {'name': '호위·혈기', 'jobs': ['artificer', 'bloodknight'], 'tpl': 'iron', 'def': 60,
              'a': {'presence': 60, 'evasion_pct': -7}, 'b': {'damage_reduction_pct': 15},
              'field': {'a': 'smithing', 'b': 'leatherwork'}},
    'blade': {'name': '창객·암영', 'jobs': ['spearman', 'analyst'], 'tpl': 'shade', 'def': 36,
              'a': {'evasion_pct': 8}, 'b': {'damage_reduction_pct': 10},
              'field': {'a': 'leatherwork', 'b': 'weaving'}},
    'ward': {'name': '퇴마·봉인', 'jobs': ['exorcist', 'sealmaster'], 'tpl': 'robe', 'def': 32,
             'a': {'damage_reduction_pct': 10, 'presence': 30}, 'b': {'crit_pct': 6},
             'field': {'a': 'weaving', 'b': 'weaving'}},
    'mend': {'name': '의무·진법', 'jobs': ['medic', 'formation'], 'tpl': 'robe', 'def': 30,
             'a': {'damage_reduction_pct': 12}, 'b': {'healing_pct': 20},
             'field': {'a': 'weaving', 'b': 'weaving'}},
    'bow': {'name': '월궁·조련', 'jobs': ['scout', 'tamer'], 'tpl': 'light', 'def': 28,
            'a': {'evasion_pct': 12}, 'b': {'presence': -40, 'encounter_pct': -10},
            'field': {'a': 'leatherwork', 'b': 'leatherwork'}},
}
ORDER = ['guard', 'blade', 'ward', 'mend', 'bow']
LEVEL = [1, 5, 10, 15, 20, 32, 42, 47]
STEP = {
    'defense': [5.6, 9.8, 16.8, 25.2, 35, 44, 53, 60],
    'presence': [8, 16, 24, 32, 40, 48, 56, 60],
    'evasion_pct': [1.5, 3, 4.5, 6, 7.5, 9, 11, 12],
    'damage_reduction_pct': [2, 4, 6, 8, 10, 12, 14, 15],
    'healing_pct': [2, 4, 6, 8, 10, 12, 14, 15],
    'encounter_pct': [2, 4, 6, 8, 10, 12, 14, 15],
    'crit_pct': [1, 2, 3, 4, 5, 6, 7, 8],
}
NOUN = {('guard', 'a'): '비늘갑', ('guard', 'b'): '두정갑', ('blade', 'b'): '전포', ('blade', 'a'): '야행의',
        ('ward', 'a'): '법의', ('ward', 'b'): '가사', ('mend', 'a'): '학창의', ('mend', 'b'): '두루마기',
        ('bow', 'a'): '철릭', ('bow', 'b'): '사냥옷'}
SLOTS = {
    1: {('guard', 'a'): 'a1_iron', ('guard', 'b'): '+무쇠 두정갑', ('blade', 'b'): 'padded_coat', ('blade', 'a'): 'a1_shade',
        ('ward', 'a'): 'ward_robe', ('ward', 'b'): '+삼베 가사', ('mend', 'a'): 'a1_robe', ('mend', 'b'): '+무명 두루마기',
        ('bow', 'a'): 'a1_light', ('bow', 'b'): '+무명 사냥옷'},
    2: {('guard', 'a'): 'a2_iron', ('guard', 'b'): 'scale_vest', ('blade', 'b'): '+순라 전포', ('blade', 'a'): 'a2_shade',
        ('ward', 'a'): '+청동 법의', ('ward', 'b'): '+청동 가사', ('mend', 'a'): 'a2_robe', ('mend', 'b'): '+쪽빛 두루마기',
        ('bow', 'a'): 'a2_light', ('bow', 'b'): '+가죽 사냥옷'},
    3: {('guard', 'a'): 'a3_iron', ('guard', 'b'): '+청강 두정갑', ('blade', 'b'): '+청강 전포', ('blade', 'a'): 'a3_shade',
        ('ward', 'a'): 'a3_robe', ('ward', 'b'): '+성진 가사', ('mend', 'a'): 'spirit_mail', ('mend', 'b'): '+성진 두루마기',
        ('bow', 'a'): 'a3_light', ('bow', 'b'): '+매 깃 사냥옷'},
    4: {('guard', 'a'): 'a4_iron', ('guard', 'b'): '+현무 두정갑', ('blade', 'b'): '+흑룡 전포', ('blade', 'a'): 'a4_shade',
        ('ward', 'a'): 'a4_robe', ('ward', 'b'): '+현무 가사', ('mend', 'a'): '+현무 학창의', ('mend', 'b'): '+현무 두루마기',
        ('bow', 'a'): 'a4_light', ('bow', 'b'): '+비연 사냥옷'},
    5: {('guard', 'a'): 'a5_iron', ('guard', 'b'): '+진산 두정갑', ('blade', 'b'): '+일섬 전포', ('blade', 'a'): 'a5_shade',
        ('ward', 'a'): 'a5_robe', ('ward', 'b'): '+태극 가사', ('mend', 'a'): '+태을 학창의', ('mend', 'b'): '+개천 두루마기',
        ('bow', 'a'): 'a5_light', ('bow', 'b'): '+사일 사냥옷'},
    6: {('guard', 'a'): 'a6_iron', ('guard', 'b'): '+소용돌이 두정갑', ('blade', 'b'): '+무월 전포', ('blade', 'a'): 'a6_shade',
        ('ward', 'a'): 'a6_robe', ('ward', 'b'): '+귀허 가사', ('mend', 'a'): '+망각 학창의', ('mend', 'b'): '+갈대 두루마기',
        ('bow', 'a'): 'a6_light', ('bow', 'b'): '+백로 깃 사냥옷'},
    7: {('guard', 'a'): 'a7_iron', ('guard', 'b'): 'a7_iron_b', ('blade', 'b'): '+먹비 전포', ('blade', 'a'): 'a7_shade',
        ('ward', 'a'): 'a7_robe', ('ward', 'b'): '+명부 가사', ('mend', 'a'): 'a7_robe_b', ('mend', 'b'): '+한지 두루마기',
        ('bow', 'a'): 'a7_light', ('bow', 'b'): '+까마귀 깃 사냥옷'},
    8: {('guard', 'a'): 'a8_iron', ('guard', 'b'): 'a8_brig', ('blade', 'b'): '+여명 전포', ('blade', 'a'): 'a8_shade',
        ('ward', 'a'): 'a8_robe', ('ward', 'b'): '+일곱 자리 가사', ('mend', 'a'): 'a8_star', ('mend', 'b'): '+등불 두루마기',
        ('bow', 'a'): 'a8_light', ('bow', 'b'): '+멈춘 화살 사냥옷'},
}
MZ = {
    7: {'guard': '+명석 서린 비늘갑', 'blade': 'a_mz_shade', 'ward': 'a_mz_robe', 'mend': '+명초 서린 학창의', 'bow': '+명목 서린 철릭'},
    8: {'guard': 'a_mzl_vit', 'blade': '+등불 서린 명목 전포', 'ward': 'a_mzl_will', 'mend': '+등불 서린 명초 학창의', 'bow': 'a_mzl_agi'},
}
MZ_FX = {7: {'mz_soil_pct': 10}, 8: {'mz_soil_pct': 20}}
MZ_DEF = 1.03
SUBTXT = {
    'presence': lambda v: '요괴의 이목을 끈다' if v > 0 else '요괴의 눈에 덜 띈다',
    'evasion_pct': lambda v: '몸을 틀어 피하기 좋다' if v > 0 else '',
    'damage_reduction_pct': lambda v: '받는 피해를 덜어 준다',
    'healing_pct': lambda v: '회복이 잘 든다',
    'encounter_pct': lambda v: '요괴와 덜 마주친다',
    'crit_pct': lambda v: '빈틈을 노리기 좋다',
}
