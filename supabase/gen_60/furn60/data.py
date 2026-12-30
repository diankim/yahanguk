SHOPS = ['capital_market', 'astral_market', 'frontier_market', 'night_office_store', 'north_market', 'river_market', 'south_market', 'underworld_market']
SHOP60 = 'ah_mill_shop'

SQL_SRC = {'shop', 'shop60', 'drop_normal', 'drop_guardian', 'raid_world'}
PROPOSE_SRC = {
    'isle_token': '쌍둥이섬 징표 교환(12/30 결정 — 소동에서 모은 징표로 장비·기술·탈것·꾸미기를 바꾸는 판에 가구 칸)',
    'well_token': '깊은 우물 징표 교환(5.0 우물 교환 판에 가구 칸)',
    'beast': '거대 짐승 돌봄 단계 보상(5.0 beast 마당 표 옆)',
    'village': '마을 단계 보상(5.0 village 표 옆)',
    'regular': '연담 인물 6.0 이야기 기념품(yeondam60.md 안 A·C)',
    'project': '공동 사업 「물레터 돌리기」 단계 비고(세력 비고 stage_need처럼)',
    'quest': '6.0 보조 퀘스트·뒷이야기 마지막 장면 보상',
    'ultimate': '새 무용담 교환 판 벽걸이 액자(12/30 결정 — 그림이 담긴 액자 가구)',
}
DOMAINS_60 = ['ahop', 'isle']


FUR = {
    'f6_spindle_chair': ('shop', 'carpentry', 1, {'wood': 4, 'resin': 1}),
    'f6_knit_pouf': ('shop', 'weaving', 1, {'silk': 2, 'river_reed': 3}),
    'f6_floor_cushions': ('shop', 'weaving', 1, {'silk': 3, 'herb': 1}),
    'f6_round_side': ('shop', 'carpentry', 1, {'wood': 3, 'lacquer': 1}),
    'f6_paper_floorlamp': ('shop', 'sealing', 1, {'seal_paper': 3, 'wood': 2}),
    'f6_iron_lantern': ('shop', 'smithing', 1, {'ore': 4, 'resin': 1}),
    'f6_snake_plant': ('shop', 'weaving', 1, {'river_reed': 3, 'herb': 3}),
    'f6_baskets': ('shop', 'weaving', 1, {'river_reed': 6}),
    'f6_ladder_shelf': ('shop', 'carpentry', 1, {'wood': 4, 'silk': 1}),
    'f6_pet_bed': ('shop', 'leatherwork', 1, {'silk': 2, 'river_reed': 2}),
    'f6_pet_bowls': ('shop', 'artifice', 1, {'ore': 2, 'wood': 1}),
    'f6_pet_yarn': ('shop', 'weaving', 1, {'river_reed': 2, 'silk': 2}),
    'f6_s_dried_vase': ('shop', 'artifice', 1, {'ore': 2, 'herb': 2}),
    'f6_s_succulent': ('shop', 'alchemy', 1, {'ore': 2, 'herb': 3}),
    'f6_s_jar_candle': ('shop', 'alchemy', 1, {'resin': 2, 'herb': 1, 'ore': 1}),
    'f6_s_fruit': ('shop', 'cooking', 1, {'wood': 2, 'herb': 3}),
    'f6_s_book_candle': ('shop', 'weaving', 1, {'seal_paper': 3, 'resin': 1, 'ore': 1}),
    'f6_r_jute': ('shop', 'weaving', 1, {'river_reed': 7}),
    'f6_r_runner': ('shop', 'weaving', 1, {'silk': 3, 'river_reed': 2}),

    'f6_rattan_arm': ('drop_normal', 'weaving', 8, {'river_reed': 5, 'lumber': 1, 'silk': 1}),
    'f6_linen_sofa': ('drop_normal', 'weaving', 8, {'silk': 5, 'lumber': 2}),
    'f6_sofa_corner': ('drop_normal', 'weaving', 8, {'silk': 3, 'lumber': 1}),
    'f6_bench_cushion': ('drop_normal', 'carpentry', 8, {'lumber': 3, 'silk': 2}),
    'f6_round_coffee': ('drop_normal', 'carpentry', 8, {'lumber': 4, 'lacquer': 1}),
    'f6_console': ('drop_normal', 'carpentry', 8, {'lumber': 4, 'river_reed': 1}),
    'f6_nest_tables': ('drop_normal', 'smithing', 8, {'iron_ingot': 2, 'lumber': 2}),
    'f6_desk': ('drop_normal', 'carpentry', 8, {'lumber': 4, 'fine_paper': 1}),
    'f6_open_shelf': ('drop_normal', 'carpentry', 8, {'lumber': 5, 'fine_paper': 1}),
    'f6_drum_floorlamp': ('drop_normal', 'smithing', 8, {'iron_ingot': 2, 'silk': 2}),
    'f6_monstera': ('drop_normal', 'alchemy', 8, {'herb': 5, 'ore': 2}),
    'f6_olive_tree': ('drop_normal', 'alchemy', 8, {'herb': 4, 'lumber': 1, 'ore': 2}),
    'f6_pampas_vase': ('drop_normal', 'artifice', 8, {'ore': 3, 'river_reed': 3}),
    'f6_plant_stand': ('drop_normal', 'carpentry', 8, {'lumber': 3, 'herb': 3}),
    'f6_s_ceramics': ('drop_normal', 'artifice', 8, {'ore': 3, 'lacquer': 1}),
    'f6_s_teapot': ('drop_normal', 'smithing', 8, {'iron_ingot': 1, 'ore': 2, 'lumber': 1}),
    'f6_r_berber': ('drop_normal', 'weaving', 8, {'silk': 4, 'spirit_thread': 1}),
    'f6_r_check': ('drop_normal', 'weaving', 8, {'silk': 4, 'herb': 2}),
    'f6_r_sheepskin': ('drop_normal', 'leatherwork', 8, {'silk': 3, 'resin': 1}),
    'f6_cane_screen': ('drop_normal', 'weaving', 8, {'river_reed': 6, 'lumber': 2}),
    'f6_easel': ('drop_normal', 'carpentry', 8, {'lumber': 3, 'fine_paper': 2}),
    'f6_floor_mirror': ('drop_normal', 'carpentry', 8, {'lumber': 3, 'mirror_shard': 1}),
    'f6_pet_tower': ('drop_normal', 'carpentry', 8, {'lumber': 3, 'river_reed': 2, 'silk': 1}),
    'f6_y_bistro': ('drop_normal', 'smithing', 8, {'iron_ingot': 3, 'silk': 1}),
    'f6_y_big_pot': ('drop_normal', 'artifice', 8, {'ore': 5, 'herb': 2}),

    'f6_egg_chair': ('drop_guardian', 'weaving', 15, {'reinforced_lumber': 1, 'river_reed': 6, 'iron_ingot': 2}),
    'f6_low_bed': ('drop_guardian', 'carpentry', 15, {'reinforced_lumber': 2, 'silk': 4}),
    'f6_trav_coffee': ('drop_guardian', 'smithing', 15, {'ore': 8, 'lacquer': 1}),
    'f6_cane_sideboard': ('drop_guardian', 'carpentry', 15, {'reinforced_lumber': 1, 'river_reed': 4, 'lacquer': 2}),
    'f6_clothes_rack': ('drop_guardian', 'weaving', 15, {'lumber': 3, 'silk': 4, 'spirit_thread': 1}),
    'f6_rattan_floorlamp': ('drop_guardian', 'weaving', 15, {'river_reed': 6, 'iron_ingot': 2}),
    'f6_shelf_divider': ('drop_guardian', 'carpentry', 15, {'reinforced_lumber': 2, 'herb': 3}),
    'f6_y_hammock': ('isle_token', None, 55, None),

    'f6_teak_daybed': ('shop60', 'carpentry', 57, {'coconut_fiber': 3, 'twin_palace_tile': 1, 'lumber': 3}),
    'f6_glass_cabinet': ('shop60', 'carpentry', 60, {'still_water_shard': 2, 'lumber': 3, 'mirror_shard': 1}),
    'f6_brass_oil_lamp': ('shop60', 'smithing', 58, {'twin_palace_tile': 2, 'iron_ingot': 2}),
    'f6_fish_bowl': ('shop60', 'artifice', 59, {'forkwater_stone': 2, 'still_water_shard': 1, 'lumber': 2}),
    'f6_banana_plant': ('drop_guardian', 'alchemy', 59, {'root_moss': 3, 'ore': 3}),
    'f6_wood_stove': ('drop_guardian', 'smithing', 56, {'cold_ore_crumb': 3, 'iron_ingot': 2}),
    'f6_r_faded': ('drop_guardian', 'weaving', 57, {'fd_hw_true_cinnamon': 1, 'coconut_fiber': 2, 'silk': 3}),
    'f6_s_music_box': ('raid_world', 'artifice', 58, {'twin_palace_tile': 1, 'spirit_thread': 2, 'reinforced_lumber': 1}),
}
WALL = {
    'f6_w_shelf': ('shop', 'carpentry', 1, {'wood': 3, 'ore': 1}),
    'f6_w_macrame': ('shop', 'weaving', 1, {'silk': 2, 'wood': 1}),
    'f6_w_plates': ('shop', 'artifice', 1, {'ore': 3, 'herb': 1}),
    'f6_w_clock': ('shop', 'carpentry', 1, {'wood': 2, 'ore': 2}),
    'f6_w_hanging_plant': ('shop', 'alchemy', 1, {'herb': 3, 'ore': 1}),
    'f6_w_fabric': ('shop', 'weaving', 1, {'silk': 2, 'wood': 2}),
    'f6_w_round_mirror': ('drop_normal', 'carpentry', 8, {'lumber': 2, 'mirror_shard': 1}),
    'f6_w_gallery': ('drop_normal', 'sealing', 8, {'lumber': 2, 'fine_paper': 2}),
    'f6_w_sconce': ('drop_normal', 'smithing', 8, {'iron_ingot': 1, 'resin': 1}),
    'f6_w_curtain_window': ('drop_normal', 'weaving', 8, {'lumber': 2, 'silk': 3}),
    'f6_w_arch_mirror': ('drop_guardian', 'smithing', 15, {'iron_ingot': 2, 'mirror_shard': 1}),
    'f6_w_seven': ('ultimate', None, 60, None),
}
PAPER = {
    'f6_p_limewash': ('shop', 'alchemy', 1, {'herb': 2, 'ore': 2}),
    'f6_p_wainscot': ('drop_normal', 'carpentry', 8, {'lumber': 2, 'herb': 2}),
    'f6_p_terra': ('drop_normal', 'alchemy', 8, {'ore': 3, 'herb': 2}),
    'f6_p_ink': ('drop_guardian', 'alchemy', 15, {'ore': 3, 'spirit_dust': 1}),
    'f6_p_walnut': ('drop_guardian', 'carpentry', 15, {'lumber': 3, 'lacquer': 1}),
}
GROUND = {
    'f6_g_terracotta': ('shop', 'alchemy', 1, {'ore': 3, 'herb': 1}),
    'f6_g_oak_plank': ('drop_normal', 'carpentry', 8, {'lumber': 4, 'resin': 1}),
    'f6_g_walnut': ('drop_normal', 'carpentry', 8, {'lumber': 4, 'lacquer': 1}),
    'f6_g_checker': ('drop_normal', 'smithing', 8, {'ore': 4, 'spirit_dust': 1}),
    'f6_g_travertine': ('drop_guardian', 'smithing', 15, {'ore': 6, 'resin': 1}),
}
SRC_LABEL = {'shop': '본토 상점', 'shop60': '물레터 장', 'drop_normal': '토벌 드롭', 'drop_guardian': '우두머리 토벌·원정', 'raid_world': '서버 보스', **{k: v.split('(')[0] for k, v in PROPOSE_SRC.items()}}
FIELD_KO = {'carpentry': '목공', 'weaving': '직조', 'artifice': '법구 공예', 'smithing': '단조', 'alchemy': '연금', 'leatherwork': '가죽 공예', 'sealing': '봉인 공예', 'cooking': '요리'}
