# 6.0 밤 작업 — 통합(integ) 보고

운영 DB(5.0.3y, db_version 20261229040000)를 **읽기(SELECT)만으로** 로컬 PostgreSQL 16에 그대로 옮겨 만든 복제 DB(`yh60`)에, keep/6.0의 6.0 SQL을 갈래마다(그리고 마지막엔 한 덩어리로) 얹어 보고, 그 위에서 조사원처럼 함수를 불러 본 결과입니다. 운영 DB에는 아무것도 쓰지 않았습니다.

---

## ① 무엇을 했나

1. **복제 DB 도구를 저장소에 남김** — `tools/replica/`. 새 세션에서도 같은 방법으로 다시 만들 수 있게(CLAUDE.md §17 「큰 SQL은 먼저 로컬 복제 DB에서」의 도구가 세션마다 사라지던 것).
2. **복제 DB `yh60` 만듦** — 역할·권한·표 293·함수 1,758·트리거·RLS·정책·열 권한까지 운영과 같게, 데이터는 270개 표(큰 표는 최근 몫만).
3. **6.0 SQL 전부를 차례로 얹음** — 생성기(gen.py)를 모두 다시 돌려 out을 새로 만든 뒤 `-1 -v ON_ERROR_STOP=1`로. 처음엔 여러 갈래가 막혔고, 생성기 오류를 최소한으로 고쳐 **모든 갈래가 오류 없이 들어감**.
4. **한 트랜잭션 묶음 시험** — 최신 keep/6.0(머리 7e4028fc + 내 커밋)으로 열 갈래를 한 파일(1.7MB)로 이어 붙여 한 번에 적용: **9초, 오류 0**.
5. **적용된 복제 DB에서 핵심 함수 시험** — 새 직업 다섯 캐릭터 생성·현장 토벌, 새 지역 현장·지도·상태판, 파수꾼 합동 토벌 박자, 섬 소동(물골 왕집게) 열기·합류·박자, 섬 일 고르기, precheck DB 점검, 연결 메모리 비교, 함수 수·본문 크기, gamedata.js 다시 뽑기.
6. **시험에서 찾은 막힘 두 개를 고침** — 섬 표 권한(섬 소동에 아무도 합류 못 하던 것), gamedata에 fold·isle·pasu가 안 실리던 것.

## ② 어떻게 만들었나

### 복제 DB 도구 `tools/replica/` (커밋함)
| 파일 | 하는 일 |
|---|---|
| `queries.py` | 운영에 보낼 **SELECT 문만** 찍어 냄(roles·schema·funcs 구간·triggers·data 표). 결과가 작으면 MCP가 화면에 바로 붙여 버려서, 일부러 긴 빈칸 열(pad)을 붙여 결과 파일로 떨어지게 함. 한 번에 5MB 넘게 받으면 MCP 연결이 끊겨 표를 나눠 받음 |
| `plan.py` | 큰 표 거르기(행동 기록 최근 2,500줄, 알림 800, 장부 1,500, 원정은 진행 중 + 최근 40 등, 캐릭터 몫은 상위 4명 몫만 일부) |
| `build.py` | 받은 것 → `10_roles … 80_triggers` SQL. 데이터는 `jsonb_populate_recordset`로 넣고(트리거 끄고 session_replication_role=replica), auth.* 자료형은 text로, PG17 전용 MAINTAIN/pg_maintain 권한은 뺌 |
| `stubs.sql` | 확장(pgcrypto 등)·auth.uid()·realtime.send(보낸 주제를 `yh.rt_sent`에 적음)·cron.schedule 흉내 |
| `seqfix.sql` | 일련번호를 데이터 최대값에 맞춤(알림 번호 겹침 오류) |
| `restore.sh` | 위를 차례로 돌려 `yh60` 만듦 |
| `apply60.sh` | `yh60` → `yh60_test` 복사 후 6.0 갈래를 하나씩 `-1`로, 엔진 대사 비교(c_check) 앞뒤 |
| `bundle60.sh` | **열 갈래를 한 파일로 이어 붙임**(배포 때 버퍼에 넣을 순서 그대로) |
| `smoke60.sql`·`smoke_fight.py`·`smoke_raid.py` | 새 직업 생성 / 현장 토벌 / 합동 토벌·섬 소동 박자 시험 |
| `README.md` | 만드는 순서 |

운영 데이터·이메일이 든 덤프는 세션 작업 공간(`/tmp/claude-0/s/784368830391/scratchpad/replica/raw`)에만 있고 저장소에 안 올렸습니다.

### 얹은 순서(최종)
`engine a_lines·b_domain_lift → world a_land60 → lv60 → ahop b_project_ahop → jobs all_jobs60(e_device·f_balance 포함, 조각 43곳 모두 한 번씩 맞음 확인) → pets → realm_bond → epi b_epi60 → boss3(a~d) → island(a~f)`
- 조율자가 준 순서(engine → ahop → land …)로 돌리면 **ahop이 막힙니다** — 물레터 사업 품목(root_moss·lt_*_t11·fd_hw_* 등 40건)이 world land·lv60에서 생기므로 ahop은 land·lv60 **뒤**여야 함. 위 순서로 바꿔 통과.
- boss3·island는 `pg_temp.yh_fix` 같은 도우미를 스스로 정의하지 않아 **jobs60/0_head.sql을 앞에 붙여야** 돕니다(bundle60.sh가 붙임).

### 고친 생성기(남의 파일 — 최소한만, 모두 커밋)
| 파일 | 고친 것 | 까닭 |
|---|---|---|
| gen_60/lv60/data.py | 60단계 이름 alchemy 「약의 숨」, cooking 「맛의 숨」 (가안) | 원래 「금단」·「손맛」이 기존 기술 alchemy_c43b·cooking_t36 이름과 겹쳐 유일 제약에 걸림 |
| gen_60/lv60/gen.py | 명어 물품 행을 어종보다 먼저 | 외래키 world_fish_species_fish_id_fkey |
| gen_60/ahop/gen.py | `loot_items ? id` → `id = any(loot_items)` | loot_items가 text[] |
| gen_60/jobs/skills_data60.py | 옛 숙달 이름 exorcism 「파사멸마」, taming 「일심동행」 (가안) | 「파사현정」·「일심동체」가 *_t55와 겹침 |
| gen_60/jobs/gen.py | 11단계 새 무기 떨굼에 원본 mechanic_key를 이어 받음 | null이면 기본 키 충돌 |
| gen_60/jobs/balance60.py | `yh_fix('world_solo_aid(text)', …)` | 같은 이름 함수 둘 — jobs 쪽도 같은 고침을 올림(802fa387) |
| gen_60/island/gen.py | world_coop_skills에 exp_text '' | not null |
| gen_60/world/gen_isle.py | 섬 물고기 물품 행을 어종보다 먼저 | 외래키 |
| **gen_60/island/sql/b_engine.sql** | world_isle_marks·world_isle_state에 fn_owner_*·service_role 읽기·쓰기 권한 | **새 표를 만들고 revoke만 해서, 함수 주인 역할(fn_owner_field)인 world_raid_snapshot_core가 섬 표를 못 읽어 섬 소동에 합류하면 「permission denied for table world_isle_marks」** — 섬 쪽 stub 시험은 슈퍼유저라 못 잡음 |
| **tools/gamedata/gen.py** | 땅에 `fold` 싣기, `pasu`(name·short·news)·`isle`(news·by_name·jobs) 싣기 | map.js가 `d.fold`, rules.js가 `GD.pasu`·`GD.isle`을 읽는데 생성기가 안 내보내 기본값으로만 돌았음 |

### gamedata.js (복제 DB로 다시 뽑아 커밋)
`동무 131종 · 협동 기술 79 · 칭호 491(쌍둥이섬 7 포함) · 어종 164(명어 29)` — 직업 다섯(monk·painter 등 표 전부), 레벨 상한 60·능력치 177, 빈약한 안전지대에 물레터(ah_mill)·갯마당·물참 나루, fold(아홉물굽이 ↔ 구중 봉연, 포갠 궁터 ↔ 잿빛 왕궁 터 …), isle 영역, pasu 이름이 들어감. 기여도 job_mul·비무 job 값은 가안 그대로 실림.

### 새 함수·메모리
| | 5.0(yh60) | 6.0 적용 뒤 | 차이 |
|---|---|---|---|
| public 함수 수 | 1,758 | 1,787 | **+29** |
| 함수 본문 합 | 3.39MB | 3.52MB | +0.13MB |
| public 표 | 293 | 295 | +2(섬 표 둘) |
| DB 크기 | 91MB | 94MB | +3MB |
| 연결 하나 세션 합(mem_conn.sh, 주요 화면 함수 11개 다 부른 뒤) | 21,720KB | 22,358KB | **+638KB(+2.9%)** |
| 저장된 질의 계획 | 600 | 635 | +35 |
| PL/pgSQL 함수 컨텍스트 | 118 | 121 | +3 |

함수마다: world_combat_profile +337KB(새 직업 장치), world_title_snapshot +162KB, world_me +105KB, 나머지는 같거나 ±100KB 안.

## ③ 시험한 것과 결과

1. **엔진 대사 비교(c_check)**: 대사 줄 5,375 비교 차이 0 · 장면 4,503 차이 0 · 영역 효과 1,197 차이 0.
2. **한 트랜잭션 묶음**: `bundle60.sh > bundle60.sql`(1,699,854바이트, md5 b48ebe0c…) → `createdb -T yh60 yh60_all` → `psql -1 -v ON_ERROR_STOP=1 -f` **rc 0, 9초**.
3. **새 직업 캐릭터 만들기**(world_create_character_v2, authenticated + JWT): 다섯 직업 모두 ok, 기본 능력치 합 30.
4. **현장 토벌**(탐색 → 마주침 → 공격, 1초 간격): 다섯 모두 이김.
   - 반요: 「요기 실은 한 방」 술법 34·29·29 → 이김, 레벨 2
   - 무승: 베기 59(치명)·44·39 → 이김
   - 점술: 술법 26·29·32 → 이김
   - 총포: 사격 21·19·20·23·23 → 이김(5턴, 체력 55 남음 — 가장 약함)
   - 화공: 술법 30·49(치명)·50(치명), 「먹 번짐」 3 피해(2겹) → 이김
5. **새 지역 현장·상태판·지도**(Lv60으로 옮겨): 뿌리물 굽이 한가운데(ah_mid)·찬 갱(bs_coldmine)·솔둔덕(isle_pine)·물레터·갯마당 모두 field_snapshot 2.2~2.7KB 정상, 지도 247KB. ah_mid에서 상태판 domain = 「흐름 엇갈림」 1단계(물길 멎음) 정상.
6. **파수꾼 합동 토벌**(boss_key pasu, 뿌리물 굽이, Lv60 넷, 20박자·80행동): 오류는 「물러나 숨을 고르는 중」(쓰러진 뒤 정상 거절)뿐. 체력 638,920에서 2.9% 깎음. 「되짚는 술 — 가장 많이 본 행동(공격)을 노립니다」, 크게 휘두르기, 구역 정면 피해, 결계 무늬(snapshot pasu.now O, next OOSSOO, mul 1.6) 모두 나옴. 넷 중 둘이 쓰러짐(고정 정책 공격 3 : 방어 1).
7. **섬 소동**(world_isle_open('isle_crab', 솔둔덕), 둘이 합류, 25박자): 권한 고친 뒤 합류·싸움·밀물(「4초 뒤 덮치는 물 — 방어하세요」 → 「물이 덮칩니다」)·구역 피해 정상. 체력 169,840(hp_mul 220×공격 합)에서 6.8% — 둘이서 25박자(약 50초)에 이 정도면 **10분 제한 안에 못 깸**(정할 것 ③).
8. **섬 일 고르기** world_isle_act('job','guide') → {"job":"guide"} 정상.
9. **섬 쪽 시험 t1·t2**(복제 DB에 맞춰 uuid만 바꿔): 섬 숙련 400번 → xp 8,058·레벨 5 정상, 상자 지기 숨김 → 찾음 정상, 들킨 싸움에서 지면 상자 달아남 알림 정상. t1 끝 꺼내기·t3·t4는 섬 쪽 stub DB 전용(yh.uid로 로그인을 흉내)이라 복제 DB에선 「로그인이 필요합니다」 — 대신 6·7번을 실제 함수로 돌림.
10. **precheck --dsn**: 5.0 2건(버전 표기·world_isle_act 권한 — 화면만 먼저 있었던 것) → 6.0 적용 뒤 34건. 늘어난 것은 ④에.

## ④ 못 한 것·위험

1. **새 직업 시작 장비가 없음**: 다섯 직업 모두 암영 검객 시작 장비(날선 단도 w_melee1_keen·검은 무명옷·은방울 노리개)로 시작합니다. world_create_character_v2의 직업별 시작 장비가 안 들어감(jobs README에도 「아직」으로 적힘). 단도는 새 직업 무기가 아니라 들고 싸우면 피해 절반에 가깝게 나올 수 있음 — 시험은 무기를 따로 쥐여 줌.
2. **precheck 새 경고 32건**:
   - 꾸미기 그림 없음 5: fr_isle·fr_pasu·pt_isle_goblin·sl_isle·sl_pasu(cosmetics.js에 그림이 없어 화면에 아무것도 안 보임).
   - 얻는 곳 없음 3: fd_hw_kithul(물레터 사업 품목인데 아무 채집터·상점에도 없음)·isle_pair_pearl·pasu_shard.
   - 우수품 없음 7: ah_flow_knot·ah_glint_lamp·ah_turning_tea·dish_ah_curd_rice·dish_ah_jack_curry·raid3_hat·raid3_shoes(raid3 둘은 boss3 생성기가 「수치 비어 있음」 알림도 냄).
   - 어느 제작법에도 안 쓰이는 재료 16: isle_* 섬 재료 15(소라·소금·송진·꿀·쑥 등)와 ah_wheel_spoke.
   - 퀘스트 판 2: 할 일 갈래 `project`·`realmreq`가 changes.js TASK_ACTS에 없어 **현장 행동마다 퀘스트 판을 다시 읽음**(서버 요청 늘어남).
3. **생성기 알림(오류 아님)**: world 거울 길 33건 · boss3 raid3_hat/shoes 수치 빔 · pets 엔진에 없는 셈 갈래(voyage·twin_final·trade_count·float_port — 이 무늬는 영영 안 열림) · ahop hf_ah_bench 기념품 자리 없음·옷 그림 없음(top:ah_apron·bottom:ah_sarong) · lv60 탁본 그림 없음 · epi 대본 script_c.md 987줄 「물레」·1139줄 「기록 묶음」이 물품 이름에 없음(sql은 만들어짐).
4. **화면은 이번에 열어 보지 못함**(통합 일은 DB 쪽만). 섬 띠·파수꾼 띠는 isle·ahopui 보고 참조.
5. **함께 걸리는 위험(조율자 지적)**: 전투 계열 60단계에 jobs `<계열>_p60`과 lv60 `<계열>_t60`이 **둘 다** 들어감 — 적용은 되지만 한 단계에 보상 둘이 생김. 어느 쪽을 남길지 정해야 함(아래 ①).
6. 복제 DB의 큰 표는 최근 몫만이라, 행동 기록을 길게 세는 셈(칭호 진행 등)의 숫자는 운영과 다름.

## ⑤ 정할 것

1. **60단계 보상이 둘(`_p60` · `_t60`)** — 추천: jobs의 `_p60`(직업 고유 숙달)을 남기고 lv60의 전투 계열 `_t60`은 빼기. 까닭: 계열마다 50·55·60 노드 모양이 직업 쪽 표 하나로 정리되고, lv60은 생활 계열만 맡게 하면 겹침이 없음.
2. **겹쳐서 바꾼 기술 이름 넷(가안)** — 「약의 숨」(연금)·「맛의 숨」(요리)·「파사멸마」(퇴마 옛 숙달)·「일심동행」(조련 옛 숙달). 추천: 그대로 두되 확인만. 까닭: 기존 이름과 안 겹치고 뜻이 가까움.
3. **섬 소동 체력**(hp_mul 220) — 둘이 50초에 6.8%라 10분 제한이면 둘은 못 깸(혼자는 더 어려움). 추천: 섬 쪽 시뮬(봇 정책)로 다시 재되, 기준을 「둘이 6~8분」으로. 까닭: 작은 소동이 섬 곳곳에 자주 열리는 놀이라 짧아야 함.
4. **새 직업 시작 장비** — 추천: jobs README에 적힌 직업별 1단계 무기·옷으로 world_create_character_v2를 고치기(다른 직업과 같은 틀). 지금은 단도를 줌.
5. **섬 재료 15가지의 쓰임** — 추천: 섬 가구·옷·섬 요리 제작법에 넣기(§12 「얻는 길과 쓰는 길」). 아니면 섬 사업 납품 품목으로.
6. **fd_hw_kithul** — 물레터 사업 품목인데 얻는 곳이 없어 사업이 그 칸에서 막힘. 추천: 물레터 상점이나 뿌리물 채집터 하나에 넣기.

---

남긴 DB(로컬): `yh60`(5.0 복제), `yh60_all`(6.0 한 묶음 적용), `yh60_raid`·`yh60_sm`·`yh60_isle`(시험 흔적). 운영에는 SELECT만 보냈고 쓰기·계산 함수 호출 없음.
