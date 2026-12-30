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
TWIN_SHOP = '쌍둥이섬 징표 교환'

HOW_TEXT = {
    1: f'안전지대 상점의 바구니 · {SHOP_PLACE} (회차마다 진열이 바뀝니다)',
    2: '탐색 중 「얼룩무늬 알」',
    3: '퀘스트 「{q}」을(를) 마친다 · 빛나는 알',
    4: '무용담 교환',
    5: '쌍둥이섬 「짝 잃은 섬지기」를 처음 쓰러뜨린다',
}

E = lambda ev, n, **p: {'by': 'ev', 'rules': [dict({'ev': ev}, **({'p': p} if p else {}))], 'n': n}
EP = lambda ev, n, phase: {'by': 'ev', 'rules': [{'ev': ev, 'phase': phase}], 'n': n}
ER = lambda ev, n, regs, **p: {'by': 'ev', 'rules': [{'ev': ev, 'p': dict({'region_id': r}, **p)} for r in regs], 'n': n}
AH = ['ah_mill', 'ah_root', 'ah_mid', 'ah_drain']

SKIN_RULES = {
    'ah_lotus_baektaek': ({'by': 'quest', 'q': ['q60_14']}, '6.0 본편 14장을 마치기'),
    'ah_perahera_lion': ({'by': 'feast_full', 'k': 'feast_full', 'n': 30}, '항구 잔칫상에 그릇을 올려 다 차린 상 30번'),
    'ah_moonstone_bear': ({'by': 'shop'}, UG_SRC),
    'ah_sand_snowman': (E('explore', 100, env_weather='snow'), '설한 날씨에 탐색 100번'),
    'ah_sapphire_wolf': (E('battle_fled', 100, sneak=True), '기척 숨기기 성공 100번'),
    'ah_ninewater_tadpole': (ER('fish', 300, AH), '아홉물굽이 낚시터에서 낚시 300번'),
    'ah_blue_mandarin': ({'by': 'side', 'q': ['epi60_ahop_2']}, '뒷이야기·물레터 둘째 편을 마치기'),
    'ah_goldline_penguin': ({'by': 'shop'}, UG_SRC),
    'ah_ebony_doll': ({'by': 'craft', 'tier': 11, 'cats': ['tool'], 'n': 1}, '11단계 생활 도구를 처음 만들기'),
    'ah_twofold_jangseung': ({'by': 'gap', 'need': 'twin_summon'}, '쌍둥이섬 소동을 처음 깨기'),
    'ah_moss_marten': (ER('gather', 300, ['ah_root']), '뿌리물 굽이 채집 300번'),
    'ah_bronze_helm': (E('craft', 200, line='smithing'), '단조 제작 200번'),
    'ah_obsidian_horseshoe': (ER('fish', 200, ['nk_isle', 'nk_reed', 'nk_turn', 'nk_band', 'nk_wall']), '너울끝섬 낚시 200번'),
    'ah_ninewater_dragon': (ER('fish', 150, AH), '아홉물굽이 낚시터에서 낚시 150번'),
    'ah_sunset_jelly': (ER('explore', 200, ['gr_lowtown']), '해 멈춘 아랫마을 탐색 200번'),
    'ah_lotuslamp_butterfly': ({'by': 'shop'}, UG_SRC),
    'ah_tea_egg_ghost': (E('craft', 300, line='cooking'), '요리 300번'),
    'ah_sunhalo_spirit': (EP('explore', 300, 'dawn'), '해돋이에 탐색 300번'),
    'ah_lotuscrown_wisp': ({'by': 'side', 'q': ['epi60_ahop_4']}, '뒷이야기·물레터 넷째 편을 마치기'),
    'ah_blue_dokkaebi': ({'by': 'side', 'q': ['epi60_ahop_6']}, '뒷이야기·물레터 여섯째 편을 마치기'),
    'ah_sand_mirage': (ER('gather', 200, ['rb_ashdyke']), '재받이 담 채집 200번'),
    'ah_water_hanji': ({'by': 'shop'}, UG_SRC),
    'ah_white_samjogo': ({'by': 'shop'}, TWIN_SHOP),
    'ah_silver_wingwolf': ({'by': 'gap', 'need': 'boss_key'}, '6.0 깊은 판 처치 10번'),
    'ah_coral_afghan': ({'by': 'raid', 'k': 'raid', 'n': 30}, '뱃길 습격을 30번 물리치기'),
    'ah_teal_phoenix': ({'by': 'gap', 'need': 'twin_final'}, '「짝 잃은 섬지기」를 처음 쓰러뜨리기'),
    'ah_obsidian_lizard': ({'by': 'shop'}, UG_SRC),
    'ah_sapphire_bead_snake': (E('shop_buy', 50, shop=SHOP), '물레터 상점에서 물건 사기 50번'),
    'ah_orchid_mantis': (ER('gather', 200, ['gr_lowtown']), '해 멈춘 아랫마을 채집 200번'),
    'ah_iron_ant': ({'by': 'trade', 'k': 'trade:bs_town', 'n': 10000}, '화덕골 선창에서 교역품을 정가 합 10,000전어치 팔기'),
    'ah_white_sangun': ({'by': 'gap', 'need': 'boss_key'}, '6.0 깊은 판 처치 10번'),
    'ah_stormcloud_dragon': ({'by': 'shop'}, TWIN_SHOP),
    'ah_white_goat': ({'by': 'guard', 'regs': ['rb_ashdyke'], 'k': 'guard:rb_ashdyke', 'n': 200}, '재받이 담 토벌 200번'),
    'ah_rust_rhino': ({'by': 'float', 'n': 60}, '등불 편지를 60번 띄우기'),
    'ah_ember_bulgasari': ({'by': 'craft', 'tier': 11, 'cats': ['weapon', 'armor'], 'n': 1}, '11단계 무기·방어구를 처음 만들기'),
    'ah_obsidian_goat': ({'by': 'gap', 'need': 'boss_key'}, '6.0 깊은 판 처치 5번'),
    'ah_tank_mountain_turtle': ({'by': 'project', 'key': 'c:ahop', 'n': 5}, '물레터 공동 사업 5단계'),
    'ah_snow_mammoth': (ER('fish', 100, ['ah_mill']), '물레터 낚시 100번'),
}
GAP_NOTE = {
    'side_quest': '6.0 보조 퀘스트 id가 아직 없음 — by side, q에 그 땅 보조 퀘스트를 모두 넣으면 엔진 손질 없음(빈 q는 셈 0 = 바로 열림이라 넣지 않음)',
    'feast_port': '나눔 잔칫상 셈(feast_full)이 항구를 가리지 않음 — 항구별 셈 키를 더하거나 「잔칫상 10번」으로',
    'twin_summon': '쌍둥이섬 소동 처치 셈 — 섬 엔진(gen_60/island, 재설계 중)의 처치 기록(world_isle_marks.cnt)을 읽는 by 갈래 하나',
    'twin_shop': '쌍둥이섬 교환 — 섬 교환 물품(by shop)으로 두면 엔진 손질 없음',
    'twin_final': '섬지기 처치 — 합동 토벌 엔진(raid, boss_key isle_final)이라 world_gw_records에 안 남음. 섬 엔진 셈을 읽는 by 갈래 하나',
    'gather_region': '채집 기록(world_events gather)에 region_id가 없음 — world_field_gather payload에 region_id 한 칸 더하면 by ev 규칙으로 바로 셈',
    'craft_region': '제작 기록에 장소가 없음 — 「요리 100번」으로 바꾸거나 payload에 region_id',
    'boss_key': '「6.0 깊은 판」 보스가 아직 없음(이야기 보스 겹성·온결은 설계·엔진 없음) — 보스가 생기면 by boss, boss 키만 채움',
    'voyage': '항해 횟수 셈 없음 — world_trade_voyages 끝남에 tally 키',
    'trade_count': '교역품 판 횟수 셈 없음(by trade는 항구별 정가 합) — 「물레터 항구 교역 n전」으로 바꾸면 손질 없음',
    'float_port': '등불 띄우기 셈(float)이 항구를 가리지 않음',
}
