update public.world_patch_notes set body = body || E'\n- [화면] 휴대폰에서 깊은 우물처럼 화면이 계속 바뀌는 곳에서는 꾹 눌러도 설명이 뜨지 않던 것을 고쳤습니다.'
 where note_id = '5.0.0' and position('화면이 계속 바뀌는 곳에서는 꾹 눌러도' in body) = 0;
