update public.world_patch_notes set body = body || E'\n- [화면] 휴대폰에서 가방 물품 줄을 꾹 누르면 물품 설명이 뜨도록 했습니다.'
 where note_id = '5.0.0' and position('[화면] 휴대폰에서 가방 물품 줄을 꾹' in body) = 0;
