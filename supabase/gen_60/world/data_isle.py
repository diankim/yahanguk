TERR = 'isle'
REALM = 'isle'
LV = 55
MON_CAP = 55
CLIMATE = {'clear': 30, 'cloudy': 25, 'rain': 15, 'fog': 15, 'wind': 15}

POS = {
    'isle_mulcham': (470, 470), 'isle_pine': (430, 420), 'isle_flat': (520, 430),
    'isle_gaet': (580, 390), 'isle_coral': (610, 430), 'isle_peak': (520, 360),
}
LINKS = {
    'isle_mulcham': ['isle_pine', 'isle_flat'],
    'isle_pine': ['isle_mulcham', 'isle_flat', 'isle_peak'],
    'isle_flat': ['isle_mulcham', 'isle_pine', 'isle_gaet', 'isle_coral'],
    'isle_gaet': ['isle_flat', 'isle_coral'],
    'isle_coral': ['isle_gaet', 'isle_flat', 'isle_peak'],
    'isle_peak': ['isle_pine', 'isle_coral'],
}
OUTER = {'isle_mulcham': 'nine_lighthouse', 'isle_gaet': 'pd_city'}
EL = {'isle_mulcham': 0, 'isle_pine': 1, 'isle_flat': -1, 'isle_gaet': 0, 'isle_coral': 0, 'isle_peak': 3}
DANGER = {'isle_mulcham': 6, 'isle_pine': 8, 'isle_flat': 8, 'isle_gaet': 6, 'isle_coral': 9, 'isle_peak': 10}
REST = {'isle_mulcham': ('물참 나루 섬 객방', 'inn', 150, 2), 'isle_gaet': ('갯마당 나루 섬 객방', 'inn', 150, 2)}
SHOP = {'isle_mulcham': ('isle_mulcham_shop', '물참 나루 국밥집 좌판'), 'isle_gaet': ('isle_gaet_shop', '갯마당 나루 대발 좌판')}

DESC = {
    'isle_mulcham': '갯돌을 쌓은 둑 하나와 초가 몇 채가 전부인 맏섬 나루다. 국밥집 굴뚝에서 돼지 뼈 우리는 냄새가 둑 위까지 퍼지고, 말뚝마다 삼 끈이 감겨 있다.',
    'isle_pine': '갯솔이 덮은 맏섬 둔덕이다. 돌담 밭 사이로 작은 사당이 앉아 있고, 꼭대기 소나무 한 그루가 바다 건너 아우섬 쪽으로 몸을 기울이고 서 있다.',
    'isle_flat': '두 섬 사이 썰물에만 드러나는 갯벌이다. 썩은 말뚝 열두 개가 갯벌 한가운데에 둥글게 박혀 있고, 물이 빠지면 갯골마다 쪼르륵 물 빠지는 소리가 난다.',
    'isle_gaet': '흰 산호 돌을 쌓아 지은 아우섬 나루다. 볕을 받으면 돌담이 하얗게 빛나고, 대발 그늘 아래 물동이가 줄지어 놓여 있다.',
    'isle_coral': '야자수가 하늘을 덮은 아우섬 숲이다. 발밑은 온통 흰 산호 돌이고, 돌 틈으로 바닷물이 숨 쉬듯 드나든다. 막힌 틈과 맑게 우는 틈이 섞여 있다.',
    'isle_peak': '두 섬 꼭대기를 함께 이르는 이름이다. 봉우리마다 바위 하나가 서로를 향해 기울어 서 있고, 두 바위 사이 하늘에서 바람이 피리처럼 운다.',
}
NAMES = {'isle_mulcham': '물참 나루', 'isle_pine': '맏섬 솔둔덕', 'isle_flat': '잇갯벌', 'isle_gaet': '갯마당 나루', 'isle_coral': '아우섬 산호그늘', 'isle_peak': '짝봉우리'}
TYPE = {'isle_mulcham': 'river_port', 'isle_pine': 'coast', 'isle_flat': 'coast', 'isle_gaet': 'river_port', 'isle_coral': 'coast', 'isle_peak': 'mountain_pass'}
THEME = {'isle_mulcham': 'water', 'isle_pine': 'wild', 'isle_flat': 'water', 'isle_gaet': 'water', 'isle_coral': 'water', 'isle_peak': 'mountain'}

NODES = {
    'isle_mulcham': [['물참 나루 갯돌 둑'], ['국밥집 처마 밑', '삼 끈 감긴 말뚝 줄']],
    'isle_gaet': [['갯마당 나루 산호 둑'], ['대발 그늘 물동이 줄', '우물 아이 손자국 돌']],
    'isle_pine': [
        ['솔둔덕 들머리 돌담길'],
        ['돌담 밭 사이 오솔길', '갯솔 그늘 작은 사당'],
        ['순비기 덮인 모래 둔덕', '갯가마귀 앉는 돌담', '송진 흐르는 갯솔 숲', '돌미역 붙은 갯바위'],
        ['짝솔 오르는 비탈', '끈 삭은 가지 아래', '바람 드센 돌담 끝', '둔덕 허리 옛 봉화대', '가마귀 둥지 고목', '바다 내려다보는 너럭바위'],
        ['짝솔 밑동', '가장 높은 돌담 위', '조개껍데기 묻힌 흙', '솔방울 쌓인 구덩이', '사당 뒤 이끼 장승', '둔덕 끝 낭떠러지', '삼 끈 걸린 마른 가지', '아우섬 보이는 꼭대기'],
    ],
    'isle_flat': [
        ['맏섬 쪽 말뚝 길 끝'],
        ['발목 빠지는 갯벌 가', '물 빠지는 갯골 어귀'],
        ['짝조개 묻힌 펄', '집게 굴 많은 물골 둑', '짠 갈대 우거진 가장자리', '썰물에 드러난 모래톱'],
        ['가운데 물골 앞', '안개 내려앉는 갯벌', '따개비 덮인 옛 말뚝', '아우섬 쪽 물골 둑', '신을 먹는 무른 펄', '장꾼 짐 묻힌 자리'],
        ['열두 말뚝 장터 한가운데', '가장 깊은 물골 바닥', '밀물이 먼저 차는 굽이', '썩은 말뚝 밑동', '두 섬 장꾼 짐 풀던 터', '물골 왕집게 굴', '갈대 끝 갯새 둥지', '돌다리 놓일 자리'],
    ],
    'isle_coral': [
        ['산호그늘 들머리 흰 돌길'],
        ['야자 그늘 아래 산호 돌담', '숨 쉬는 산호 틈'],
        ['막힌 틈 늘어선 돌담', '야자 섬유 말리는 터', '맑게 우는 산호 돌', '샘 소금 앉은 바위'],
        ['비늘 박힌 죽은 틈', '산호 돌담 그림자 길', '빗물 고인 산호 웅덩이', '산호 틈 샘 둘레', '야자 뿌리 감긴 돌', '잠수꾼 망치 두던 자리'],
        ['가장 깊은 산호 굴 어귀', '흰 산호가 무너진 틈', '샘 막은 비늘 더미', '물소리 가장 굵은 틈', '야자 꼭대기 바람길', '그림자 어부 앉던 바위', '빛나는 산호 그늘', '물 길어 나르던 비탈'],
    ],
    'isle_peak': [
        ['봉우리 오르는 바람길'],
        ['바람 이끼 붙은 바위', '봉우리 허리 벌집 틈'],
        ['구르는 돌 떨어지는 비탈', '두 섬 보이는 바위 턱', '짝바위 돌가루 쌓인 곳', '바람 피리 우는 틈'],
        ['맏섬 봉우리 짝바위 밑', '아우섬 봉우리 짝바위 밑', '돌거북 웅크린 틈', '반쪽 조개 끼운 바위', '연 걸린 마른 덤불', '바람지기 지나는 능선'],
        ['두 바위 사이 하늘 아래', '섬지기 마당 들머리', '짝바위 가장 높은 등', '바람이 멎는 자리', '봉우리 꿀 흐르는 벌집 바위', '구르는 바위등 굴', '두 봉우리 잇는 능선 끝', '돌가루 날리는 벼랑'],
    ],
}

SPOT_ADJ = {
    'isle_mulcham': ['갯돌 쌓은', '삼 끈 감긴', '국밥 냄새 밴', '말뚝 선', '초가 처마 낀'],
    'isle_gaet': ['흰 산호 쌓은', '대발 그늘 진', '물동이 줄 선', '손자국 남은', '야자 잎 엮은'],
    'isle_pine': ['갯솔 우거진', '돌담 두른', '순비기 덮인', '송진 흐르는', '바람 드센', '가마귀 앉은', '끈 걸린', '사당 곁', '모래 둔덕진', '돌미역 붙은', '아우섬 바라보는'],
    'isle_flat': ['썰물에 드러난', '말뚝 박힌', '짝조개 묻힌', '짠 갈대 선', '물골 낀', '따개비 덮인', '안개 내린', '무른 펄 진', '집게 굴 뚫린', '장꾼 짐 묻힌', '밀물 먼저 드는'],
    'isle_coral': ['흰 산호 깔린', '야자 그늘 진', '맑게 우는', '비늘 박힌', '샘 소금 앉은', '산호 돌담 두른', '빗물 고인', '야자 뿌리 감긴', '숨 쉬는', '잠수꾼 다니는', '물소리 굵은'],
    'isle_peak': ['바람 우는', '돌가루 날리는', '벌집 박힌', '바람 이끼 붙은', '짝바위 기운', '구르는 돌 많은', '능선 낀', '두 섬 보이는', '연 걸린', '반쪽 조개 끼운', '꼭대기 가까운'],
}

POOL = {
    'isle_mulcham': {'water': ['isle_sea_mustard', 'isle_pair_clam', 'blue_salt'], 'supplies': ['travel_ration', 'isle_sea_mustard', 'herb']},
    'isle_gaet': {'water': ['isle_spring_salt', 'isle_coral_white', 'blue_salt'], 'supplies': ['isle_palm_fiber', 'travel_ration', 'coconut_fiber']},
    'isle_pine': {'wood': ['isle_pine_resin', 'lumber', 'isle_vitex', 'isle_pine_resin'], 'herbs': ['isle_vitex', 'herb', 'isle_pine_resin', 'spirit_dust'],
                  'water': ['isle_sea_mustard', 'blue_salt', 'isle_vitex', 'herb']},
    'isle_flat': {'water': ['isle_mud', 'isle_pair_clam', 'isle_salt_reed', 'blue_salt'], 'herbs': ['isle_salt_reed', 'herb', 'isle_mud', 'spirit_dust'],
                  'relics': ['isle_pair_clam', 'ward_fragment', 'isle_mud', 'seal_paper']},
    'isle_coral': {'water': ['isle_coral_white', 'isle_spring_salt', 'blue_salt', 'isle_palm_fiber'], 'wood': ['isle_palm_fiber', 'coconut_fiber', 'lumber', 'isle_coral_white'],
                   'spirit': ['isle_coral_white', 'spirit_dust', 'ward_fragment', 'isle_spring_salt']},
    'isle_peak': {'ore': ['isle_peak_dust', 'ward_fragment', 'isle_wind_moss', 'spirit_dust'], 'herbs': ['isle_wind_moss', 'isle_peak_honey', 'herb', 'isle_peak_dust'],
                  'spirit': ['isle_peak_dust', 'spirit_dust', 'isle_wind_moss', 'seal_paper']},
}
ENTRY = {
    'isle_mulcham': ('어귀의 갯돌 둑 돌미역 틈', 'water'), 'isle_gaet': ('어귀의 산호 둑 물동이 곁', 'water'),
    'isle_pine': ('어귀의 돌담길 송진 갯솔', 'wood'), 'isle_flat': ('어귀의 말뚝 길 끝 펄', 'water'),
    'isle_coral': ('어귀의 흰 돌길 산호 무더기', 'water'), 'isle_peak': ('어귀의 바람길 이끼 바위', 'herbs'),
}

MONSTERS = {
    'isle_pine': [
        ('isle_m_crow', '솔둔덕 갯가마귀', '나는 생물', 'common', 'bird', 'aerial', '돌담에 떼로 앉아 반짝이는 것을 물어 가는 갯가마귀다. 짝솔에 맨 끈의 조개껍데기를 특히 좋아한다.', {'isle_pine_resin': 1, 'isle_sea_mustard': 1}),
        ('isle_m_beetle', '송진 갑옷 하늘소', '껍질 생물', 'common', 'shell', 'armored', '갯솔 송진을 뒤집어쓰고 굳어 등껍질이 호박처럼 빛나는 하늘소다.', {'isle_pine_resin': 1, 'isle_vitex': 1}),
        ('isle_m_lichen', '돌담 이끼 장승', '요기가 뭉친 것', 'main', 'wood', 'warded', '사당 뒤 돌담에 서 있던 장승에 이끼와 기운이 함께 엉겼다. 해가 높을 때 더 자주 일어선다.', {'isle_vitex': 2, 'isle_pine_resin': 1}),
        ('isle_m_gull', '모래 둔덕 큰 갈매기', '나는 생물', 'main', 'bird', 'aerial', '모래 둔덕 위를 맴돌다 사람 머리 위로 내리꽂는 큰 갈매기다. 날개 끝이 소금에 절어 하얗다.', {'isle_sea_mustard': 2, 'isle_vitex': 1}),
        ('isle_m_pinewraith', '짝솔 그늘 솔방울 도깨비', '지역 우두머리', 'guardian', 'wood', 'boss', '짝솔 밑동 그늘에서 솔방울을 비처럼 퍼붓는 덩치 큰 도깨비다. 끈을 새로 매는 사람을 가장 먼저 노린다.', {'isle_pine_resin': 3, 'isle_vitex': 2, 'spirit_core': 1}),
    ],
    'isle_flat': [
        ('isle_m_crab', '물골 집게', '껍질 생물', 'common', 'shell', 'armored', '물골 둑에 굴을 파고 사는 집게다. 장날 냄새를 맡으면 떼로 몰려나온다.', {'isle_pair_clam': 1, 'isle_mud': 1}),
        ('isle_m_mudskip', '펄 뛰는 짱뚱귀', '물에 사는 것', 'common', 'water', 'tide', '썰물 펄 위를 튀어 다니며 발목을 휘감는 짱뚱어 모습의 요괴다.', {'isle_mud': 1, 'isle_salt_reed': 1}),
        ('isle_m_mistman', '안개 속 장꾼귀', '물에 사는 것', 'main', 'water', 'spectral', '안개 낀 갯벌에서 짐을 이고 걸어오는 장꾼의 모습을 한 넋이다. 가까이 가면 짐 대신 물을 뒤집어씌운다.', {'isle_salt_reed': 2, 'isle_mud': 1}),
        ('isle_m_barnacle', '말뚝 따개비 무리', '껍질 생물', 'main', 'shell', 'reflect', '썩은 말뚝을 하얗게 뒤덮은 따개비가 한 몸처럼 움직인다. 맞은 것을 되튕겨 낸다.', {'isle_pair_clam': 2, 'isle_salt_reed': 1}),
        ('isle_m_flatlord', '갯골 큰 붕장어귀', '지역 우두머리', 'guardian', 'water', 'boss', '가장 깊은 물골 바닥에 몸을 묻고 있다가 밀물과 함께 솟구치는 붕장어귀다.', {'isle_mud': 3, 'isle_pair_clam': 2, 'spirit_core': 1}),
    ],
    'isle_coral': [
        ('isle_m_scale', '틈 막는 비늘 경요', '폭주한 존재', 'common', 'mirror', 'reflect', '산호 틈에 들어앉아 비늘을 박아 물길을 막는 경요다. 비늘마다 상대의 모습이 거꾸로 비친다.', {'isle_coral_white': 1, 'isle_spring_salt': 1}),
        ('isle_m_coralcrab', '흰 산호 소라게', '껍질 생물', 'common', 'shell', 'armored', '흰 산호 조각을 집으로 지고 다니는 소라게다. 다가가면 산호 집 안으로 숨어 꿈쩍하지 않는다.', {'isle_coral_white': 1, 'isle_palm_fiber': 1}),
        ('isle_m_rainghost', '빗속 산호 물귀', '물에 사는 것', 'main', 'water', 'spectral', '비가 내리면 산호 웅덩이에서 일어나는 물귀다. 빗소리에 섞여 다가와 숨을 막는다.', {'isle_spring_salt': 2, 'isle_coral_white': 1}),
        ('isle_m_mirrorfish', '거울 지느러미 경요', '폭주한 존재', 'main', 'mirror', 'warded', '야자 그늘 웅덩이에서 지느러미를 거울처럼 펼치는 경요다. 결계로 몸을 감싼다.', {'isle_palm_fiber': 2, 'isle_spring_salt': 1}),
        ('isle_m_corallord', '산호 굴 그림자 어부', '지역 우두머리', 'guardian', 'water', 'boss', '가장 깊은 산호 굴 어귀에 낚싯대를 드리운 그림자 어부다. 낚싯줄로 사람을 끌어당겨 물에 처박는다.', {'isle_coral_white': 3, 'isle_spring_salt': 2, 'spirit_core': 1}),
    ],
    'isle_peak': [
        ('isle_m_rockback', '봉우리 바위등 두꺼비', '거대한 것', 'common', 'giant', 'armored', '등이 바위처럼 굳은 두꺼비다. 비탈에서 몸을 말아 굴러 내려온다.', {'isle_peak_dust': 1, 'isle_wind_moss': 1}),
        ('isle_m_kite', '바람 우는 날 연', '하늘에 뜬 것', 'common', 'sky', 'aerial', '바람이 우는 날 봉우리 위로 떠오르는 찢어진 연이다. 꼬리 끈으로 사람을 휘감는다.', {'isle_wind_moss': 1, 'isle_peak_honey': 1}),
        ('isle_m_tortoise', '짝바위 틈 돌거북', '거대한 것', 'main', 'giant', 'warded', '짝바위 틈에 끼워진 반쪽 조개들을 등에 붙이고 사는 돌거북이다. 결계처럼 단단한 등을 세운다.', {'isle_peak_dust': 2, 'isle_wind_moss': 1}),
        ('isle_m_windimp', '능선 바람 도깨비', '하늘에 뜬 것', 'main', 'sky', 'spectral', '두 봉우리 능선을 뛰어다니는 바람 도깨비다. 몸이 반쯤 비쳐 칼끝이 스쳐 지나간다.', {'isle_peak_honey': 2, 'isle_wind_moss': 1}),
        ('isle_m_peaklord', '봉우리 바람지기', '지역 우두머리', 'guardian', 'sky', 'boss', '두 봉우리 사이 하늘을 지키는 바람지기다. 날개를 펼치면 바람이 거꾸로 분다.', {'isle_peak_dust': 3, 'isle_peak_honey': 2, 'spirit_core': 1}),
    ],
}
WARDEN = {
    'isle_eye_owl': ('isle_pine', 'bird', '솔둔덕 눈 밝은 솔부엉이', '꼬마 도깨비가 숨긴 보물 둘레를 지키는 솔부엉이다. 고개를 돌리는 쪽마다 눈빛이 번득인다.', {'isle_pine_resin': 2, 'isle_ridge_scale': 1}),
    'isle_eye_heron': ('isle_flat', 'bird', '잇갯벌 눈 밝은 왜가리귀', '갯벌에 한 발로 서서 보물 둘레를 살피는 왜가리귀다. 물골 하나 건너까지 내려다본다.', {'isle_mud': 2, 'isle_ridge_scale': 1}),
    'isle_eye_eel': ('isle_coral', 'water', '산호그늘 눈 밝은 곰치귀', '산호 틈에서 머리만 내밀고 보물 둘레를 지키는 곰치귀다. 그늘이 짙을수록 눈이 밝다.', {'isle_coral_white': 2, 'isle_ridge_scale': 1}),
    'isle_eye_hawk': ('isle_peak', 'sky', '짝봉우리 눈 밝은 바람매', '봉우리 위를 맴돌며 보물 둘레를 내려다보는 바람매다. 바람이 바뀔 때마다 보는 쪽도 바뀐다.', {'isle_peak_dust': 2, 'isle_ridge_scale': 1}),
}

GROUNDS = {
    'isle_pine': [('돌담 밭 오솔길', '돌담 밭 사이로 난 맏섬 들머리 오솔길이다.'), ('송진 흐르는 갯솔 숲', '갯가마귀가 떼 지어 앉는 둔덕 허리 숲이다.'), ('짝솔 밑동', '솔방울 도깨비가 사는 꼭대기 소나무 밑이다.')],
    'isle_flat': [('물 빠지는 갯골 어귀', '썰물 때 드러나는 갯벌 가장자리다.'), ('가운데 물골 앞', '안개가 자주 내려앉는 갯벌 한가운데 물골이다.'), ('열두 말뚝 장터', '썩은 말뚝이 둥글게 박힌 옛 장터 자리다.')],
    'isle_coral': [('야자 그늘 산호 돌담', '야자수 아래 흰 산호 돌담 길이다.'), ('산호 틈 샘 둘레', '물이 솟는 틈과 막힌 틈이 섞인 숲 안쪽이다.'), ('가장 깊은 산호 굴', '그림자 어부가 낚싯대를 드리운 산호 굴 어귀다.')],
    'isle_peak': [('봉우리 바람길', '바람 이끼가 붙은 봉우리 오르는 길이다.'), ('짝바위 밑', '반쪽 조개가 바위 틈마다 끼워진 짝바위 아래다.'), ('두 바위 사이 하늘 아래', '바람지기가 지나는 두 봉우리 사이 능선이다.')],
}

FISH_GROUNDS = [
    ('isle_flat', 'sea', '잇갯벌 물골', '밀물이 드나드는 갯벌 가운데 물골입니다. 물이 들 때마다 바닷고기가 물골을 따라 거슬러 오릅니다.'),
    ('isle_coral', 'lake', '산호 틈 샘', '산호가 바닷물을 걸러 단물로 솟게 한 샘입니다. 귀를 대면 물소리가 맑게 울립니다.'),
]
FISH = [
    dict(id='isle_sea_goby', name='물골 망둑', hab='sea', rar='common', lv=51, phase=None, weather=None, size=(8, 18), bait=True,
         desc='잇갯벌 물골 바닥을 기어 다니는 망둑이다. 짝눈 가자미가 즐겨 먹는다.', recipe=('r_hw_goby_crisp', 'h5_spring_fish')),
    dict(id='isle_sea_mullet', name='짠물 숭어', hab='sea', rar='uncommon', lv=52, phase='dawn', weather=None, size=(30, 60), bait=True,
         desc='썰물이 시작될 때 물골을 거슬러 뛰어오르는 숭어다.', recipe=('r_hw_bream_salt', 'hw_sea_bream')),
    dict(id='isle_sea_rockfish', name='갯바위 볼락', hab='sea', rar='rare', lv=53, phase=None, weather='fog', size=(15, 30), bait=True,
         desc='안개 낀 날 물골 끝 갯바위 그늘에 모이는 볼락이다.', recipe=('r_hw_coconut_fish', 'hw_sea_mackerel')),
    dict(id='isle_sea_eel', name='물골 붕장어', hab='sea', rar='epic', lv=54, phase='dusk', weather=None, size=(60, 120), bait=False,
         desc='땅거미가 지면 물골 바닥 펄에서 몸을 빼내는 붕장어다.', recipe=('r_lt_rod_9__hw_sea_marlin', 'hw_sea_marlin')),
    dict(id='isle_sea_ray', name='쌍지느러미 가오리', hab='sea', rar='legendary', lv=55, phase=None, weather='wind', size=(80, 160), bait=False,
         desc='삭풍이 부는 날 두 섬 사이 물골로 들어오는 가오리다. 지느러미 무늬가 좌우 꼭 같다.', recipe=('r_hf_hw_tank_large__hw_sea_whaleshark', 'hw_sea_whaleshark')),
    dict(id='isle_lake_minnow', name='샘물 송사리', hab='lake', rar='common', lv=51, phase=None, weather=None, size=(3, 6),
         desc='산호 틈 샘에 떼 지어 사는 송사리다. 단물에서만 산다.', recipe=('r_hw_char_soup', 'hw_lake_char')),
    dict(id='isle_lake_bitterling', name='흰 산호 납줄개', hab='lake', rar='uncommon', lv=52, phase='noon', weather=None, size=(5, 10),
         desc='흰 산호 돌 틈에 알을 낳는 납줄개다. 한낮에 비늘이 산호처럼 하얗게 빛난다.', recipe=('r_hw_icecod_salt', 'hw_lake_whitefish')),
    dict(id='isle_lake_loach', name='샘구멍 미꾸리', hab='lake', rar='rare', lv=53, phase=None, weather='rain', size=(10, 20),
         desc='비가 오면 샘구멍에서 기어 나오는 미꾸리다.', recipe=('r_hw_icecod_salt', 'hw_lake_icecod')),
    dict(id='isle_lake_goldfish', name='산호 금붕어', hab='lake', rar='epic', lv=54, phase=None, weather='clear', size=(10, 25),
         desc='볕이 좋은 날 산호 틈 샘 위로 떠오르는 금붕어다. 누가 처음 풀어놓았는지 아무도 모른다.', recipe=('r_lt_rod_9__hw_sea_marlin', 'hw_sea_marlin')),
    dict(id='isle_lake_sweetfish', name='맑은 소리 은어', hab='lake', rar='legendary', lv=55, phase='dawn', weather=None, size=(15, 30),
         desc='해돋이에 맑게 우는 틈에서만 올라오는 은어다. 수박 냄새가 난다.', recipe=('r_hf_hw_tank_large__hw_sea_whaleshark', 'hw_sea_whaleshark')),
]
NAMED = dict(id='isle_named_flounder', name='짝눈 가자미', hab='sea', rar='legendary', lv=55, phase='dusk', weather='fog', size=(30, 70), ground='isle_flat',
             desc='두 눈이 한쪽으로 몰린 가자미 가운데서도 눈 하나는 맏섬 쪽, 하나는 아우섬 쪽을 보는 가자미다. 땅거미 지는 안개 속 물골에만 올라온다.',
             rubbing=('hf_rubbing_isle_named_flounder', '짝눈 가자미 탁본 액자'))

SITES = {
    'isle_pine': [('supply', '맏섬 솔둔덕 · 갯솔 그늘 작은 사당', ['herb', 'travel_ration', 'isle_pine_resin', 'isle_vitex'], ['isle_pine_resin', 'isle_ridge_scale', 'spirit_core'])],
    'isle_flat': [('relic', '잇갯벌 · 장꾼 짐 묻힌 자리', ['seal_paper', 'isle_pair_clam', 'ward_fragment', 'spirit_dust'], ['isle_pair_clam', 'isle_ridge_scale', 'spirit_core'])],
    'isle_coral': [('medical', '아우섬 산호그늘 · 잠수꾼 망치 두던 자리', ['herb', 'isle_spring_salt', 'isle_coral_white', 'travel_ration'], ['isle_spring_salt', 'isle_ridge_scale', 'spirit_core'])],
    'isle_peak': [('relic', '짝봉우리 · 반쪽 조개 끼운 바위', ['seal_paper', 'isle_peak_dust', 'ward_fragment', 'spirit_dust'], ['isle_peak_dust', 'isle_ridge_scale', 'spirit_core'])],
}
PROFILES = {
    'isle_mulcham': ('갯돌 둑 나루', '맏섬 나루 사람들', '물참 나루의 떠 놓은 그릇: 국밥집 빈자리마다 아우섬 몫 뚝배기가 놓여 있다.', '물참 나루 고유 사건: 저녁마다 아우섬 나루에서 불빛 하나가 물가로 내려왔다 올라간다.', '안전지대', '갯돌 둑, 초가, 삼 끈 감긴 말뚝'),
    'isle_gaet': ('흰 산호 나루', '아우섬 나루 사람들', '갯마당 나루의 손자국 돌: 산호 돌담 한 귀퉁이에 아이 손바닥 자국이 움푹 파여 있다.', '갯마당 나루 고유 사건: 물동이를 채울 때마다 사람들이 손자국 돌에 손을 얹고 간다.', '안전지대', '흰 산호 돌담, 대발 그늘, 야자 잎 바가지'),
    'isle_pine': ('갯솔 둔덕', '맏섬 사람들', '맏섬 솔둔덕의 짝솔: 꼭대기 소나무 가지마다 삼 끈 수십 가닥이 걸려 조개껍데기가 울린다.', '맏섬 솔둔덕 고유 사건: 새 끈을 매면 갯가마귀 떼가 솟아올라 조개껍데기를 물어 간다.', '나는 것·결계·솔방울 비', '갯솔, 돌담 밭, 작은 사당'),
    'isle_flat': ('썰물 갯벌', '두 섬 장꾼', '잇갯벌의 열두 말뚝: 두 섬 집안 열두 집이 한 개씩 박았다는 말뚝이 둥글게 서 있다.', '잇갯벌 고유 사건: 해돋이·땅거미 썰물 때만 깊은 물골이 드러난다.', '껍질·물살·밀물', '썩은 말뚝, 갯골, 짠 갈대'),
    'isle_coral': ('산호 숲', '아우섬 잠수꾼', '아우섬 산호그늘의 맑은 틈: 산호 돌을 두드리면 맑게 우는 틈에서 단물이 솟는다.', '아우섬 산호그늘 고유 사건: 경요가 들어앉은 틈은 물소리가 끊긴다.', '되갚음·결계·물귀', '흰 산호, 야자 그늘, 산호 틈 샘'),
    'isle_peak': ('두 봉우리', '두 섬 사람들', '짝봉우리의 짝바위: 두 봉우리 바위가 서로를 향해 기울어 있고 틈마다 반쪽 조개가 끼워져 있다.', '짝봉우리 고유 사건: 바람이 우는 날엔 두 바위 사이 하늘에서 이름을 부르는 듯한 소리가 난다.', '거대한 것·바람·구르는 돌', '기운 짝바위, 바람 이끼, 벌집 바위'),
}
LORE = {
    'isle_mulcham': ['물참 나루입니다. 쌍둥이섬 가운데 본토 쪽 맏섬의 나루입니다.', '물참 물길은 뱃사람들 사이에서만 오가던 말이었습니다. 나루 사람들은 밥을 지으면 한 그릇을 꼭 아우섬 몫으로 떠 놓습니다.'],
    'isle_gaet': ['갯마당 나루입니다. 건넛누리 쪽 아우섬의 나루입니다.', '아우섬에는 우물이 없습니다. 사람들은 산호 틈에서 솟는 단물을 길어 마십니다.'],
    'isle_pine': ['맏섬 솔둔덕입니다. 갯솔이 덮은 둔덕 위로 돌담 밭이 이어집니다.', '꼭대기 소나무는 바다 건너 아우섬 쪽으로 몸을 기울이고 있습니다. 섬 사람들은 그 가지에 끈을 맵니다.'],
    'isle_flat': ['잇갯벌입니다. 두 섬 사이 썰물에만 드러나는 갯벌입니다.', '물이 빠지면 두 나루 사람들이 갯벌 한가운데 말뚝 장터에서 만나 짝조개로 셈을 했다고 합니다.'],
    'isle_coral': ['아우섬 산호그늘입니다. 야자수가 하늘을 덮은 흰 산호 숲입니다.', '산호 돌을 두드려 맑게 우는 틈을 찾으면 단물이 솟습니다. 요즘은 그 틈들이 하나둘 막히고 있습니다.'],
    'isle_peak': ['짝봉우리입니다. 두 섬 꼭대기를 함께 이르는 이름입니다.', '두 봉우리 바위가 서로를 향해 기울어 서 있습니다. 섬 사람들은 바람이 우는 날에는 조개를 맞추지 않습니다.'],
}
ISLE_MOUNTS = {'isle_dolphin_skiff': '짝물결 돌고래 쪽배'}
