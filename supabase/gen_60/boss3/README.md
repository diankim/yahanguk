# 서버 보스 셋째 「잠 못 드는 파수꾼」 생성기 (gen_60/boss3) — 12/29 초안, 사용자 검토 전

바탕: draft60/boss3.md(12/29 「라」 전부 추천대로, 이름만 「잠 못 드는 파수꾼」·boss_key pasu·「파수꾼 소식」). 엔진은 서버 보스 그대로(world_raids kind world) — 파수꾼 몫은 규칙 표(world_pasu_rules·world_raid_rotation_rules)와 수법 함수 하나(world_pasu_beat)만 더하고, 나머지는 있는 함수에 갈래를 붙임(CLAUDE.md §16 「콘텐츠는 규칙 표로」).

실행: `python3 supabase/gen_60/boss3/gen.py` → `supabase/gen_60/out/boss3/`(gitignore). 쌍둥이섬(`gen_60/island`)보다 **먼저** 적용(공용 몫이 여기 있음).

| 파일 | 무엇 |
|---|---|
| data.py | 규칙 한 표 — PASU(수치·수법·떨굼·결과 효과)·ROTATION(차례 셋)·LOCK_KINDS·SPECIAL_ACTS·ITEMS·GEAR_RECIPE·FURNITURE·TITLES·COSMETICS·NOTICE(알림 문구) |
| sqlkit.py | 생성기 공용 도구(쌍둥이섬도 씀): J/T 따옴표, `fix()`(yh_fix 조각 등록), 규칙 함수(plpgsql — 큰 규칙 함수 원칙), 물품·칭호·꾸미기·가구 출처 insert, 조각 검사·이름 검사 SQL |
| sql/a_common.sql | 공용(파수꾼·섬 함께): boss_key 검사 넓힘(pasu · isle_%), 잠김 표 기본 키 (region_id, kind)·kind calm/rise, world_raid_boss_key_rules·world_raid_news 갈래, 특수 행동 기록 world_raid_special |
| sql/b_pasu.sql | world_raid_lock_until·world_pasu_beat·world_pasu_view·world_pasu_after |
| sql/c_schedule.sql | world_raid_schedule_next 새로 씀(차례 셋 order·skip, 섬 판 제외, 파수꾼 짝 지역 + 같은 땅 이웃) |
| sql/d_lock.sql | world_raid_lock_effect 새로 씀(calm/rise — 단서·희귀품 / 이동·받는 피해·조우) |
| gen.py | 짝 표(4.0 MIRROR + 5.0 TWIN + 6.0 TWIN, 건넛누리 안전지대 뺌 — 43곳)를 규칙에 넣고, 수치 검사(되살아남 0·결 겹 −30% 안·12~23시·시계 값)·이름 겹침(5.0 사전·6.0 땅 표)·주석 없음 검사, yh_fix 조각 27개를 out/check_fragments.sql로 |

out/: a_rules(규칙 둘) → b_common(공용 + 공용 yh_fix) → c_pasu(파수꾼 함수·일정·잠김 효과 + yh_fix) → d_rewards(물품·제작법·가구 출처·칭호·꾸미기). check_fragments.sql·check_names.sql은 운영에서 **읽기만** 하는 확인 질의.

## 검사 결과 (12/29, 운영 db_version 20261229040000 기준)

- gen.py 오류 0 · 알림 2(raid3_hat·raid3_shoes 장비 수치 비어 있음 — 정할 것 1).
- yh_fix 조각 27개(함수 9) 모두 운영 함수에 **정확히 한 번** 있음(check_fragments.sql을 운영 읽기로 돌림, 겹친 같은 이름 함수 없음). 쌍둥이섬 조각과 같은 함수를 고치는 곳(world_raid_brief·world_raid_snapshot_core)은 서로 다른 조각이라 차례로 적용해도 남음.
- 이름 겹침 0(운영 world_item_catalog·world_region_monsters·world_map_regions·world_title_catalog·world_status_catalog·world_coop_skills·꾸미기 키 — 섬과 함께 한 질의로 확인).
- 로컬 PostgreSQL 16 빈 틀(겉모양 표만)에 out 전부(+ 섬 out)를 한 번에 적용 — 문법 오류 0. 파수꾼 수법 함수를 141박자 돌려 봄(가짜 참가자 셋, 종 치기·되짚기·긴 잠의 끝·결 겹·기운 모으기 차례 확인, 실행 오류 0). **운영 함수에 조각을 실제로 적용·실행한 시험은 아직 안 함** — 복제 DB에서 begin; … rollback;으로 돌려야 함.
- 세움과 거둠 꼴 효율(늘 공격): 1단계 1.00 · 2단계 0.80 · 3단계 0.85(draft 표와 같음).

## 새 함수 (7)

world_pasu_rules · world_raid_rotation_rules · world_raid_lock_until · world_pasu_beat · world_pasu_view · world_pasu_after · world_raid_special(공용 — 섬지기 「높은 데로·쪽 바꾸기·맞울림」도 씀). draft 「새 함수 5」에서 after(잠김 두 줄·전체 채팅)와 공용 special이 늘었고, 수법 도우미는 만들지 않음(상태는 world_raids.fx 한 칸 pb·pe·ly·wk·ps·pm, 참가자 행동은 world_raid_members.fx pa·sp).

새로 쓰는 함수(통째로): world_raid_schedule_next · world_raid_lock_effect · world_raid_boss_key_rules · world_raid_news(둘은 SQL → plpgsql — world_pasu_rules·world_isle_rules를 만들기 전에도 만들어지게).

고치는 함수(yh_fix 9): world_raid_action(특수 행동 넷·박자 길이 beat_s·수법 함수 나눔·공격 배수 pm·행동 기록 pa·거둔 박자 셈) · world_raid_settle(nl 갈래에 파수꾼·섬, 전·경험치 식을 규칙 칸으로, 결과 문구, 섬/파수꾼 뒤처리, 너울·그림자 잠김 기한을 world_raid_lock_until로, on conflict (region_id, kind)) · world_raid_begin_fight(섬 최소 인원·싸움 한도 limit_min·전체 채팅 문구) · world_raid_brief(섬 판 뺌) · world_sys_chat_names(파수꾼 소식·섬 소식) · world_raid_snapshot_core(raid.pasu) · world_raid_tick(파수꾼 알림 다섯·시간 다 됨 문구) · world_raid_rule_count(pasu_win·pasu_o·pasu_b·pasu_clean·pasu_zero·three) · world_housing_raid_trg(첫 재움 가구, 섬 판은 raid_world 가구 굴림 안 함).

## 늘어나는 연결 메모리 (어림)

- 새 plpgsql 본문 약 15KB(파수꾼 여섯) + 공용 0.8KB, 새로 쓰는 넷은 옛것과 비슷하거나 짧음(schedule_next 5.2KB — 옛 4.0KB에서 차례 고리만큼). 서버 보스 판에 든 연결에서만 컴파일 → 연결 하나 약 +0.1~0.15MB(배포 전 tools/check/mem_conn.sh로 잴 것).
- 요청 수: 늘지 않음(스냅샷 raid.pasu 한 칸, 실시간 raid:<id> 그대로). 쓰기: 종 치기·행동은 world_raid_members.fx 갱신 한 번(행동 기록 아님) — 파수꾼·섬 판에서는 행동마다 fx pa 갱신이 한 번 더 듦(너울의 ng 갱신과 같은 꼴).

## 정할 것

1. **파수꾼 결 관·종 짚신(raid3_hat·raid3_shoes) 수치** — 11단계 관모·신 보조 수치 표(lv60.md)가 정해지면 equipment_traits·시세를 채움. 지금은 빈 칸(알림 2).
2. **칭호 효과 수치** — 너울 칭호와 같은 급으로 가안(박자를 읽는 이 치명 +1·피해 +1 등, data.py TITLES bonus).
3. **긴 밤(장야) 옛 블록** — 새 schedule_next는 world_long_night_stage 블록을 뺌(11/2부터 늘 0). 넣어 두길 원하면 되살림.
4. **그림자끼리 72시간** — 차례에 녹아 없어짐(draft 그대로). 첫 회차(지난 보스 없음)도 gap_h + jitter로.
5. **잠김 기한** — 셋 모두 world_raid_lock_until(그 보스 차례가 다시 올 때까지 + 3시간)로 모음. 너울 흐름/마름이 옛날보다 길어짐(두 판 → 세 판 간격).
6. **종 순서 「먼저 친 사람」 판정** — 같은 박자에 처음 기록된 종 하나만 셈(다른 사람 것은 지움). 틀린 사람 피해 5는 경감 있음(갈래 hit).
7. **되짚는 술 「가장 많이 고른 행동」** — 참가자마다 마지막 행동(fx pa) 기준 최근 6초의 최빈값(같으면 공격). 행동 횟수 전체를 세려면 쓰기가 늘어 이 꼴로 둠.
8. **world_raid_action 안 너울 갈래** — 수법 함수 부르는 자리를 셋으로 나눔. 너울 갈래 안에 있던 「크게 휘두르기」(_swing) 처리 등은 파수꾼·섬에도 그대로 걸림(그래서 파수꾼·섬 수법 함수도 _swing·charge 신호를 같은 꼴로 냄). 너울 전용 줄(마름 등)은 boss_key = 'neol' 조건이 그대로라 안 걸림 — 복제 DB 시험에서 확인할 것.
9. **화면** — raid.js pasuBand·종 단추 넷·fightui FX 아이콘·map.js pasu-mark·scene.js raid_pasu·guide.js 세 보스 표·rules.js SYS_CHAT(파수꾼 소식)·gamedata(pasu·rotation)는 아직 안 만듦.
10. **시뮬**(draft §11, 복제 DB만) — 아직 안 돌림. 통과 기준 그대로(되살아남 합 0 확인 포함).
