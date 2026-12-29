# 6.0 화면 시안 — 지도 짝 표시 · 아홉물굽이 영역 효과 (12/29, 사용자 확인 전)

prep_list §1의 3·4번. 게임 배포 파일은 고치지 않았고, 시안은 실제 assets/app.css·geo.js·water.js·rules.js·gamedata.js를 불러 그린 정적 페이지(데이터는 흉내).
- map_twins.html (+ map_regions.json: 운영 world_map_regions 좌표·길 SELECT + 6.0 새 지역 아홉 gen_60/world 좌표) — `?realm=hanul&sel=ah_root`로 바로 열림
- domain_fx.html
- 그림: scratchpad r60show/ui_map_twins_pc.png·_pc_go.png(칩을 누른 뒤)·_m.png·_m_go.png, ui_domain_fx_pc.png·_m.png (1440×900·375×667, 2배 화소, 가로 넘침 0·콘솔 오류 0)

## 1. 지도 짝 표시(1안)
- 겹친 땅 칸: 점선 빗금(-45°, 돌봄 빗금 45°·분쟁 빗금과 방향·선 모양이 다름) + 칸 테두리 점선, 색 새 `--twin #8fc6e6`(하늘빛).
- 지역 점 아래 칩 「⇄ 짝 이름」 — 본토 잿빛 왕궁 터 「⇄ 포갠 궁터」·구중 봉연 「⇄ 아홉물굽이」, 건넛누리 쪽 포갠 궁터 「⇄ 잿빛 왕궁 터」·뿌리물 굽이 「⇄ 구중 봉연」(양쪽 다). 누르면 그 땅 지도로 넘어가 짝 지역을 고르고 물결 고리(.twin-arrive)로 짚음.
- 지역 칸(region-detail)에 같은 칩 + 한 줄 「건넛누리 「뿌리물 굽이」와 겹친 땅입니다 — 두 세계가 이 자리에서 포개져 있습니다.」 + 단추 「건넛누리 지도에서 보기」. 범례 「겹친 땅」.

바꿀 실제 파일·함수
| 어디 | 무엇 |
|---|---|
| 서버 world_domain_rules() | 영역 줄에 `fold: {<건넛누리 지역>: {main: <본토 지역>, chip: <본토 칸에 쓸 이름>}}` 한 칸(가안 — haeoreum `ho_twinpalace → ash_palace, chip 포갠 궁터`, ahop `ah_root → sealed_abyss, chip 아홉물굽이`). 새 함수 0 |
| tools/gamedata/gen.py → gamedata.js | domains.<영역>.fold가 저절로 실림(domains를 통째로 뽑음) |
| assets/js/views/map.js | paint()에 careHatch 옆 `twinHatch`(빗금 path) · pattern `twin-hatch` · 칩 html 층(`.map-twins`, map-edges 옆) · goRealm(k, gate)에 짝 지역 고르기+물결 고리 · drawDetail에 twin-note 줄 · legendHtml 「겹친 땅」(짝 땅이 보일 때만). 칩 자리는 라벨 겹침 판 boxes에 넣음 |
| assets/js/rules.js | `TWIN_FOLD` 문구 한 덩어리(line·go — 조사는 josa) |
| assets/app.css | `--twin`·.cell-twin·.twin-line·.twin-chip·.twin-note·.twin-arrive·.lg.twin (흑백셈판은 회색으로 덮기) |
- 닫힌 땅(지역 열림 전)이면 칩을 안 그림 — 짝 지역이 지도에 없으면(world_map_me extra에 없음) 칩·빗금 모두 빼서 스포일러 없음.

## 2. 아홉물굽이 영역 효과 「흐름 엇갈림」
- 가안 수치(regions.md §1): 정신 손실 +15% · 요괴 조우 +5% · 받는 피해 +5% / 채집량 +5% · 단서 발견 +10%. 모두 있는 효과 키.
- 휴대폰 띠 칩 `hs-yohwa flow` 「흐름 엇갈림」(청록 `--flow #3fb0a6`, 점선 테), PC 상태판 핀 `yohwa-pin flow`(물결 아이콘, 작은 글 「물길이 서로 거슬러 돎」, 효과 줄), 현장 띠 `wn-band flow-band`, 현장 그림 덧그림(가장자리 청록 물그늘·가로 물결 띠 — ahop.md 1-4 안 그대로, 이번 그림은 멈춘 한 장면).
- 14장을 마친 뒤: 효과 걷힘(fx 효과 없음), 칩·핀만 이름 「흐름이 돎」 실선으로 남고 핀 작은 글 「새 순환이 돎 · 효과 없음」, 현장 띠·덧그림 없음.

바꿀 실제 파일·함수
| 어디 | 무엇 |
|---|---|
| 서버 world_domain_rules().ahop.fx | name 흐름 엇갈림·effects 다섯·lift(14장 퀘스트 키)·lifted_name 흐름이 돎·weak_safe_off(물레터) |
| 서버 world_domain_fx | 지금 등도 NIGHT_BACK 자리(prep §1-5 「걷힘 엔진」)를 영역 규칙 lift로 넓히되, 걷힌 뒤 null 대신 `{name: lifted_name, lifted: true, effects: {}}`를 돌려줌 — 「이름만」 표시에 필요한 유일한 서버 차이(함수 1개 고침, 새 함수 0). 효과 셈(world_domain_effect)은 빈 effects라 그대로 0 |
| assets/js/hud.js | domainNow가 d.kind(flow)·d.lifted를 실음 → domainChip·domainPin이 클래스만 바꾸고 lifted면 「효과 없음」(지금은 효과 없음 = guardedOff 글이라 갈래 한 줄) · paintWhiteNight 옆 덧그림 body.ahop |
| assets/js/views/home.js | wn-band 줄에 `domain.kind === 'flow' && !lifted`이면 flow-band 한 줄 |
| assets/js/rules.js | `AHOP_FX`(name·lifted·sub·tip·liftedTip·band) — 수치는 GD.domains.ahop.fx.effects에서 읽음 |
| assets/app.css | `--flow`·.hs-yohwa.flow(.calm)·.yohwa-pin.flow(.calm)·.flow-band·body.ahop::after |

## 3. 서버 요청·메모리
- 서버 요청 추가 0: 짝 표시는 gamedata(정적)와 이미 받는 지도 스냅샷만, 영역 효과는 이미 받는 world_hud_snapshot.domain만 씀.
- 메모리: 규칙 함수 JSON 몇 칸 + world_domain_fx 갈래 하나(연결당 무시할 만), 새 함수·새 표·새 예약 작업 0.

## 4. 정할 것
1. 짝 칩 색 하늘빛 `--twin`(시안) 그대로? (돌봄=금빛, 너울 흐름=청록과 겹치지 않게 고름)
2. 건넛누리 쪽(포갠 궁터·뿌리물 굽이)에도 빗금·「⇄ 본토 짝」 칩을 둘지(시안은 둠).
3. 14장 뒤 「흐름이 돎」 이름을 계속 보일지(시안), 아니면 백야처럼 아예 없앨지.
4. 흐름 엇갈림 칩·핀 테두리 점선(엇갈림 표시) 괜찮은지, 덧그림(물그늘·물결 띠)을 넣을지.
5. 막는 물품(ahop.md의 돌림물 차·물길 매듭)을 이번 「흐름 엇갈림」에도 둘지 — 시안에는 막기 안내를 넣지 않음.
