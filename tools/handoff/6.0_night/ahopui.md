# 6.0 밤 작업 — 아홉물굽이 화면·공동 사업·곡조·풍경 (작업자 ahopui, 12/29)

keep/6.0에만 올림(커밋 b6faa9e4 서버·생성기, 39eb7fd0 화면). 운영 DB는 SELECT만 했고 쓴 것 없음. 모든 수치·이름은 **가안**(사용자 결정 전).

## ① 무엇을 했나 — 게임에서 어떻게 보이고 도는가

### 1. 지도 「겹친 땅」 표시 (prep §1-3, 시안 map_twins.html → 실제 map.js)
- 본토 **구중 봉연** ↔ 건넛누리 **뿌리물 굽이**, 본토 **잿빛 왕궁 터** ↔ 건넛누리 **포갠 궁터**가 「겹친 땅」. 그 지역 칸에 하늘빛(#8fc6e6) 점선 빗금(−45°, 돌봄 빗금 45°와 반대)과 점선 테두리.
- 지역 점 아래 알약 칩 「⇄ 짝 이름」(본토 쪽은 「⇄ 아홉물굽이」·「⇄ 포갠 궁터」, 건넛누리 쪽은 「⇄ 구중 봉연」·「⇄ 잿빛 왕궁 터」). 누르면 다른 땅 지도로 넘어가 짝 지역을 고르고 물결 고리(.twin-arrive)가 4.8초 동안 짚음. 같은 땅이면 그 지역으로 가운데 맞춤.
- 오른쪽 지역 칸(휴대폰은 펼친 자세히)에 「⇄ 칩 + 건넛누리 「뿌리물 굽이」와 겹친 땅입니다 — 두 세계가 이 자리에서 포개져 있습니다.」 한 줄. 휴대폰 위 띠(peek)도 짚은 지역으로 바뀜(처음엔 옛 지역이 남던 것을 고침).
- 범례 「겹친 땅」은 지금 보는 땅에 짝 지역이 보일 때만.
- 스포일러 막기: 짝 두 지역이 모두 내 지도에 있을 때만(닫힌 땅이면 world_map_me가 안 줌) 빗금·칩이 나옴. 시험 계정은 등도가 닫혀 있어 잿빛 왕궁 터 칩은 안 나오고, 구중 봉연만 나옴 — 의도대로.

### 2. 아홉물굽이 영역 효과 (마1 이야기 단계 축 10→11→14장)
- 단계 1 「물길 멎음」(10장 받음 ~ 11장 마치기 전): 정신 손실 +15% · 요괴 조우 +5% · 받는 피해 +5% · 회복량 −10% / 채집량 +5% · 단서 +10%.
- 단계 2 「흐름 엇갈림」(11장 마침 ~ 14장 마치기 전): 위에서 회복 −10만 뺀 다섯(가16 값 그대로).
- 14장 마침: 효과 0, 이름만 「흐름이 돎」 실선 칩·핀(작은 글 「새 순환이 돎 · 효과 없음」), 현장 띠·덧그림 없음.
- 막기(마2): 돌림물 차(상태 「돌림물」 2시간)·물길 매듭 부적(「물길 매듭」 1시간)이 한 단계 가볍게 — 단계 1이면 단계 2 효과, 단계 2면 막음(칩 초록·핀 「돌림물로 막는 중 · 남은 시간」, 띠·덧그림 없음).
- 물레터(빈약한 안전지대)에서는 안 걸림.
- 화면: 휴대폰 띠 칩 `hs-yohwa flow`(청록 점선, 걷히면 실선), PC 상태판 핀 `yohwa-pin flow`(물결 아이콘·이름 옆 작은 글 「물길이 멎어 감」/「물길이 서로 거슬러 돎」·효과 줄, 누르면 설명), 현장 띠 `flow-band`(단계마다 문구), 화면 덧그림 `body.ahop`(가장자리 청록 물그늘 + 가로 물결 띠가 14초에 한 번 흘러내리다 가운데서 멈칫, 단계 2는 절반 세기·7초, 「백야를 옅게」 설정이 함께 옅게 함). 움직임은 동작 줄이기와 무관(§15).
- 소리: 단계 1이면 배경음악 빠르기 ×0.92, 걷히면 lit 편성(도리안·밝게).

### 3. 공동 사업 c:ahop 「물레터 돌리기」 (마4~마6)
- 거점 물레터 + 너울끝섬(5.0.1k에 묶어 둔 너울끝섬 빈약한 안전지대가 이 사업 lift로 풀림 → 4단계에 마구간이 열려 산호 날개배를 들일 수 있음). 혜택 조건 15장(q60_15), 2단계 지름길 물돌이목 −15%·너울끝섬 ↔ 물레터 운임 없음, 1단계 상점 새 품목 대환단·천령 감로(가안 — 11단계 회복약이 정해지면 바꿈).
- 단계마다 여덟 품목(제작 넷 + 채집 넷), 스무 가지:
  - 채집 8(gen_60/world에 이미 있는 물품): 뿌리 이끼·갈래물 돌·굳은 물빛 조각·빠진 기운 앙금·붉은 쌀·잭프루트·물소 젖 응유·얇은 계피 껍질·키툴 야자 당밀(9 — 단계 배치에 고루).
  - 새 제작 10(물레터 제작): 돌림물 차(요리, 막기)·물길 매듭 부적(봉인 공예, 막기)·물문 벽돌(단조)·갈래물 숫돌(법구)·물레 바퀴살(목공)·뿌리 이끼 심지(직조)·앙금 유약(연금)·물빛 등잔(법구, 등잔빛 기운 재사용)·잭프루트 계피 카레·붉은 쌀 응유죽(요리, 생선 없음).
  - 11단계 생활 도구 여섯(lv60 생성기 키 lt_hammer/needle/pick/sickle/rod/compass_t11).
  - 1단계는 뿌리물 굽이(10장, Lv59)에서만 나는 것으로만 채움.
- 칭호: 「물레를 돌린 손」 pj_c_ah(3등급, 정신 손실 −3%·이동 −2%, 30,000몫) · 숨김 「네 물목을 연 사람」 pj_c_x4(4등급, 네 공동 사업 마지막 단계 모두). 옛 「세 나루를 연 사람」은 그대로.
- 가구 셋(물레터 장 상점, 거래 가능): 물레터 물바퀴(2×2)·흰 종탑 소품(상 위)·반달 돌 디딤(깔개 2×1) — 그림 새로 그림(assets/js/housing/ahop_furn.js). 넷째 「두 세계 작업대」(5단계 기념, 거래 불가)도 그렸지만 사업별 기념품 칸이 엔진에 없어 SQL에는 안 넣음.
- 옷 둘(물레터 일꾼 앞치마·흰 사롱)은 데이터만 — 그림이 없어 SQL에서 빠짐.

### 4. 곡조·풍경·초상 화첩
- sound.js PROFILES.ahop: 오늘 시안(profile.js 탱고 결) 그대로 — A단조 58(전투 76), 피리 앞·샤나이 둘째, 하프 탱고 반주, 칼림바 물방울, 첼로 탱고 베이스, 낮은 합창, 종·관종, 새 장단 bera(tom·woodblock — 새 악기 조각 없음). mix(물레터 — 가야금·3박)와 lit(14장 뒤)를 실제로 쓰게 엔진에 두 줄(아래).
- scenery.js REALM.ahop: deep(뿌리물·가운뎃물 — 동굴 천장, 천장에서 늘어진 뿌리 일곱 가닥, 층진 저수지 둑, 흰 돌탑(다가바) 둘, 돌 물문 둘, 연잎) · water(물빠짐 여울·물레터 — 낮은 천장, 큰 물바퀴(바퀴살 여덟), 흰 돌탑, 기와 처마+청록 둥근 지붕, 디딤돌).
- 초상 화첩: 술사 넷(울목 3장·재꽃 4장·동살 5장·고운실 6장)의 목록·소개 글 자리만 supabase/gen_60/ahop/portrait_cast.py에. 그림(도트·일러)이 없어 tools/portrait_art/gen.py CAST에는 아직 안 넣음(넣으면 그림 없음으로 멈춤).

## ② 어떻게 만들었나
| 파일 | 무엇 |
|---|---|
| supabase/gen_60/world/data_60.py | DOMAIN_FX.ahop을 단계 꼴로(kind flow·lifted_name·weak_safe_off·steps 둘·guard 둘·guard_step 1, 옛 lift_quest 칸은 뺌 — steps 마지막 until이 걷힘) · FOLD {haeoreum: {ho_twinpalace: {main ash_palace, chip 포갠 궁터}}, ahop: {ah_root: {main sealed_abyss, chip 아홉물굽이}}} |
| supabase/gen_60/world/gen.py | 영역 규칙에 fold 칸(새 영역·옛 영역 둘 다 합침) — out/a_land60.sql에 실림 |
| supabase/gen_60/ahop/a_domain_lifted.sql | engine/b_domain_lift.sql 위에 얹는 replace 두 자리: lift_quest·steps를 다 지났을 때 null 대신 lifted_name이 있으면 `{name, kind, lifted: true, effects: {}, territory}` |
| supabase/gen_60/ahop/data.py · gen.py | 사업 표 한 곳 → out/b_project_ahop.sql: 빈약한 안전지대에 ah_mill 더함 · 상태 둘 · 물품 13(새 10 + 가구 3) · 제작법 10 · 재료값×1.1 아래 시세 올리기 · 가구 상점 줄 · world_project_rules에 c:ahop 합치기(3.0 gen과 같은 검사: 여덟 다름·제작법/얻는 곳·거래 가능·시세·다른 사업 겹침·명어·상점 겹침, 몫 v 계산) · world_projects 줄 · 칭호 둘. 검사: 물품 id·이름 겹침(gen_500 ref)·제작 분야·1단계 Lv59 땅·채집터에 있는지·쓰이지 않는 물품 |
| supabase/gen_60/ahop/test/ | run.sh(빈 틀 DB 시험), base.sql·scen.sql·prod_rules.json(운영 world_domain_rules fx·night를 SELECT로 뽑음), proj_stub.sql |
| supabase/gen_60/ahop/portrait_cast.py | 초상 화첩 넷 자리·소개 |
| assets/js/rules.js | TWIN_FOLD(legend·line·go·aria — 조사는 과(와)/(으)로로 josa) · AHOP_FX(sub·liftedSub·lifted·guarded·guardedOff·tip·guard·liftedTip·band 단계별). 수치는 문구에 안 적고 서버 effects를 읽음 |
| assets/js/hud.js | domainNow에 flow·lifted · domainWords/domainCls/domainSmall 한 벌로 칩·핀(묵적록·백야 갈래 출력은 그대로) · paintWhiteNight가 body.ahop/ahop-2와 setScene({flow}) |
| assets/js/views/home.js | flowBand() 한 줄(효과가 있을 때만) |
| assets/js/views/map.js | FOLD(gamedata domains.*.fold에서) · twinOf·twinGo · cell-twin 빗금·twin-hatch 패턴(지도 좌표에 붙음) · 칩 층 #map-twins(라벨 겹침 판 boxes에 칩 자리 넣음) · twin-arrive 고리 · 지역 칸 twin-note · 범례 |
| assets/js/sound.js | DKIT.bera·DRUM.bera/b_bera·PROFILES.ahop · profile(): `litWhen`이 있는 땅은 scene.flow가 'lifted'일 때만 lit(옛 등도 lit 조건 그대로), 단계 1 빠르기 ×0.92, 안전지대면 p.mix 덮기(이제껏 mix 칸은 읽는 곳이 없었음), 곡 열쇠에 :mix · setScene 비교 문자열에 flow |
| assets/js/scenery.js | stupa·sluice·steps·roots·wheel·CAVE 도우미 + REALM.ahop deep·water |
| assets/js/core.js | ICONS에 wave(없어 spark로 그려지던 것) |
| assets/js/housing/ahop_furn.js · furniture.js · index.html | 가구 넷 그림, FUR에 합침, modulepreload |
| assets/app.css | --flow #3fb0a6·--twin #8fc6e6, body.ahop 덧그림(밝은 테마·흑백셈판 따로), 칩·핀·띠·지도 짝 한 묶음 |

- 서버 요청 추가 0: 짝 표시는 gamedata(정적)+이미 받는 지도 스냅샷, 영역 효과는 이미 받는 world_hud_snapshot.domain.
- 새 함수 0(world_domain_fx 한 함수에 갈래 둘 — engine b와 합쳐도 고친 함수 1), 새 표 0, 새 예약 작업 0. 연결 메모리: 규칙 함수 JSON 몇 칸 + plpgsql 분기 몇 줄 — 무시할 만함. world_project_rules 본문이 c:ahop 한 덩이(약 2KB)만큼 커짐.
- gamedata.js는 손으로 안 고침 — 6.0 SQL을 넣은 복제 DB에서 tools/gamedata/gen.py를 돌리면 domains.ahop·fold가 저절로 실림. 그 전까지 운영 화면에서는 FOLD가 비어 짝 표시가 안 나옴(안전).

## ③ 시험한 것과 결과
- world_domain_fx 대조(supabase/gen_60/ahop/test/run.sh, 빈 틀 DB yh_ahopfx — 운영 본문 그대로의 world_domain_fx·quest_gate_reached·deungdo_night·name_blur_k·weak_safe + 운영 fx/night 규칙): 등도 다섯 지역·묵적록 둘·귀허도 둘·구중 봉연 × 침식 8단계 × 막는 상태 5 × 마친 장 4 = **1,600 경우가 고치기 전과 결과가 글자까지 같음(차이 0)**. 아홉물굽이 60 경우: 10장 전/10장 받음 → 물길 멎음(회복 −10 포함), 11·13장 → 흐름 엇갈림, 14장 → 흐름이 돎(lifted, effects {}), 단계 1+막기 → 단계 2 효과, 단계 2+막기 → effects {}·guarded_off, 물레터 → null. 모두 맞음.
- 사업 SQL(out/b_project_ahop.sql)을 같은 DB에 표 껍데기(proj_stub.sql)로 실제 실행: 검사 통과, c:ahop 다섯 단계·shops [ah_mill_shop, nk_isle_shop]·몫 v 계산(1단계 가장 싼 뿌리 이끼 40)·칭호 목록·빈약한 안전지대 ah_mill 들어감, 새 물품 시세 = 재료값÷개수×1.1 이상 확인(예 물레 바퀴살 700).
- 생성기: `python3 supabase/gen_60/ahop/gen.py` 오류 0(알림 4: 바퀴살이 납품에만 쓰임·작업대 기념품 자리 없음·옷 그림 둘 없음), `python3 supabase/gen_60/world/gen.py` 그대로 돎(fold 두 줄 실림). 운영에서 새 이름·키(칭호·상태·물품·제작법) 겹침 SELECT 0건.
- 화면(로컬 정적 서버 + 시험 계정, 운영 응답을 Playwright에서 가로채 6.0 땅·영역 효과를 흉내 — 데이터 바꾸는 요청 없음): PC 1440×900·휴대폰 375×667(2배 화소), 단계 1·2·막는 중·걷힘·물빠짐 여울 풍경·지도 본토 → 칩 → 건넛누리. 가로 넘침 0, 페이지 오류·콘솔 오류 0. 막는 중에 덧그림이 남던 것·물결 아이콘이 별로 그려지던 것·휴대폰 위 띠가 옛 지역으로 남던 것을 찾아 고침.
  - 그림: /tmp/claude-0/s/784368830391/scratchpad/r60night/ahopui_pc_home_{s1,s2,guard,lifted,s2_drain}.png · ahopui_pc_hudpanel_*.png · ahopui_pc_map_main.png · ahopui_pc_map_go.png · ahopui_m_home_*.png · ahopui_m_hud_{s1,s2,lifted}.png · ahopui_m_map_main.png · ahopui_m_map_go.png
- 곡조 미리듣기(tools/bgm_preview harness가 sound.js를 그대로 읽어 구움): 현장 60초(58bpm, form intro A A2 B A3 bridge, 악기 열 가지) /tmp/claude-0/s/784368830391/scratchpad/r60night/ahopui_bgm_field.mp3 · 전투 30초(76bpm) ahopui_bgm_battle.mp3. lit·mix 편성은 안 구움.
- tools/check/precheck.py: 새 건 0(남은 1건은 이미 있던 version.json db_version 알림).

## ④ 못 한 것·위험
1. 운영과 같은 복제 DB(yh60)가 없어 사업 SQL은 표 껍데기 DB에서만 돌림 — 진짜 world_project_rules(prog_mul 등 모든 칸)·world_gathering_spots·상점 겹침은 6.0 땅 SQL(a_land60)·lv60 SQL을 넣은 복제 DB에서 다시. 순서: engine b → ahop a(a_domain_lifted, b_project 앞머리에 붙어 있음) → a_land60 → lv60(11단계 도구) → b_project_ahop.
2. 옷 둘 그림 없음(tools/avatar_art tops_art.py에 그려야 SQL에 들어감). 초상 넷 그림 없음.
3. 「두 세계 작업대」(5단계 기념)를 줄 엔진 칸 없음 — memento에 사업별 가구 칸을 더하거나, world_furniture_sources에 'project:c:ahop' 같은 갈래를 더해야 함.
4. 물레 바퀴살은 사업 납품에만 쓰임 → precheck 「제작법에 안 쓰이는 재료」가 잡을 것(UNUSED_OK에 넣거나 가구 제작법 재료로).
5. 진짜 6.0 땅에서 현장 화면을 연 것이 아니라, 정청 현장의 지역 칸만 아홉물굽이로 바꿔 그린 것 — 안전지대 표시가 붙어 있는 것은 흉내 탓. 실제 뿌리물 굽이 현장(탐색 칸 등)과의 배치는 복제 DB + 6.0 캐릭터로 다시 볼 것.
6. 영역 효과 단계 1에 풍경 물결을 끊어 그리는 것(ahop.md 4절 「멎음」)은 안 함. 「아홉 굽이」 침식 고리도 안 함(마3 선택 항목).
7. 밝은 테마에서 하늘빛 칩·덧그림 줄무늬가 옅거나 줄이 눈에 띔(그림 m_hud_s1) — 세기는 보고 정할 것.

## ⑤ 정할 것
1. **단계 이름**: 단계 1 「물길 멎음」 / 단계 2 「흐름 엇갈림」 / 걷힘 「흐름이 돎」(추천 — 오늘 시안 이름 「흐름 엇갈림」을 땅 이름으로 두고 ahop.md 단계 축을 따름). 다른 안: 두 단계 모두 「흐름 엇갈림」.
2. **수치**: 단계 1 = 가16 다섯 + 회복 −10, 단계 2 = 가16 다섯(추천 — 가16과 마2를 함께 살림). ahop.md의 이동 +10은 영역 fx에서 이동 견적이 읽는지 확인 못 해 넣지 않음.
3. **막는 물품 이름·시간**: 돌림물 차 2시간·물길 매듭 부적 1시간(마2 그대로), 상태 키 ah_turning·ah_knot.
4. **사업 하루 상한 몫**: 1단계 가장 싼 품목 v 40 × prog_mul 2.5 → 16,000몫 채우는 데 160개(4.1.3d 기준 「100개 안팎」보다 많음). 추천: 그대로 두기(본토 공동 사업들도 1단계 범품 40대) / 다른 안: 사업별 prog_mul(c:ahop만 4).
5. **1단계 상점 새 품목**: 대환단·천령 감로(등도와 같음, 가안) → 11단계 회복약이 정해지면 바꿈.
6. **5단계 기념 가구 주는 길**: memento에 사업별 칸 더하기(추천, 함수 1개 고침) / 기념품 없이 공용 기념패만.
7. **옷 둘·초상 넷 그림**: 그릴 사람(옷은 Claude가 tops_art로 그려 미리보기 확인, 초상은 사용자 그림).
8. **덧그림 세기**(밝은 테마 줄무늬)·짝 칩 하늘빛 그대로 둘지(UI README 정할 것 1~4와 같음).
9. 풍경: 물레터가 theme water라 물빠짐 여울과 같은 그림(물바퀴) — 물레터만 다르게 하려면 data_60 물레터 theme을 city로(운영 테마 값에 있음).
