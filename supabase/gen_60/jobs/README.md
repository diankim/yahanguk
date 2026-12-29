# 6.0 새 직업 다섯 — 생성기 표 (12/29, 사용자 검토 전)

prep_list §1-7 · §2-2~8을 한 것. 12/29 「6.0 남은 정할 것 모음」 전부 추천대로(tools/handoff/6.0_decisions_1229.md)를 따름. 값은 draft60/jobs.md 시안이고, 시안에 없는 것은 같은 역할 기존 직업 값에 맞춘 **가안**이다(CLAUDE.md §17 0-1 — 사용자가 고른 뒤에만 마이그레이션). 운영 DB는 SELECT로만 읽었다(12/29, 협동 기술·직업 함수 본문·무기 틀).

틀은 3.4.0 supabase/gen_340/(skills_data.py LINES 꼴 · weapon_plan/weapons_gen 무기 · d_jobs/e_field/f_skills/g_coop 줄).

## 파일

| 파일 | 무엇 |
|---|---|
| skills_data60.py | 직업 다섯 표 JOBS(이름·역할·유래·계열 키/이름·무기 종류·기본 능력치 world_job_base·주 능력치 alloc·직업 효과 world_job_effect·공격력 배수·이목 덤·이목 상한·회피/치명 덤·유리한 갈래 job_keys·직업 장치·현장 기술 world_job_skill_rules·기력값 world_job_skill_cost·비무 duel·원정 기술·시작 장비·원정 걸음 줄) · 계열 표 LINES(gen_340 꼴 + 숙달 원정 칸·갈무리 55 이름·60단계 고유) · 협동 기술 COOP(20) · 기존 열 계열 60단계 고유 PEAK_OLD·OLD_COOP36 · 깨친 판 규칙 AWAKE · 새 효과 키/협동 기술 종류·칸 목록(NEW_FX·NEW_COOP·NEW_COOP_FIELDS) · 기존 열 직업 견줌 값 OLD |
| weapons60.py | 무기 두 갈래(FORMS60 — 이름·종류·갈래·제작 분야·설명) × 1~11단계 이름 NAMES · 단계 표(장착 레벨·기술 단계·위력·보조 수치, 11단계는 lv60.md 3-0 ×1.07) · 틀 직업 TEMPLATE_JOB · 11단계 재료 MATS11(data_60 ITEMS 키) · 11단계 물레터·떨굼 Lv58~62 |
| ref/weapon_templates.json | 운영에서 읽은 틀 무기(직업·갈래·단계 → item_id·제작법 있음·떨굼 수) |
| gen.py | 검사 + SQL 초안 `gen_60/out/jobs60/`(0_head·a_jobs·b_skills·c_coop·d_weapons·all_jobs60.sql) + 검사 보고 `out/jobs60/check.md`. out/은 .gitignore |

실행: `python3 supabase/gen_60/jobs/gen.py`(오류가 있으면 끝 코드 1).

## 검사 (gen.py)
- 키 겹침(직업·계열·기술 id·협동 기술 id), 기본 능력치 합 30·주 능력치 셋, 기본 기술 단계 3·8·13·18·24·30·36·43·50·택일 13·24·30·43, 원정 칸 빠짐, 효과 키가 아는 키 또는 NEW_FX인지, 협동 기술 종류·칸, 직업마다 협동 기술 3·8·18·36, 60단계 고유가 그 직업 36단계 협동 기술인지, 무기 이름·id 겹침(5.0 ref/existing_names.json + 5.0 gear_50 10단계 + data_60 물품), 무기 이름 11개씩, 틀 무기 있음(없으면 같은 단계 같은 직업 제작법을 빌림), 11단계 재료가 data_60에 있음, 시작 장비·물품 있음, 갈래 상성 뒤 모두 둘 이상.
- 결과(12/29): **오류 0 · 알림 2**(틀 무기 w_magic5_silent·w_ranged5_heavy에 제작법이 없어 같은 단계 의무관·월궁 무기 제작법을 빌림 — 운영 데이터 그대로).
- 기대 피해 견줌 표(check.md — 엔진 식이 아닌 어림, Lv60 11단계 무기, 주 능력치 공격 쪽 몰빵): 새 다섯이 같은 역할 기본 갈래 무기 기준 역할 평균의 98~112% 안. 반요 장사는 시안 ×0.9면 술법 계수가 주 능력치 둘(영성·의지)에 다 걸려 방패 평균 119%라 **×0.82**로 낮춤(112%, 혈기 대검 113%와 같은 선), 화승 포수는 ×1.08이면 월궁 쇠뇌보다 높아 **×1.06**(106% — 월궁 쇠뇌와 같음). 직업 장치·현장 기술은 넣지 않은 값이라 시뮬로 다시 잼.
- 만든 것: 기술 줄 110(새 계열 다섯 × 19 + 60단계 고유 열다섯) · 원정 기술 줄 45 · 협동 기술 20 + 깨친 판 15 · 무기 110 + 우수품.

## 반영한 결정(12/29)
- 가2 반요 장사 = **술법 무기 방패**(weapon_type magic, 영력 이름 저절로). 무기 두 갈래는 비늘패와 갈고리(base)·비늘패와 쇠몽치(heavy) — 술법 무기에 묵직 갈래가 처음 생김.
- 가3·가4·나4 60단계 고유: 열다섯 전투 계열 모두 rank 60 slot `peak`(새 slot) 줄 `<계열>_p60`, passive `{"coop_up": "<36단계 협동 기술 id>"}`. 깨친 판은 world_coop_skills 새 줄 `<id>_aw`(unlock 60, replaces = 원래 id, once = true — 한 싸움 한 번, 쓴 뒤 원래 판) — 효과 수치는 원래 판 ×1.5(pct·amt·pres·hp·heal·x·sp·sp_pct, 횟수 n은 그대로)·다시 쓰기 −5초(1라운드). jobs.md의 손으로 정한 깨친 판 값(세 번→다섯 번 등)은 나4 규칙으로 바꿨다.
- 가6 방어구 계열 이름표 → 「방패 계열」·「근접 계열」·「치유 계열」·「원거리 계열」·「술법 계열」.
- 가7 직업 고유 장치 하나씩(JOBS[].device — 반요 요기 삼킴 · 무도승 흘려 치기 · 점술사 길괘(지속 회복 +1라운드) · 화승 포수 불씨 심지(기운 끊는 힘 +30%) · 도화공 먹 짐승).
- 가8 직업 퀘스트 받는 곳(대본은 이번에 안 만듦): 첫 편 jq_<직업>(Lv3)·둘째 jq2_(Lv18)는 본토(첫 편 본부 객사 — 유래 땅 사람이 찾아옴), 셋째 jq3_(Lv32) 또는 넷째 편(Lv50+)에서 유래 땅(반요촌·눈마루·달맞이성·불씨들녘·잿빛그늘숲)으로 감.
- 나9 방어구는 지금 다섯 계열에 셋째 직업으로(새 물품 0 — d가 아닌 a_jobs.sql 끝의 equipment_traits.jobs 덧붙임과 world_armor_rules lines).
- 나10 화승 포수 탄(화약) 없음. 무기 갈래·이름은 jobs.md §2 그대로, 키는 jobs.md 추천(banyo·monk·diviner·gunner·painter / yogicraft·fistcraft·astrology·gunnery·paintcraft — lv60.md 3-2의 다른 키 가안은 버림), 무기 id `w_<banyo|monk|divin|gun|paint><단계>_<a|b>`.
- 나2 장착 기술 단계 [60, 55](RANKS 끝).

## 가안 목록 (사용자 결정 필요)
1. 직업 다섯 수치 전부(jobs.md 시안) + 바꾼 둘: 반요 공격력 ×0.9 → ×0.82, 화승 ×1.08 → ×1.06(위 견줌).
2. 비무 kind: 시안의 반요 `shield`는 엔진에 없는 갈래라 `heal`(heal 0.16)로. 무도승 burst 1.8 · 점술사 heal 0.22 · 화승 pierce 1.8 · 도화공 burst 2.0.
3. 협동 기술 종류: 있는 종류로 못 적는 넷을 새 종류로 — `regen`·`regen_all`(점술사 지속 회복)·`break_charge`(화승 심지 붙이기)·`ink_strike`(도화공 먹 짐승 그리기). 새 칸: sp·sp_pct·counter·block·regen·x. 무도승 팔방 연권은 「두 번씩, 둘째 40%」를 있는 might +40%로 적음.
4. 새 효과 키 일곱(NEW_FX): sp_drink_pct·sp_drink_cap·presence·evasion_pct·flow_pct·charge_break_pct·ink_mul — 기술 passive에서 읽게 world_combat_stats·장치 자리에 한 줄씩.
5. 갈무리 55 이름(요린불파·권심일여·성명통달·화승통달·묵화통신)과 60단계 고유 이름 열다섯(금강불괴·천리일성·팔괘일통·무영난무·파사현정·회춘대성·일심동체·불사혈·여명돌파·구궁대진 / 반요 대현신·팔방귀일·대길천명·천둥 일제·일필통천).
6. 무기 이름 110(NAMES — 단계마다 그 단계 땅 결), 제작 분야(반요 단조·단조 / 권갑 단조·염주 곤 목공 / 산통 목공·식반 법구 / 화승총 목공·단총 단조 / 그림붓 목공·먹 두루마리 직조), 1~10단계 제작법·떨굼은 같은 역할 기존 직업의 같은 단계·같은 갈래 무기를 그대로 빌림(재료가 같음), 11단계 재료 MATS11.
7. 원정 기술 줄(택일·숙달 45의 atk·guard·win·heal·글) — 3.4.0 같은 단계 값에 맞춤.
8. 시작 장비(반요 a1_iron·m1_ward / 무도승 padded_coat·s1_road / 점술사 a1_robe·m1_purify / 화승 a1_light·s1_road / 도화공 a1_robe·m1_purify)·시작 물품.
9. 협동 기술 정렬 번호 431~475, 깨친 판 600~.
10. 혼자 도전 보정(world_solo_aid·mukjeok.solo·final_dmg)·비무 직업 보정(world_tourney_rules().job)·기여 job_mul은 **시뮬 뒤**(표에 자리 안 둠).

## SQL 초안에 없는 엔진 자리(직업 장치·화면 — 이 표를 읽게 손질할 곳)
- world_combat_stats: 공격력 배수(반요 0.82·무도승 근접 1.10·화승 원거리 1.06·점술사 0.85), 이목 덤(반요 +60·도화공 −10), 회피(무도승 +5·화승 −3), 원거리 치명(화승 +4), 기술 키 presence·evasion_pct.
- 현장 기술 다섯: world_battle_action·world_pfight_act·world_raid_action·world_gw_resolve의 act='skill' 갈래(3.4.0 e_field.sql 틀).
- 장치 다섯: JOBS[].device.where에 적은 자리. 지속 회복 fx·깨친 판 한 번 쓰기 표시(world_gw_members.cds·world_raid_members).
- world_create_character_v2 시작 장비, world_expedition_settle·complete·progress·walk_lines·duo_lines·exp_fight_story 원정 기술 갈래, world_solo_aid, 화면 core.js JOBS·JOB_ORDER·JOB_LINE·COMBAT_LINES·rules.js PARTY_ORDER·lore.js JOB_LORE·battle.js SKILL·fightui SKILL_ICON·FX, 기본 옷 of_top/of_bottom_<직업>(gen_340 n_outfits 틀), 직업 퀘스트.
- 11단계 무기는 장비 단계 검사 tier_check 1~11·world_normalize_item_rarity 11단계(lv60 작업)가 먼저 들어가야 함.

## 메모리 영향
생성기·데이터 파일만 — 운영에 쓴 것 없음. SQL이 들어가면 기술·협동 기술·무기는 표 줄이라 연결 메모리에 거의 안 붙고, 새 함수 0(world_job_line·world_combat_lines·world_weapon_jobs_of·world_job_skill_cost는 다시 쓰는 것). 장치 다섯·지속 회복은 기존 엔진 함수(world_battle_action·world_raid_action·world_gw_resolve·world_cb_mitigate)에 갈래 몇 줄 — 본문이 수 KB 커지는 만큼.
