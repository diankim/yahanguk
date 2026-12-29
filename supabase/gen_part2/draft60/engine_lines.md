# 연담 단계별 대사 갈래 — 엔진 계획 (12/28 밤, 사용자 검토 전)

사용자 결정(plan_60 §8-6, 12/28): 연담이 있는 인물 열다섯(한설·여울·월하·다온·희수·단비·여운비·청파·갈매·서하람·문수·모가람·연서희·강두철·여섯째)이 생명줄·이름 부르기 같은 장면에 나오면, 읽는 사람의 연담 진도에 따라 다른 줄이 보이게. 대본 표기(scripts_60/v7/BRIEF.md):
- `- [청파 연담 3↑] 청파: …` — 그 인물 연담 이야기 rg_<키>_3까지 마친 사람 이상
- `- [청파 연담 2↓] 청파: …` — 그 아래(연담을 안 했거나 조금만)
- `- [청파 백년지기] 청파: …` — 그 인물과 지금 백년지기인 사람(가장 좁은 줄)

## 1. 지금 엔진 (3.0.0 명등기 세력 갈래 — 이것을 그대로 넓힘)
- `world_quest_lines_for(p_lines jsonb, p_job text, p_affil text, p_reader jsonb)`(migrations/20261119000000_world_3_0_0_myeongdeung.sql, language sql immutable): 줄마다 ok = job·affil·fac/fac_not(+rank) 조건, 같은 `grp`에서 ok인 줄 가운데 `spec`이 가장 작은 줄만 남기고 `grp`·`spec`을 지워 돌려줌. 갈래 없는 줄은 늘 남음.
- `p_reader` = `world_reader_fac(uid)` {fac, rank, rank_name}. 부르는 곳 셋: `world_quest_report(text)`·`world_quest_scene(text,int)` 두 자리(s.lines·ln).
- 생성기 파서(gen_400·gen_500 data_quests.py `parse_tag`): `[적월 밖]` → {fac_not, spec 2} · `[적월 1~2]` → {fac, rank, spec 0} · `[적월]` → {fac, spec 1}. 갈래 줄이 연달아 오면 한 `grp`(그사이 갈래 없는 줄이 끼면 끊김). gen_300은 묶음마다 「모든 세력·등급에게 보이는 줄이 하나 이상」을 검사.

## 2. 줄 키 제안
| 대본 표기 | 줄 키 | spec 제안 | 뜻 |
|---|---|---|---|
| `[청파 백년지기]` | `kin: "cheongpa"` | 0 | 지금 그 인물과 백년지기(world_kin.npc, ended_at null) |
| `[청파 연담 n↑]` | `rg: {npc: "cheongpa", min: n}` | 10 − n (5↑ → 5, 3↑ → 7) | rg_cheongpa_n까지 마침 |
| `[청파 연담 n~m]` | `rg: {npc, min: n, max: m}` | 10 − n | 그 사이 |
| `[청파 연담 n↓]` | `rg: {npc, max: n}` | 9 | n편까지만 마침(0 포함) — 기본 줄 |

- spec을 「더 많이 본 사람일수록 작게」 두면 한 묶음에 `5↑`·`3↑`·`2↓`·`백년지기`를 함께 두어도 읽는 사람마다 가장 좁은 줄 하나가 고름 — 지금 `min(spec)` 규칙을 고치지 않음.
- 세력 갈래와 한 묶음에 섞지 않음(파서가 표식 종류가 바뀌면 새 grp를 엶). 한 줄에 둘을 겹쳐야 하면 `[청파 연담 3↑ · 적월]`처럼 쓰고 두 조건을 AND — 지금 쓸 데가 없으니 처음엔 막음(파서 오류).
- 「연담 n」은 **친밀도 단계가 아니라 마친 연담 이야기 편 수**(BRIEF 그대로). 근거: 2~5편은 친밀도 단계로 열리고(open_req regular stage) 그 편을 실제로 읽어야 그 일을 앎 — 대사는 「함께 겪은 일」을 건드리므로 본 편 수가 맞음.

## 3. 읽는 사람 쪽 (판정)
- 새 작은 함수 `world_reader_rg(p_uid uuid) returns jsonb`(sql stable security definer, search_path 고정, fn_owner_field만 실행):
  - `rg`: `world_quest_progress`에서 owner_id = p_uid, done_at not null, quest_id ~ '^rg_[a-z]+_[1-5]$'인 줄을 인물 키마다 max(편) → {"cheongpa": 3, …}. 기본 키 (owner_id, quest_id) 색인을 탐 — 많아야 75줄.
  - `kin`: `world_kin` owner_id = p_uid and ended_at is null and npc is not null → npc 하나(없으면 null). 기본 키 한 번.
  - 다시하기(world_quest_replays)는 처음 마친 기록이 남으므로 셈 그대로(§3.5c).
  - world_regular_progress(친밀도)는 읽지 않음 — 위 §2 근거. 친밀도로 갈래를 두자는 결정이 나면 같은 함수에 `aff` 칸을 더함(질문 1).
- 부르는 곳 셋을 `pg_temp.yh_patch`로: `public.world_reader_fac(c.owner_id)` → `public.world_reader_fac(c.owner_id) || case when s.lines::text ~ '"(rg|kin)"' then public.world_reader_rg(c.owner_id) else '{}'::jsonb end`(ln 자리도 같게). 갈래가 없는 장면(거의 전부)은 함수를 부르지 않음.
- `world_quest_lines_for`의 ok 식에 두 갈래만 더함:
  - `and (not x ? 'kin' or p_reader ->> 'kin' = x ->> 'kin')`
  - `and (not x ? 'rg' or coalesce((p_reader -> 'rg' ->> (x -> 'rg' ->> 'npc'))::int, 0) between coalesce((x -> 'rg' ->> 'min')::int, 0) and coalesce((x -> 'rg' ->> 'max')::int, 5))`
  - 돌려줄 때 `- 'rg' - 'kin'`도 지움(화면에 갈래 키가 안 감).
  - 4인자 판만 고침(3인자 판은 부르는 곳 없음 — 3.0.0 뒤 셋 다 4인자).
- 지난 장면 다시 보기(일지 world_quest_scene)는 지금 진도로 보임 — 세력 갈래와 같은 동작(그때 본 줄을 적어 두지 않음). 질문 2.

## 4. 생성기 파서 변경 (6.0 data_quests.py — gen_500 판을 이어 씀)
- `parse_tag`에 앞서 인물 이름표 `RG_NPCS` = gen_330/data.py·gen_yeondam2/data.py NPCS의 `short` → `k`(한설 hanseol · 여울 yeoul · 월하 wolha · 다온 daon · 희수 hisu · 단비 danbi · 여운비 unbi · 청파 cheongpa · 갈매 galmae · 서하람 haram · 문수 munsu · 모가람 mogaram · 연서희 yeonseohui · 강두철 kangducheol · 여섯째 yeoseotjjae)를 두 데이터 파일에서 읽음(손으로 옮기지 않음).
- 정규식(제안): `^(\S+) 백년지기$` → {kin, spec 0} · `^(\S+) 연담 (\d)↑$` → {rg {npc, min}, spec 10−n} · `^(\S+) 연담 (\d)↓$` → {rg {npc, max}, spec 9} · `^(\S+) 연담 (\d)~(\d)$` → {rg {npc, min, max}, spec 10−n}. 인물이 RG_NPCS에 없거나 n이 0~5 밖이면 오류.
- 묶음: 표식 「종류」(fac|rg:<npc>|kin:<npc>)가 바뀌면 새 grp. 같은 인물의 rg·kin은 한 묶음(`[청파 백년지기]` 다음 줄 `[청파 연담 3↑]`는 같은 grp).
- 서술 줄에도 표식(`- [청파 연담 3↑] 서술: …`) — gen_500 파서는 이미 `서술`을 말하는 이 없음(KNOWN '서술': None)으로 받으므로 표식 정규식만 그대로 걸리면 됨(확인함).
- 검사(gen_300 세력 묶음 검사 틀):
  - 묶음마다 읽는 사람 상태 (그 인물 편 0~5) × (백년지기 예/아니오, 단 백년지기는 5편을 마친 사람만 가능)를 모두 돌려 보이는 줄이 꼭 하나인지 — 없으면 오류(누군가 그 자리 말을 못 봄), 둘 이상이면 spec이 같은 것끼리 겹친 것이라 오류.
  - 그 장면을 읽을 수 있는 때(장의 after·레벨)에 그 연담 1편을 받을 수 있는지(여는 퀘스트 rg_<npc>_1 after)를 보고, 아무도 3↑에 닿을 수 없는 묶음이면 경고.
  - 장마다 갈래 묶음 수를 셈해 출력(BRIEF 「장마다 한두 곳」 확인용).

## 5. 화면 영향
- 없음 확인: 화면(factionquest.js playDialogue·journal.js)은 서버가 골라 준 lines만 받고, assets/js 어디에도 `fac_not`·대사 `grp`·`spec`을 읽는 코드가 없음(grep — `grp`는 가구 도안 묶음 다른 뜻뿐). 새 키 rg·kin은 서버가 지워서 보냄.
- 요청 수 변화 없음(같은 RPC 안에서 고름).

## 6. 메모리 영향
- 새 함수 1(world_reader_rg, SQL 몇 줄) · 기존 world_quest_lines_for 식 두 줄 · 부르는 곳 셋 한 줄씩. 연결마다 늘어나는 몫은 무시할 만함. 질의는 갈래가 있는 장면에서만 색인 조회 두 번.

## 7. 질문
1. 「연담 n」을 마친 편 수로(추천) / 친밀도 단계(0·60·150·270·420)로.
2. 일지에서 지난 장면을 다시 볼 때 지금 진도 줄로 보여도 되는지(추천 — 세력 갈래와 같음) / 그때 본 줄을 적어 둘지(진행 행에 칸 하나 — 쓰기가 늘어남).
3. 백년지기를 끊은 사람(빛바랜 정표 world_kin.past)에게 따로 줄을 둘지 — 처음엔 두지 않고 연담 편 수 갈래로 떨어지게(추천).

## 8. 갈래 안 여러 줄(alt) (12/29 추가)
대본은 같은 표식 줄을 여러 줄 이어 한 갈래로 쓴다(예 dd_1 장면 1 `[문수 연담 5↑]` 서술 한 줄 + 문수 대사 한 줄). 지금 엔진(§1)은 grp마다 **한 줄**만 남기므로 이대로 넣으면 갈래의 첫 줄(또는 spec이 같은 줄 하나)만 보이고 나머지가 사라진다. 6.0 뒷이야기 gen.py 집계: 여러 줄짜리 갈래가 든 묶음 31 · 기본 줄 없이 일부 읽는 이만 보는 묶음 21.

- 파서(supabase/gen_60/epi/gen.py parse_file, 확인함): 표식 「종류」가 바뀌면 grp += 1·alt 0, 같은 grp 안에서 표식 글이 바뀔 때마다 alt += 1 — 줄마다 `grp`·`alt`(1부터)·`spec`을 적고, 장면 lines 배열은 대본 순서 그대로. 같은 표식이 다른 표식을 사이에 두고 다시 나오면 새 alt가 되어 검사(check_groups)가 「한 읽는 이에게 spec이 같은 갈래 둘」로 잡으므로, 한 갈래 줄은 이어 써야 한다(지금 오류 0).
- 엔진(`world_quest_lines_for` 4인자, 같은 sql immutable 안에서): 줄을 `with ordinality`로 펼치고, ok인 갈래 줄마다 grp별 고른 갈래 = `(spec, alt)`가 가장 작은 줄의 alt(spec이 같으면 앞 갈래 — 검사가 막으므로 실제로는 생기지 않음). 남기는 줄 = 갈래 없는 줄 + `ok and (grp, alt) = 고른 갈래`인 줄을 **모두** ordinality 순서로. 돌려줄 때 `- 'grp' - 'spec' - 'alt' - 'rg' - 'kin'`.
- 옛 데이터 그대로: alt가 없는 갈래 줄(3.0.0~5.0 세력 갈래 — 줄 하나가 한 갈래)은 `coalesce((x->>'alt')::int, -ordinality)`로 줄마다 다른 갈래로 보아 지금처럼 한 줄만 남음 — 기존 장면 결과는 글자까지 같아야 함(복제 DB에서 운영 world_quest_steps 전부를 고치기 전·뒤로 돌려 diff 0 확인할 것).
- 고른 갈래가 없으면(기본 줄 없는 묶음 21, 그 읽는 이에게 맞는 줄 없음) 그 묶음은 통째로 빠짐 — 지금 동작과 같음.
- 화면 영향 없음(서버가 고른 lines만 보냄, alt 키도 지워 보냄).
- 메모리 영향: 새 함수 없음 — world_quest_lines_for(sql immutable) 본문에 CTE 한 단계(grp별 고른 갈래)만 늘어 연결마다 컴파일 몫은 무시할 만함, 장면 하나 수십 줄 안의 jsonb 펼치기라 질의 부담 변화 없음.
