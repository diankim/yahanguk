TERR = 'isle'
REALM = 'isle'
LV = 55
PROJECT = 'c:isle'

KIND = {'비금': 'bird', '갑각': 'shell', '영귀': 'ghost', '독충': 'venom', '목령': 'wood', '은형': 'shadow', '수귀': 'water',
        '군충': 'swarm', '금주': 'ward', '경요': 'mirror', '파봉': 'breaker', '천상': 'sky', '거괴': 'giant'}
PHASE = {'해돋이': 'dawn', '한낮': 'noon', '땅거미': 'dusk', '삼경': 'night'}
WEATHER = {'청명': 'clear', '담운': 'cloudy', '장우': 'rain', '농무': 'fog', '삭풍': 'wind'}

DOMAIN = {'name': '쌍둥이섬', 'realm': REALM, 'no_shadow': True, 'open_quest': 'nrq_15', 'gap': 78, 'mon_cap': 55, 'rare': 'isle_ridge_scale', 'color': '#5d7f86',
          'regions': {'isle_flat': 'isle:1:4', 'isle_coral': 'isle:3:9', 'isle_gaet': 'isle:3:9', 'isle_peak': 'isle:4:14'}}
CLIMATE = {'청명': 30, '담운': 25, '장우': 15, '농무': 15, '삭풍': 15}

REGIONS = [
    dict(id='isle_mulcham', name='물참 나루', zone=1, safe=True, weak=True, x=0, y=0, theme='water', type='river_port'),
    dict(id='isle_pine', name='맏섬 솔둔덕', zone=1, safe=False, x=0, y=0, theme='wild', type='coast'),
    dict(id='isle_flat', name='잇갯벌', zone=2, safe=False, x=0, y=0, theme='water', type='coast'),
    dict(id='isle_gaet', name='갯마당 나루', zone=3, safe=True, weak=True, x=0, y=0, theme='water', type='river_port'),
    dict(id='isle_coral', name='아우섬 산호그늘', zone=3, safe=False, x=0, y=0, theme='water', type='coast'),
    dict(id='isle_peak', name='짝봉우리', zone=4, safe=False, x=0, y=0, theme='mountain', type='mountain_pass'),
]
GATES = [dict(a='nine_lighthouse', b='isle_mulcham', stage=0, fare=2), dict(a='pd_city', b='isle_gaet', stage=3, fare=2)]

ZONES = [
    dict(n=1, region='isle_pine', grade=1, cap=5, stage=0, enter=0, sync=6),
    dict(n=2, region='isle_flat', grade=5, cap=10, stage=1, enter=4, sync=10),
    dict(n=3, region='isle_coral', grade=10, cap=15, stage=3, enter=9, sync=15),
    dict(n=4, region='isle_peak', grade=15, cap=20, stage=4, enter=14, sync=None),
]

SKILL = {
    'max': 20, 'step_base': 150, 'step_k': 50,
    'gain': {'combat': {'normal': 10, 'elite': 25, 'guardian': 60}, 'gather': 4, 'explore': 3, 'fish': 4, 'expedition_div': 3,
             'link': [60, 90, 130], 'final': 250, 'share_base': 0.5, 'project_per_k': 6},
    'power': {'combat_damage_pct': 1.0, 'incoming_damage_pct': -0.8},
    'gap': {'incoming_damage_pct': 4, 'combat_damage_pct': -3, 'cap_in': 40, 'cap_out': 30},
}

JOBS = {
    'guide': {'name': '길잡이', 'each': {'isle_find_pct': 20}, 'coop': dict(id='isle_trace', name='물골 짚기', target='all', effect={'isle_tell_s': 3}, cost=10, cd=30,
              desc='다음 수법 낌새를 3초 일찍 띄웁니다(모두).')},
    'warder': {'name': '결계꾼', 'each': {'isle_mech_dmg_pct': -4}, 'coop': dict(id='isle_pairguard', name='짝 막이', target='self', effect={'isle_pair_solo': True}, cost=15, cd=40,
               desc='짝 낙인 한 쌍을 혼자 받아 냅니다(짝이 쓰러졌을 때 — 섬지기 판에서만).')},
    'herbal': {'name': '약방꾼', 'each': {'isle_bad_time_pct': -8}, 'coop': dict(id='isle_poultice', name='갯풀 찜질', target='ally', effect={'isle_cure': 1}, cost=12, cd=20,
               desc='섬 흉한 상태(젖음·어긋남) 하나를 풉니다.')},
    'carpenter': {'name': '목수', 'each': {'isle_project_pct': 3}, 'coop': dict(id='isle_stake', name='말뚝 박기', target='all', effect={'isle_high_add': 2}, cost=15, cd=60,
                  desc='다음 물때 걸음에서 높은 데 자리를 둘 더 만듭니다.')},
}
JOB_MAX = 5
HABIT = 0.5

CHAIN = {'p': 0.6, 'gap_s': 60, 'rest_min': 30, 'max_open': 2, 'roll_p': 0.02, 'party_once': True,
         'gather_s': 300, 'limit_min': 10, 'notice_recent_min': 30}

FIGHTS = {
    'isle_crow': dict(name='솔둔덕 늙은 갯가마귀', zone=1, link=1, mech=['brand']),
    'isle_lichen': dict(name='돌담 뒤 이끼 장승', zone=1, link=1, mech=['brand']),
    'isle_resin': dict(name='짝솔 밑동 송진귀', zone=1, link=2, mech=['brand', 'grip'], last=True),
    'isle_crab': dict(name='물골 왕집게', zone=2, link=1, mech=['tide']),
    'isle_mistman': dict(name='안개 속 장꾼귀', zone=2, link=1, mech=['tide']),
    'isle_barnacle': dict(name='열두 말뚝 따개비 어미', zone=2, link=2, mech=['tide', 'ink'], last=True),
    'isle_scale': dict(name='막힌 틈 비늘 경요', zone=3, link=1, mech=['grip']),
    'isle_rainghost': dict(name='빗속 산호 물귀', zone=3, link=1, mech=['grip']),
    'isle_whitescale': dict(name='샘 막는 흰 비늘 어미', zone=3, link=2, mech=['grip']),
    'isle_fisher': dict(name='산호 돌담 그림자 어부', zone=3, link=3, mech=['grip', 'brand'], last=True),
    'isle_rollrock': dict(name='봉우리 구르는 바위등', zone=4, link=1, mech=['weight']),
    'isle_kite': dict(name='바람 우는 날 연', zone=4, link=1, mech=['weight']),
    'isle_tortoise': dict(name='짝바위 틈 돌거북', zone=4, link=2, mech=['weight']),
    'isle_windkeeper': dict(name='두 봉우리 사이 바람지기', zone=4, link=3, mech=['weight', 'tide'], last=True),
}

HEADS = [
    dict(key='h1a', zone=1, kind='비금', when={}, fight='isle_crow', next='isle_resin'),
    dict(key='h1b', zone=1, kind='목령', when={'phase': ['해돋이', '한낮']}, fight='isle_lichen', next='isle_resin'),
    dict(key='h2a', zone=2, kind='갑각', when={}, fight='isle_crab', next='isle_barnacle'),
    dict(key='h2b', zone=2, kind='수귀', when={'weather': ['농무']}, fight='isle_mistman', next='isle_barnacle'),
    dict(key='h3a', zone=3, kind='경요', when={}, fight='isle_scale', next='isle_whitescale'),
    dict(key='h3b', zone=3, kind='수귀', when={'weather': ['장우']}, fight='isle_rainghost', next='isle_whitescale'),
    dict(key='h4a', zone=4, kind='거괴', when={}, fight='isle_rollrock', next='isle_tortoise'),
    dict(key='h4b', zone=4, kind='천상', when={'weather': ['삭풍'], 'phase': ['땅거미']}, fight='isle_kite', next='isle_tortoise'),
]
NEXT = {'isle_whitescale': 'isle_fisher', 'isle_tortoise': 'isle_windkeeper'}

FIGHT_BASE = {
    'hp_mul': 220, 'hp_min': 1500, 'limit_min': 10, 'min_n': 1, 'xp_cap': 0,
    'gil_stay': 0, 'gil_share': 120, 'gil_cap': 400, 'won_word': ' 달램', 'lost_word': ' 놓침', 'short': '소동', 'begin_word': '소동',
    'drop': {'item': 'isle_ridge_scale', 'win_min': 1, 'win_k': 2, 'win_max': 2, 'fail_min': 0, 'fail_share': 1},
    'gear': {'items': [], 'p': 0, 'p_share': 0},
    'mk2': {
        'counter_mul': 1.5,
        'miss': {'pierce': 0.25, 'regrow': 0, 'regrow_none': 0, 'cap': 0},
        'one': {'gap': 2, 'charge': 13, 'swing': 9},
        'brand': {'every': 10, 'off': 3, 'delay': 6, 'mul': 3},
        'tide': {'every': 9, 'off': 2, 'tell': 4, 'first': 0.8},
        'grip': {'every': 8, 'off': 5, 'dmg': 4, 'beats': 8, 'pick': 'low'},
        'ink': {'beats': 3, 'dmg': 2},
        'weight': {'every': 12, 'off': 4, 'delay': 6, 'window': 6, 'mul': 3, 'team': 2},
    },
}
LINK_MUL = {'gil': [1, 1.3, 1.6], 'project': [1500, 2500, 4000]}

FINAL = {
    'key': 'isle_final', 'name': '짝 잃은 섬지기', 'region': 'isle_peak',
    'hp_mul': 550, 'hp_min': 2500, 'min_n': 2, 'max_n': 8, 'gather_min': 15, 'limit_min': 18,
    'rest_h': 3, 'from': '12:00', 'to': '23:00', 'notice_days': 3,
    'gil_stay': 300, 'gil_share': 1700, 'gil_cap': 1800, 'xp_cap': 0, 'won_word': ' 달래 보냄', 'lost_word': ' 놓침', 'short': '섬지기', 'begin_word': '달래기',
    'drop': {'item': 'isle_pair_pearl', 'win_min': 3, 'win_k': 2, 'win_max': 5, 'fail_min': 0, 'fail_share': 1},
    'gear': {'items': [], 'p': 0, 'p_share': 0},
    'project': 12000,
    'mk2': {
        'counter_mul': 2,
        'miss': {'pierce': 0.35, 'regrow': 3, 'regrow_none': 3, 'cap': 12},
        'one': {'gap': 1, 'charge': 17, 'swing': 11},
        'pair': {'delay': 6, 'mul': 3, 'pierce': 0.35},
        'tide': {'every': 12, 'tell': 4, 'high': 2, 'dmg': 8, 'wet_pct': 10, 'wet_cap': 2, 'wet_s': 60},
        'song': {'from_phase': 2, 'dmg': 6, 'off_pct': 15, 'off_cap': 2, 'off_s': 60},
        'split': {'at_pct': 33, 'diff': 15, 'grace_s': 20},
        'wave': {'every': 20, 'pierce': 0.25, 'echo_half': 0.5},
        'order': {'1': ['pair', 'tide'], '2': ['pair', 'tide', 'song'], '3': ['pair', 'wave']},
    },
}

HUNT = {
    'appear_p': 0.015, 'appear_link_p': 0.10, 'guard_s': 180, 'guard_n': 3, 'hunt_min': 20, 'day_n': 3,
    'patrol_s': 120, 'seen_p': 0.60, 'unseen_p': 0.10, 'guard_mul': {'hp': 1.6, 'atk': 1.25},
    'mul': {'fog': 0.6, 'rain': 0.8, 'dusk': 0.8, 'guide_step': 0.06},
    'trap': {'base': 30, 'agile_k': 0.75, 'cap': 90, 'dmg': 12},
    'grade': {'wood': 70, 'silver': 25, 'gold': 5}, 'deep_mul': 1.5, 'flee_max': 2,
    'guards': {1: ('isle_eye_owl', '솔둔덕 눈 밝은 솔부엉이'), 2: ('isle_eye_heron', '잇갯벌 눈 밝은 왜가리귀'), 3: ('isle_eye_eel', '산호그늘 눈 밝은 곰치귀'), 4: ('isle_eye_hawk', '짝봉우리 눈 밝은 바람매')},
    'deep_levels': [3, 4],
    'near': ['바로 옆에서 킥킥 웃음이 터집니다.', '어디선가 킥킥대는 소리가 납니다.', '웃음소리가 아득합니다.'],
    'lines': {'appear': '「숨바꼭질 하자! 근데 저 녀석들이 자꾸 술래를 방해해!」 꼬마 도깨비가 요괴들에게 쫓기며 깡충거립니다.',
              'bored': '「재미없어!」 꼬마 도깨비가 뾰로통하게 사라졌습니다.', 'found': '「찾았다! 다음엔 더 꽁꽁 숨길 거야.」'},
}
SPARKLE = {'p': 0.02, 'grade': {'wood': 85, 'silver': 14, 'gold': 1}}
CHEST = {
    'wood': {'gil': [40, 90], 'items': {'isle_pine_resin': [1, 2], 'isle_sea_mustard': [1, 2]}},
    'silver': {'gil': [90, 180], 'items': {'isle_ridge_scale': [1, 2], 'isle_coral_white': [1, 2]}},
    'gold': {'gil': [180, 320], 'items': {'isle_pair_pearl': [1, 1], 'isle_ridge_scale': [1, 2]}, 'rare': {'pt_isle_goblin': 0.05, 'hf_isle_shell_lamp': 0.05}},
}

STAGES = {
    1: {'open': ['isle_flat'], 'lift': {'shop': 1}},
    2: {'open': [], 'lift': {'storage': 2, 'smithy': 2}},
    3: {'open': ['isle_coral', 'isle_gaet'], 'lift': {'repair': 3, 'stable': 3}, 'gate': 'pd_city'},
    4: {'open': ['isle_peak'], 'lift': {'sell': 4, 'letter': 4}, 'final': True, 'meisho': True},
    5: {'open': [], 'lift': {'market': 5}},
}

ITEMS = [
    dict(id='isle_ridge_scale', name='물마루 비늘', cat='material', tier=10, price=240, trade=True, desc='섬 소동에서 달래 보낸 것이 떨군 물마루 빛 비늘이다. 두 섬 사이 물살 결이 그대로 비친다.'),
    dict(id='isle_pair_pearl', name='짝 맺은 진주', cat='material', tier=10, price=900, trade=True, desc='조개 하나에 두 알이 붙어 자란 진주다. 섬 벼림 무기의 마지막 두 단계에 든다.'),
    dict(id='isle_pine_resin', name='갯솔 송진', cat='material', tier=10, price=60, trade=True, desc='바닷바람을 맞고 자란 갯솔에서 받은 송진이다. 짠 내와 솔 내가 함께 난다.'),
    dict(id='isle_sea_mustard', name='섬 돌미역', cat='material', tier=10, price=55, trade=True, desc='맏섬 돌담 밑 갯바위에서 뜯은 돌미역이다.'),
    dict(id='isle_vitex', name='섬 순비기', cat='material', tier=10, price=55, trade=True, desc='모래 둔덕을 덮고 자라는 순비기나무 가지다. 말리면 향이 오래 간다.'),
    dict(id='isle_mud', name='갯벌 진흙', cat='material', tier=10, price=50, trade=True, desc='썰물 때만 드러나는 잇갯벌의 고운 진흙이다.'),
    dict(id='isle_pair_clam', name='짝조개', cat='material', tier=10, price=70, trade=True, desc='두 껍데기 무늬가 똑같이 맞물리는 잇갯벌 조개다. 장에서는 이것으로 셈을 했다.'),
    dict(id='isle_salt_reed', name='짠 갈대', cat='material', tier=10, price=50, trade=True, desc='바닷물이 드나드는 물골 가에서 자란 갈대다. 엮어도 잘 썩지 않는다.'),
    dict(id='isle_coral_white', name='흰 산호 조각', cat='material', tier=10, price=80, trade=True, desc='아우섬 돌담을 쌓는 흰 산호 조각이다.'),
    dict(id='isle_palm_fiber', name='섬 야자 섬유', cat='material', tier=10, price=55, trade=True, desc='아우섬 야자 껍질에서 벗긴 섬유다.'),
    dict(id='isle_spring_salt', name='샘 소금', cat='material', tier=10, price=65, trade=True, desc='산호 틈 샘물이 마르며 남긴 짭짤한 소금이다.'),
    dict(id='isle_peak_dust', name='짝바위 돌가루', cat='material', tier=10, price=75, trade=True, desc='기울어 마주 선 짝바위 아래에 쌓인 돌가루다.'),
    dict(id='isle_wind_moss', name='바람 이끼', cat='material', tier=10, price=60, trade=True, desc='짝봉우리 바람받이 바위에만 붙어 자라는 이끼다.'),
    dict(id='isle_peak_honey', name='봉우리 꿀', cat='material', tier=10, price=85, trade=True, desc='짝봉우리 바위틈 벌집에서 받은 진한 꿀이다.'),
    dict(id='isle_rice_cake', name='짝떡', cat='consumable', tier=8, price=0, trade=False, desc='섬 발전 단계를 함께 채운 이들에게 나누는 두 겹 떡이다.'),
    dict(id='isle_pine_incense', name='갯솔 향', cat='consumable', tier=10, price=180, trade=True, desc='섬 싸움 안에서만 쓰는 향이다. 3분 동안 주는 피해가 5% 늘어납니다. 한 싸움에 하나.',
         use_fx={'isle_only': True, 'buffs': ['isle_resin_scent']}),
    dict(id='isle_coral_bottle', name='산호 물병', cat='consumable', tier=10, price=180, trade=True, desc='섬 싸움 안에서만 쓰는 물병이다. 젖음·어긋남 한 겹을 풀고 체력을 15 채웁니다. 한 싸움에 하나.',
         use_fx={'isle_only': True, 'hp': 15, 'cures': ['isle_wet', 'isle_off']}),
    dict(id='hf_isle_knot', name='짝바위 끈 매듭', cat='furniture', tier=4, price=0, trade=False, desc='별채 가구 · 장식. 섬 발전 마지막 단계를 함께 채운 이에게 남는 매듭입니다.'),
    dict(id='hf_isle_shell_lamp', name='섬지기 조개 등', cat='furniture', tier=4, price=0, trade=False, desc='별채 가구 · 등. 짝 잃은 섬지기를 처음 달래 보낸 이에게 남는 등입니다.'),
    dict(id='hf_isle_shell_set', name='짝울림 조개 한 벌', cat='furniture', tier=4, price=0, trade=False, desc='별채 가구 · 장식. 섬 이야기를 끝까지 들은 이에게 남는 조개 한 벌입니다.'),
]

STATUSES = [
    dict(key='isle_hunt', name='숨바꼭질', polarity='positive', minutes=20, effects={}),
    dict(key='isle_wet', name='젖음', polarity='negative', minutes=1, effects={'combat_damage_pct': -10}),
    dict(key='isle_off', name='어긋남', polarity='negative', minutes=1, effects={'incoming_damage_pct': 15}),
    dict(key='isle_resin_scent', name='갯솔 향 기운', polarity='positive', minutes=3, effects={'combat_damage_pct': 5}),
]

TITLES = [
    dict(key='isle_final1', name='섬지기를 달랜 손', icon='flag', grade=3, hidden=False, rule={'isle': 'final', 'n': 1}, bonus={'isle_dmg_pct': 1},
         descr='짝을 찾아 맴돌던 섬지기를 달래 보냈다.', cond='짝 잃은 섬지기를 달래 보내기'),
    dict(key='isle_final10', name='짝을 맞춘 이', icon='flag', grade=4, hidden=False, rule={'isle': 'final', 'n': 10}, bonus={'isle_dmg_pct': 2},
         descr='짝울림이 들릴 때마다 이 이름이 짝봉우리에 있었다.', cond='짝 잃은 섬지기를 10번 달래 보내기'),
    dict(key='isle_nosplit', name='짝 잃지 않은', icon='shield', grade=4, hidden=False, rule={'isle': 'clean', 'n': 1}, bonus={'isle_dmg_pct': 1},
         descr='갈라진 두 몸을 끝까지 나란히 맞췄다.', cond='짝 잃음에서 되살아남 없이 섬지기 달래 보내기'),
    dict(key='isle_duo', name='둘이서 짝을 맞춘', icon='heart', grade=4, hidden=True, rule={'isle': 'duo', 'n': 1}, bonus={'isle_dmg_pct': 2},
         descr='단 둘이서 짝 잃은 섬지기를 달랬다.', cond='두 사람만으로 섬지기 달래 보내기'),
    dict(key='isle_chain30', name='사슬을 잇는 이', icon='bolt', grade=3, hidden=False, rule={'isle': 'last', 'n': 30}, bonus={'isle_dmg_pct': 1},
         descr='소동의 마지막 고리를 서른 번 이겼다.', cond='섬 소동 사슬의 마지막 고리를 30번 이기기'),
    dict(key='isle_both', name='두 섬의 사람', icon='flag', grade=4, hidden=True, rule={'isle': 'both', 'n': 1}, bonus={'isle_dmg_pct': 2},
         descr='두 섬의 옛이야기를 모두 듣고 섬지기도 달랬다.', cond='섬 이야기 넷을 마치고 섬지기 달래 보내기'),
    dict(key='isle_hidden_gold', name='눈을 피한 손', icon='spark', grade=3, hidden=False, rule={'isle': 'gold', 'n': 10}, bonus={'isle_find_pct': 5},
         descr='지키는 눈이 등을 돌린 틈에 금 상자를 꺼냈다.', cond='들키지 않고 도깨비 금 상자를 10번 꺼내기'),
]
COSMETICS = [
    dict(key='fr_isle', kind='frame', name='짝물결', title='isle_final10'),
    dict(key='sl_isle', kind='seal', name='雙', title='isle_final1'),
    dict(key='pt_isle_goblin', kind='pattern', name='도깨비 발자국', title=None, cond='도깨비 금 상자에서 드물게', rule={'item_drop': True}),
]

NOTIFY = {'group': 'isle', 'group_name': '쌍둥이섬', 'kinds': ['isle_fight', 'isle_boss', 'isle_hunt']}
NEWS = '섬 소식'

MEMORY = {'new_fn_kb': 32, 'conn_mb': (0.2, 0.3)}

DISHES = [
    dict(id='dish_isle_clam_soup', name='짝조개 돌미역국', cat='consumable', tier=10, lv=55, price=150, trade=True,
         desc='잇갯벌 짝조개와 맏섬 돌미역을 샘 소금으로 간한 국이다. 국밥집 할머니는 장날 아침마다 이 국부터 끓였다.',
         use_fx={'hp': 60, 'mn': 20, 'sp': 0, 'er': 0, 'stam': 0, 'buffs': ['warm_belly'], 'cures': []}),
    dict(id='dish_isle_honey_cake', name='봉우리 꿀 순비기떡', cat='consumable', tier=10, lv=55, price=130, trade=True,
         desc='짝봉우리 꿀에 말린 순비기 잎 향을 입혀 찐 떡이다. 산을 오르는 사람 품에 하나씩 넣어 준다.',
         use_fx={'hp': 40, 'mn': 30, 'sp': 0, 'er': 0, 'stam': 0, 'buffs': ['well_rested'], 'cures': []}),
]

RECIPE_TPL = {'cooking': 'r_dish_ah_curd_rice', 'alchemy': 'r_shad_oil'}
RECIPES = [
    dict(kind='new', out='dish_isle_clam_soup', qty=2, field='cooking', lv=55, diff=4, loc='물참 나루', mats={'isle_pair_clam': 2, 'isle_sea_mustard': 1, 'isle_spring_salt': 1}, out_price=150),
    dict(kind='new', out='dish_isle_honey_cake', qty=2, field='cooking', lv=55, diff=4, loc='갯마당 나루', mats={'isle_peak_honey': 2, 'isle_vitex': 1}, out_price=130),
    dict(kind='new', out='isle_pine_incense', qty=2, field='alchemy', lv=55, diff=4, loc='물참 나루', mats={'isle_pine_resin': 2, 'isle_wind_moss': 1}, out_price=180),
    dict(kind='new', out='isle_coral_bottle', qty=2, field='alchemy', lv=55, diff=4, loc='갯마당 나루', mats={'isle_coral_white': 1, 'isle_spring_salt': 1, 'isle_peak_dust': 1}, out_price=180),
    dict(kind='fish', base='oil_crucian', out='lantern_oil', qty=2, mats={'isle_pine_resin': 2}, out_price=140),
    dict(kind='fish', base='r_shad_oil', out='shad_oil', qty=2, mats={'isle_pine_resin': 1, 'isle_vitex': 1}, out_price=110),
    dict(kind='alt', base='r_hf_cb_net_pile', out='hf_cb_net_pile', qty=1, mats={'isle_salt_reed': 2}, out_price=110),
    dict(kind='alt', base='r_hp_cb_sailcloth', out='hp_cb_sailcloth', qty=1, mats={'isle_salt_reed': 2, 'isle_palm_fiber': 1}, out_price=209),
    dict(kind='alt', base='r_hf_y_hammock', out='hf_y_hammock', qty=1, mats={'isle_salt_reed': 2, 'isle_palm_fiber': 2}, out_price=418),
    dict(kind='alt', base='r_hf_y_palm', out='hf_y_palm', qty=1, mats={'lumber': 2, 'isle_palm_fiber': 3, 'isle_pine_resin': 1}, out_price=583),
    dict(kind='alt', base='r_hf_hw_part_bamboo', out='hf_hw_part_bamboo', qty=1, mats={'isle_salt_reed': 3, 'isle_palm_fiber': 1}, out_price=693),
    dict(kind='alt', base='r_hf_y_salt_lamp', out='hf_y_salt_lamp', qty=1, mats={'isle_spring_salt': 2}, out_price=176),
    dict(kind='alt', base='r_of_top_hw_gari_apron', out='of_top_hw_gari_apron', qty=1, mats={'isle_palm_fiber': 3, 'isle_spring_salt': 1}, out_price=341),
    dict(kind='alt', base='r_of_bottom_hw_lotus_wrap', out='of_bottom_hw_lotus_wrap', qty=1, mats={'isle_palm_fiber': 3, 'isle_coral_white': 1}, out_price=396),
    dict(kind='alt', base='r_of_acc_hw_brow_jewel', out='of_acc_hw_brow_jewel', qty=1, mats={'isle_coral_white': 2}, out_price=242),
    dict(kind='alt', base='r_of_earring', out='of_acc_earring', qty=1, mats={'isle_coral_white': 2, 'isle_pair_clam': 1}, out_price=300),
]
RECIPE_EASIER = 1
MAT_PRICE_EXTRA = {'lumber': 40}
MAT_USE_ELSEWHERE = {'isle_ridge_scale': '소동 떨굼 · 은/금 상자 · 섬 벼림 무기(B안)', 'isle_pair_pearl': '섬 벼림 무기 마지막 두 단계(B안)', 'isle_mud': '섬 벼림 무기 1~2단계(B안) — 이번엔 쓰임 없음'}
