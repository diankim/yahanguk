# 쌍둥이섬 생성기 (gen_60/island) — 12/29 초안, 사용자 검토 전

바탕: draft60/island.md(12/29 재설계 — 부르는 요괴 2% → 소동, 이기면 60% 다음 고리, 마지막 고리 → 「짝 잃은 섬지기」, §14-1 정한 것·§14-2 1~3 정함·4~24 가안 그대로). 엔진은 서버 보스 그대로(world_raids kind world, boss_key `isle_*`) — 섬 몫은 규칙 표 world_isle_rules() 하나와 엔진에 없는 수법·섬 숙련·숨바꼭질만 작은 함수로.

실행: `python3 supabase/gen_60/island/gen.py` → `supabase/gen_60/out/island/`(gitignore). **보스 셋째(gen_60/boss3) 다음에** 적용(boss_key 검사·boss_key_rules 섬 갈래·특수 행동 world_raid_special·결과 정산의 섬 갈래·섬 소식 채팅 이름은 boss3 b_common에 있음).

| 파일 | 무엇 |
|---|---|
| data.py | 규칙 한 표 — 영역(DOMAIN·CLIMATE)·지역 여섯 REGIONS·들어가는 길 GATES·구역 ZONES(등급·상한·열림 단계·소동 숙련 맞춤)·섬 숙련 SKILL·섬 일 JOBS·사슬 CHAIN·소동 열넷 FIGHTS·머리 여덟 HEADS·다음 고리 NEXT·소동 바탕 FIGHT_BASE·섬지기 FINAL·숨바꼭질 HUNT·반짝이는 모래 SPARKLE·상자 CHEST·발전 단계 STAGES·물품·상태·칭호·꾸미기·알림 |
| sql/b_engine.sql | 표 둘(world_isle_marks·world_isle_state) + 섬 함수(아래) |
| gen.py | 규칙을 SQL 표 모양으로(갈래·시간대·날씨 키를 운영 값으로 — bird/shell…, dawn/fog…), 검사, yh_fix 조각 16(함수 12), 데이터 SQL |

out/: a_rules(world_isle_rules) → b_engine → c_patch(yh_fix) → d_data(영역 규칙 한 줄·물품 20·상태 4·섬 일 협동 기술 4·칭호 7·꾸미기 3·가구 출처·world_quest_is_side 「쌍둥이섬」 빼기). rules.json은 보기용. check_fragments.sql·check_names.sql은 운영 읽기 전용 확인 질의.

## 검사 결과 (12/29, 운영 db_version 20261229040000 기준)

- gen.py 오류 0 · 알림 0. 검사: 12/29 정한 값(2%·60%·30분 쉼·모임 5분·한도 10분·체력 220·혼자 가능 / 섬지기 3시간 쉼·2명부터·12~23시·18분·되살아남 상한 12%)이 표와 같은지, 사슬 길이(①② 2고리·③④ 3고리)·머리 둘(조건 없음 하나 + 조건 하나)·삼경 조건 0(0-6)·수법 한 판 하나(마지막 고리 둘)·상자 등급 합 100·떨굼/상자 물품·상태·칭호 셈 키·보스 셋째 특수 행동과 맞물림·이름 겹침(5.0 사전·5.0/6.0 땅 표·보스 셋째 표, 섬 안끼리).
- 머리 시간대 조건 해돋이 1·한낮 1·땅거미 1·삼경 0. 날씨 조건(농무·장우·삭풍) 섬 날씨 몫 합 45%.
- yh_fix 조각 16개 모두 운영 함수에 정확히 한 번 있음(check_fragments.sql 운영 읽기). 이름 겹침 0(운영 물품·요괴·지역·칭호·상태·협동 기술·꾸미기 키, 영역 isle·사업 c:isle도 없음).
- 로컬 PostgreSQL 16 빈 틀에 보스 셋째 out + 섬 out을 한 번에 적용 — 문법 오류 0. 가짜 참가자 셋으로 섬지기·작은 소동 수법을 141박자, world_isle_on_event를 400번(토벌·탐색·채집) 돌려 실행 오류 0(소동 열림·머리 쉼·숨바꼭질 지켜 주기 → 숨김 → 반짝이는 모래·섬 숙련 7·섬 힘 +7%/−5.6%·짝울림 뒤 시각 밖이라 섬지기 안 나옴 확인). **운영 함수에 조각을 실제로 적용한 시험은 아직 안 함** — 복제 DB에서.
- 섬 숙련 20까지 합 12,350(draft와 같음). 한 시간 어림(토벌 14·탐색 30·채집 5·소동 첫 고리 둘)으로 약 25시간 — draft 「대략 40시간」보다 빠름(정할 것 4).

## 새 함수 (16) · 새 표 (2)

world_isle_rules(규칙) · world_isle_here_loc(서 있는 곳 → 구역) · world_isle_lv(경험 → 숙련) · world_isle_cap(발전 단계 → 상한) · world_isle_fx(섬 힘·구역 등급 불이익·섬 일 늘 붙는 것·몸에 밴 일·소동 숙련 맞춤 — world_status_effect_total 한 항) · world_isle_on_event(행동 기록 → 숙련·부르는 요괴 굴림·숨바꼭질 셈·들킴·반짝이는 모래) · world_isle_roll(머리 고르기·쉼·2%) · world_isle_open(소동/섬지기 판 열기·알림·섬지기 전체 채팅) · world_isle_after(정산 뒤 — 숙련·섬 발전 몫·칭호 셈·사슬 60%·짝울림·섬지기 조건·쉼) · world_isle_beat(수법: 작은 소동 낙인/물/손아귀/묵흔/무게, 섬지기 짝 낙인/물때 걸음/갈라선 노래/짝 잃음/짝울림 파도) · world_status_apply_isle(젖음·어긋남 겹) · world_isle_view(스냅샷 raid.isle) · world_isle_brief(현장 띠 — world_raid_brief에 isle로 실음) · world_isle_rule_count(칭호 셈) · world_isle_dig(RPC 꺼내기) · world_isle_job_set(RPC 섬 일 바꾸기·몸에 밴 일).

표: world_isle_marks(owner — xp·job·job_xp·habit·boss_day·cnt·hunt·hunt_day·hunt_n, RLS·직접 읽기 없음, **캐릭터 정리 대상** — world_character_purge에 한 줄 더할 것) · world_isle_state(머리·섬지기 쉼).

draft 「새 함수 10」보다 여섯 늘어남 — 쪼갠 까닭: on_event에서 굴림(roll)을, after에서 열기(open)를 따로 불러 같은 열기를 섬지기·사슬·머리가 함께 씀, 칭호 셈·섬 일 바꾸기·상태 겹·숙련 계산은 여러 곳이 부름. 줄이려면 lv·cap·here_loc을 fx 안으로 넣을 수 있음(셋 합 0.7KB).

고치는 함수(yh_fix 12): world_raid_hit(경감 없는 갈래 soak) · world_raid_snapshot_core(raid.isle) · world_raid_snapshot(모임·한도가 지난 섬 판을 볼 때 바로 풂 — 예약 작업 없음) · world_raid_brief(isle) · world_event_char_apply(섬에서 토벌·탐색·채집·낚시일 때만 world_isle_on_event 한 줄) · world_status_effect_total(+ world_isle_fx) · world_combat_stats(섬 안 레벨 조율 Lv55) · world_notify_group·world_notify_prefs_set(갈래 isle) · world_use_item(섬 한정 소모품 — 섬 싸움 안에서만·한 싸움 하나) · world_title_rule_ok·world_title_rule_progress(isle 규칙). 통째로: world_quest_is_side(cat 「쌍둥이섬」 빼기)·world_domain_rules(isle 한 줄 덧붙임).

## 늘어나는 연결 메모리 (어림)

- 새 plpgsql 본문 약 48KB(규칙 8.6KB 포함, beat 14KB·on_event 6KB·after 5.5KB) — draft 어림 35~45KB보다 조금 큼. 섬에 든 연결(섬 위치에서 행동 기록·전투 능력·섬 싸움)에서만 컴파일 → 연결 하나 약 +0.3~0.4MB(배포 전 mem_conn.sh로 잴 것). 섬에 안 든 연결은 world_isle_here_loc(0.1KB)·world_isle_fx 첫머리만.
- 섬 밖 행동마다 드는 몫: world_event_char_apply 한 줄(world_isle_here_loc — 규칙 jsonb 한 번 읽기) · world_status_effect_total 한 항(world_isle_fx — 키가 맞으면 캐릭터 위치 한 번 읽기) · world_combat_stats 한 줄. 요청 수는 늘지 않음(현장 띠는 world_raid_brief에 실음).
- 쓰기: 섬 안 행동마다 world_isle_marks 한 줄 갱신(캐릭터 행은 안 늘림). 소동이 열릴 때만 판 한 줄·쉼 한 줄·알림.

## 정할 것

1. **섬 땅 데이터** — 지역 여섯(id·이름만 정함)의 답사 지점·채집터·요괴(부르는 갈래 둘 + 상자 지기 「눈 밝은 …」 넷 이름·id만 정함)·원정지·낚시터·명소·기후 줄·지도 좌표·이동 길(구등대 군도 nine_lighthouse ↔ 물참 나루, 3단계 파도너울성 ↔ 갯마당 나루)은 gen_60/world 틀에 넣어 함께 냄(여기서는 안 냄). 영역 realm `isle`이 이동·탈것·교역선 셈에 끼치는 곳(world_terr_realm 등)도 그때.
2. **공동 사업 c:isle 표** — 품목 여덟·단계 혜택(lift 키)·짝떡/끈 매듭 기념은 world_project_rules에 사업 한 줄로(3.5d 틀). 여기 STAGES는 열림만 씀. world_isle_after가 싸움 몫을 world_projects에 바로 더하고 단계가 차면 world_project_stage_up(키, null)을 부름 — 넘긴 이가 null일 때 그 함수가 괜찮은지 확인할 것.
3. **섬 일 단계 기준** — draft에 「섬 일을 입고 얻은 섬 숙련 경험의 절반」으로 오른다고만 있어 job_step 1,000(단계마다)으로 둠. 5단계 = 그 섬 일로 숙련 경험 10,000.
4. **섬 숙련 속도** — 한 시간 어림이 draft 300보다 큰 약 490(소동 두 판을 넣어 셈). 소동 몫을 줄일지·목표를 25시간으로 받을지.
5. **섬 일 협동 기술 넷** — world_coop_skills 행(job_key `isle:<섬 일>`)은 넣지만, world_raid_action의 기술 고르기 조건에 섬 일 갈래를 붙이는 조각과 효과(물골 짚기 낌새 3초·짝 막이·갯풀 찜질·말뚝 박기 → fx stake)는 아직 엔진에 안 이음. 복제 DB에서 action의 coop 고르는 줄을 보고 붙일 것.
6. **숨바꼭질 들킴** — 탐색·꺼내기 때만 굴림(칸 옮기기 world_field_move 굴림은 고치는 함수를 하나 늘려 뺌). 들키면 상자가 한 번 달아나고(두 번 넘으면 사라짐) 알림만 — draft의 「상자 지기와 현장 토벌 → 이기면 한 등급 낮아진 채 남음」은 현장 토벌을 그 요괴로 여는 길(world_battle_open 갈래, 비장고 파수꾼 틀)을 복제 DB에서 붙일 때 함께. 기척 숨기기 굴림도 그때.
7. **순찰 박자 판정** — md5 대신 hashtext(상자 칸 + 2분 칸)로 세 칸 가운데 하나를 「보는 칸」으로(저장 없음). 지키는 칸 = 상자 칸·그 부모·자식 칸.
8. **소동 사슬 다음 고리 「60초 뒤」** — 예약 작업이 없어 다음 고리를 곧바로 열고 모임 시간을 60초 + 5분으로 늘림(그사이 들어와도 됨).
9. **파티 토벌 판정 「판 하나에 한 번」** — 지금 초안은 토벌 기록마다 굴림. 파티 토벌 기록 payload의 판 번호 칸을 확인해 첫 기록만 굴리게 할 것.
10. **작은 소동 수법 수치** — 그림자·너울 수법을 빌린 꼴을 world_isle_beat 안에 작게 다시 씀(낙인 ×3·물 0.8·손아귀 박자마다 4·묵흔 2·무게 ×3 나눔). 손아귀·묵흔을 동료가 떼는 길은 아직 없음(회복만으로 버팀) — 대신 막기·해독 침으로 떼는 줄을 넣을지.
11. **섬지기 짝 잃음** — 두 몸 체력은 박자마다 그사이 깎인 체력을 쪽마다 공격한 사람 수로 나눠 셈(공격 하나하나를 쪽으로 보내려면 world_raid_action을 더 고쳐야 해서). 맞울림은 「두 쪽에서 하나씩」 대신 「두 사람 이상」으로 셈.
12. **섬 한정 소모품 「한 싸움 하나」** — world_raid_members.fx isle_item 한 칸으로 막음(봉연 회복품 다섯 개 셈과 따로).
13. **보상 전 식** — 소동은 120 × 몫(둘째 ×1.3·셋째 ×1.6, 상한 400×같은 배수), 섬지기 300×머문 비율 + 1,700×몫(상한 1,800). 경험치는 0(xp_cap 0 — 섬 숙련으로만). 섬지기 하루 처치 인정은 숙련·칭호 셈에만 걸고 전·진주는 날마다 받게 둠 — draft 「그날 다시 이기면 섬 숙련만」과 맞추려면 settle 갈래 한 줄 더.
14. **화면** — raid.js 섬 띠·「높은 데로/쪽 바꾸기/맞울림」 단추·현장 섬 숙련 칩·숨바꼭질 웃음소리 띠·「꺼내기」·섬 일 창·도움말·gamedata isle·rules.js SYS_CHAT(섬 소식)·settings 알림 갈래 「쌍둥이섬」은 아직 안 만듦.
15. **섬 이야기 넷(isle_1~4)** — 대본은 draft60/island.md 끝에 있음, 퀘스트 생성은 아직(칭호 「두 섬의 사람」이 이 id를 봄).
16. **시뮬**(draft §15, 복제 DB만) — 아직 안 돌림. 소동 열넷 혼자·넷, 섬지기 8·4·2명 × 정책 셋.
