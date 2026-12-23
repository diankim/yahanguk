# 눈맞이축제 정리 (12/31 끝난 뒤 — 사용자 결정 12/23 「기간 끝나면 정리, 안 쓰니까」)

남기는 것: 받은 보상(아기 눈사람 꼬동·방울 눈사슴 탈것 nm_bell_deer, world_pet_species·world_mount_catalog·world_owned_mounts·world_pet_sources 줄)과 패치노트. 다음 해에 다시 열면 이 줄을 그대로 씀.

1단계 화면(먼저 배포): assets/js/snowfest.js를 지우고 home.js(import·타일·setScene fest·k==='snowfest')·raid.js(snowfestBandRow)·scene.js(snowfest 장면·SEEDS)·changes.js(snowfest_hang)·sound.js 축제 곡 연결과 assets/audio 캐롤 파일을 걷어 냄, gamedata.js 재생성(snowfest 칸 빠짐), modulepreload 목록에서 뺌.
2단계 서버(화면 배포 뒤, 실행 전 사용자에게 SQL을 보이고 승인):
  drop function if exists public.world_snowfest_hang(...);  -- 인자는 그때 pg_proc에서 확인
  drop function if exists public.world_snowfest_view();
  drop function if exists public.world_snowfest_rules();   -- gamedata가 더 안 읽을 때
  drop table if exists public.world_snowfest_days;         -- 장식 단 기록(하루마다), 보상은 이미 지급됨
  drop function if exists public.world_scene_folks(jsonb, integer); -- 다른 곳이 안 부르는지 확인 뒤
  world_character_purge에 world_snowfest_days가 들어갔으면 그 줄도 뺌.
  delete from public.world_notifications where kind like 'snowfest%' and read_at is not null; -- 지난 알림(선택)
