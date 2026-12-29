KEY = 'c:ahop'
PROJECT = dict(kind='common', domain='ahop', name='물레터 돌리기', story='q60_15', hubs=['ah_mill', 'nk_isle'],
    stages=[['ah_turning_tea', 'ah_sluice_brick', 'ah_moss_wick', 'dish_ah_jack_curry', 'root_moss', 'forkwater_stone', 'fd_hw_red_rice', 'fd_hw_jackfruit'],
            ['ah_flow_knot', 'ah_fork_whet', 'ah_wheel_spoke', 'dish_ah_curd_rice', 'fd_hw_buffalo_curd', 'fd_hw_true_cinnamon', 'fd_hw_kithul', 'root_moss'],
            ['ah_glint_lamp', 'ah_silt_glaze', 'lt_hammer_t11', 'lt_needle_t11', 'still_water_shard', 'drained_silt', 'forkwater_stone', 'fd_hw_red_rice'],
            ['lt_pick_t11', 'lt_sickle_t11', 'ah_glint_lamp', 'dish_ah_jack_curry', 'still_water_shard', 'fd_hw_true_cinnamon', 'drained_silt', 'fd_hw_buffalo_curd'],
            ['lt_rod_t11', 'lt_compass_t11', 'ah_silt_glaze', 'ah_flow_knot', 'still_water_shard', 'drained_silt', 'forkwater_stone', 'fd_hw_jackfruit']],
    shop=['grand_pill', 'heavenly_dew'], route={'nk_turn': 0.15, 'nk_isle': 0})
WEAK_SAFE_ADD = ['ah_mill']
LV60_PENDING = ['lt_hammer_t11', 'lt_needle_t11', 'lt_pick_t11', 'lt_sickle_t11', 'lt_rod_t11', 'lt_compass_t11']
PLACE = '물레터'

STATUSES = [
    ('ah_turning', '돌림물', 120, 'water', '돌림물 차를 마셔 몸 안의 물이 제 길로 돕니다. 아홉물굽이의 흐름 엇갈림이 한 단계 가볍습니다.'),
    ('ah_knot', '물길 매듭', 60, 'shield', '물길 매듭 부적이 엇갈린 물길을 묶어 둡니다. 아홉물굽이의 흐름 엇갈림이 한 단계 가볍습니다.'),
]

ITEMS = [
    ('ah_turning_tea', '돌림물 차', 'consumable', 5, 50, 300, True, 59, '뿌리 이끼를 계피 껍질과 함께 우린 차다. 마시면 두 시간 동안 아홉물굽이의 흐름 엇갈림이 한 단계 가벼워진다.', {'buffs': ['ah_turning']}),
    ('ah_flow_knot', '물길 매듭 부적', 'consumable', 5, 50, 360, True, 60, '이끼 심지로 매듭을 지은 봉인 부적이다. 품으면 한 시간 동안 아홉물굽이의 흐름 엇갈림이 한 단계 가벼워진다.', {'buffs': ['ah_knot']}),
    ('ah_sluice_brick', '물문 벽돌', 'material', 4, 50, 260, True, 59, '갈래물 돌을 빻아 구운 단단한 벽돌이다. 물레터 사람들은 이것으로 물문 턱을 고친다.', None),
    ('ah_fork_whet', '갈래물 숫돌', 'material', 4, 50, 260, True, 60, '결이 두 갈래로 난 갈래물 돌을 다듬은 숫돌이다. 날을 갈면 물결무늬가 두 줄로 남는다.', None),
    ('ah_wheel_spoke', '물레 바퀴살', 'material', 5, 50, 700, True, 60, '물레터 물바퀴에 끼우는 바퀴살이다. 숫돌로 다듬은 나무 끝에 물문 벽돌 조각을 쐐기로 박았다.', None),
    ('ah_moss_wick', '뿌리 이끼 심지', 'material', 4, 50, 150, True, 59, '뿌리 이끼를 꼬아 만든 심지다. 물을 머금은 채로도 불이 꺼지지 않는다.', None),
    ('ah_silt_glaze', '앙금 유약', 'material', 5, 50, 220, True, 60, '빠진 기운 앙금을 약초액에 개어 만든 유약이다. 바르면 옅은 빛이 겉에 한 겹 남는다.', None),
    ('ah_glint_lamp', '물빛 등잔', 'consumable', 5, 50, 520, True, 60, '굳은 물빛 조각에 앙금 유약을 입힌 등잔이다. 켜 두면 한동안 요괴가 덜 다가오고 마음이 덜 흐트러진다.', {'buffs': ['lamp_glow']}),
    ('dish_ah_jack_curry', '잭프루트 계피 카레', 'consumable', 5, 50, 260, True, 59, '덜 익은 잭프루트를 계피와 붉은 쌀에 졸인 카레다. 한 그릇이면 몸이 든든해진다.', {'hp': 70, 'mn': 10}),
    ('dish_ah_curd_rice', '붉은 쌀 응유죽', 'consumable', 5, 50, 240, True, 60, '붉은 쌀죽에 물소 젖 응유를 얹고 키툴 당밀을 끼얹었다. 뜨겁게 먹으면 마음이 가라앉는다.', {'hp': 50, 'mn': 25}),
]

RECIPES = [
    ('ah_turning_tea', 2, {'root_moss': 2, 'fd_hw_true_cinnamon': 1}, 'cooking', 59, 5),
    ('ah_flow_knot', 2, {'ah_moss_wick': 1, 'drained_silt': 2, 'seal_paper': 1}, 'sealing', 60, 5),
    ('ah_sluice_brick', 2, {'forkwater_stone': 2, 'charcoal': 1}, 'smithing', 59, 4),
    ('ah_fork_whet', 2, {'forkwater_stone': 2, 'root_moss': 1}, 'artifice', 60, 4),
    ('ah_wheel_spoke', 1, {'lumber': 2, 'ah_sluice_brick': 1, 'ah_fork_whet': 1}, 'carpentry', 60, 5),
    ('ah_moss_wick', 2, {'root_moss': 3}, 'weaving', 59, 4),
    ('ah_silt_glaze', 2, {'drained_silt': 3, 'herbal_extract': 1}, 'alchemy', 60, 5),
    ('ah_glint_lamp', 2, {'still_water_shard': 1, 'ah_silt_glaze': 1}, 'artifice', 60, 5),
    ('dish_ah_jack_curry', 2, {'fd_hw_jackfruit': 2, 'fd_hw_true_cinnamon': 1, 'fd_hw_red_rice': 1}, 'cooking', 59, 5),
    ('dish_ah_curd_rice', 2, {'fd_hw_red_rice': 2, 'fd_hw_buffalo_curd': 1, 'fd_hw_kithul': 1}, 'cooking', 60, 5),
]

TITLES = [
    ('pj_c_ah', '물레를 돌린 손', 3, {'mental_loss_pct': -3, 'travel_time_pct': -2}, {'project': 'c:ahop', 'n': 30000}, '물레터 돌리기에 30,000몫을 넘긴다', False),
    ('pj_c_x4', '네 물목을 연 사람', 4, {'travel_time_pct': -3, 'healing_pct': 3}, {'project': 'c_last', 'n': 4}, '네 땅 공동 사업의 마지막 단계에 모두 기여한다', True),
]

FURN = {
    'hf_ah_wheel': ('ah_wheel', '물레터 물바퀴를 작게 깎아 만든 바닥 장식입니다. 바퀴살 여덟이 물 위에 걸려 있습니다.', 900, True, 'vault'),
    'hf_ah_dagoba': ('ah_dagoba', '아홉물굽이 물속에 잠긴 흰 돌탑을 본뜬 상 위 소품입니다.', 500, True, 'vault'),
    'hf_ah_moonstone': ('ah_moonstone', '물문 앞에 놓던 반달 모양 문지방 돌을 본뜬 깔개입니다.', 500, True, 'vault'),
    'hf_ah_bench': ('ah_bench', '한지 바른 서랍 위에 청록 타일 상판을 얹은 작업대입니다. 물레터 마지막 단계를 함께 채운 이에게 줍니다.', 1000, False, 'stage5'),
}
OUTFITS = {
    'of_top_ah_apron': ('top:ah_apron', '사롱 천에 한지 매듭 고름을 단 물레터 일꾼 앞치마입니다.'),
    'of_bottom_ah_sarong': ('bottom:ah_sarong', '물레터 사람들이 물일할 때 두르는 흰 사롱입니다.'),
}
TITLE_CAT = '사업'
