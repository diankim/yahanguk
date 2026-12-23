update public.world_patch_notes set body = body || E'\n\n## 12월 24일 업데이트\n- [축제] 「장식 달기」를 누르면 「화면을 그리다 문제가 생겼습니다」가 뜨며 장식이 달리지 않던 것을 고쳤습니다.'
 where note_id = '5.0.0' and position('## 12월 24일 업데이트' in body) = 0;
