TOKENS = {'floor': 1, 'boss': 3, 'week': 1}

SETS = [
    ('마른 우물 탐사대', [('top:well_jacket', 60), ('bottom:well_jodhpur', 50), ('acc:well_helmet', 40), ('acc:well_goggles', 30)]),
    ('오아시스 물장수', [('top:well_waterseller', 60), ('bottom:well_shalwar', 50), ('acc:well_fez', 30), ('acc:well_dallah', 30)]),
    ('밤울림 춤꾼', [('top:well_dancer', 80), ('bottom:well_dancer', 60), ('acc:well_coinveil', 40), ('acc:well_faceveil', 40)]),
    ('물길 타일 무늬', [('top:well_tile_top', 100), ('top:well_tile_cape', 120), ('bottom:well_tile', 80)]),
    ('깊은 물빛 잠수꾼', [('top:well_diver', 100), ('bottom:well_diver', 80), ('acc:well_divehelm', 100), ('acc:well_diveknife', 40)]),
    ('바닥 궁 임금의 옷', [('top:well_royal', 200), ('bottom:well_royal', 160), ('acc:well_turban', 150), ('acc:well_jambiya', 80)]),
    ('우물 문지기 탈', [('acc:well_mask_water', 60), ('acc:well_mask_mist', 80), ('acc:well_mask_mirror', 100), ('acc:well_mask_venom', 120),
                ('acc:well_mask_stone', 150), ('acc:well_mask_floor', 200)]),
    ('물길 장터 장신구', [('acc:well_goggles_ember', 40), ('acc:well_goggles_sky', 40), ('acc:well_goggles_peach', 40), ('acc:well_goggles_black', 40),
                ('acc:well_goggles_rainbow', 60), ('acc:well_upgog_teal', 50), ('acc:well_upgog_ember', 50), ('acc:well_upgog_black', 50),
                ('acc:well_monocle', 60), ('acc:well_monocle_l', 60), ('acc:well_eyepatch', 40), ('acc:well_eyepatch_r', 40),
                ('acc:well_masque', 120), ('acc:well_side_hahoe', 80), ('acc:well_sprout', 30)]),
]
NEED_BOTTOM = {'top:well_royal', 'bottom:well_royal', 'acc:well_turban', 'acc:well_jambiya', 'acc:well_mask_floor'}

DYE_PRICE = 25

YARD = [
    ('hf_y_well_relic', 'y_well_relic', '우물 유물 진열장', 2, 1, 4, 100,
     '깊은 우물 바닥에서 건진 유물을 늘어놓는 마당 진열장입니다. 놓아 두면 집주인이 건진 유물이 저절로 자리를 찾아 들고, 열두 점이 다 모이면 진열장이 은은하게 빛납니다.'),
    ('hf_y_my_well', 'y_my_well', '내 마당 우물', 2, 2, 4, 60,
     '마른 우물을 닮은 작은 마당 우물입니다. 집주인이 깊은 우물에서 내려간 만큼 물빛이 차오르고 두레박 등불이 밝아집니다(다섯 단계).'),
]
MY_WELL_STEPS = [0, 30, 80, 150, 200]

FIRST = [
    ('frame', 'fr_well', '두레박줄', 'legend', 50, '깊은 우물 50층에 닿는다', 1160),
    ('seal', 'sl_well', '낙관 「井」', 'legend', 200, '깊은 우물 바닥(200층)에 닿는다', 1161),
]
NAME_STYLE = ('ns:1053', '우물 바닥빛', 150)

SKINS = [
    ('wl_kingfisher', 'baby_crow', '두레박 물총새', 1),
    ('wl_olm', 'baby_croc', '우물 바닥 흰 영원', 3),
    ('wl_meerkat', 'little_ferret', '물길 지킴이 미어캣', 5),
    ('wl_damselfly', 'dragonfly', '깊은 물빛 실잠자리', 10),
]
