# 동료 봇 수법 함수 만들기 (4.1, 복제 DB 전용)

## 목표
깊은 판(mode 'hard') 우두머리 싸움에 사람 1명 + 동료 봇 1~3명이 들어간다. 봇의 일반 행동(공격·버티기·협동 기술·회복품 비율)은 이미 `b_pick.sql`의 `world_bot_pick`이 사람 기록대로 고른다. 여기서 만들 것은 **보스마다 그 라운드 수법을 어떻게 처리할지 알려 주는 함수 하나**다.

```
create or replace function public.world_bot_mech_<boss>(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$ ... $f$;
select pg_temp.yh_share('public.world_bot_mech_<boss>(uuid, uuid)');
```
- SECURITY DEFINER를 쓰지 않는다(엔진 함수 주인 역할로 돌아야 운영 권한에서 엔진 도우미를 부를 수 있음).
- 주석을 쓰지 않는다(저장소 규칙).
- 돌려주는 값(없으면 null = 이번 라운드 수법 처리 필요 없음, 일반 행동):
  - `{"need": true, "act": {...행동...}, "miss": {...사람이 흔히 틀리는 행동...}, "noatk": bool}`
  - `act`·`miss`의 꼴은 `world_gw_act`가 members.act에 적는 jsonb와 같다: `{"a": "attack|guard|brace|coop|call|chain|item|recall|deal|move|light|sweep|guide|stop", "t": uuid, "s": 기술, "i": 물품, "c": 칸/색 문자열, "m": 옮겨 설 칸(int)}`. `world_gw_act` 본문(복제 DB에서 `pg_get_functiondef('public.world_gw_act(uuid,text,uuid,text,smallint)'::regprocedure)`)의 검사(이웃 칸만, 때가 아닌 단추 등)를 봇도 지켜야 한다 — 봇 행동은 검사 없이 바로 적히므로 틀린 꼴이면 엔진이 이상하게 처리한다.
  - `act`에 `a`가 없고 `m`만 있으면 「칸만 옮기고 행동은 일반 규칙대로」라는 뜻(일반 행동에 `m`을 덧붙임). 수법이 없을 때도 다음 수법을 피하려고 미리 옮겨야 하면 `{"need": false, "act": {"m": 칸}}`처럼.
  - `noatk: true` = 이번 라운드 공격하면 손해(일반 행동이 공격 대신 방어를 고름).
- 확률(수법 처리 성공 88% 안팎)과 사람다운 실수는 `world_bot_pick`이 `act`/`miss` 중 하나를 골라 처리한다. **함수 자체는 늘 정답을 계산**하고, `miss`에는 그 수법에서 사람이 실제로 틀리는 모양(한 라운드 늦게·칸 하나 덜 감·엉뚱한 대상 등)을 넣는다. 무작위 칸 같은 막무가내 실수는 넣지 않는다.
- 사람(봇이 아닌 참가자)은 따로 움직인다. 여럿이 함께 처리해야 하는 수법(합 맞추기·나눠 맡기 등)은 봇끼리 역할을 나누되, 사람 몫을 기대하지 말고 봇만으로도 되게(사람이 하면 더 좋음). 같은 라운드에 봇들이 서로 같은 칸·같은 역할로 몰리지 않게 `joined_at` 순서로 나눠 맡는다(이미 고른 봇의 act는 members.act에 적혀 있다 — world_bot_pick이 joined_at 순으로 차례로 적음).

## 참고 자료
- 엔진: `world_gw_resolve`·`world_gw_next_round`·보스별 `world_<mk|gg|by|dh|du>_round·_mech·_steps·_after·_nb` 등(복제 DB pg_proc에서 읽기). 수치는 `world_boss_rules() -> '<boss>'`.
- 시뮬 봇(정석 처리 정책이 이미 있음): `supabase/gen_400/sim/gw_sim.sql` — `yh_pick_dh`·`yh_pick_du`(도해수·땅울이 깊은 판, 그대로 옮기면 됨), `yh_pick_ug`·`yh_ug_extra`(무용담용, 값귀·백야·먹그림자 판의 칸·수법 조건을 `world_ug_solve`로 푸는 방법 참고). `pg_temp` 도우미는 public 함수로 옮기되 이름은 `world_bot_` 접두로.
- 실제 조사원 행동 분석: `/tmp/claude-0/-home-user-yahanguk/80621dde-8946-5cd5-b559-a325658108d7/scratchpad/bot_behavior.md` (수법별 사람 성공률·흔한 실수).
- 봇 일반 규칙과 이미 만든 귀허 수법 함수: `supabase/gen_410/b_pick.sql` (`world_bot_mech_gwiheo`가 본보기).

## 시험하는 법
- 맡은 복제 DB만 쓴다(운영 DB에는 절대 접속하지 않는다). `export PGHOST=/var/lib/postgresql/yhrep/sock PGPORT=5433 PGUSER=postgres`.
- `supabase/gen_410/try.sql`·`run.sql`이 귀허 본보기 시험이다(사람 하나 + 봇 셋으로 열고, 사람은 늘 공격, 라운드 마감을 당겨 끝까지 돌림). 보스·지역·퀘스트만 바꿔 쓴다(지역은 `world_boss_rules() -> '<boss>' ->> 'region'`의 region_name, 깊은 판 조건 퀘스트 `hard_quest`·`quest`를 마친 것으로 넣기).
- 함수를 고친 뒤 `psql -d <DB> -f e_mech_<boss>.sql`로 다시 넣고 여러 판(씨앗을 바꿔 `select setseed(...)`)을 돌려, 수법 실패 기록(world_gw_log kind 'bad'·'miss')이 봇의 실수 몫(약 12%) 말고는 거의 없는지 본다. 사람이 늘 공격만 해서 생기는 실패는 따로 센다(사람 이름 줄).
- 시험할 때 사람도 봇처럼 움직이게 하고 싶으면 사람 행의 `bot` 칸에 직업을 넣어도 된다(정산에서 빠질 뿐).
- 승률 맞추기는 하지 않는다(나중에 한 번에). 수법을 제대로 처리하는지, 오류 없이 끝까지 도는지만.

## 넘길 것
- `supabase/gen_410/e_mech_<boss>.sql` 파일(함수 + yh_share 한 줄씩, 도우미 함수 포함).
- 짧은 보고: 보스마다 처리하는 수법 목록, miss 모양, 시험 판 수와 결과(이김/짐·라운드·봇 탓 수법 실패 수), 알게 된 엔진 쪽 함정.
