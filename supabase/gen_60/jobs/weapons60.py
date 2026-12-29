LEVELS = [1, 5, 10, 15, 20, 32, 42, 47, 53, 55, 60]
RANKS = [1, 5, 10, 15, 20, 25, 33, 38, 44, 50, 55]
POWER = [6, 12, 20, 28, 38, 48, 58, 66, 72, 77, 82]
SUB = {
    'base': lambda t: {'combat_damage_pct': [3, 5, 5, 10, 15, 18, 22, 24, 26, 28, 30][t]},
    'heavy': lambda t: {'presence': [6, 12, 18, 24, 30, 36, 42, 46, 50, 54, 58][t], 'incoming_damage_pct': -[1, 2, 3, 5, 7, 9, 11, 12, 13, 14, 15][t]},
    'keen': lambda t: {'crit_pct': [4, 8, 12, 16, 20, 24, 29, 32, 35, 37, 40][t]},
    'silent': lambda t: {'evasion_pct': [1.5, 3, 4.5, 6, 7.5, 9, 11, 12, 13, 14, 15][t], 'presence': -[6, 12, 18, 24, 30, 36, 42, 46, 50, 54, 58][t]},
}
TRAIT = {'melee': '근접', 'ranged': '원거리', 'magic': '술법'}
SUBTXT = {'base': '주는 피해가 오른다', 'heavy': '이목을 끌고 받는 피해를 줄인다', 'keen': '치명타가 잘 난다', 'silent': '눈에 덜 띄고 잘 피한다'}
ABBR = {'banyo': 'banyo', 'monk': 'monk', 'diviner': 'divin', 'gunner': 'gun', 'painter': 'paint'}

FORMS60 = {
    'banyo': [('곤봉', 'magic', 'base', 'smithing', '쇠테를 감고 비늘을 박아 넣은 굵은 곤봉. 삼킨 요기가 곤봉 머리에 고여 내리칠 때 함께 터진다'),
              ('쌍철퇴', 'magic', 'heavy', 'smithing', '양손에 하나씩 드는 가시 박힌 철퇴 한 쌍. 번갈아 내리찍는 소리에 요괴가 고개를 돌린다')],
    'monk': [('철장갑', 'melee', 'base', 'smithing', '손등과 손가락 마디를 쇠로 감싼 장갑. 연달아 칠수록 손이 가벼워진다'),
             ('쌍절곤', 'melee', 'keen', 'carpentry', '짧은 막대 둘을 사슬로 이은 곤. 돌릴수록 빨라져 틈을 찌른다')],
    'diviner': [('수정 구슬', 'magic', 'base', 'artifice', '들여다보면 앞일이 비치는 맑은 구슬'),
                ('엽전 꾸러미', 'magic', 'silent', 'smithing', '실에 꿴 엽전 한 꾸러미. 던져 떨어진 앞뒤로 길흉을 읽는다')],
    'gunner': [('화승총', 'ranged', 'base', 'carpentry', '불붙인 심지로 화약을 당겨 쏘는 긴 총. 여러 발을 재 두었다 한꺼번에 쏜다'),
               ('단총', 'ranged', 'keen', 'smithing', '한 손으로 드는 짧은 총. 가까이서 급소를 노린다')],
    'painter': [('큰 붓', 'magic', 'base', 'carpentry', '먹을 듬뿍 머금는 큰 붓. 휘두른 획마다 먹이 튀어 요괴 몸에 번진다'),
                ('화첩', 'magic', 'keen', 'weaving', '먹 그림을 모은 그림책. 펼치면 마르지 않은 먹이 번져 나와 틈을 파고든다')],
}

NAMES = {
    ('banyo', 0): ['무쇠', '귀비늘', '청강', '용린', '태극', '갈대 물살', '먹비', '등불 지기', '산호', '별쇠', '굳은 물빛'],
    ('banyo', 1): ['박달', '순라', '뇌문', '현무', '진산', '소용돌이', '아홉 칸', '맹약', '잔불 쇠', '방벽 판', '겹친 궁'],
    ('monk', 0): ['수련', '청동 마디', '강철 마디', '흑철', '금강', '귀허 흑철', '묵철', '등불 쇠', '화산 유리', '별쇠', '식은 쇠'],
    ('monk', 1): ['대추나무', '박달', '뇌목', '흑단', '보리수', '갈대', '먹비', '종루 들보', '대숲', '마른 줄기', '뿌리 감은'],
    ('diviner', 0): ['맑은', '거북 등', '청동 받침', '별자리', '천명', '무월', '먹 번진', '첫 관상대', '달맞이', '구름 재는', '일곱째 별'],
    ('diviner', 1): ['놋쇠', '상평', '성진', '현무', '태극', '망각', '명부', '혼천', '모음전', '반딧돌', '물시계'],
    ('gunner', 0): ['무쇠', '수향', '연발', '흑룡', '천균', '해신', '먹비', '종루', '잔불', '별쇠', '식은 쇳골'],
    ('gunner', 1): ['놋쇠', '순찰', '뇌철', '비연', '일섬', '백로', '까마귀', '새벽', '화산 유리', '비친낯', '재꽃'],
    ('painter', 0): ['족제비 털', '청솔', '성진', '묵룡', '개천', '거꾸로', '명부 먹', '등불', '고인 빛', '숨빛', '물빛'],
    ('painter', 1): ['한지', '닥나무', '운문', '흑룡', '천문', '귀허', '먹비', '맹약', '연잎', '울림', '아홉 굽이'],
}

TEMPLATE_JOB = {
    ('banyo', 0): ('artificer', 'base'), ('banyo', 1): ('artificer', 'heavy'),
    ('monk', 0): ('spearman', 'base'), ('monk', 1): ('spearman', 'keen'),
    ('diviner', 0): ('medic', 'base'), ('diviner', 1): ('medic', 'silent'),
    ('gunner', 0): ('scout', 'base'), ('gunner', 1): ('scout', 'keen'),
    ('painter', 0): ('exorcist', 'base'), ('painter', 1): ('exorcist', 'keen'),
}

CO, AB, RC, TS, TP = 'cold_ore_crumb', 'ash_bloom_dust', 'rewound_clock_stone', 'twice_written_slate', 'twin_palace_tile'
RM, FS, SW, DR = 'root_moss', 'forkwater_stone', 'still_water_shard', 'drained_silt'
MATS11 = {
    ('banyo', 0): {CO: 5, SW: 3, TP: 3, AB: 2}, ('banyo', 1): {FS: 5, CO: 3, SW: 3, TP: 2},
    ('monk', 0): {CO: 6, SW: 3, TP: 3, AB: 2}, ('monk', 1): {RM: 5, CO: 3, SW: 3, FS: 2},
    ('diviner', 0): {RC: 5, TS: 3, SW: 3, RM: 2}, ('diviner', 1): {TS: 5, RC: 3, SW: 3, DR: 2},
    ('gunner', 0): {CO: 5, RM: 3, SW: 3, FS: 2}, ('gunner', 1): {CO: 6, AB: 3, SW: 3, TP: 2},
    ('painter', 0): {RM: 5, DR: 3, SW: 3, TS: 2}, ('painter', 1): {TS: 5, AB: 3, SW: 3, RM: 2},
}
T11 = dict(location='ah_mill', difficulty=11, drop=(58, 62, 0.001, 0.004, 0.02), price_mul=1.15)


def name_of(job, k, t):
    return f'{NAMES[(job, k)][t]} {FORMS60[job][k][0]}'


def item_id(job, k, t):
    return f'w_{ABBR[job]}{t + 1}_{"ab"[k]}'


def traits(job, k, t):
    form, wt, v, field, flavor = FORMS60[job][k]
    tr = {'jobs': [job], 'power': POWER[t], 'trait': TRAIT[wt], 'weapon_type': wt}
    tr.update(SUB[v](t))
    return tr


def desc(job, k):
    form, wt, v, field, flavor = FORMS60[job][k]
    return f'{flavor}. {TRAIT[wt]} 공격을 하며 {SUBTXT[v]}.'
