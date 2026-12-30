KEY = 'pasu'
DB_BASE = '20261229040000'

PASU = {
    'name': '잠 못 드는 파수꾼', 'short': '파수꾼', 'news': '파수꾼 소식',
    'hp_mul': 400, 'gil_cap': 1800, 'begin_word': '재우기', 'won_word': ' 재움', 'lost_word': ' 놓침',
    'from': '12:00', 'to': '23:00',
    'min_open': 3, 'active_days': 2,
    'mk2': {
        'counter_mul': 2,
        'miss': {'pierce': 0.25, 'regrow': 0, 'regrow_none': 0, 'cap': 0},
        'one': {'gap': 2, 'charge': 11, 'swing': 7},
        'ward': {
            'shut_mul': 0.4, 'half_mul': 1.0, 'preview': 6,
            'phases': {'1': {'pat': 'SSOO', 'open_mul': 1.6}, '2': {'pat': 'SSSO', 'open_mul': 2.0}, '3': {'pat': 'SSOH', 'open_mul': 1.6}},
        },
        'bell': {'from_phase': 2, 'every': 20, 'off': 6, 'tell': 4, 'len': {'2': 3, '3': 4}, 'miss_dmg': 5, 'clear_bonus': 0.4},
        'echo': {'every': 16, 'off': 10, 'tell': 4, 'look_s': 6, 'beats': 2, 'mul': 1.5},
        'wake': {'at_pct': 25, 'secs': 30, 'beat_s': 1},
        'layer': {'pct': 10, 'cap': 3, 'open_frac': 0.5, 'open_min': 1, 'open_max': 4, 'decay_s': 90},
    },
    'drop': {'item': 'pasu_shard', 'win_min': 2, 'win_k': 12, 'win_max': 6, 'fail_min': 1, 'fail_share': 0.1},
    'gear': {'items': ['raid3_hat', 'raid3_shoes'], 'p': 0.04, 'p_share': 0.08},
    'result': {
        'win': {'kind': 'calm', 'name': '결이 가라앉음', 'here': {'clue_bonus_pct': 8, 'rare_loot_pct': 3}, 'near': {'clue_bonus_pct': 4}},
        'fail': {'kind': 'rise', 'name': '결이 일어섬', 'here': {'travel_time_pct': 10, 'incoming_damage_pct': 8, 'encounter_pct': 5}, 'near': {'travel_time_pct': 5}},
    },
}

ROTATION = {'order': ['shadow', 'neol', 'pasu'], 'gap_h': 26, 'jitter_h': 8, 'skip': True, 'lock_pad_h': 3}

LOCK_KINDS = ['lock', 'flow', 'dry', 'calm', 'rise']

SPECIAL_ACTS = ['bell', 'high', 'side', 'echo']

ITEMS = [
    dict(id='pasu_shard', name='파수꾼 부스러기', cat='material', tier=10, price=260, trade=True,
         desc='잠 못 드는 파수꾼이 세웠다 거둔 결이 부서져 남은 조각이다. 손바닥에 올리면 박자를 세듯 미세하게 떨린다.'),
    dict(id='raid3_hat', name='파수꾼 결 관', cat='hat', tier=11, lv=60, price=13622, trade=False,
         traits={'trait': '관모', 'crit_pct': 10.5, 'clue_bonus_pct': 37},
         desc='잠 못 드는 파수꾼의 결 조각을 엮어 만든 관이다. 쓰면 머릿속에서 옛 종소리가 박자를 짚어 준다.'),
    dict(id='raid3_shoes', name='파수꾼 종 짚신', cat='shoes', tier=11, lv=60, price=13622, trade=False,
         traits={'trait': '신', 'flee_pct': 31, 'evasion_pct': 15.5},
         desc='옛 종걸이의 끈을 꼬아 바닥에 댄 짚신이다. 걸을 때마다 발밑에서 아주 작은 종이 울린다.'),
]

GEAR_RECIPE = {'place': 'ah_mill', 'mats': {'pasu_shard': 12, 'still_water_shard': 2}}

FURNITURE = [
    dict(id='hf_pasu_bell', name='파수꾼 종', source='raid_pasu_first', trade=False),
    dict(id='hf_pasu_screen', name='결 접은 병풍', source='raid_world', trade=True),
    dict(id='hf_pasu_bellrack', name='옛 종걸이', source='raid_world', trade=True),
]

TITLES = [
    dict(key='pasu_first', name='파수꾼을 달랜 손', icon='flag', grade=2, hidden=False, rule={'raid': 'pasu_win', 'n': 1}, bonus={'presence': 4},
         descr='잠 못 드는 것을 쓰러뜨리지 않고 다시 재웠다.', cond='잠 못 드는 파수꾼을 기여도 1% 넘게 재우기'),
    dict(key='pasu_beat', name='박자를 읽는 이', icon='spark', grade=3, hidden=False, rule={'raid': 'pasu_o', 'n': 100}, bonus={'crit_pct': 1, 'combat_damage_pct': 1},
         descr='결이 거둬지는 틈을 한 번도 놓치지 않았다.', cond='파수꾼의 거둔 박자에 100번 공격하기'),
    dict(key='pasu_bell', name='종지기', icon='bolt', grade=3, hidden=False, rule={'raid': 'pasu_b', 'n': 10}, bonus={'clue_bonus_pct': 2, 'mental_loss_pct': -2},
         descr='옛 종의 순서를 외워 차례대로 울렸다.', cond='파수꾼의 종을 순서대로 10번 맞게 치기'),
    dict(key='pasu_habit', name='버릇을 버린 이', icon='shield', grade=3, hidden=False, rule={'raid': 'pasu_clean', 'n': 1}, bonus={'evasion_pct': 2},
         descr='되짚는 술에 한 번도 걸리지 않고 끝까지 싸웠다.', cond='되짚는 술을 한 번도 맞지 않고 파수꾼 재우기'),
    dict(key='pasu_nolayer', name='결 한 겹 없이', icon='shield', grade=4, hidden=False, rule={'raid': 'pasu_zero', 'n': 1}, bonus={'defense': 2, 'combat_damage_pct': 1},
         descr='결 한 겹도 덮이지 않은 채 파수꾼을 재웠다.', cond='결이 한 겹도 덮이지 않은 판에서 파수꾼 재우기'),
    dict(key='pasu_three', name='세 그림자의 사람', icon='flag', grade=4, hidden=True, rule={'raid': 'three', 'n': 1}, bonus={'erosion_pct': -3, 'combat_damage_pct': 2},
         descr='넘친 것과 고인 것, 잠 못 드는 것을 모두 마주했다.', cond='사슬 벗은 그림자·엉긴 너울·잠 못 드는 파수꾼을 모두 물리치기'),
]

COSMETICS = [
    dict(key='fr_pasu', kind='frame', name='결무늬', title='pasu_beat'),
    dict(key='sl_pasu', kind='seal', name='醒', title='pasu_bell'),
]

NOTICE = {
    'spawn': '{boss}이(가) {reg}에서 잠에서 깨어 일어섰습니다! 30분 뒤 재우기가 시작되고, 끝나기 전까지 언제든 그곳에서 합류할 수 있습니다.',
    'h24': '오래 잠든 결계 술이 뒤척입니다. 하루 안에 「{boss}」이(가) {names} 가운데 한 곳에서 깰 듯합니다.',
    'h3': '세 시간 뒤({hm}) {reg}에서 {boss}이(가) 깹니다.',
    'h6': '여섯 시간 뒤({hm}) {reg}에서 {boss}이(가) 깹니다. 준비하세요.',
    'h12': '결계 술이 한곳으로 모였습니다. {hm}쯤 {reg}에서 {boss}이(가) 깹니다.',
    'win': '「{boss}」을(를) 달래 재웠습니다! {reg}과(와) 바다 건너 {twin}의 결이 가라앉습니다(단서·귀한 것이 늘어남).',
    'fail': '「{boss}」이(가) 다시 잠들지 못했습니다. {reg}과(와) {twin}에 결이 일어서 길이 더디고 요괴가 늘어납니다. 다음 파수꾼을 재우면 풀립니다.',
}
