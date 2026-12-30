# house60b — 6.0 가구 다시 그리기 · 가구 거르기 고침 (12/30 밤, 사용자 검토 전)

앞 시안(house60, 95점)을 「총체적 난국 · 개밤티」 판정에 따라 통째로 갈았습니다. 그림 확인은 아래 그림 파일부터 보시면 됩니다.

## 그림 (세션 작업 공간 — 아침에 바로 열어 볼 것)
- /tmp/claude-0/s/784368830391/scratchpad/r60c/house60b_compare.png — 새 가구 첫 10점(금테) ↔ 좋아하신 5.0 거실·건넛누리 가구 10점, 같은 배율(4배)로 나란히
- /tmp/claude-0/s/784368830391/scratchpad/r60c/house60b_grid.png — 바닥 가구 60점 전체(3배)
- /tmp/claude-0/s/784368830391/scratchpad/r60c/house60b_rooms.png — 방 네 칸(거실·침실·서재·차 마시는 방과 동무 자리)에 새 가구·벽걸이·벽지·바닥재를 실제로 놓은 모습
- /tmp/claude-0/s/784368830391/scratchpad/r60c/house60b_craft_pc_open.png · house60b_craft_pc_rug.png — PC 제작 거르기(가구 종류 줄, 깔개·벽걸이를 고른 상태와 결과 카드)
- /tmp/claude-0/s/784368830391/scratchpad/r60c/house60b_craft_mob_open.png · house60b_craft_mob_rug.png — 휴대폰(iPhone 13) 같은 화면

## ① 한 일
### (1) 가구 다시 그림 — 82점
- 바닥 60 · 벽걸이 12 · 벽지 5 · 바닥재 5. 앞 시안의 코끼리 받침·줄무늬 털깔개 같은 민예품 위주 물건은 모두 뺐습니다.
- 찾아본 것(웹 검색 두 번): 2025~2026 실내 유행(등나무·자포니카(Japandi)·와비사비·조각 같은 스탠드·리넨/황마 질감 — IKEA 트렌드, Ideal Home·Homes & Gardens·Livingetc 등)과 FF14 황금의 유산(7.0~7.1) 새 가구 목록(destructoid·siliconera·consolegameswiki). FF14에서는 쓰임(벽 선반·갤러리 벽·식물 걸이·소파 모듈)만 빌리고 모양은 빌리지 않았습니다.
- 결: 실제 집에 놓는 물건(등나무 팔걸이 의자·리넨 모듈 소파·한지 스탠드·몬스테라·팜파스 화병·트래버틴 탁자·유리문 진열장·둥근/아치 거울·갤러리 벽·마크라메·벽 선반 등)을 동양 다크 판타지 색(먹·놋·쪽·테라코타·세이지)으로 옮기고, 건넛누리·6.0 스리랑카 결은 티크 데이베드·놋 기름 등잔대·파초·계피/야자 섬유 깔개·「일곱 나그네」 그림처럼 몇 점에만 넣었습니다.
- 그림 품질: 좋아하신 living_furn(lv_*)·hw_* 가구와 같은 상자 짜임·차분한 색표를 따랐고, 둥근 몸체는 새 도우미 lathe(층층 타원, 반화소 줄무늬 없이 정수 화소로)로 그렸습니다. 첫 10점을 그려 위 비교판으로 견준 뒤 나머지를 채웠고, 격자·방 그림을 보며 버섯 같던 탁자·치즈판 같던 라운지 의자·부러진 아치 스탠드는 버리고 다시 그렸습니다.
- 벽지·바닥재에 무늬 둘을 새로 더함(patterns.js): 벽 징두리 판벽 wainscot, 엇갈린 돌판 바닥 stagger.

### (2) 6.0 재료 가구는 6.0 땅에서만 떨어지게
- world_furniture_sources에 열 하나 `domains text[]`(비면 어디서나). 생성기가 재료에 6.0 재료(data_60.ITEMS)가 들면 `['ahop','isle']`(아홉물굽이·쌍둥이섬)을 채움 — 서버 보스(raid_world)는 늘 비움.
- 함수 둘을 pg_temp.yh_fix_all로 고침(인자 그대로, 주인 fn_owner_field 그대로):
  - world_housing_event_trg 첫머리: `set_config('yh.furn_region', 기록 payload의 region_id, true)`
  - world_housing_roll 고르는 줄: `and (domains is null or (그 지역의 territory_id) = any(domains))`
- 지금 이 제한이 걸리는 가구: 파초 화분·무쇠 장작 난로·빛바랜 꽃무늬 깔개(우두머리 토벌·원정) 셋. 물레터 장 넷은 6.0 상점이라 원래 6.0 땅.

### (3) 가구 거르기 고침 (커밋 36565450, 「5.0 이식 가능」)
- 가방 「가구」 분류와 그 종류 칩, 창고 창의 가구 종류 칩을 되돌림 → 가구는 「기타」에 그대로.
- 곳간 창 안 「종류」 줄(housing.js)은 그대로 둠.
- 제작 거르기 「가구 종류」 줄(바닥 가구·깔개·벽걸이·벽지·바닥재·마당, 수 표시)을 「가구」를 켜지 않아도 늘 보이고 따로 고르게 함 — 가구 종류만 골라도 그 가구만 나오고, 다른 「만드는 것」 칩과 함께 고르면 합쳐 보임(bag.js kindPass 한 곳). 요약 줄·켠 수·「거르기 모두 풀기」에도 듦. 쓰는 것은 rules.js FURN_KINDS·furnKindOf(물품 equipment_traits.kind·yard)뿐이라 6.0 데이터 없이 5.0에 그대로 옮길 수 있음(5.0 운영 판에서도 가구 350·종류별 수가 나오는 것을 화면에서 확인).

## ② 어떻게 만들었나
- 그림: assets/js/housing/furn60.js(F60_FUR 60·F60_WALL 12·F60_PAPER 5·F60_GROUND 5, 도우미 tone·legs4·lathe·disc·leaf·tuft·books·ring·slatsX/Y·pillow·circ·arch·frameR), assets/js/housing/patterns.js(WALL_PAT.wainscot·FLOOR_PAT.stagger). index.html modulepreload는 앞 커밋에 이미 있음.
- 미리보기: tools/yard_art/furn60_preview.html(?part=grid / ?part=rooms — 방 네 칸 배치 고정), tools/yard_art/furn_pick.html(새 비교 도구 — ?rows=제목=*새키,옛키|… &z=배율).
- 생성기: supabase/gen_60/furn60/data.py(FUR·WALL·PAPER·GROUND 표 교체, DOMAINS_60, PROPOSE_SRC에 ultimate), gen.py(domains 열·옛 f6_ 줄 정리·두 함수 고치기) → supabase/gen_60/out/n_furn60.sql·n_furn60_propose.json(out/은 gitignore라 커밋 안 됨, gen.py로 다시 뽑음).
- 새 함수 0 · 새 표 0 · 열 1 · 고친 plpgsql 2(각 한 줄). 연결 메모리: 함수 본문이 수십 바이트 늘 뿐이라 사실상 0. 굴림마다 world_map_regions 기본 키 한 번 읽기가 더해짐(가구 굴림은 토벌·원정 기록마다 한 번, 별채 있는 사람만). 정적 물품 목록 catalog.json은 가구 82점 몫만큼 늘어남(앞 시안 95점보다 조금 작음).

## ③ 시험
- `python3 gen.py` → 가구 82·제작법 80·상점 58줄·떨굼 63줄·제안 2(해먹·일곱 나그네), 오류 없음. 분야: 목공 24·직조 21·단조 12·연금 10·법구 공예 8·봉인 공예 2·가죽 공예 2·요리 1.
- 복제 DB yh60_house60b(yh60_all 복사)에 `psql -1 -v ON_ERROR_STOP=1 -f n_furn60.sql` 통과(제작법 값 UPDATE 80·출처 63·상점 58·끝 검사 통과, 두 함수 주인 fn_owner_field 그대로, 값 0(제안 둘)~968전(낮은 침대)).
- 땅 제한 굴림(트랜잭션 안, 되돌림): drop_guardian 400번씩 — 본토 hq_yard 6.0 가구 0/400, 아홉물굽이 ah_root 9/400.
- node --check(furn60.js·patterns.js·bag.js·services.js) 통과. precheck.py: 1건 — version.json db_version이 마지막 마이그레이션보다 앞선다는 것(이 작업과 무관한 keep/6.0 상태).
- 화면: 로컬 서버(8771) + 시험 계정으로 가방 › 제작 열어 「가구 종류」 줄 → 깔개·벽걸이 골라 결과 카드 확인(PC 1440·iPhone 13), RPC 오류·페이지 오류 0. 가방 소지품 칸에서 「가구」 분류가 사라진 것은 코드로만 확인(그림 없음).

## ④ 못 한 것·위험
1. 그림 몇 점은 더 다듬을 여지: 파초 잎이 덩어리져 보임, 달걀 의자 받침, 동무 밥그릇이 작음, 정원 비스트로 의자 등받이.
2. `yh.furn_region`은 트랜잭션 끝까지 남음 — 같은 트랜잭션에서 지역 없는 굴림이 뒤따르면 앞 지역을 볼 수 있음. 지금 그런 길은 서버 보스(raid_world, domains 비움)뿐이라 영향 없음.
3. 제안 둘은 엔진에 아직 안 이음: 섬 패 교환 해먹(f6_y_hammock)·무용담 교환 「일곱 나그네」 그림(f6_w_seven) — n_furn60_propose.json에만.
4. 6.0 묶음(bundle60)에 n_furn60.sql을 넣는 순서는 아직 안 정함(gen_60 안 어느 묶음 스크립트도 아직 n_furn60을 부르지 않음).
5. 가구 이름·값·레벨·확률은 모두 가안.
6. 복제 DB yh60_house60b는 남겨 둠(지워도 됨).

## ⑤ 정해 주실 것
1. 그림 판정 — 위 비교판·방 그림을 보시고 결이 맞는지. (추천: 방 그림 기준으로 보시고, 빼고 싶은 것만 키로 알려 주시면 그 자리를 채움)
2. 창고 창 가구 종류 칩도 되돌렸는데 괜찮은지 — 「장비함 기타에 처박아도 된다」를 창고에도 적용한 것. (추천: 이대로. 곳간 창 「종류」 줄은 남김)
3. 땅 제한을 6.0 상점 가구에도 걸지 / 우두머리 토벌·원정 셋만으로 둘지. (추천: 셋만 — 상점은 원래 6.0 땅)
4. 해먹·일곱 나그네 그림을 섬 교환·무용담 교환에 붙일지(엔진에 줄 하나씩). (추천: 붙임 — 「일곱 명의 여행자 액자」는 사용자 요청)
5. 「5.0 이식 가능」 커밋(36565450)을 5.0 배포 묶음에 먼저 옮길지. (추천: 옮김 — 6.0 데이터와 무관)

## 가구 표 (이름·값은 가안)
| 키 | 이름 | 갈래 | 얻는 곳 | 분야 | Lv | 재료 |
|---|---|---|---|---|---|---|
| f6_spindle_chair | 살 등받이 원목 의자 | 좌석·탁자 | 본토 상점 | 목공 | 1 | wood 4, resin 1 |
| f6_knit_pouf | 뜨개 둥근 앉은방석 | 좌석·탁자 | 본토 상점 | 직조 | 1 | silk 2, river_reed 3 |
| f6_floor_cushions | 쪽빛 홀치기 방석 더미 | 좌석·탁자 | 본토 상점 | 직조 | 1 | silk 3, herb 1 |
| f6_round_side | 세 다리 둥근 곁탁자 | 좌석·탁자 | 본토 상점 | 목공 | 1 | wood 3, lacquer 1 |
| f6_paper_floorlamp | 둥근 한지 스탠드 | 조명 | 본토 상점 | 봉인 공예 | 1 | seal_paper 3, wood 2 |
| f6_iron_lantern | 철 테 바닥 등롱 | 조명 | 본토 상점 | 단조 | 1 | ore 4, resin 1 |
| f6_snake_plant | 칼잎 바구니 화분 | 화분 | 본토 상점 | 직조 | 1 | river_reed 3, herb 3 |
| f6_baskets | 엮은 수납 바구니 셋 | 수납 | 본토 상점 | 직조 | 1 | river_reed 6 |
| f6_ladder_shelf | 기대 세운 사다리 선반 | 수납 | 본토 상점 | 목공 | 1 | wood 4, silk 1 |
| f6_pet_bed | 둥근 털 동무 침대 | 동무 가구 | 본토 상점 | 가죽 공예 | 1 | silk 2, river_reed 2 |
| f6_pet_bowls | 도자기 동무 그릇 한 쌍 | 동무 가구 | 본토 상점 | 법구 공예 | 1 | ore 2, wood 1 |
| f6_pet_yarn | 털실 공 바구니 | 동무 가구 | 본토 상점 | 직조 | 1 | river_reed 2, silk 2 |
| f6_s_dried_vase | 마른 꽃 작은 화병 | 소품 | 본토 상점 | 법구 공예 | 1 | ore 2, herb 2 |
| f6_s_succulent | 다육 작은 화분 셋 | 소품 | 본토 상점 | 연금 | 1 | ore 2, herb 3 |
| f6_s_jar_candle | 유리 단지 향초 | 소품 | 본토 상점 | 연금 | 1 | resin 2, herb 1, ore 1 |
| f6_s_fruit | 과일 담은 나무 그릇 | 소품 | 본토 상점 | 요리 | 1 | wood 2, herb 3 |
| f6_s_book_candle | 책 더미와 놋 촛대 | 소품 | 본토 상점 | 직조 | 1 | seal_paper 3, resin 1, ore 1 |
| f6_r_jute | 둥근 황마 깔개 | 깔개 | 본토 상점 | 직조 | 1 | river_reed 7 |
| f6_r_runner | 술 달린 줄무늬 긴 깔개 | 깔개 | 본토 상점 | 직조 | 1 | silk 3, river_reed 2 |
| f6_rattan_arm | 등나무 팔걸이 의자 | 좌석·탁자 | 토벌 드롭 | 직조 | 8 | river_reed 5, lumber 1, silk 1 |
| f6_linen_sofa | 리넨 모듈 소파 | 좌석·탁자 | 토벌 드롭 | 직조 | 8 | silk 5, lumber 2 |
| f6_sofa_corner | 리넨 소파 모서리 | 좌석·탁자 | 토벌 드롭 | 직조 | 8 | silk 3, lumber 1 |
| f6_bench_cushion | 방석 얹은 긴 걸상 | 좌석·탁자 | 토벌 드롭 | 목공 | 8 | lumber 3, silk 2 |
| f6_round_coffee | 둥근 원목 낮은 탁자 | 좌석·탁자 | 토벌 드롭 | 목공 | 8 | lumber 4, lacquer 1 |
| f6_console | 좁은 원목 콘솔 | 수납 | 토벌 드롭 | 목공 | 8 | lumber 4, river_reed 1 |
| f6_nest_tables | 겹쳐 놓는 탁자 한 벌 | 좌석·탁자 | 토벌 드롭 | 단조 | 8 | iron_ingot 2, lumber 2 |
| f6_desk | 서랍 달린 원목 책상 | 좌석·탁자 | 토벌 드롭 | 목공 | 8 | lumber 4, fine_paper 1 |
| f6_open_shelf | 원목 트인 책장 | 수납 | 토벌 드롭 | 목공 | 8 | lumber 5, fine_paper 1 |
| f6_drum_floorlamp | 천 갓 놋 스탠드 | 조명 | 토벌 드롭 | 단조 | 8 | iron_ingot 2, silk 2 |
| f6_monstera | 구멍잎 화분 | 화분 | 토벌 드롭 | 연금 | 8 | herb 5, ore 2 |
| f6_olive_tree | 올리브 나무 화분 | 화분 | 토벌 드롭 | 연금 | 8 | herb 4, lumber 1, ore 2 |
| f6_pampas_vase | 마른 억새 큰 화병 | 화분 | 토벌 드롭 | 법구 공예 | 8 | ore 3, river_reed 3 |
| f6_plant_stand | 층층 화분대와 덩굴 | 화분 | 토벌 드롭 | 목공 | 8 | lumber 3, herb 3 |
| f6_s_ceramics | 흙빛 도자 한 쌍 | 소품 | 토벌 드롭 | 법구 공예 | 8 | ore 3, lacquer 1 |
| f6_s_teapot | 무쇠 주전자와 찻잔 | 소품 | 토벌 드롭 | 단조 | 8 | iron_ingot 1, ore 2, lumber 1 |
| f6_r_berber | 마름모 줄 흰 깔개 | 깔개 | 토벌 드롭 | 직조 | 8 | silk 4, spirit_thread 1 |
| f6_r_check | 세이지 바둑 무늬 깔개 | 깔개 | 토벌 드롭 | 직조 | 8 | silk 4, herb 2 |
| f6_r_sheepskin | 양털 깔개 | 깔개 | 토벌 드롭 | 가죽 공예 | 8 | silk 3, resin 1 |
| f6_cane_screen | 등나무 접이 가리개 | 칸막이 | 토벌 드롭 | 직조 | 8 | river_reed 6, lumber 2 |
| f6_easel | 그림 얹은 이젤 | 장식 | 토벌 드롭 | 목공 | 8 | lumber 3, fine_paper 2 |
| f6_floor_mirror | 원목 테 기대 큰 거울 | 장식 | 토벌 드롭 | 목공 | 8 | lumber 3, mirror_shard 1 |
| f6_pet_tower | 원목 동무 오름 탑 | 동무 가구 | 토벌 드롭 | 목공 | 8 | lumber 3, river_reed 2, silk 1 |
| f6_y_bistro | 철제 둥근 마당 탁자 한 벌 | 좌석·탁자 | 토벌 드롭 | 단조 | 8 | iron_ingot 3, silk 1 |
| f6_y_big_pot | 테라코타 큰 항아리 화분 | 화분 | 토벌 드롭 | 법구 공예 | 8 | ore 5, herb 2 |
| f6_egg_chair | 매단 등나무 둥지 의자 | 좌석·탁자 | 우두머리 토벌·원정 | 직조 | 15 | reinforced_lumber 1, river_reed 6, iron_ingot 2 |
| f6_low_bed | 낮은 원목 침대 | 침구 | 우두머리 토벌·원정 | 목공 | 15 | reinforced_lumber 2, silk 4 |
| f6_trav_coffee | 돌 낮은 차탁 | 좌석·탁자 | 우두머리 토벌·원정 | 단조 | 15 | ore 8, lacquer 1 |
| f6_cane_sideboard | 등나무 문 낮은 장 | 수납 | 우두머리 토벌·원정 | 목공 | 15 | reinforced_lumber 1, river_reed 4, lacquer 2 |
| f6_clothes_rack | 옷 걸린 원목 행거 | 수납 | 우두머리 토벌·원정 | 직조 | 15 | lumber 3, silk 4, spirit_thread 1 |
| f6_rattan_floorlamp | 등나무 갓 큰 스탠드 | 조명 | 우두머리 토벌·원정 | 직조 | 15 | river_reed 6, iron_ingot 2 |
| f6_shelf_divider | 화분 얹은 칸막이 선반 | 칸막이 | 우두머리 토벌·원정 | 목공 | 15 | reinforced_lumber 2, herb 3 |
| f6_y_hammock | 받침대 해먹 | 침구 | 쌍둥이섬 징표 교환 | — | 55 | — |
| f6_teak_daybed | 티크 낮은 데이베드 | 침구 | 물레터 장(6.0 상점) | 목공 | 57 | coconut_fiber 3, twin_palace_tile 1, lumber 3 |
| f6_glass_cabinet | 유리문 그릇 진열장 | 수납 | 물레터 장(6.0 상점) | 목공 | 60 | still_water_shard 2, lumber 3, mirror_shard 1 |
| f6_brass_oil_lamp | 층층 놋 기름 등잔대 | 조명 | 물레터 장(6.0 상점) | 단조 | 58 | twin_palace_tile 2, iron_ingot 2 |
| f6_fish_bowl | 원목 받침 둥근 어항 | 어항 | 물레터 장(6.0 상점) | 법구 공예 | 59 | forkwater_stone 2, still_water_shard 1, lumber 2 |
| f6_banana_plant | 파초 화분 | 화분 | 우두머리 토벌·원정 (6.0 땅만) | 연금 | 59 | root_moss 3, ore 3 |
| f6_wood_stove | 무쇠 장작 난로 | 조명 | 우두머리 토벌·원정 (6.0 땅만) | 단조 | 56 | cold_ore_crumb 3, iron_ingot 2 |
| f6_r_faded | 빛바랜 꽃무늬 깔개 | 깔개 | 우두머리 토벌·원정 (6.0 땅만) | 직조 | 57 | fd_hw_true_cinnamon 1, coconut_fiber 2, silk 3 |
| f6_s_music_box | 태엽 소리 상자 | 악기 | 서버 보스(땅 제한 없음 — 6.0 재료) | 법구 공예 | 58 | twin_palace_tile 1, spirit_thread 2, reinforced_lumber 1 |
| f6_w_shelf | 화분 얹은 벽 선반 | 수납 | 본토 상점 | 목공 | 1 | wood 3, ore 1 |
| f6_w_macrame | 매듭 짠 무명 벽걸이 | 장식 | 본토 상점 | 직조 | 1 | silk 2, wood 1 |
| f6_w_plates | 벽에 건 접시 셋 | 장식 | 본토 상점 | 법구 공예 | 1 | ore 3, herb 1 |
| f6_w_clock | 원목 둥근 벽시계 | 장식 | 본토 상점 | 목공 | 1 | wood 2, ore 2 |
| f6_w_hanging_plant | 벽에 건 덩굴 화분 | 장식 | 본토 상점 | 연금 | 1 | herb 3, ore 1 |
| f6_w_fabric | 나뭇잎 그린 천 포스터 | 족자 | 본토 상점 | 직조 | 1 | silk 2, wood 2 |
| f6_w_round_mirror | 원목 테 둥근 거울 | 장식 | 토벌 드롭 | 목공 | 8 | lumber 2, mirror_shard 1 |
| f6_w_gallery | 세 폭 그림 액자 모음 | 액자 | 토벌 드롭 | 봉인 공예 | 8 | lumber 2, fine_paper 2 |
| f6_w_sconce | 놋 갓 벽등 | 조명 | 토벌 드롭 | 단조 | 8 | iron_ingot 1, resin 1 |
| f6_w_curtain_window | 리넨 커튼 드리운 창 | 창문 | 토벌 드롭 | 직조 | 8 | lumber 2, silk 3 |
| f6_w_arch_mirror | 놋테 아치 거울 | 장식 | 우두머리 토벌·원정 | 단조 | 15 | iron_ingot 2, mirror_shard 1 |
| f6_w_seven | 일곱 나그네 그림 | 액자 | 새 무용담 교환 판 벽걸이 액자 | — | 60 | — |
| f6_p_limewash | 석회 바른 따뜻한 벽 | 벽지 | 본토 상점 | 연금 | 1 | herb 2, ore 2 |
| f6_p_wainscot | 세이지 징두리 벽 | 벽지 | 토벌 드롭 | 목공 | 8 | lumber 2, herb 2 |
| f6_p_terra | 테라코타 석회벽 | 벽지 | 토벌 드롭 | 연금 | 8 | ore 3, herb 2 |
| f6_p_ink | 짙은 먹빛 벽 | 벽지 | 우두머리 토벌·원정 | 연금 | 15 | ore 3, spirit_dust 1 |
| f6_p_walnut | 호두빛 징두리 벽 | 벽지 | 우두머리 토벌·원정 | 목공 | 15 | lumber 3, lacquer 1 |
| f6_g_terracotta | 테라코타 타일 | 바닥재 | 본토 상점 | 연금 | 1 | ore 3, herb 1 |
| f6_g_oak_plank | 꿀빛 오크 널마루 | 바닥재 | 토벌 드롭 | 목공 | 8 | lumber 4, resin 1 |
| f6_g_walnut | 짙은 호두 널마루 | 바닥재 | 토벌 드롭 | 목공 | 8 | lumber 4, lacquer 1 |
| f6_g_checker | 흙빛 바둑 타일 | 바닥재 | 토벌 드롭 | 단조 | 8 | ore 4, spirit_dust 1 |
| f6_g_travertine | 트래버틴 돌 바닥 | 바닥재 | 우두머리 토벌·원정 | 단조 | 15 | ore 6, resin 1 |
