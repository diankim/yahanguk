# 6.0 엔딩 기념 칭호·물품 자리 (12/29, 사용자 검토 전 — 이름·그림은 대본 확정 뒤)

바탕: plan_60.md 맨 위 「엔딩 기념 칭호·물품(엔딩을 본 사람만, 거래 불가)」, prep_list §1-11, §2-12(두루마리 빼는 법 = 설정 칸·기본 올림, 12/29 「추천대로」).
본편 이름은 아직 없어 아래에서 `<본편>`으로 적는다(cat 「외전·<본편>」, 칭호 분류 「<본편>」 — 묵적록·명등기 틀).

## 1. 무엇을 주나 (자리만)

| 자리 | 키(가안) | 갈래 | 틀 | 비고 |
|---|---|---|---|---|
| 엔딩 칭호 | `ed60_walked` | 칭호(분류 「<본편>」, 등급 5 신품, 효과 없음) | 명등기 연작 마지막 편 mk_keep_* | rule null — 퀘스트 칭호(reward.title)로만 |
| 기념 가구 | `hf_ed60_<키>` | furniture 4단계, 거래 불가 | hf_mk_brushstand 틀(furniture.js에 그림 한 벌) | 그림은 대본 확정 뒤 |
| 기념 장신구 | `of_acc_ed60_<키>` | outfit, 거래 불가 | of_acc_mk_* 틀(tools/avatar_art tops_art.py ACC, 뽑기 목록 밖) | 그림·이름 대본 뒤 |
| (선택) 이름 색 | `ns:10xx` | world_name_styles | ns:1032 묵적 틀 | 줄지 말지 사용자 결정 — 기본안은 칭호+물품 둘 |

- 셋 모두 `tradeable false`. 가구는 world_shop_sellable이 거래 불가 가구를 막으므로 되팔기도 안 됨. 기부는 됨(시세 0이면 안 됨 — 기념품은 시세 800 그대로, mk_keep 틀).
- 다른 얻는 길 없음(상점·제작·떨굼·비고·무용담 교환에 넣지 않음). precheck 「얻는 곳」은 퀘스트 보상으로 셈.

## 2. 언제 주나 — 15장 마침

- 15장 마지막 장면(`hmq_15` 끝 장면) `world_quest_steps.reward`에 두 칸:
  - `"title": "ed60_walked"` → 이미 있는 `trg_world_quest_title`(world_quest_progress done_at, after insert or update)이 칭호·알림 title을 줌. 새 트리거·함수 0.
  - `"items": [{"id": "hf_ed60_<키>", "n": 1}, {"id": "of_acc_ed60_<키>", "n": 1}]` → world_quest_report 보상(world_reward_items — 가방 자리 확인, 장비 아닌 옷은 「옷장에」로).
- 보상이 가방에 안 들어가면 보고가 막힘(지금 규칙 그대로) — 기념품 둘이라 가방 2칸. 엔딩 대사 끝 안내 줄에 「가방 두 칸」은 쓰지 않음(다른 장과 같음).
- 퀘스트 다시하기(world_quest_replays)는 done_at을 다시 적지 않으므로 칭호·물품이 두 번 나가지 않음 — 다시하기 보상은 전만(§3.5c). 복제 DB에서 hmq_15 다시하기 끝까지 한 번 확인.
- 「엔딩을 본 사람」 = hmq_15 done_at 있음. 컷씬을 건너뛰어도 같음(컷씬은 화면 연출, 판정은 서버 done_at 하나).

## 3. 엔딩 두루마리 「이 세계를 걸은 조사원들」 — 이름 올리지 않기

- 결정(§2-12 추천): 설정 › 계정에 「엔딩 두루마리에 이름 올리지 않기」 칸, **기본 올림**. 배포 전 공지로 알림(notice_60.md와 함께).
- 저장 자리(가안 — 새 표·새 열 없이): `world_tutorial_state.flags`의 키 `scroll_off`(true면 뺌). 캐릭터마다 이미 있는 줄·캐릭터 정리 대상이라 정리 목록을 안 고침, world_characters 열 권한 문제도 없음.
  - 쓰기 RPC 하나 `world_ending_scroll_set(p_off boolean)`(fn_owner_field 주인, world_seal_guard 안 씀 — 설정이라 봉인 중에도 됨).
  - 읽기는 설정 창이 이미 부르는 world_tutorial_snapshot에 `scroll_off` 한 칸을 실음(요청 추가 없음).
- 두루마리 명단 `world_ending_scroll()`(엔딩 컷씬 끝에서 한 번만 부름 — 접속 동안 캐시):
  - 넣는 사람: 캐릭터가 있는 계정 전부(엔딩을 봤는지와 무관 — 「이 세계를 걸은」), 정렬은 캐릭터 만든 순.
  - 빼는 사람: scroll_off true · world_staff_hidden(uid) · 제재 ban 중 · (가안) 운영진. 이름이 nameless(묵적록 이름 잃음)여도 원래 이름으로 올림 — 사용자 확인 필요.
  - 돌려주는 것: 이름 목록만(레벨·직업·세력은 안 보냄). 인원 100명 안팎이라 한 번에 보냄.
- 화면 자리: settings.js 계정 칸 체크 한 줄(문구 rules.js에 `ENDING_SCROLL.off`·`tip`), 컷씬 끝 두루마리는 cutscene.js 새 장면(대본 확정 뒤).

## 4. 메모리 영향
- 새 함수 둘(scroll_set·scroll), 작은 plpgsql. 새 표·트리거 0. 엔딩 명단은 엔딩 때 한 번이라 요청 수 영향 거의 없음.

## 5. 정할 것
1. 기념품 갈래: 가구 하나 + 장신구 하나(기본안) / 이름 색까지.
2. 두루마리에 넣는 사람: 캐릭터 있는 모두(기본안) / 15장을 마친 사람만.
3. 이름 잃음(nameless) 상태 조사원의 두루마리 표기.
4. 운영진 캐릭터를 두루마리에 넣을지.
