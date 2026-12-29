# 6.0 새 직업 다섯 — 생성기 표 (12/29 v3, 사용자 검토 전 · 무도승 v4)

**무도승 v4(12/29 셋째 확정)**: 질풍걸음 = 글로벌 쿨다운 단축. 겹 최대 3(공격마다 한 겹), 겹마다 글쿨 −10%(세 겹 1초 → 0.7초, 혼자 현장 토벌 battle_ms·합동 토벌 raid_ms — world_rate_check가 도우미 world_rate_gap으로 그 사람 간격, 화면 단추 잠금 시계도 gap_ms만큼), 공격 아닌 행동(칸 옮기기 빼고)이면 겹이 모두 사라짐, 차례 게이지·반격 건너뜀 없앰. 혼자 토벌 반격은 1초 시계에 묶음(확정 — 마지막 반격 뒤 1초 안의 행동엔 반격 없음, world_battle_action·pfx ctr_at, 기운 모으기·수법 예고 차례 셈은 그대로). 라운드제는 세 겹을 K라운드 지키면 덤 행동(파티 토벌 K3·귀허류 K2·비무 K4 가안). 공격력 배수 ×1.05, 다섯 엔진 같은 시간 피해 철장갑 102~109%·쌍절곤 93~100%. 택일·협동 기술·숙달·연환권을 세 겹 결로(새 효과 키 gale_hit_pct·gale_keep, 협동 기술 칸 hold·keep_x — gauge·gauge_x 지움).

**v3(12/29 둘째 지적 반영)**: 반요 전사 무기 몽둥이·도리깨 → **곤봉·쌍철퇴**(운영 이름 겹침 없음 확인 — 「철퇴」는 호위 무사 「…등패와 철퇴」뿐) · 무도승 장치 「가속(덧타격)」을 버리고 **「질풍걸음」 — 차례가 돌아오는 속도 자체가 빨라짐**(겹마다 차례 게이지 8%, 100%면 빠른 차례 하나, 엔진마다 나타나는 꼴은 JOBS.monk.device.engines 표) · 점술사 장치 이름 **「길운」 확정** · **「도화가」 확정**(도화공 모두 바꿈) · 도화가 장치 「먹 짐승」을 버리고 **「먹 번짐」 지속 피해 겹**(현장 기술 「발묵」이 겹을 터뜨림) · 화승 포수 v2 그대로 승인 · 이펙트 시안(draft60/jobfx) 넷을 맞춤. 사용자에게 보인 꼴은 draft60/jobs.md(v3).

**v2(12/29 사용자 지적 반영)**: 반요 장사 → 반요 전사 · (무도승 가속·도화공 먹 짐승은 v3에서 버림) · 반요 전사 「요기 실은 한 방」 · 점술사 장치 「길운」 · 무기 이름 보편어 · 화승 포수 「장전」 · 협동 기술 스물 다시 · 장치 몫 넣은 기대 피해 견줌.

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
- 무도승 같은 시간 피해 표(check.md, v4): 엔진 다섯(혼자 현장 토벌·합동 토벌·파티 현장 토벌·귀허류·비무)마다 공격 확률 p·싸움 길이 L로 질풍 겹(세 겹, 끊기면 0)을 굴려 같은 시간(라운드제는 같은 라운드 수)에 친 수·겹 분포·덤 행동 수를 셈(글쿨 엔진은 간격 1초 × (1 − 0.1×겹) 최저 0.7 + 손·통신 0.25초, 합동 토벌은 기력이 빨리 닳는 몫을 절반 피해로 반 섞음, 혼자 토벌 받는 반격은 1초 시계 기준 ×0.84). 엔진마다 다른 근접 공격 갈래 평균의 90~110% 밖이면 알림. 그 평균을 무도승 dev로 덮어씀.
- 결과(12/29 v2): **오류 0 · 알림 4**(틀 무기 w_magic5_silent·w_ranged5_heavy에 제작법이 없어 같은 단계 의무관·월궁 무기 제작법을 빌림 — 운영 데이터 그대로 · 새 효과 키 gale_keep·load_max는 택일 기술에서만 씀).
- 기대 피해 견줌 표(check.md — 엔진 식이 아닌 어림, Lv60 11단계 무기, 주 능력치 공격 쪽 몰빵): v2부터 「장치 포함」 열(직업 장치 어림 배수 dev — 무도승 질풍걸음 1.192(v4, 엔진 다섯 평균 — gen.py가 굴려 덮어씀)·화승 장전 1.15·도화가 먹 번짐 1.20·반요 요기 실은 한 방 1.14·창객 창끝 기세 1.20)과 같은 역할 공격 갈래(기본·예리) 평균 대비를 더하고, 새 직업 공격 갈래가 90~110% 밖이면 알림. 맞춘 공격력 배수: 반요 ×0.72 · 무도승 ×1.05(v4 — 엔진마다 같은 시간 피해로 맞춤, check.md 「무도승 같은 시간 피해」) · 화승 ×0.94 · 도화가 ×0.95(술법 피해 +8% 뺌) — 결과 99·103·94·100·108·99·109·100%.
- 만든 것: 기술 줄 110(새 계열 다섯 × 19 + 60단계 고유 열다섯) · 원정 기술 줄 45 · 협동 기술 20 + 깨친 판 15 · 무기 110 + 우수품.

## 반영한 결정(12/29)
- 가2 반요 전사 = **술법 무기 방패**(weapon_type magic, 영력 이름 저절로). 무기 두 갈래는 곤봉(base)·쌍철퇴(heavy) — 분류만 술법, 생김새는 둔기(v3). 술법 무기에 묵직 갈래가 처음 생김.
- 가3·가4·나4 60단계 고유: 열다섯 전투 계열 모두 rank 60 slot `peak`(새 slot) 줄 `<계열>_p60`, passive `{"coop_up": "<36단계 협동 기술 id>"}`. 깨친 판은 world_coop_skills 새 줄 `<id>_aw`(unlock 60, replaces = 원래 id, once = true — 한 싸움 한 번, 쓴 뒤 원래 판) — 효과 수치는 원래 판 ×1.5(pct·amt·pres·hp·heal·x·sp·sp_pct, 횟수 n은 그대로)·다시 쓰기 −5초(1라운드). jobs.md의 손으로 정한 깨친 판 값(세 번→다섯 번 등)은 나4 규칙으로 바꿨다.
- 가6 방어구 계열 이름표 → 「방패 계열」·「근접 계열」·「치유 계열」·「원거리 계열」·「술법 계열」.
- 가7 직업 고유 장치 하나씩(JOBS[].device — 반요 요기 삼킴·요기 실은 한 방 · 무도승 질풍걸음(차례가 빨리 돌아옴) · 점술사 길운(지속 회복 +1라운드) · 화승 포수 장전(몰아 쏘기) · 도화가 먹 번짐(지속 피해 겹)).
- 가8 직업 퀘스트 받는 곳(대본은 이번에 안 만듦): 첫 편 jq_<직업>(Lv3)·둘째 jq2_(Lv18)는 본토(첫 편 본부 객사 — 유래 땅 사람이 찾아옴), 셋째 jq3_(Lv32) 또는 넷째 편(Lv50+)에서 유래 땅(반요촌·눈마루·달맞이성·불씨들녘·잿빛그늘숲)으로 감.
- 나9 방어구는 지금 다섯 계열에 셋째 직업으로(새 물품 0 — d가 아닌 a_jobs.sql 끝의 equipment_traits.jobs 덧붙임과 world_armor_rules lines).
- 나10 화승 포수 탄(화약) 없음. 무기 갈래·이름은 jobs.md §2 그대로, 키는 jobs.md 추천(banyo·monk·diviner·gunner·painter / yogicraft·fistcraft·astrology·gunnery·paintcraft — lv60.md 3-2의 다른 키 가안은 버림), 무기 id `w_<banyo|monk|divin|gun|paint><단계>_<a|b>`.
- 나2 장착 기술 단계 [60, 55](RANKS 끝).

## 가안 목록 (사용자 결정 필요)
1. 직업 다섯 수치 전부(draft60/jobs.md v2) — 공격력 배수 반요 ×0.72 · 무도승 ×1.05 · 화승 ×0.94 · 도화가 ×0.95(술법 피해 +8% 뺌) · 점술사 ×0.85, 장치 수치(요기 삼킴 6%·한 방 4·실은 한 방 영력 30↑ +3 → +20%·다음 한 대 −15% / 질풍걸음 세 겹·겹마다 글쿨 −10%(최저 0.7초)·다른 행동이면 모두 사라짐·라운드제 유지 K 3/2/4 / 장전 세 발·한 발 ×0.5 / 먹 번짐 겹마다 술법 ×0.05·다섯 겹·여섯 라운드에 한 겹 마름·발묵 겹마다 ×0.3). 이름: 도화가·길운 확정, 무도승 장치 후보 질풍걸음(추천)·유수보·섬전보·비연보·연환권세.
2. 비무 kind: 시안의 반요 `shield`는 엔진에 없는 갈래라 `heal`(heal 0.16)로. 무도승 burst 1.8 · 점술사 heal 0.22 · 화승 pierce 1.8 · 도화가 burst 2.0.
3. 협동 기술 종류: 있는 종류로 못 적는 것을 새 종류로 — `regen`·`regen_all`(점술사 지속 회복)·`gale`(무도승 질풍 겹·겹 지킴·유지 셈)·`load`(화승 장전·몰아 쏘기)·`ink`(도화가 번짐 겹·묻히기·터뜨리기). 새 칸: sp·sp_pct·block·regen·x·release·stack·hold·keep_x·load·spread·burst. 깨친 판 배수가 붙는 칸 AWAKE.scale에 release·load·keep_x·burst를 더함(소수 칸은 소수 둘째 자리까지).
4. 새 효과 키 열셋(NEW_FX): sp_drink_pct·sp_drink_cap·yogi_hit_pct·yogi_guard_pct·presence·evasion_pct·gale_hit_pct·gale_keep·load_mul·load_max·charge_break_pct·ink_burst_pct·ink_dot_pct — 기술 passive에서 읽게 world_combat_stats·장치 자리에 한 줄씩.
5. 갈무리 55 이름(요린불파·권심일여·성명통달·화승통달·묵화통신)과 60단계 고유 이름 열다섯(금강불괴·천리일성·팔괘일통·무영난무·파사멸마(가안 — 5.0 퇴마술 55 「파사현정」과 겹쳐 바꿈)·회춘대성·일심동행(가안 — 조련 55 「일심동체」와 겹침)·불사혈·여명돌파·구궁대진 / 반요 대현신·팔방귀일·대길천명·천둥 일제·일필통천 — 팔방귀일은 깨친 「팔방 질풍」, 일필통천은 깨친 「묵운」).
6. 무기 이름 110(NAMES — 단계마다 그 단계 땅 결), 제작 분야(곤봉·쌍철퇴 단조 / 철장갑 단조·쌍절곤 목공 / 수정 구슬 법구·엽전 꾸러미 단조 / 화승총 목공·단총 단조 / 큰 붓 목공·화첩 직조), 1~10단계 제작법·떨굼은 같은 역할 기존 직업의 같은 단계·같은 갈래 무기를 그대로 빌림(재료가 같음), 11단계 재료 MATS11. 운영 world_item_catalog 무기 이름과 겹치지 않음(12/29 SELECT 확인 — 「족자」는 가구 이름에 많아 피함, 「철퇴」는 호위 무사 갈래라 피함).
7. 원정 기술 줄(택일·숙달 45의 atk·guard·win·heal·글) — 3.4.0 같은 단계 값에 맞춤.
8. 시작 장비(반요 a1_iron·m1_ward / 무도승 padded_coat·s1_road / 점술사 a1_robe·m1_purify / 화승 a1_light·s1_road / 도화가 a1_robe·m1_purify)·시작 물품.
9. 협동 기술 정렬 번호 431~475, 깨친 판 600~.
10. 혼자 도전 보정(world_solo_aid·mukjeok.solo·final_dmg)·비무 직업 보정(world_tourney_rules().job)·기여 job_mul은 **시뮬 뒤**(표에 자리 안 둠).

## SQL 초안에 없는 엔진 자리(직업 장치·화면 — 이 표를 읽게 손질할 곳)
- world_combat_stats: 공격력 배수(반요 0.72·무도승 근접 1.00·화승 원거리 0.94·점술사 0.85·도화가 0.95), 이목 덤(반요 +60·도화가 −10), 회피(무도승 +5·화승 −3), 원거리 치명(화승 +4), 기술 키 presence·evasion_pct.
- 현장 기술 다섯: world_battle_action·world_pfight_act·world_raid_action·world_gw_resolve의 act='skill' 갈래(3.4.0 e_field.sql 틀).
- 장치 다섯: JOBS[].device.where에 적은 자리 — 질풍걸음 fx gale {n, k}(world_gale_tick 하나 — 혼자 현장 토벌·합동 토벌 world_rate_check(battle·raid) 개인 글쿨 world_rate_gap, 혼자 토벌 반격 1초 시계 pfx ctr_at · 파티 토벌 world_pfight_round 차례 줄 끝에 한 번 더 · 귀허류 다음 라운드 행동 둘 · 비무 선공과 한 합 두 번, JOBS.monk.device.engines), 장전 fx load, 먹 번짐 요괴 bfx ink {n, t, by}(world_ink_tick 하나 — 라운드·두 박자·턴·합 끝), 요기 실은 한 방 world_cb_attack 앞 + fx yogi. 지속 회복 fx·깨친 판 한 번 쓰기 표시(world_gw_members.cds·world_raid_members).
- world_create_character_v2 시작 장비, world_expedition_settle·complete·progress·walk_lines·duo_lines·exp_fight_story 원정 기술 갈래, world_solo_aid, 화면 core.js JOBS·JOB_ORDER·JOB_LINE·COMBAT_LINES·rules.js PARTY_ORDER·lore.js JOB_LORE·battle.js SKILL·fightui SKILL_ICON·FX, 기본 옷 of_top/of_bottom_<직업>(gen_340 n_outfits 틀), 직업 퀘스트.
- 11단계 무기는 장비 단계 검사 tier_check 1~11·world_normalize_item_rarity 11단계(lv60 작업)가 먼저 들어가야 함.

## 메모리 영향
생성기·데이터 파일만 — 운영에 쓴 것 없음. SQL이 들어가면 기술·협동 기술·무기는 표 줄이라 연결 메모리에 거의 안 붙고, 새 함수는 작은 도우미 셋 가안(world_gale_tick·world_ink_tick·world_rate_gap — v3, 장치 판정을 엔진 넷이 한 곳에서 읽게; world_job_line·world_combat_lines·world_weapon_jobs_of·world_job_skill_cost는 다시 쓰는 것). 혼자 현장 토벌·합동 토벌에서 무도승 한 사람 행동 요청이 세 겹이면 최대 1.43배(1초 → 0.7초) — 사람 손이 누르는 만큼만 늘고 서버 연타 막기는 줄어든 간격으로 그대로. 장치 다섯·지속 회복은 기존 엔진 함수(world_battle_action·world_raid_action·world_gw_resolve·world_cb_mitigate)에 갈래 몇 줄 — 본문이 수 KB 커지는 만큼.
