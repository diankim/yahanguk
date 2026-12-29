# 아홉물굽이 곡조 시안 (12/29, 사용자 검토 전)

- 원본 조각: profile.js — sound.js와 같은 꼴(DKIT·DRUM·PROFILES 한 덩어리 `AHOP`). 넣을 때는 세 칸을 sound.js 표에 그대로 옮김.
- 결: 짝 구중 봉연(심연 abyss — B단조 56 피아노 탱고 애가)의 PROG.tango·RHY oblivion·ACC tango·bass tango를 그대로 두고, 남쪽 바다 결로 악기를 바꿈 — 피리(flute) 앞·샤나이(호라네와 결) 둘째, 하프가 탱고 반주, 칼림바 물방울(acc2 raindrop), 첼로 탱고 베이스, 낮은 합창 깔개, 종(tinkle)·관종(tubular) 징. A단조 58(전투 76).
- 북: 새 장단 `bera`(3+3+2, 탱고 아바네라 자리와 겹침)·전투 `b_bera`, 새 북 조각 없이 DKIT `bera` = tom·woodblock(prep §2-10 「있는 악기만으로 먼저」). B·A3 단락에서만 들어옴.
- ahop.md §3 시안(phryg·kandy 5음·calm)과 다른 점: 이번 지시대로 심연 탱고 결을 이어받음. 선법은 minor(이끎음 올림 V), kandy 5음은 안 씀.
- `mix`(물레터 — 가야금·3박)·`lit`(14장 뒤 — dorian·calm, 북 그대로)는 자리만, 이번 미리듣기는 기본(현장 1분 + 전투 30초)만 구움.
- 미리듣기: 저장소 뿌리에서 http.server를 띄우고, tools/bgm_preview/harness.js가 sound.js를 읽을 때 profile.js를 덧붙여 `Object.assign(DKIT, AHOP.DKIT); Object.assign(DRUM, AHOP.DRUM); Object.assign(PROFILES, AHOP.PROFILES)` 한 뒤 renderRegion('ahop', …) (lit은 빼고).
