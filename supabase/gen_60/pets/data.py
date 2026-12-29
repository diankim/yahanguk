SHOP = 'ah_mill_shop'
SHOP_PLACE = '물레터 상점'
BASKET_PRICE = 300
SORT0 = 106

QUEST = {
    'ah_kettle_spirit': 'q60_3',
    'baby_sloth_bear': 'q60_5',
    'baby_hornbill': 'q60_6',
    'baby_slow_loris': 'q60_7',
    'sea_nudibranch': 'q60_9',
    'ah_gnaw_mouse': 'q60_10',
    'ah_dugong': 'q60_11',
    'baby_leopard': 'q60_13',
}
SIDE_TBD = '6.0 보조 퀘스트(정해지면)'
UG_SRC = '무용담 교환 · 6.0'
TWIN_FINAL = 'twin_final'

HOW_TEXT = {
    1: f'안전지대 상점의 바구니 · {SHOP_PLACE} (회차마다 진열이 바뀝니다)',
    2: '탐색 중 「얼룩무늬 알」',
    3: '퀘스트 「{q}」을(를) 마친다 · 빛나는 알',
    4: '무용담 교환',
    5: '쌍둥이섬 소환작 최종 보스를 처음 쓰러뜨린다',
}

E = lambda ev, n, **p: {'by': 'ev', 'rules': [dict({'ev': ev}, **({'p': p} if p else {}))], 'n': n}
EP = lambda ev, n, phase: {'by': 'ev', 'rules': [{'ev': ev, 'phase': phase}], 'n': n}
ER = lambda ev, n, regs, **p: {'by': 'ev', 'rules': [{'ev': ev, 'p': dict({'region_id': r}, **p)} for r in regs], 'n': n}
AH = ['ah_mill', 'ah_root', 'ah_mid', 'ah_drain']

SKIN_RULES = {
    'ah_lotus_baektaek': ({'by': 'quest', 'q': ['q60_14']}, '6.0 본편 14장을 마치기'),
    'ah_perahera_lion': ({'by': 'gap', 'need': 'feast_port'}, '물레터 나눔 잔칫상 함께하기 10번'),
    'ah_moonstone_bear': ({'by': 'shop'}, UG_SRC),
    'ah_sand_snowman': (E('explore', 100, env_weather='snow'), '설한 날씨에 탐색 100번'),
    'ah_sapphire_wolf': (E('battle_fled', 100, sneak=True), '기척 숨기기 성공 100번'),
    'ah_ninewater_tadpole': (ER('fish', 300, AH), '아홉물굽이 낚시터에서 낚시 300번'),
    'ah_blue_mandarin': ({'by': 'gap', 'need': 'side_quest'}, SIDE_TBD + ' · 물레터'),
    'ah_goldline_penguin': ({'by': 'shop'}, UG_SRC),
    'ah_ebony_doll': ({'by': 'craft', 'tier': 11, 'cats': ['tool'], 'n': 1}, '11단계 생활 도구를 처음 만들기'),
    'ah_twofold_jangseung': ({'by': 'gap', 'need': 'twin_summon'}, '쌍둥이섬 소환작을 처음 쓰러뜨리기'),
    'ah_moss_marten': ({'by': 'gap', 'need': 'gather_region', 'rule': ER('gather', 300, ['ah_root'])}, '뿌리물 굽이 채집 300번'),
    'ah_bronze_helm': ({'by': 'gap', 'need': 'craft_region'}, '식은 쇳골 요리 100번'),
    'ah_obsidian_horseshoe': (ER('fish', 200, ['nk_isle', 'nk_reed', 'nk_turn', 'nk_band', 'nk_wall']), '너울끝섬 낚시 200번'),
    'ah_ninewater_dragon': (ER('fish', 150, AH), '아홉물굽이 낚시터에서 낚시 150번'),
    'ah_sunset_jelly': (ER('explore', 200, ['gr_lowtown']), '해 멈춘 아랫마을 탐색 200번'),
    'ah_lotuslamp_butterfly': ({'by': 'shop'}, UG_SRC),
    'ah_tea_egg_ghost': (E('craft', 300, line='cooking'), '요리 300번'),
    'ah_sunhalo_spirit': (EP('explore', 300, 'dawn'), '해돋이에 탐색 300번'),
    'ah_lotuscrown_wisp': ({'by': 'gap', 'need': 'side_quest'}, SIDE_TBD + ' · 뿌리물 굽이'),
    'ah_blue_dokkaebi': ({'by': 'gap', 'need': 'side_quest'}, SIDE_TBD + ' · 물빠짐 여울'),
    'ah_sand_mirage': ({'by': 'gap', 'need': 'gather_region', 'rule': ER('gather', 200, ['rb_ashdyke'])}, '재받이 담 채집 200번'),
    'ah_water_hanji': ({'by': 'shop'}, UG_SRC),
    'ah_white_samjogo': ({'by': 'gap', 'need': 'twin_shop'}, '쌍둥이섬 소환작 교환'),
    'ah_silver_wingwolf': ({'by': 'gap', 'need': 'boss_key'}, '6.0 깊은 판 처치 10번'),
    'ah_coral_afghan': ({'by': 'gap', 'need': 'voyage'}, '너울끝섬·물레터 뱃길 항해 20번'),
    'ah_teal_phoenix': ({'by': 'gap', 'need': 'twin_final'}, '쌍둥이섬 소환작 최종 보스 처치'),
    'ah_obsidian_lizard': ({'by': 'shop'}, UG_SRC),
    'ah_sapphire_bead_snake': (E('shop_buy', 50, shop=SHOP), '물레터 상점에서 물건 사기 50번'),
    'ah_orchid_mantis': ({'by': 'gap', 'need': 'gather_region', 'rule': ER('gather', 200, ['gr_lowtown'])}, '해 멈춘 아랫마을 채집 200번'),
    'ah_iron_ant': ({'by': 'gap', 'need': 'trade_count'}, '교역품 팔기 50번'),
    'ah_white_sangun': ({'by': 'gap', 'need': 'boss_key'}, '6.0 깊은 판 처치 10번'),
    'ah_stormcloud_dragon': ({'by': 'gap', 'need': 'twin_shop'}, '쌍둥이섬 소환작 교환'),
    'ah_white_goat': ({'by': 'guard', 'regs': ['rb_ashdyke'], 'k': 'guard:rb_ashdyke', 'n': 200}, '재받이 담 토벌 200번'),
    'ah_rust_rhino': ({'by': 'gap', 'need': 'float_port'}, '물레터 등불 띄우기 20번'),
    'ah_ember_bulgasari': ({'by': 'craft', 'tier': 11, 'cats': ['weapon', 'armor'], 'n': 1}, '11단계 무기·방어구를 처음 만들기'),
    'ah_obsidian_goat': ({'by': 'gap', 'need': 'boss_key'}, '6.0 깊은 판 처치 5번'),
    'ah_tank_mountain_turtle': ({'by': 'project', 'key': 'c:ahop', 'n': 5}, '물레터 공동 사업 5단계'),
    'ah_snow_mammoth': (ER('fish', 100, ['ah_mill']), '물레터 낚시 100번'),
}
GAP_NOTE = {
    'side_quest': '6.0 보조 퀘스트 id가 아직 없음 — by side, q에 그 땅 보조 퀘스트를 모두 넣으면 엔진 손질 없음(빈 q는 셈 0 = 바로 열림이라 넣지 않음)',
    'feast_port': '나눔 잔칫상 셈(feast_full)이 항구를 가리지 않음 — 항구별 셈 키를 더하거나 「잔칫상 10번」으로',
    'twin_summon': '쌍둥이섬 소환작 처치 기록 — 섬 엔진(gen_60/island)의 처치 기록에 by 갈래 하나',
    'twin_shop': '쌍둥이섬 교환 — 섬 교환 물품(by shop)으로 두면 엔진 손질 없음',
    'twin_final': '섬 최종 보스 처치 — world_gw_records boss_id가 정해지면 by boss',
    'gather_region': '채집 기록(world_events gather)에 region_id가 없음 — world_field_gather payload에 region_id 한 칸 더하면 by ev 규칙으로 바로 셈',
    'craft_region': '제작 기록에 장소가 없음 — 「요리 100번」으로 바꾸거나 payload에 region_id',
    'boss_key': '「6.0 깊은 판」 보스 키가 정해지지 않음(6.0 맵 우두머리 없음 — 서버 보스 셋째·섬지기 중 고르기)',
    'voyage': '항해 횟수 셈 없음 — world_trade_voyages 끝남에 tally 키',
    'trade_count': '교역품 판 횟수 셈 없음(by trade는 항구별 정가 합) — 「물레터 항구 교역 n전」으로 바꾸면 손질 없음',
    'float_port': '등불 띄우기 셈(float)이 항구를 가리지 않음',
}
