update public.world_patch_notes set body = body || E'\n\n## 12월 20일 업데이트\n- [채팅] PC에서 파티 채팅을 보고 있으면 싸움이 시작돼도 전투 기록 탭으로 넘어가지 않습니다.\n- [별채] 백년지기도 고른 여러 방을 10분마다 오가게 할 수 있습니다.'
 where note_id = '5.0.0' and position('## 12월 20일 업데이트' in body) = 0;
update public.world_app_meta set value = '20261220001000' where key = 'db_version';
