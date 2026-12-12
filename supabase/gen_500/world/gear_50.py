import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '../../gen_400/world'))
import data_world as D4

LV = 55
RANK = 50
POWER = 77
MUL = 1.07
HW = 'flow_essence'
SI, BP, RS = 'star_iron_flake', 'barrier_plate_shard', 'red_salt'
T, DS, UT = 'thin_reed', 'dry_stalk', 'unfaded_twig'
GP, MG, PM = 'glow_pebble', 'mirror_glass_shard', 'path_moss'
IN, WS, SS = 'shrine_incense_ash', 'wall_scale', 'scour_sand'
FELT, WT, CS = 'hill_felt', 'white_thread_grass', 'coral_stone'
BM, EC, RL = 'breath_mushroom', 'echo_clay', 'ridge_stone_lichen'

NINE = {g[0]: g for g in D4.GEAR}
TOOL9 = {t[0]: t for t in D4.TOOLS}
KEEP = {'jobs', 'trait', 'weapon_type', 'ammo', 'armor_line', 'armor_form', 'craft_fields', 'life_slot', 'req_line', 'sig_where'}


def scale(tr, power=None):
    out = {}
    for k, v in tr.items():
        if k in KEEP or not isinstance(v, (int, float)):
            out[k] = v
        elif k == 'power':
            out[k] = power or POWER
        elif k == 'req_rank':
            out[k] = v
        else:
            x = v * MUL
            out[k] = round(x) if abs(x) >= 10 else round(x * 2) / 2
            if out[k] == int(out[k]): out[k] = int(out[k])
    return out


G = [
    ('w_guard9_a', 'w_guard10_a', '별쇠 환도와 망루 등패', '그늘잰 벼랑 별쇠를 벼린 환도와 구름성 망루 돌을 깎아 박은 등패다. 고르게 강하다.', 'smithing', {SI: 6, HW: 3, BP: 3, RS: 2}),
    ('w_guard9_b', 'w_guard10_b', '산호석 등패와 철퇴', '흰 산호석을 겹쳐 붙인 등패와 별쇠 철퇴다. 요괴가 먼저 노리고 받는 피해를 던다.', 'smithing', {CS: 5, SI: 3, HW: 3, BP: 2}),
    ('w_blood9_a', 'w_blood10_a', '별쇠 대검', '하늘에서 떨어진 쇠를 여러 번 겹쳐 두드린 대검이다. 고르게 강하다.', 'smithing', {SI: 6, HW: 3, BP: 3, RS: 2}),
    ('w_blood9_b', 'w_blood10_b', '방벽 판 도끼', '옛 방벽 판 조각을 날로 박은 도끼다. 요괴가 먼저 노리고 받는 피해를 던다.', 'smithing', {BP: 5, SI: 3, HW: 3, WS: 2}),
    ('w_dagger9_a', 'w_dagger10_a', '비친낯 유리 단도', '비친낯 골 유리를 쪼개 날로 박은 단도다. 날에 비친 것이 먼저 움직인다. 치명타가 잘 터진다.', 'smithing', {MG: 5, SI: 3, HW: 3, RS: 2}),
    ('w_dagger9_b', 'w_dagger10_b', '별쇠 수리검', '별쇠를 얇게 펴 별 모양으로 깎은 수리검이다. 고르게 강하다.', 'smithing', {SI: 5, MG: 3, HW: 3, BP: 2}),
    ('w_spear9_a', 'w_spear10_a', '소금벌 언월도', '붉은 소금에 담금질한 날을 긴 자루에 박은 언월도다. 고르게 강하다.', 'smithing', {SI: 6, RS: 3, HW: 3, BP: 2}),
    ('w_spear9_b', 'w_spear10_b', '별쇠 장창', '별쇠 창끝을 가는 대 자루에 박은 장창이다. 치명타가 잘 터진다.', 'smithing', {SI: 5, T: 3, HW: 3, RS: 2}),
    ('w_scout9_a', 'w_scout10_a', '마른 줄기 쇠뇌', '철엇갈 숲 마른 줄기를 겹쳐 등을 댄 쇠뇌다. 고르게 강하다.', 'carpentry', {DS: 6, SI: 3, HW: 3, UT: 2}),
    ('w_scout9_b', 'w_scout10_b', '가는 대 각궁', '날개쉼턱 가는 대를 겹쳐 휜 각궁이다. 시위를 당기면 대가 피리처럼 운다. 치명타가 잘 터진다.', 'carpentry', {T: 5, DS: 3, HW: 3, FELT: 2}),
    ('w_tamer9_a', 'w_tamer10_a', '가는 대 단궁', '가는 대 마디를 엮어 짠 단궁이다. 고르게 강하다.', 'carpentry', {T: 6, HW: 3, DS: 3, UT: 2}),
    ('w_tamer9_b', 'w_tamer10_b', '마른 줄기 취관', '속 빈 마른 줄기를 이어 흰올 띠풀로 감은 취관이다. 치명타가 잘 터진다.', 'carpentry', {DS: 5, WT: 3, HW: 3, T: 2}),
    ('w_exo9_a', 'w_exo10_a', '반딧돌 방울', '반딧돌을 녹여 부은 방울이다. 흔들면 희미한 빛이 번진다. 고르게 강하다.', 'artifice', {GP: 5, MG: 3, HW: 3, PM: 2}),
    ('w_exo9_b', 'w_exo10_b', '비친낯 법경', '비친낯 유리를 갈아 다듬은 법경이다. 요괴가 움직이기 전에 거울에 먼저 비친다. 치명타가 잘 터진다.', 'artifice', {MG: 5, GP: 3, HW: 3, PM: 2}),
    ('w_seal9_a', 'w_seal10_a', '벽비늘 봉인 사슬', '방벽 안 벽비늘을 고리로 이은 봉인 사슬이다. 고르게 강하다.', 'artifice', {WS: 5, GP: 3, HW: 3, SS: 2}),
    ('w_seal9_b', 'w_seal10_b', '울림 금강령', '울림 찰흙 거푸집에 부어 만든 금강령이다. 소리가 굴 안처럼 되울린다. 요괴의 눈에 덜 띈다.', 'artifice', {EC: 4, GP: 3, HW: 3, WS: 2}),
    ('w_medic9_a', 'w_medic10_a', '숨빛 침통', '숨빛 돌버섯 진을 먹인 대통에 침을 담은 침통이다. 고르게 강하다.', 'artifice', {BM: 4, GP: 3, HW: 3, RL: 2}),
    ('w_medic9_b', 'w_medic10_b', '흰올 띠풀 부채', '흰올 띠풀을 촘촘히 엮은 부채다. 부치면 흰 올이 바람에 나부낀다. 요괴의 눈에 덜 띈다.', 'artifice', {WT: 5, PM: 3, HW: 3, GP: 2}),
    ('w_form9_a', 'w_form10_a', '별쇠 산가지', '별쇠를 가늘게 늘여 깎은 산가지다. 고르게 강하다.', 'artifice', {SI: 5, PM: 3, HW: 3, GP: 2}),
    ('w_form9_b', 'w_form10_b', '길눈 나경', '길눈이끼가 자라는 결을 따라 눈금을 새긴 나경이다. 요괴의 눈에 덜 띈다.', 'artifice', {PM: 4, MG: 3, HW: 3, RL: 2}),
    ('a9_iron', 'a10_iron', '별쇠 비늘갑', '별쇠 비늘을 겹겹이 엮은 갑옷이다. 호위 무사·혈기사만 입는다. 요괴의 이목을 끈다.', 'smithing', {SI: 5, BP: 3, HW: 3, FELT: 2}),
    ('a9_brig', 'a10_brig', '벽비늘 두정갑', '펠트 안감에 벽비늘을 박은 두정갑이다. 호위 무사·혈기사만 입는다. 받는 피해를 덜어 준다.', 'leatherwork', {WS: 5, FELT: 3, HW: 3, CS: 2}),
    ('a9_shade', 'a10_shade', '모래바람 야행의', '사막 대상의 모래막이 천을 덧대 지은 옷이다. 여명 창객·암영 검객만 입는다. 몸을 틀어 피하기 좋다.', 'leatherwork', {FELT: 5, WT: 3, HW: 3, RS: 2}),
    ('ar9_blade_b', 'ar10_blade_b', '흰올 전포', '흰올 띠풀로 짠 천에 별쇠 조각을 어깨에 덧댄 전포다. 여명 창객·암영 검객만 입는다. 받는 피해를 덜어 준다.', 'weaving', {WT: 4, FELT: 3, HW: 3, SI: 2}),
    ('a9_robe', 'a10_robe', '사당 향 법의', '모래잠긴 사당 향재로 물들인 법의다. 퇴마관·봉인술사만 입는다. 받는 피해를 덜어 준다, 요괴의 이목을 끈다.', 'weaving', {IN: 4, FELT: 3, HW: 3, WT: 2}),
    ('ar9_ward_b', 'ar10_ward_b', '반딧돌 가사', '반딧돌 가루를 실에 먹여 지은 가사다. 어둠 속에서 은은히 빛난다. 퇴마관·봉인술사만 입는다. 빈틈을 노리기 좋다.', 'weaving', {GP: 4, WT: 3, HW: 3, FELT: 2}),
    ('a9_star', 'a10_star', '망루 학창의', '구름성 망루 층마다 다른 시각 눈금을 깃에 수놓은 학창의다. 의무관·진법가만 입는다. 받는 피해를 덜어 준다.', 'weaving', {FELT: 4, PM: 3, HW: 3, WT: 2}),
    ('ar9_mend_b', 'ar10_mend_b', '돌꽃 물 두루마기', '등성이 돌꽃 물을 들인 두루마기다. 은빛이 돈다. 의무관·진법가만 입는다. 회복이 잘 든다.', 'weaving', {RL: 4, WT: 3, HW: 3, BM: 2}),
    ('a9_light', 'a10_light', '산마을 펠트 경갑', '구름성 펠트를 두텁게 누빈 가벼운 갑옷이다. 월궁 사수·조련사만 입는다. 몸을 틀어 피하기 좋다.', 'leatherwork', {FELT: 5, DS: 3, HW: 3, CS: 2}),
    ('ar9_bow_b', 'ar10_bow_b', '갈대숲 사냥옷', '재갈대숲 잿빛 갈대 물을 들인 사냥옷이다. 월궁 사수·조련사만 입는다. 요괴의 눈에 덜 띈다, 요괴와 덜 마주친다.', 'leatherwork', {WT: 4, FELT: 3, HW: 3, DS: 2}),
    ('h9_calm', 'h10_calm', '망루 펠트 모자', '구름성 사람들이 쓰는 둥근 펠트 모자다. 요기와 두려움을 막는다.', 'weaving', {FELT: 3, RL: 2, HW: 2}),
    ('h9_guard', 'h10_guard', '별쇠 투구', '별쇠를 두드려 편 투구다. 앞장서는 이에게 어울린다.', 'smithing', {SI: 3, BP: 1, HW: 2}),
    ('h9_wise', 'h10_wise', '대상 머릿수건', '사프란 물을 들인 긴 천을 감아 쓰는 대상 머릿수건이다. 단서가 잘 보이고 급소를 읽는다.', 'weaving', {WT: 3, RS: 2, HW: 2}),
    ('s9_road', 's10_road', '대상 가죽신', '모래가 들지 않게 발목을 감싸는 대상 가죽신이다. 먼 길을 덜 지치게 걷는다.', 'leatherwork', {FELT: 3, RS: 2, HW: 2}),
    ('s9_sturdy', 's10_sturdy', '산호석 징 장화', '흰 산호석 징을 박은 장화다. 땅을 굳게 딛는다.', 'leatherwork', {CS: 3, FELT: 1, HW: 2}),
    ('s9_swift', 's10_swift', '띠풀 미투리', '흰올 띠풀로 삼은 가벼운 신이다. 피하고 달아나기 좋다.', 'leatherwork', {WT: 3, DS: 2, HW: 2}),
    ('n9_keen', 'n10_keen', '비친낯 유리 노리개', '비친낯 유리 알을 꿴 노리개다. 급소를 노리는 눈이 밝아진다.', 'weaving', {MG: 3, GP: 2, HW: 2}),
    ('n9_luck', 'n10_luck', '고향 돌 노리개', '너울끝섬 사람들이 떠나는 이에게 쥐여 주는 고향 돌을 꿴 노리개다. 귀한 전리품이 잘 나온다.', 'weaving', {CS: 3, PM: 1, HW: 2}),
    ('n9_plenty', 'n10_plenty', '종 매듭 노리개', '밤울림골 길목 종을 단 매듭이다. 거두는 양과 솜씨가 는다.', 'weaving', {EC: 3, WT: 3, HW: 2}),
    ('m9_purify', 'm10_purify', '숨빛 향낭', '숨빛 돌버섯과 등성이 돌꽃을 말려 넣은 향낭이다. 침식이 덜하고 회복이 잘 된다.', 'sealing', {BM: 2, RL: 2, HW: 2}),
    ('m9_spell', 'm10_spell', '사당 향재 부적낭', '모래잠긴 사당 향재를 접어 넣은 부적낭이다. 공격할 때 영력·기력·탄을 아낀다.', 'sealing', {IN: 2, SS: 2, HW: 2}),
    ('m9_ward', 'm10_ward', '방벽 판 호패', '옛 방벽 판 조각을 깎은 호패다. 받는 피해가 줄고 요괴가 먼저 노린다.', 'sealing', {BP: 2, WS: 2, HW: 2}),
    ('k9_awe', 'k10_awe', '두 철 들소 탈', '철엇갈 숲 큰 들소의 얼굴을 본뜬 탈이다. 요괴가 먼저 덤비지만, 맞아도 덜 다친다.', 'sealing', {DS: 2, BP: 2, HW: 2}),
    ('k9_ghost', 'k10_ghost', '비친 얼굴 탈', '비친낯 유리에 비친 얼굴을 본뜬 탈이다. 요괴를 불러들이고 귀한 것을 끌어낸다.', 'sealing', {MG: 2, IN: 3, HW: 2}),
    ('k9_hide', 'k10_hide', '사막 여우 탈', '신기루 속 큰 귀 여우의 얼굴을 본뜬 탈이다. 요괴의 눈에 덜 띄고 덜 마주친다.', 'sealing', {SS: 3, RS: 2, HW: 2}),
]
TL = [
    ('lt_knife_10', 'lt_knife_t10', '별쇠 채집도', '별쇠 날을 펠트로 감은 자루에 박은 채집도다.', 'smithing', {SI: 3, FELT: 2, HW: 1}),
    ('lt_pick_9', 'lt_pick_t10', '별쇠 곡괭이', '별쇠를 녹여 부은 곡괭이다. 광맥·유물 채집량이 는다.', 'smithing', {SI: 3, BP: 1, HW: 1}),
    ('lt_sickle_9', 'lt_sickle_t10', '띠풀 감은 낫', '흰올 띠풀로 자루를 감고 별쇠 날을 단 낫이다.', 'smithing', {WT: 3, SI: 1, HW: 1}),
    ('lt_lantern_9', 'lt_lantern_t10', '반딧돌 손등', '반딧돌을 유리 갓 안에 담은 손등이다.', 'artifice', {GP: 2, MG: 2, HW: 1}),
    ('lt_compass_9', 'lt_compass_t10', '길눈 나침반', '길눈이끼가 자라는 결을 본떠 바늘을 띄운 나침반이다. 탐색에서 길·채집터를 더 잘 찾는다.', 'artifice', {PM: 2, MG: 2, HW: 1}),
    ('lt_rod_9', 'lt_rod_t10', '가는 대 낚싯대', '가는 대 마디를 이어 흰올 띠풀로 감은 낚싯대다.', 'carpentry', {T: 3, WT: 2, HW: 1}),
    ('lt_hammer_9', 'lt_hammer_t10', '별쇠 장인 망치', '단조·목공·법구 공예 제작 공구다.', 'smithing', {SI: 2, BP: 1, HW: 1}),
    ('lt_needle_9', 'lt_needle_t10', '펠트 바늘', '직조·가죽 공예 제작 공구다.', 'leatherwork', {FELT: 2, SI: 1, HW: 1}),
    ('lt_carve_9', 'lt_carve_t10', '벽비늘 각인도', '봉인 공예 제작 공구다.', 'smithing', {WS: 2, SI: 1, HW: 1}),
    ('lt_still_9', 'lt_still_t10', '울림 찰흙 도가니', '연금 제작 공구다.', 'artifice', {EC: 3, GP: 1, HW: 1}),
    ('lt_cook_9', 'lt_cook_t10', '산호석 도마 칼', '요리 공구다.', 'smithing', {CS: 1, SI: 1}),
]

GEAR = []
for old, new, nm, desc, field, mats in G:
    o = NINE[old]
    GEAR.append(dict(id=new, prev=old, name=nm, cat=o[2], stat=o[3], traits=scale(o[4]), desc=desc, field=field, mats=mats, drop=D4.GEAR_DROP[old]))
TOOLS = []
for old, new, nm, desc, field, mats in TL:
    o = TOOL9[old]
    tr = scale(o[3])
    TOOLS.append(dict(id=new, prev=old, name=nm, kind=o[2], traits=tr, desc=desc, field=field, mats=mats))

if __name__ == '__main__':
    for g in GEAR:
        t = {k: v for k, v in g['traits'].items() if k not in KEEP}
        o = {k: v for k, v in NINE[g['prev']][4].items() if k not in KEEP}
        print(f"{g['name']:14} {g['field']:11} {t}  ← 9단계 {o}")
    for g in TOOLS:
        t = {k: v for k, v in g['traits'].items() if k not in KEEP}
        print(f"{g['name']:12} {t}")
