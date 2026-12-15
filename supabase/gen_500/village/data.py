VILLAGES = [
    dict(key='gureum', name='구름성', region='gr_city', terr='gureum', kinds=['bird', 'ward', 'sky'], stages=3, cap=6, cook=['hw_barley_ball', 'hw_flatbread'],
         area=['gr_ledge', 'gr_ridge', 'gr_cliff', 'gr_pavilion'], yard='hf_y_v_gureum',
         why='시간이 어긋나 새벽 종과 기도 깃발 줄이 끊겼고, 높은 길이 무너져 망루가 비었습니다.'),
    dict(key='pulbaram', name='대추샘', region='rb_spring', terr='pulbaram', kinds=['shell', 'venom', 'breaker', 'giant'], stages=4, cap=8, cook=['hw_goby_crisp', 'hw_flatbread'],
         area=['rb_salt', 'rb_glass', 'rb_shrine', 'rb_iron', 'rb_vault'], yard='hf_y_v_pulbaram',
         why='대상 길이 끊겨 숙소가 비고, 샘이 말랐고, 깨진 사당 둘레가 버려졌습니다.'),
    dict(key='bamul', name='밤울림골', region='bu_town', terr='bamul', kinds=['swarm', 'shadow', 'wood'], stages=3, cap=6, cook=['hw_flatbread', 'hw_rice_cookie'],
         area=['bu_bend', 'bu_ledge', 'bu_lab'], yard='hf_y_v_bamul',
         why='물이 빠진 옛 물길 턱과 막힌 수로, 빛 없는 굴방만 남았습니다.'),
    dict(key='neoul', name='너울끝섬', region='nk_isle', terr='neoul', kinds=['water', 'mirror', 'ghost'], stages=3, cap=6, cook=['hw_rice_cookie', 'hw_goby_crisp'],
         area=['nk_reed', 'nk_band', 'nk_turn', 'nk_wall'], yard='hf_y_v_neoul',
         why='고향 돌을 잃은 섬 사람들이 떠났고, 부두는 물에 잠기고, 석호는 거울처럼 흐려졌습니다.'),
]
YARD_ALL = 'hf_y_v_all'

KIND_NAME = {'bird': '비금', 'ward': '금주', 'sky': '천상', 'shell': '갑각', 'venom': '독충', 'breaker': '파봉', 'giant': '거괴',
             'swarm': '군충', 'shadow': '은형', 'wood': '목령', 'water': '수귀', 'mirror': '경요', 'ghost': '영귀'}
ART = {'bird': 'bigeum', 'ward': 'geumju', 'sky': 'cheonsang', 'shell': 'gapgak', 'venom': 'dokchung', 'breaker': 'pabong', 'giant': 'geogoe',
       'swarm': 'gunchung', 'shadow': 'eunhyeong', 'wood': 'mokryeong', 'water': 'sugwi', 'mirror': 'gyeongyo', 'ghost': 'yeonggwi'}

KINDS = {
    'bird': dict(mats=['thin_reed', 'ridge_stone_lichen', 'fd_hw_walnut'], act={'t': 'search', 'quiet': True}, ship='fd_buckwheat'),
    'ward': dict(mats=['echo_clay', 'wall_scale', 'red_salt'], act={'t': 'win'}, ship='fd_chestnut'),
    'sky': dict(mats=['glow_pebble', 'shrine_incense_ash', 'ridge_stone_lichen'], act={'t': 'search', 'quiet': True}, ship='fd_greens'),
    'shell': dict(mats=['red_salt', 'scour_sand', 'coral_stone'], act={'t': 'win'}, ship='fd_potato'),
    'venom': dict(mats=['dry_stalk', 'fd_hw_saffron', 'path_moss'], act={'t': 'gather'}, ship='fd_chestnut'),
    'breaker': dict(mats=['mirror_glass_shard', 'red_salt', 'wall_scale'], act={'t': 'win'}, ship='fd_potato'),
    'giant': dict(mats=['dry_stalk', 'coral_stone', 'unfaded_twig'], act={'t': 'win'}, ship='fd_sweet_potato'),
    'swarm': dict(mats=['echo_clay', 'dry_stalk', 'fd_hw_flat_wheat'], act={'t': 'gather'}, ship='fd_sweet_potato'),
    'shadow': dict(mats=['glow_pebble', 'fd_hw_raisin', 'shrine_incense_ash'], act={'t': 'search', 'quiet': True}, ship='fd_mushroom'),
    'wood': dict(mats=['path_moss', 'breath_mushroom', 'thin_reed'], act={'t': 'gather'}, ship='fd_deodeok'),
    'water': dict(mats=['coral_stone', 'scour_sand', 'fd_hw_island_lime'], act={'t': 'fish'}, ship='fd_minari'),
    'mirror': dict(mats=['scour_sand', 'wall_scale', 'mirror_glass_shard'], act={'t': 'fish'}, ship='fd_lotus_root'),
    'ghost': dict(mats=['coral_stone', 'shrine_incense_ash', 'glow_pebble'], act={'t': 'fish'}, ship='fd_greens'),
}
ACT_NAME = {'search': '탐색', 'quiet': '조용히 살피기 탐색', 'win': '토벌', 'gather': '채집', 'fish': '낚시'}

NATURES = {'blunt': '무뚝뚝', 'chatty': '수다', 'easy': '느긋', 'fussy': '깐깐', 'warm': '다정', 'brag': '허풍', 'shy': '수줍', 'brave': '씩씩'}
JOBS = {
    'boat': dict(name='뱃사공', field='carpentry', prop='oar', items=['hf_hw_pado_bench', 'hf_hw_kit_waterjar', 'hf_hw_pado_perch'], ask=['resin', 'river_reed']),
    'herb': dict(name='약초꾼', field='alchemy', prop='basket', items=['calm_brew', 'purify_water'], ask=['herb', 'medicine_base']),
    'smith': dict(name='대장장이', field='smithing', prop='hammer', items=['hf_hw_kit_hearth', 'hf_hw_kit_stove'], ask=['iron_ingot', 'charcoal']),
    'music': dict(name='악사', field='artifice', prop='pipa', items=['hf_hw_tank_small', 'hf_hw_bulssi_lamp'], ask=['wood', 'silk']),
    'cook': dict(name='요리사', field='cooking', prop='ladle', items=['hw_leaf_rice', 'hw_rice_cookie', 'hw_barley_ball'], ask=['fd_rice', 'fd_garlic']),
    'scribe': dict(name='글쟁이', field='weaving', prop='brush', items=['hf_hw_dalmaji_moon_scroll', 'hf_hw_waxdye_cloth'], ask=['seal_paper', 'inkstone']),
    'knit': dict(name='뜨개꾼', field='weaving', prop='yarn', items=['hf_hw_floor_cushions', 'hf_hw_nunmaru_rug', 'hf_hw_wash_basket'], ask=['talisman_thread', 'silk']),
    'star': dict(name='별지기', field='artifice', prop='telescope', items=['hf_hw_haeoreum_lamp_tower', 'hf_hw_bulssi_lamp'], ask=['spirit_dust', 'glow_pebble']),
}

NAMES = {
    'bird': ['나래', '하늬', '깃솔', '휘루', '바루', '새롬', '솔깃', '가비', '다래', '버들', '휘리', '보라깃', '마루새', '소리개', '날렵', '깃담'],
    'ward': ['무쇠', '돌쇠', '구리', '놋이', '단단', '굳세', '돌담', '쇠북', '방울', '가마', '동이', '덩이', '쇠별', '놋방울', '든든', '모루'],
    'sky': ['별이', '한울', '해솔', '달빛', '은하', '미리내', '하람', '빛나', '새별', '단비', '하늘', '샛별', '누리', '소담', '구름결', '흰깃'],
    'shell': ['소라', '집게', '딱지', '바지락', '모래', '게발', '꽃게', '가재', '고둥', '투구', '조가', '등딱', '굴껍', '단단껍', '갯돌', '조개'],
    'venom': ['쏘미', '가시', '따끔', '노랑', '침이', '거미', '실바', '반딧', '보리', '사각', '몽글', '오색', '줄무', '나비', '꿀침', '독초'],
    'breaker': ['우람', '쾅쇠', '돌깨', '뚝심', '방망', '우뚝', '불끈', '덜컹', '단숨', '쿵이', '와르', '장대', '버럭', '깨비', '바윗돌', '뿔쇠'],
    'giant': ['큰돌', '산이', '너럭', '태산', '둥치', '덩실', '바위솔', '무던', '느릿', '태평', '묵직', '산마루', '두툼', '너른', '듬직', '큰바위'],
    'swarm': ['붕붕', '꿀이', '잉잉', '송이', '떼구', '꽃별', '날래', '부지', '웅이', '달콤', '노랑벌', '밀랍', '앵앵', '꿀단', '방실', '소복'],
    'shadow': ['그늘', '숨이', '어스름', '살금', '검댕', '밤비', '소곤', '몰래', '땅거미', '흐림', '슬쩍', '어둑', '은밤', '짙음', '조용', '희끗'],
    'wood': ['솔잎', '이끼', '버섯', '뿌리', '가지', '잎새', '도토리', '느티', '오동', '고사리', '새싹', '등걸', '옹이', '푸름', '덩굴', '참나무'],
    'water': ['물결', '너울', '여울', '물비늘', '잔물', '파랑', '샘물', '이슬', '해초', '물보라', '윤슬', '소용', '물방울', '갯벌', '산호', '물안개'],
    'mirror': ['거울', '비춤', '맑음', '반짝', '유리', '빛살', '옥빛', '달거울', '은빛', '결이', '투명', '영롱', '비침', '해맑', '아롱', '맑은솔'],
    'ghost': ['넋이', '등불', '아련', '희미', '흰빛', '하얀', '연기', '소망', '기억', '그리움', '바람결', '은은', '초롱', '아스라', '꿈결', '흰그늘'],
}

SLOTS = [
    ('m1', 'mat', 70), ('m2', 'mat', 70), ('m3', 'mat', 70),
    ('c1', 'cook', 25), ('c2', 'job', 25),
    ('h1', 'area', 320), ('h2', 'kind', 320),
    ('s1', 'ship', 400),
]
SLOT_GROUP = {'mat': 'mat', 'cook': 'home', 'job': 'home', 'area': 'hand', 'kind': 'hand', 'ship': 'ship'}
GROUP_NAME = {'mat': '집 재료', 'home': '살림', 'hand': '손 보태기', 'ship': '뱃짐'}

RULES = dict(
    hq='hq_yard', day_div=10, share_min=0.01,
    aff=dict(talk=8, gift=10, liked=18, ask=12, stages=[0, 50, 150, 300], ask_from=1, ask_p=0.5, ask_n=[2, 3]),
    talk=dict(time_p=0.25, weather_p=0.2, tired_hp=35, erosion=55, far_min=60, long_days=7, mem=40),
    style='ns:1052', style_name='온마을',
)

TITLES = [
    ('vl_gureum', '구름성의 오랜 벗', 'home', '구름성 망루 아래에 이름을 아는 이웃이 생겼다.', '구름성 주민 한 명과 친밀도 300을 채운다', {'village': 'bond', 'v': 'gureum', 'n': 1}, 3),
    ('vl_pulbaram', '대추샘의 오랜 벗', 'home', '대추샘 안마당에 늘 비워 두는 깔개가 하나 생겼다.', '대추샘 주민 한 명과 친밀도 300을 채운다', {'village': 'bond', 'v': 'pulbaram', 'n': 1}, 3),
    ('vl_bamul', '밤울림골의 오랜 벗', 'home', '밤울림골 종소리 가운데 나를 부르는 소리가 하나 섞였다.', '밤울림골 주민 한 명과 친밀도 300을 채운다', {'village': 'bond', 'v': 'bamul', 'n': 1}, 3),
    ('vl_neoul', '너울끝섬의 오랜 벗', 'home', '너울끝섬 사람이 고향 돌 하나를 쥐여 주었다.', '너울끝섬 주민 한 명과 친밀도 300을 채운다', {'village': 'bond', 'v': 'neoul', 'n': 1}, 3),
    ('vl_all13', '열세 집의 이웃', 'users', '열세 갈래 주민 모두가 이름을 불러 주는 사람.', '열세 갈래 주민과 저마다 친밀도 300을 채운다', {'village': 'kinds', 'n': 13}, 4),
    ('vl_first', '첫 상량', 'hammer', '주민의 집 한 채에 힘을 보탰다.', '주민의 집 한 채에 보탠 몫이 목표의 1%를 넘은 채 이사를 맞는다', {'village': 'houses', 'n': 1}, 1),
    ('vl_ten', '마을 일꾼', 'hammer', '열 채의 집이 그 손을 거쳐 섰다.', '주민의 집 열 채에 저마다 목표의 1% 넘게 보탠다', {'village': 'houses', 'n': 10}, 3),
]
