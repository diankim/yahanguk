# 6.0 밤 작업 — 새 직업 다섯을 실제 엔진·화면에 잇기 (jobs)

가지: keep/6.0만. 운영 DB는 읽기(SELECT)만 했고 쓰지 않았다. 새 게임 수치는 모두 **가안**이다(아래 ⑤).

## ① 무엇을 했나 — 게임에서 어떻게 보이고 돌아가나

새 직업 다섯(반요 전사·무도승·점술사·화승 포수·도화가)은 앞서(a_jobs~d_weapons) 직업 표·기술·협동 기술·무기만 들어가 있고 **장치(그 직업만의 손맛)는 엔진에 없었다.** 이번에 장치를 싸움 엔진 여섯(혼자 현장 토벌·파티 현장 토벌·합동 토벌/결전·귀허류 보스·비무·원정)에 잇고, 화면에 직업·이펙트·장치 표시를 넣었다.

### 직업마다 실제로 일어나는 일 (복제 DB에서 실제 world_battle_action으로 굴린 결과 — ③)

- **반요 전사 「요기 삼킴」** — 맞으면 받은 피해의 6%(한 방 4까지)가 영력으로 들어온다(현장·합동 토벌 world_raid_hit·귀허 world_gw_hurt). 공격할 때 영력이 30 이상이면 영력 3을 더 써 「요기 실은 한 방」(피해 ×1.2, 그 뒤 처음 받는 한 대 −15% — 상태 키 yogi, world_cb_mitigate가 닳게 함). 현장 기술 「요기 토해 내기」는 영력을 30까지 더 쏟아 술법 ×0.6~1.5로 치고 세 턴 받는 피해 −10~25%(yogi_w). 시험: 영력 45에서 실은 한 방 1,578 피해·yogi 15 붙음 → 기술로 영력 39 → 1(28을 더 쏟음)·yogi_w 24.5% 4턴.
- **무도승 「질풍걸음」** — 공격마다 한 겹(세 겹까지). 혼자 현장 토벌·합동 토벌은 **서버가 그 사람의 행동 간격을 짧게 판정**한다(1초 → 0.9 → 0.8 → 0.7초, world_rate_check가 world_rate_gap을 부름). 방어·물품 등을 고르면 겹이 모두 사라지고(칸 옮기기는 그대로), 연환권은 곧바로 세 겹. 라운드로 도는 곳(파티 토벌·귀허류·비무)은 세 겹을 K차례(파티 3·귀허 2·비무 4, 가안) 이어 가면 그 공격이 한 번 더 들어간다(덤 한 방, 아래 ④ 단순화). 혼자 토벌에선 「반격 시계」 — 요괴의 평범한 반격은 1초에 한 번까지만(빨라진 만큼 더 맞지 않게). 시험: 공격 네 번 gap 900·800·700·700 → 방어하자 겹 0·gap 1000 → 연환권으로 겹 3·gap 700. 간격 검사: 세 겹이면 0.75초 뒤 행동이 통과, 겹이 없으면 같은 0.75초에 「전투 행동 간격이 너무 짧습니다」(HINT rate)로 거절.
- **점술사 「길운」** — 지속 회복(rgn {n, hp, by})이 새로 생겼고, 점술사가 건 것은 한 차례 더 간다. 「점괘 뽑기」 = 술법 ×0.6 + 세 턴(길운으로 네 턴) 차례마다 체력 6 + 새 흉한 상태 한 번 막기(dv_block). 시험: 기술 뒤 rgn n 4 → 3 → 2 → 1 → 사라짐, dv_block 유지.
- **화승 포수 「장전」** — 공격이 아닌 행동마다 한 발(세 발까지, 상태 키 load), 다음 공격이 한 발마다 ×0.5 더(세 발 ×2.5)·기운 끊는 힘 +30%. 「화승 일발」 = 장전 모두 + ×1.4(세 발 ×2.9)·방어 절반 무시. 시험: 방어 넷 → load 1·2·3·3 → 공격 1,726 피해(평소 600~900대)·load 비움 → 방어 → 기술.
- **도화가 「먹 번짐」** — 술법 공격이 맞힌 요괴에 번짐 한 겹(다섯까지, 요괴 쪽 fx/bfx ink {도화가 uid: {n, t, u}} — 도화가마다 따로), 겹마다 시간 단위(현장=내 턴, 귀허=라운드, 합동 토벌=두 박자, 결전=차례)마다 술법 ×0.05 지속 피해, 여섯 단위 동안 새 겹이 없으면 한 겹씩 마름. 「발묵」 = 겹마다 ×0.3으로 한꺼번에 터뜨리고 비움(없으면 ×0.4). 시험: 공격 다섯 번 ink 1~5, 여섯째 5 유지, 발묵 뒤 사라짐 → 다음 공격 1.
- **원정(world_expedition_settle)** — 무도승 맨손 길 트기(승률 +10%p, 25%)·화승 화약 냄새(첫 합 위협 −15%, 30%)·반요 요기 받아 내기(받는 피해 −30%, 25%)·도화가 먹 안개(받는 피해 절반, 25%)·점술사 점지한 길(정신 손실 ×0.7, 30%), 일지 줄 「[이름] …」.
- **비무(world_duel_run)** — 무도승은 세 겹을 네 합 이어 가면 그 합이 두 번 들어감(회복품을 쓰면 겹이 사라짐).

### 화면 (그림: 아래 ③)

- 직업 표: core.js JOBS에 다섯(이름·역할·설명·시작 장비·효과 줄), JOB_ORDER를 역할 순 열다섯으로(방패 호위·혈기·반요 → 근접 암영·창객·무도 → 원거리 월궁·조련·화승 → 술법 퇴마·도화 → 치유 의무·진법·점술 → 봉인). 생성 화면·직업 바꾸기 창·도움말 표·대장간 직업 장비 칩이 모두 JOB_ORDER를 돌아 저절로 다섯이 나온다. JOB_LINE·COMBAT_LINES·계열 이름(요기술·권법·점성·포술·도화술), 싸움 명단 순서 rules.js PARTY_ORDER.
- 직업 이야기 lore.js JOB_LORE 다섯(한자 이름·한 줄 말·내력 둘·싸우는 법·원정·무기·덜 듣는 갈래·어울리는 사람·조심할 점·인연) — **가안 글**(유래 지역만 plan_60 12/23 결정대로, 나머지는 내가 씀, 대본 검토 기준으로 다시 봐 주세요).
- 도움말: 직업 표·기술 값·무기 갈래·혼자 도전 보정 표는 저절로, 기술 갈래 설명 끝에 새 다섯의 「○○ 계열 — 장치」 줄(guide.js devGuideHtml, 원본 core.js JOBS fx).
- **현장 토벌 화면(battle.js)** — 공격·기술이 맞으면 직업마다 다른 먹 붓 이펙트(사용자 승인 시안 draft60/jobfx/jobfx2.js를 assets/js/jobfx.js로 그대로 옮김, CSS는 mock2.html 것을 app.css 끝에) — **열다섯 직업 모두**(기존 열 직업도 이 붓으로 바뀜, ⑤-1). 한 박자 규칙(무도승만 연타)·치명타 한 덧그림·직업 색(점술사 #f7d81a·도화가 #42eb33 가안)도 시안 그대로. 무도승 n=질풍 겹, 창객 n=기세, 도화가 n=번짐 겹이 이펙트 크기에 들어감. 끝나는 한 방은 fixedOver 판에 그림.
- 공격 단추: 무도승은 질풍 세 칸 고리(창객 기세 고리 spearRing과 같은 꼴, fightui.js devRing·devSet), 화승 포수는 장전 세 칸 고리 — 혼자 현장·파티 현장 토벌·합동 토벌 화면. 반요 전사는 영력이 30 이상이면 공격 단추 아래 「요기 실은 한 방」. 내 칩: 지속 회복·점괘 막이·요기 막이·요기 토해 내기, 요괴 칩: 내 번짐 겹 수. 효과 이름·아이콘·설명 FX_NAME·FX_ICON·FX_TIP에 여섯 키(gale·load·rgn·yogi·yogi_w·dv_block).
- 행동 단추 잠금 시간은 서버가 준 gap_ms(battle view·world_battle_action 응답·합동 토벌 스냅샷 me.gap_ms)로 — 무도승은 화면에서도 0.7초까지 짧아짐. 서버 막기를 대신하지 않는다.
- 직업 칸 색 .jb-banyo·monk·diviner·gunner·painter(참가자 칸·기록판·맵 말).
- gamedata.js: jobBase·jobSkillCost·jobSkills·soloAid·contrib.job_mul·tourney.job·boss.mukjeok.solo·presence.cap·weaponRules.forms·kindJobs·coop(+20)·jobDevice(새). 생성기 tools/gamedata/gen.py에 JOB_KEYS 다섯·jobDevice 줄을 더했고, 6.0 SQL이 들어간 DB가 아직 없어 그 결과와 같은 값을 supabase/gen_60/jobs/gamedata60.py가 생성기 data에서 넣었다(배포 때 DB로 gen.py를 다시 돌리면 같은 값이 나와야 함 — ④).

## ② 어떻게 만들었나

생성기: `python3 supabase/gen_60/jobs/gen.py` → out/jobs60/ (gitignore).
- **devices60.py**(새) — e_device.sql·e_check.sql.
  - 규칙 한 곳 **world_job_device_rules()**(plpgsql immutable, 큰 규칙 함수 규칙대로) — 다섯 직업 장치 수치·원정 확률. → gamedata jobDevice → 화면.
  - 새 함수 9: world_job_device_rules · world_rate_gap(종류, uid, 판)(질풍 간격 ms) · world_job_dev(직업, uid, fx, 행동, 엔진, ctx)(엔진 공용 판정 하나: 질풍 쌓기·떨굼·K 덤 한 방·장전 쌓기/몰아 쏘기·요기 실은 한 방 → {fx, mul, cost, extra, extra_mul, brk, say}) · world_sp_drink_of(uid, 피해) · world_ink_hit · world_ink_tick · world_ink_burst · world_regen_tick · world_job_field_skill(현장 기술 다섯 갈래).
  - 고친 함수 13(pg_temp.yh_fix, 조각마다 정확히 한 번): world_rate_check(간격) · world_cb_buff(협동 기술 새 갈래 gale·load·regen·regen_all·ink) · world_cb_mitigate(요기 막이) · world_field_battle_view(next_action_at·gap_ms) · world_raid_snapshot_core(me.gap_ms) · world_raid_hit·world_gw_hurt(요기 삼킴) · world_battle_action(14조각) · world_raid_action(10) · world_gw_resolve(5) · world_duel_run(3) · world_expedition_settle(3). 창객 창끝 기세 줄 바로 옆에 짧은 갈래만 둠.
  - 협동 기술 새 갈래: 치는 기술 gale_add(질풍 더함)·load_add(장전 더함)·ink_add(번짐 더함)·rgn(지속 회복)을 world_cb_buff 조각으로 돌려 엔진이 읽게 함.
- **balance60.py**(새) — f_balance.sql(혼자 도전 보정 world_solo_aid(text)·기여 world_contrib_rules().job_mul·비무 world_tourney_rules().job·먹그림자 world_boss_rules().mukjeok.solo에 다섯 줄, 모두 가안), sim_bot60.sql(시뮬 봇 yh_bot_coop_rate·yh_bot_coops에 다섯 직업 칸 — 복제 DB에서 supabase/gen_400/sim/bot.sql 뒤에 얹는 것, 돌리지 않음), balance.md(손계산 표).
- **gamedata60.py**(새) — 위 gamedata 값 채우기.
- 화면: assets/js/jobfx.js(새, 시안 그대로) · core.js · lore.js · rules.js · views/battle.js · fightui.js · pfight.js · raid.js · guide.js · app.css · index.html(modulepreload) · tools/gamedata/gen.py.
- 시험 거리: supabase/gen_60/jobs/test/(stub.sql·stub2.sql·real_small.sql·t_help.sql 도우미 빈 틀 시험, harness.py 큰 함수 조각 컴파일 틀, h.html·shot.cjs 화면 시험).
- **메모리**: 새 함수 9개 본문 합 약 12.9KB, 고친 큰 함수 다섯의 본문이 207,969 → 220,532바이트(+12.6KB). 합 +25KB ≈ 지금 함수 본문 전체(약 2.4MB)의 1% — 연결 하나가 이 함수들을 다 부르면 PL/pgSQL 컴파일·계획 몫으로 어림 +0.1~0.3MB(재지 않음, tools/check/mem_conn.sh로 배포 전 재 볼 것). 요청 수는 늘지 않음(gap_ms·장치 상태는 이미 오가는 응답에 실림).

## ③ 시험한 것과 결과

1. 운영 SELECT로 조각 확인 — 47조각(함수·순번·옛 조각)을 pg_get_functiondef에서 세어 **1이 아닌 것 0건**.
2. 빈 틀 DB(로컬 PG16 /var/lib/postgresql/pgjobs, 포트 55441)에 도우미 9 + 작은 함수(world_cb_buff·world_rate_check 운영 정의)를 올려 23항목: 무도승 겹 1→3·mul 1, 간격 700/900/1000, 방어 떨굼·옮기기 유지, 귀허 K2 덤 한 방 차례(넷째·여섯째 x true), 연환권 겹 3, hold 조각, 화승 load 1→3 뒤 mul 2.5·brk 1.3·기술 2.9, 반요 영력 40 → mul 1.2·cost 3·yogi 15 / 영력 20 → 1, 삼킴 50→3·10→1·m50 200→8, 번짐 쌓기·tick(200×0.05×n)·여섯 단위 뒤 마름·발묵 1.5/0.4, 지속 회복, 현장 기술 다섯 — 모두 기대값.
3. 큰 함수 조각을 선언부를 붙인 임시 함수로 만들고 실제로 한 번 돌려(harness.py) 문법·변수 이름 오류 0.
4. **통합 복제 DB(yh60, 통합 작업이 만든 것)를 yh60_jobs로 복사** → land·lv60·ahop 얹고 all_jobs60.sql(e_device·f_balance 포함) **한 트랜잭션으로 오류 없이 들어감**(처음에 world_solo_aid 겹친 이름으로 한 번 막혀 서명으로 고침). 그 위에서 실제 캐릭터(Lv55)로 world_battle_action을 직업마다 5~8번 — ①에 적은 숫자가 그 결과. 간격 거절도 실제로 확인(HINT rate).
5. 화면: 로컬 정적 서버 + Playwright(supabase 요청은 모두 가로채 가짜 응답, 운영에 안 감)로 실제 battle.js renderBattle을 그리고 「공격」을 눌러 찍음 — 페이지 오류·콘솔 오류 0.
   - /tmp/claude-0/s/784368830391/scratchpad/r60night/jobs_all_attack.png (다섯 직업 공격 순간 한 장)
   - /tmp/claude-0/s/784368830391/scratchpad/r60night/jobs_<banyo|monk|diviner|gunner|painter>_<idle|attack>.png
   - 무도승 질풍 3/3 고리·0.7초 잠금, 화승 장전 3/3 고리, 도화가 번짐 칩 5, 점술사 지속 회복·점괘 막이 칩, 반요 「요기 실은 한 방」 표시를 그림에서 확인.
6. tools/check/precheck.py(--dsn 없이) — 새로 생긴 문제 0(전부터 있던 version.json db_version 안내 1건만). node --check 바뀐 JS 모두 통과.

## ④ 못 한 것·위험

- **파티 토벌·합동 토벌·결전·귀허류·비무·원정은 실제로 굴려 보지 않았다** — 복제 DB에 올라가(CREATE 성공) 문법은 맞지만, PL/pgSQL은 열·변수 참조 일부를 실행 때 보므로 그 엔진에서 처음 도는 순간 오류가 날 수 있다. 다음에 gen_400/sim 시뮬(봇 칸 sim_bot60.sql 얹어서)로 한 판씩 돌려 봐야 한다.
- 무도승 반격 시계 시험: 한 트랜잭션 안에서 now()가 같아 반격이 계속 막힌 것처럼 보였다(시험 틀 탓 — 실제는 요청마다 시각이 다름). 따로 시간 띄운 시험은 못 함.
- 단순화(가안): 라운드 엔진의 「덤 행동」을 따로 한 차례 더 주지 않고 **그 공격 피해 × (1+extra_mul)** 한 방으로 셈. 치지 않는 협동 기술은 질풍을 안 지움(coop_drop false). 반격 시계는 평범한 반격(strike)만 막음. 협동 기술 몇 갈래의 덤(봉인 휘청임 pn_cage·점술 dv_great 회복 몫·화승 c30b 낌새 등)은 아직 엔진에서 안 읽음.
- 귀허류 화면(gw.js)의 질풍·장전 고리는 안 넣음(스냅샷에 내 fx가 어디 실리는지 확인 못 함) — 서버 쪽은 돌아감.
- gamedata.js는 생성기 대신 gamedata60.py로 채움 — 6.0 SQL이 운영(또는 6.0 복제)에 들어간 뒤 `tools/gamedata/gen.py`를 다시 돌려 차이가 없는지 볼 것(1.0 → 1처럼 숫자 꼴만 바뀐 줄이 몇 있음).
- 기존 열 직업도 현장 토벌 공격 이펙트가 새 먹 붓으로 바뀐다(시안이 열다섯을 다 다뤄서) — 원치 않으면 battle.js jobFxOn을 새 다섯만으로.
- 시험 DB 둘(yh60_jobs·yh60_jobs_t)은 지웠고, 내가 띄운 로컬 PG(pgjobs)·정적 서버는 껐다.

## ⑤ 정할 것

1. 현장 토벌 새 먹 붓 이펙트를 **열다섯 직업 모두**에 쓸지(추천: 모두 — 시안이 열다섯을 기준으로 승인됨), 새 다섯만일지.
2. 라운드 엔진 「덤 행동」을 피해 한 방으로 합친 단순화를 그대로 둘지(추천: 그대로 — 차례 순서·노림을 건드리지 않아 안전), 진짜 한 차례 더로 바꿀지.
3. 무도승 K 3(파티)/2(귀허)/4(비무)·공격력 ×1.05·치지 않는 협동 기술이 겹을 지우는지(지금 안 지움) — 사용자 미정, 가안 유지.
4. 혼자 도전 보정·기여 job_mul·비무 dealt·먹그림자 혼자 값(balance.md 표) — 견줄 기존 직업(반요↔혈기, 무도↔창객, 점술↔의무, 화승↔월궁, 도화↔퇴마)에서 손계산으로 옮긴 가안. 추천: 시뮬 전까지 이대로, 시뮬 뒤 다시 맞춤.
5. 점술사 #f7d81a·도화가 #42eb33 직업 색, 참가자 칸 --jt(조금 어두운 같은 결) — 가안.
6. 직업 이야기(lore.js) 다섯 글 — 가안, 대본 검토 기준으로 봐 주세요. 덜 듣는 갈래 weak 줄은 글에만 있고 상성 표(kindJobs)와는 따로임.
