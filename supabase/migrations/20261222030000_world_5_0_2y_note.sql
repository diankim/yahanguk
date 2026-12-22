update public.world_patch_notes set body = body || E'\n- [화면] 휴대폰에서 설명은 꾹 눌러야 뜨고, 짧게 누르면 원래 동작을 하도록 바꿨습니다. 「?」는 짧게 눌러도 설명이 뜹니다.'
 where note_id = '5.0.0' and position('[화면] 휴대폰에서 설명은 꾹 눌러야' in body) = 0;
