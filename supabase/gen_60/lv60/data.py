import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'gen_500', 'world'))
import data_60 as W
import gear_50 as G10

CO, AB, RC, TS, TP = W.CO, W.AB, W.RC, W.TS, W.TP
RM, FS, SW, DR = W.RM, W.FS, W.SW, W.DR
SC, HR, WT = W.SC, W.HR, W.WT

LEVEL = dict(cap=60, stat_points_cap=177)
SKILL_CAP = 60
WEAPON_RANK = [60, 55]
TOOL_RANK = 55
ARMOR_LEVEL = 60

TIER = 11
LV = 60
POWER = 82
MUL = G10.MUL
PLACE = 'ah_mill'
DIFF_GEAR, DIFF_TOOL = 11, 10
DROP = dict(lo=58, hi=62, normal=0.001, elite=0.004, boss_elite=0.006, guardian=0.02)
DROP_MOD = 0.01
COMMON = SW

T60 = {
    'melee': '부동명왕', 'bloodcraft': '혈해', 'spear': '천창', 'dagger': '무형', 'ranged': '백보천양', 'taming': '동행', 'exorcism': '정명',
    'sealing': '천봉', 'medicine': '대의', 'formation': '구궁', 'analysis': '꿰뚫음', 'guarding': '철옹', 'first_aid': '살림',
    'foraging': '산천 대가', 'mining': '광맥 대가', 'fishing': '물길 대가', 'tracking': '길눈 대가', 'smithing': '쇠의 숨',
    'carpentry': '결의 숨', 'artifice': '신묘', 'wardcraft': '부적의 숨', 'weaving': '올의 숨', 'leatherwork': '가죽의 숨',
    'alchemy': '구전영단', 'cooking': '진수성찬',
    'yogicraft': '요기 갈무리', 'fistcraft': '권의 숨', 'astrology': '별의 숨', 'gunnery': '화약 갈무리', 'paintcraft': '먹의 숨',
}
T60_JOB_LINES = ('melee', 'bloodcraft', 'spear', 'dagger', 'ranged', 'taming', 'exorcism', 'sealing', 'medicine', 'formation',
                 'yogicraft', 'fistcraft', 'astrology', 'gunnery', 'paintcraft')
T60_DESC = '갈무리 둘째 · 앞서 익힌 기본 기술의 효과가 모두 10% 강해집니다.'
CRAFT_LINE_BASE = (44, 48)

GEAR = [
    ('w_guard10_a', 'w_guard11_a', '식은 쇳돌 환도와 겹기와 등패', '식은 쇳골 광석을 거듭 두드린 환도와, 포갠 궁터 겹친 기와를 박은 등패다. 고르게 강하다.', 'smithing', {CO: 6, SW: 3, TP: 3, AB: 2}),
    ('w_guard10_b', 'w_guard11_b', '갈래물 돌 등패와 쇠망치', '물살이 비켜 가는 갈래물 돌을 겹쳐 붙인 등패와 쇠망치다. 요괴가 먼저 노리고 받는 피해를 던다.', 'smithing', {FS: 5, CO: 3, SW: 3, TP: 2}),
    ('w_blood10_a', 'w_blood11_a', '두 아궁이 대검', '식은 쇳골 두 집 화덕에서 번갈아 달군 대검이다. 고르게 강하다.', 'smithing', {CO: 6, SW: 3, TP: 3, AB: 2}),
    ('w_blood10_b', 'w_blood11_b', '겹기와 날 도끼', '겹친 궁 기와를 날로 박은 도끼다. 요괴가 먼저 노리고 받는 피해를 던다.', 'smithing', {TP: 5, CO: 3, SW: 3, TS: 2}),
    ('w_dagger10_a', 'w_dagger11_a', '겹글씨 단도', '겹쳐 적힌 기록판을 갈아 날로 박은 단도다. 날에 두 손의 글씨가 비친다. 치명타가 잘 터진다.', 'smithing', {TS: 5, CO: 3, SW: 3, AB: 2}),
    ('w_dagger10_b', 'w_dagger11_b', '식은 쇳돌 수리검', '식은 쇳골 광석을 얇게 펴 깎은 수리검이다. 고르게 강하다.', 'smithing', {CO: 5, TS: 3, SW: 3, TP: 2}),
    ('w_spear10_a', 'w_spear11_a', '재받이 언월도', '재꽃가루를 먹여 담금질한 날을 긴 자루에 박은 언월도다. 고르게 강하다.', 'smithing', {CO: 6, AB: 3, SW: 3, TP: 2}),
    ('w_spear10_b', 'w_spear11_b', '뿌리물 장창', '뿌리물 굽이 늘어진 뿌리를 자루로 삼은 장창이다. 치명타가 잘 터진다.', 'smithing', {CO: 5, HR: 3, SW: 3, AB: 2}),
    ('w_scout10_a', 'w_scout11_a', '멈춘 해 쇠뇌', '해 멈춘 아랫마을 처마 밑에서 말린 등을 댄 쇠뇌다. 고르게 강하다.', 'carpentry', {SC: 6, CO: 3, SW: 3, HR: 2}),
    ('w_scout10_b', 'w_scout11_b', '갈래물 각궁', '갈래물 돌로 시위 고리를 깎아 단 각궁이다. 치명타가 잘 터진다.', 'carpentry', {HR: 5, SC: 3, SW: 3, WT: 2}),
    ('w_tamer10_a', 'w_tamer11_a', '뿌리 감은 단궁', '뿌리 이끼 덮인 뿌리를 감아 짠 단궁이다. 고르게 강하다.', 'carpentry', {HR: 8, SW: 3, SC: 3}),
    ('w_tamer10_b', 'w_tamer11_b', '물시계 대롱 취관', '물시계 대롱을 이어 만든 취관이다. 치명타가 잘 터진다.', 'carpentry', {SC: 5, WT: 3, SW: 3, HR: 2}),
    ('w_exo10_a', 'w_exo11_a', '되감긴 물시계 방울', '되감긴 물시계 돌을 녹여 부은 방울이다. 흔들면 소리가 한 박자 늦게 돌아온다. 고르게 강하다.', 'artifice', {RC: 5, TS: 3, SW: 3, RM: 2}),
    ('w_exo10_b', 'w_exo11_b', '겹글씨 법경', '겹쳐 적힌 기록판을 갈아 다듬은 법경이다. 거울에 비친 요괴가 두 번 움직인다. 치명타가 잘 터진다.', 'artifice', {TS: 5, RC: 3, SW: 3, RM: 2}),
    ('w_seal10_a', 'w_seal11_a', '적바림 봉인 사슬', '적바림 굴 서가 고리를 이은 봉인 사슬이다. 고르게 강하다.', 'artifice', {TS: 5, RC: 3, SW: 3, FS: 2}),
    ('w_seal10_b', 'w_seal11_b', '갈래물 금강령', '갈래물 돌 거푸집에 부어 만든 금강령이다. 소리가 두 갈래로 퍼진다. 요괴의 눈에 덜 띈다.', 'artifice', {FS: 4, RC: 3, SW: 3, TS: 2}),
    ('w_medic10_a', 'w_medic11_a', '빛 앙금 침통', '빠진 기운 앙금을 먹인 대통에 침을 담은 침통이다. 고르게 강하다.', 'artifice', {DR: 4, RC: 3, SW: 3, RM: 2}),
    ('w_medic10_b', 'w_medic11_b', '뿌리 이끼 부채', '뿌리 이끼를 말려 엮은 부채다. 부치면 맑은 물내가 번진다. 요괴의 눈에 덜 띈다.', 'artifice', {WT: 5, RM: 3, SW: 3, RC: 2}),
    ('w_form10_a', 'w_form11_a', '식은 쇳돌 산가지', '식은 쇳골 광석을 가늘게 늘여 깎은 산가지다. 고르게 강하다.', 'artifice', {CO: 5, RM: 3, SW: 3, RC: 2}),
    ('w_form10_b', 'w_form11_b', '아홉 굽이 나경', '아홉 물길이 갈라지는 결을 따라 눈금을 새긴 나경이다. 요괴의 눈에 덜 띈다.', 'artifice', {RM: 6, TS: 3, SW: 3}),
    ('a10_iron', 'a11_iron', '식은 쇳돌 비늘갑', '식은 쇳골 광석 비늘을 겹겹이 엮은 갑옷이다. 방패 계열만 입는다. 요괴의 이목을 끈다.', 'smithing', {CO: 5, TP: 3, SW: 3, WT: 2}),
    ('a10_brig', 'a11_brig', '겹글씨 두정갑', '겹쳐 적힌 기록판 조각을 안감에 박은 두정갑이다. 방패 계열만 입는다. 받는 피해를 덜어 준다.', 'leatherwork', {TS: 5, WT: 3, SW: 3, FS: 2}),
    ('a10_shade', 'a11_shade', '재받이 야행의', '재받이 담 재바람을 막는 천을 덧대 지은 옷이다. 근접 계열만 입는다. 몸을 틀어 피하기 좋다.', 'leatherwork', {WT: 8, SW: 3, AB: 2}),
    ('ar10_blade_b', 'ar11_blade_b', '물레터 전포', '물레터 물바퀴 곁에서 짠 천에 쇳돌 조각을 어깨에 덧댄 전포다. 근접 계열만 입는다. 받는 피해를 덜어 준다.', 'weaving', {WT: 7, SW: 3, CO: 2}),
    ('a10_robe', 'a11_robe', '재꽃 물 법의', '재꽃가루로 물들인 법의다. 술법 계열만 입는다. 받는 피해를 덜어 준다, 요괴의 이목을 끈다.', 'weaving', {AB: 4, WT: 5, SW: 3}),
    ('ar10_ward_b', 'ar11_ward_b', '물시계 가사', '되감긴 물시계 돌가루를 실에 먹여 지은 가사다. 술법 계열만 입는다. 빈틈을 노리기 좋다.', 'weaving', {RC: 4, WT: 5, SW: 3}),
    ('a10_star', 'a11_star', '아홉 굽이 학창의', '아홉 물길 이름을 깃에 수놓은 학창의다. 치유 계열만 입는다. 받는 피해를 덜어 준다.', 'weaving', {WT: 6, RM: 3, SW: 3}),
    ('ar10_mend_b', 'ar11_mend_b', '빛 앙금 두루마기', '빠진 기운 앙금 물을 들인 두루마기다. 옅은 빛이 소매 끝으로 흘러내린다. 치유 계열만 입는다. 회복이 잘 든다.', 'weaving', {RM: 4, WT: 3, SW: 3, DR: 2}),
    ('a10_light', 'a11_light', '물빠짐 경갑', '물빠짐 여울 사냥꾼들이 입는 가벼운 갑옷이다. 원거리 계열만 입는다. 몸을 틀어 피하기 좋다.', 'leatherwork', {WT: 5, SC: 3, SW: 3, FS: 2}),
    ('ar10_bow_b', 'ar11_bow_b', '뿌리 그늘 사냥옷', '뿌리 이끼 물을 들인 사냥옷이다. 원거리 계열만 입는다. 요괴의 눈에 덜 띈다, 요괴와 덜 마주친다.', 'leatherwork', {WT: 7, SW: 3, SC: 2}),
    ('h10_calm', 'h11_calm', '물레터 삿갓', '물바퀴 물보라를 가리려 물레터 사람들이 쓰는 넓은 삿갓이다. 요기와 두려움을 막는다.', 'weaving', {WT: 3, RM: 2, SW: 2}),
    ('h10_guard', 'h11_guard', '식은 쇳돌 투구', '식은 쇳골 광석을 두드려 편 투구다. 앞장서는 이에게 어울린다.', 'smithing', {CO: 3, TP: 1, SW: 2}),
    ('h10_wise', 'h11_wise', '적바림 갓', '적바림 굴 기록꾼들이 쓰는 갓이다. 단서가 잘 보이고 급소를 읽는다.', 'weaving', {WT: 3, AB: 2, SW: 2}),
    ('s10_road', 's11_road', '물길 짚신', '여울을 건너도 젖지 않게 기름 먹인 짚신이다. 먼 길을 덜 지치게 걷는다.', 'leatherwork', {WT: 3, AB: 2, SW: 2}),
    ('s10_sturdy', 's11_sturdy', '갈래물 징 장화', '갈래물 돌 징을 박은 장화다. 물살 속에서도 땅을 굳게 딛는다.', 'leatherwork', {FS: 3, WT: 1, SW: 2}),
    ('s10_swift', 's11_swift', '멈춘 해 미투리', '해 멈춘 아랫마을 사람들이 삼는 가벼운 신이다. 피하고 달아나기 좋다.', 'leatherwork', {WT: 3, SC: 2, SW: 2}),
    ('n10_keen', 'n11_keen', '겹글씨 노리개', '겹쳐 적힌 기록판 조각을 꿴 노리개다. 급소를 노리는 눈이 밝아진다.', 'weaving', {TS: 3, RC: 2, SW: 2}),
    ('n10_luck', 'n11_luck', '갈래물 돌 노리개', '물살이 비켜 간다는 갈래물 돌을 꿴 노리개다. 귀한 전리품이 잘 나온다.', 'weaving', {FS: 3, RM: 1, SW: 2}),
    ('n10_plenty', 'n11_plenty', '물바퀴 매듭 노리개', '물레터 물바퀴 살을 본뜬 매듭이다. 거두는 양과 솜씨가 는다.', 'weaving', {FS: 3, WT: 3, SW: 2}),
    ('m10_purify', 'm11_purify', '빛 앙금 향낭', '빠진 기운 앙금과 뿌리 이끼를 말려 넣은 향낭이다. 침식이 덜하고 회복이 잘 된다.', 'sealing', {DR: 2, RM: 2, SW: 2}),
    ('m10_spell', 'm11_spell', '재꽃 부적낭', '재꽃가루를 접어 넣은 부적낭이다. 공격할 때 영력·기력·탄을 아낀다.', 'sealing', {AB: 2, FS: 2, SW: 2}),
    ('m10_ward', 'm11_ward', '겹기와 호패', '겹친 궁 기와 조각을 깎은 호패다. 받는 피해가 줄고 요괴가 먼저 노린다.', 'sealing', {TP: 2, TS: 2, SW: 2}),
    ('k10_awe', 'k11_awe', '물소 수문장 탈', '물레터 물문을 지킨다는 물소 수문장의 얼굴을 본뜬 탈이다. 요괴가 먼저 덤비지만, 맞아도 덜 다친다.', 'sealing', {SC: 2, TP: 2, SW: 2}),
    ('k10_ghost', 'k11_ghost', '두 얼굴 겹친 탈', '포갠 궁터 벽화에서 겹쳐 그려진 두 얼굴을 본뜬 탈이다. 요괴를 불러들이고 귀한 것을 끌어낸다.', 'sealing', {TS: 2, AB: 3, SW: 2}),
    ('k10_hide', 'k11_hide', '여울 수달 탈', '물빠짐 여울 수달의 얼굴을 본뜬 탈이다. 요괴의 눈에 덜 띄고 덜 마주친다.', 'sealing', {FS: 3, AB: 2, SW: 2}),
]
TOOLS = [
    ('lt_knife_t10', 'lt_knife_t11', '식은 쇳돌 채집도', '식은 쇳골 광석 날을 재꽃가루 먹인 자루에 박은 채집도다.', 'smithing', {CO: 3, WT: 2, SW: 1}),
    ('lt_pick_t10', 'lt_pick_t11', '식은 쇳돌 곡괭이', '식은 쇳골 광석을 녹여 부은 곡괭이다. 광맥·유물 채집량이 는다.', 'smithing', {CO: 3, TP: 1, SW: 1}),
    ('lt_sickle_t10', 'lt_sickle_t11', '뿌리 감은 낫', '뿌리 이끼 덮인 뿌리로 자루를 감고 쇳돌 날을 단 낫이다.', 'smithing', {WT: 3, CO: 1, SW: 1}),
    ('lt_lantern_t10', 'lt_lantern_t11', '물시계 손등', '되감긴 물시계 돌을 갓 안에 담은 손등이다. 불빛이 한 박자씩 늦게 흔들린다.', 'artifice', {RC: 2, TS: 2, SW: 1}),
    ('lt_compass_t10', 'lt_compass_t11', '아홉 굽이 나침반', '아홉 물길이 갈라지는 결을 본떠 바늘을 띄운 나침반이다. 탐색에서 길·채집터를 더 잘 찾는다.', 'artifice', {RM: 2, TS: 2, SW: 1}),
    ('lt_rod_t10', 'lt_rod_t11', '뿌리물 낚싯대', '늘어진 뿌리를 다듬어 이은 낚싯대다.', 'carpentry', {HR: 3, WT: 2, SW: 1}),
    ('lt_hammer_t10', 'lt_hammer_t11', '식은 쇳돌 장인 망치', '단조·목공·법구 공예 제작 공구다.', 'smithing', {CO: 2, TP: 1, SW: 1}),
    ('lt_needle_t10', 'lt_needle_t11', '물레터 바늘', '직조·가죽 공예 제작 공구다.', 'leatherwork', {WT: 2, CO: 1, SW: 1}),
    ('lt_carve_t10', 'lt_carve_t11', '겹글씨 각인도', '봉인 공예 제작 공구다.', 'smithing', {TS: 2, CO: 1, SW: 1}),
    ('lt_still_t10', 'lt_still_t11', '갈래물 돌 도가니', '연금 제작 공구다.', 'artifice', {FS: 3, RC: 1, SW: 1}),
    ('lt_cook_t10', 'lt_cook_t11', '갈래물 돌 도마 칼', '요리 공구다.', 'smithing', {FS: 1, CO: 1}),
]

SERIN = {m[2]: m[7][0] for m in W.MEISHO}
SERIN_DESC = {
    'mz_stone_ah': '뿌리물 굽이 「뿌리 드리운 갈래물 천장」 명소에서만 나는 명석이다. 손바닥에 올리면 물이 두 갈래로 갈라져 흘러내린다.',
    'mz_herb_ah': '가운뎃물 굽이 「물빛 굳는 가운뎃소」 명소에서만 나는 명초다. 잎맥 사이에 멈춘 물빛이 유리처럼 박혀 있다.',
    'mz_wood_gr2': '해 멈춘 아랫마을 「같은 오후 되풀이하는 처마」 명소에서만 나는 명목이다. 나이테가 한 해에서 멈춘 채 같은 결만 되풀이된다.',
}
MEISHO_EXTRA = {
    'mz_hw_root_ceiling': (209, '늘어진 뿌리 끝마다 물방울이 맺힌 굴 천장이다. 흐리거나 안개 낀 해돋이에만 방울이 두 갈래로 떨어지며 돌결이 드러난다.'),
    'mz_hw_still_pool': (210, '물빛이 굳어 유리처럼 갇힌 가장 깊은 소다. 가랑비나 맑은 한낮에만 굳은 물빛 아래로 약풀이 비친다.'),
    'mz_hw_noon_eaves': (211, '같은 오후가 되풀이되는 마을 한가운데 처마다. 바람 불거나 흐린 땅거미에만 그림자가 한 뼘 옮겨 가며 기둥 결이 갈라진다.'),
}
MZ_LAND = {'stone': FS, 'herb': SW, 'wood': RC}
MZ = [
    ('hat', 'h_mzt_herb', 'h_mz11_herb', '굳은 물빛 서린 명초 관', 'weaving', 'herb', AB, {'j': 'mz_herb_j'}, {}, '굳은 물빛 서린 명초를 엮어 짠 관이다.', None),
    ('mask', 'k_mzt_herb', 'k_mz11_herb', '굳은 물빛 서린 명초 탈', 'weaving', 'herb', AB, {'j': 'mz_herb_j'}, {'mz_soil_pct': 50},
     '굳은 물빛 서린 명초 섬유를 겹쳐 굳힌 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.', None),
    ('mask', 'k_mzt_stone', 'k_mz11_stone', '갈래물 서린 명석 탈', 'smithing', 'stone', CO, {'j': 'mz_stone_j'}, {'mz_soil_pct': 50},
     '갈래물 서린 명석을 얇게 두드려 편 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.', None),
    ('mask', 'k_mzt_wood', 'k_mz11_wood', '멈춘 해 서린 명목 탈', 'leatherwork', 'wood', AB, {'j': 'mz_wood_j'}, {'mz_soil_pct': 50},
     '멈춘 해 서린 명목에 가죽을 씌운 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.', None),
    ('amulet', 'm_mzt_stone', 'm_mz11_stone', '갈래물 서린 명석 호패', 'sealing', 'stone', TP, {'j': 'mz_stone_j'}, {}, '갈래물 서린 명석을 깎은 호패다. 명소에서 「이름 서린」 재료를 더 잘 찾는다.', None),
    ('night', 'n_mzt_dawn', 'n_mz11_night', '물돎 명소 노리개', 'weaving', 'herb', RC, {'n': 'mz_herb_n'}, {}, '굳은 물빛 서린 명초와 이름 서린 명초를 함께 꿴 노리개다. 명소에서 「…의 정」을 더 잘 찾는다.', 'night'),
    ('nori', 'n_mztw_herb', 'n_mz11w_herb', '굳은 물빛 서린 명초 술 노리개', 'artifice', 'herb', TS, {'n': 'mz_herb_n'}, {}, '굳은 물빛 서린 명초로 술을 단 노리개다. 명소에서 「명초의 정」을 더 잘 찾는다.', 'nori'),
    ('nori', 'n_mztw_stone', 'n_mz11w_stone', '갈래물 서린 명석 구슬 노리개', 'smithing', 'stone', CO, {'n': 'mz_stone_n'}, {}, '갈래물 서린 명석을 구슬로 깎아 꿴 노리개다. 명소에서 「명석의 정」을 더 잘 찾는다.', 'nori'),
    ('nori', 'n_mztw_wood', 'n_mz11w_wood', '멈춘 해 서린 명목 패 노리개', 'carpentry', 'wood', RM, {'n': 'mz_wood_n'}, {}, '멈춘 해 서린 명목으로 패를 깎은 노리개다. 명소에서 「명목의 정」을 더 잘 찾는다.', 'nori'),
    ('shoes', 's_mzt_wood', 's_mz11_wood', '멈춘 해 서린 명목 짚신', 'leatherwork', 'wood', AB, {'j': 'mz_wood_j'}, {'mz_extra_pct': 30},
     '멈춘 해 서린 명목 껍질로 바닥을 댄 짚신이다. 명소 재료가 하나 더 나올 때가 있다.', None),
    ('tool', 'lt_knife_mzt', 'lt_knife_mz11', '굳은 물빛 서린 채집도', 'carpentry', 'herb', RM, {'j': 'mz_wood_j'}, {}, '굳은 물빛 서린 명초를 자루에 감은 채집도다. 명소에서 「…의 정」을 더 잘 가려낸다.', 'knife'),
    ('tool', 'lt_pick_mzt', 'lt_pick_mz11', '갈래물 서린 곡괭이', 'smithing', 'stone', CO, {'j': 'mz_stone_j'}, {}, '갈래물 서린 명석을 날에 박은 곡괭이다. 명소에서 「명석의 정」을 더 잘 캐낸다.', 'pick'),
    ('tool', 'lt_sickle_mzt', 'lt_sickle_mz11', '멈춘 해 서린 낫', 'smithing', 'wood', AB, {'j': 'mz_herb_j'}, {}, '멈춘 해 서린 명목 자루를 단 낫이다. 명소에서 「명초의 정」을 더 잘 가려낸다.', 'sickle'),
    ('lantern', 'lt_lantern_mzt', 'lt_lantern_mz11', '물돎지기 등', 'artifice', ['herb', 'wood', 'stone'], RC, {}, {}, '아홉물굽이 세 명소의 서린 재료를 한 심지에 모은 등이다. 열린 명소의 기척을 짚는다.', 'lantern'),
    ('tool', 'lt_rod_mzt', 'lt_rod_mz11', '멈춘 해 서린 명목 낚싯대', 'carpentry', 'wood', RM, {'j': 'mz_wood_j'}, {'named_wt': 0.19, 'rod_plus': 2},
     '멈춘 해 서린 명목을 깎아 세운 낚싯대다. 명어가 미끼를 더 잘 문다.', 'rod'),
]
MZ_SKILL_RANK = 60
MZ_LV = dict(acc=60, tool=60)

NAMED_LEVEL = {'gr_city': 55, 'bu_town': 55, 'rb_spring': 55, 'nk_isle': 55, 'ah_mill': 59}
NAMED_PRICE = 1800
NAMED_EXTRA = {
    'hw_named_cloudchar': (60, 140, '구름 그림자가 못을 덮는 한낮에만 수염을 드러낸다는 흰수염 곤들매기다. 바람 부는 한낮에 못 물고기 냄새를 따라 온다더라.',
                           ['hw_lake_char', 'hw_lake_whitefish', 'hw_lake_icecod']),
    'hw_named_bellcat': (80, 170, '종소리가 굴을 한 바퀴 돌아 나올 때 고개를 든다는 눈먼 메기다. 가랑비 내리는 땅거미에 깊은 물 물고기 냄새를 따라 온다더라.',
                         ['hw_deep_lantern', 'hw_deep_ribbon', 'hw_deep_grouper']),
    'hw_named_datecarp': (50, 120, '대추야자 그늘이 샘에 드리우는 해돋이에만 붉은 지느러미를 편다는 잉어다. 바람 부는 해돋이에 샘 물고기 냄새를 따라 온다더라.',
                          ['hw_lake_char', 'hw_lake_whitefish', 'hw_lake_icecod']),
    'hw_named_sailfish': (150, 300, '등지느러미에 고향 돌 무늬가 박혔다는 돛새치다. 떠난 이가 돌아오는 날 섬 가까이 온다 하여, 가랑비 내리는 한낮에 바다 물고기 냄새를 따라 온다더라.',
                          ['hw_sea_mackerel', 'hw_sea_wrasse', 'hw_sea_bream']),
    'hw_named_milleel': (70, 160, '물바퀴 살 사이를 아홉 수염으로 더듬으며 돈다는 뱀장어다. 안개 낀 해돋이에 물길 물고기 냄새를 따라 온다더라.',
                         ['hw_canal_goby', 'hw_canal_loach', 'hw_canal_silverfin']),
}
NAMED_GOODS = [
    ('hw_cloudchar_soup', '흰수염 곤들매기 구름 국', 'hw_named_cloudchar', {'hp': 80, 'mn': 40, 'buffs': ['hw_butter_warm', 'clear_mind']},
     '구름 그림자 흰수염 곤들매기를 망루 펠트 솥에 맑게 끓였다. 몸이 따뜻해지고 마음이 맑아진다.', 'cooking', {'fd_hw_walnut': 1, 'fd_hw_pomegranate': 1}),
    ('hw_bellcat_braise', '눈먼 메기 종소리 찜', 'hw_named_bellcat', {'hp': 90, 'mn': 30, 'buffs': ['vigor', 'warm_belly']},
     '종소리 듣는 장님 메기를 굴 바닥 뜨거운 돌 위에서 쪘다. 밤울림골 사람들은 첫 종을 치는 날 함께 먹는다.', 'cooking', {'fd_hw_taro': 1, 'fd_hw_chili': 1}),
    ('hw_datecarp_feast', '붉은 지느러미 대추 상', 'hw_named_datecarp', {'hp': 80, 'mn': 40, 'buffs': ['hw_spice_heat', 'hw_sweet_rest']},
     '대추샘 붉은 지느러미 잉어를 대추야자·사프란과 함께 차린 상이다. 대상이 길을 떠나기 전날 둘러앉는다.', 'cooking', {'fd_hw_date': 1, 'fd_hw_saffron': 1}),
    ('hw_sailfish_grill', '돛새치 고향 돌 구이', 'hw_named_sailfish', {'hp': 90, 'mn': 30, 'buffs': ['sea_luck', 'hw_coconut_full']},
     '고향 돌 무늬 돛새치를 달군 고향 돌 위에 얹어 구웠다. 너울끝섬 사람들은 돌아온 이에게 이것을 내놓는다.', 'cooking', {'fd_hw_coconut': 1, 'blue_salt': 1}),
    ('hw_milleel_curry', '아홉수염 뱀장어 물레터 가리', 'hw_named_milleel', {'hp': 85, 'mn': 35, 'er': 15, 'buffs': ['hw_spice_heat', 'clear_mind']},
     '물바퀴 도는 아홉수염 뱀장어를 붉은 쌀·얇은 계피 껍질과 함께 졸인 가리다. 물레터 사람들이 물바퀴를 다시 돌린 날 끓인다.', 'cooking', {'fd_hw_red_rice': 1, 'fd_hw_true_cinnamon': 1}),
]
NAMED_GOODS_LV = 55
RUBBING_MATS = {'fine_paper': 2, 'sealing_ink': 2}
