# 6.0 엔진 손질 SQL 초안 (12/29, 운영에 안 씀)

근거: draft60/engine_lines.md(§1~§8, 가1 「마친 연담 편 수」 기준), draft60/ahop.md §1-2·§1-5(마1 이야기 단계 축), draft60/prep_list.md §1-5. 운영 본문(pg_get_functiondef, 12/29 읽음)에서 바뀐 자리만 replace하는 do 블록 — 자리마다 정확히 한 번인지 확인하고 아니면 멈춤.

## 파일
| 파일 | 무엇 |
|---|---|
| a_lines.sql | 연담 단계별 대사 갈래 |
| b_domain_lift.sql | 영역 효과 걷힘·이야기 단계 |
| c_check.sql | 바꾸기 전후 대조(복제 DB 전용 — 운영에서 돌리지 않음: 캐릭터 위치를 바꿔 가며 돌리고 장면 수천 번을 부름) |

## 바뀌는 함수
- 새 함수 1: `world_reader_rg(uuid)` — sql stable definer, `{rg: {인물: 마친 편 수}, kin: 지금 백년지기 인물}`. 마친 편 = world_quest_progress done_at 있는 `rg_<인물>_<1~5>`의 가장 큰 편(다시하기는 처음 마친 기록이 남아 그대로). 백년지기 = world_kin ended_at null. 실행 권한 fn_owner_field·service_role만.
- `world_quest_lines_for(jsonb,text,text,jsonb)`(4인자): ok 식에 `kin`(지금 백년지기 인물과 같음)·`rg {npc, min(0), max(5)}`(그 인물 마친 편 수가 사이) 두 조건. 고르기는 grp마다 가장 작은 spec, 그 spec 안에서 `alt`가 있으면 가장 작은 alt의 줄을 **모두** 대본 순서로(§8). alt가 없는 줄(3.0~5.0 세력 갈래)은 옛 규칙 그대로(가장 작은 spec 줄 모두) — 옛 장면 결과는 글자까지 같음(c_check가 확인). 내보낼 때 `alt`·`rg`·`kin`도 지움. 3인자 판은 부르는 곳이 없어 안 고침.
- `world_quest_report(text)` 한 자리·`world_quest_scene(text,integer)` 두 자리(결말 ln·장면 s.lines): 읽는 이 = `world_reader_fac(…) || (장면 줄 글에 "rg"/"kin" 키가 있을 때만 world_reader_rg(…))`. 갈래 없는 장면(지금 운영 전부 — rg·kin·alt 키 0줄 확인)은 새 함수를 안 부름.
- `world_domain_fx(uuid)`: 
  - 걷힘 규칙을 영역 규칙에서 읽음 — `fx.weak_safe_off`(백야처럼 빈약한 안전지대에서 null; 백야 `white_night`도 그대로 같은 뜻), 영역 규칙 `night`(지역 → 퀘스트, 지금 등도만)가 있으면 `world_deungdo_night` — 옛 식은 `white_night`일 때만 night를 봤으나 night 칸은 등도에만 있어(b 끝 검사가 다른 영역에 night가 있으면 멈춤) 결과 같음, `fx.lift_quest`(world_quest_gate_reached 표기 — 마침·`+`받음·`:n`)를 지나면 영역 전체 null.
  - 이야기 단계 `fx.steps [{until, name, effects}]`: until을 지나지 않은 첫 단계(모두 지났으면 null), 막는 상태(`guard`)가 있으면 `guard_step`(기본 1) 단계 가볍게 — 넘치면 effects `{}`·`guarded_off true`. 내보내는 `stage`(1부터)·`stage_name`은 묵적록 blur와 같은 칸이라 hud.js domainChip/Pin이 그대로 읽음.
  - world_deungdo_night는 손대지 않음(world_meisho_seen도 부름).
- 새 함수 1 · 고친 함수 4.

## 6.0 땅 규칙에 넣을 것 (supabase/gen_60/world/data_60.py DOMAIN_FX — 이 묶음에서는 안 고침)
지금 초안은 `effects`+`lift_quest q60_14` 한 단계. 마1 추천(이야기 단계)대로라면 ahop.md §1-2처럼 `steps`(until q60_11 「물길 멎음」 / until q60_14 「물길 엇갈림」)·`guard`·`guard_step 1`·`weak_safe_off true`를 더함. steps만 두면 lift_quest 없이도 마지막 until을 지나면 걷힘. 단계마다 수치는 가16·마2(사용자 결정 전 가안).

## 복제 DB에서 돌릴 순서
1. 운영과 같은 복제 DB(createdb -T yh yh_test).
2. `psql -v ON_ERROR_STOP=1 -v part=before -f c_check.sql` — 옛 함수 사본 yh_old_lines_for·yh_old_domain_fx와 장면 결과 표 yh_chk_scene을 만듦.
3. `psql -1 -v ON_ERROR_STOP=1 -f a_lines.sql -f b_domain_lift.sql`.
4. `psql -v part=after -f c_check.sql` — `lines_diff 0`, `scene … diff 0`, 마지막 `ROLLBACK_TEST domain_fx compared n diff 0`(위치를 바꾼 것은 모두 되돌려짐)이어야 함.
5. 치우기: `drop function public.yh_old_lines_for(jsonb,text,text,jsonb), public.yh_old_domain_fx(uuid); drop table public.yh_chk_scene;`
6. 운영 배포 때는 §17 11-1 틀(owner_inherit_begin/end — world_quest_report·scene 주인이 fn_owner_field) 안에 a·b를 넣음. 6.0 땅 SQL(a_land60.sql)보다 먼저.

## 확인한 것 / 못 한 것
- 빈 로컬 DB에 운영 본문 그대로의 함수와 작은 표를 두고 a·b를 돌림: 옛 세력 갈래 넷(같은 spec 둘 남는 경우 포함) 결과 같음, 백년지기·연담 3↑·2↓ 갈래와 여러 줄 alt가 읽는 이마다 맞게 남음, domain_fx는 등도(밤 되찾음·안전지대·등롱)·묵적록(획 단계·막기)·귀허 72조합이 옛 결과와 같음, ahop 단계(멎음 → 엇갈림 → 걷힘·막기 한 단계·막는 중 off·물레터 null) 맞음.
- 운영과 같은 복제 DB에서 c_check는 아직 안 돌림(이 세션에 복제 DB 없음) — 배포 전 위 순서로.
- 화면: hud.js가 stage/stage_name을 blur 없이도 읽는지, rules.js AHOP_FX·flow 칩은 화면 몫(이 묶음 밖).

## 메모리 영향
새 함수 1(SQL 몇 줄, 갈래 장면에서만 색인 조회 둘), world_quest_lines_for에 창 함수 CTE 둘, world_domain_fx에 분기 몇 줄(steps 없는 영역은 jsonb 키 확인 셋만 더함). 연결마다 늘어나는 몫은 무시할 만함, 요청 수 변화 없음.
