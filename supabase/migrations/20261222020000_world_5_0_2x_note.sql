update public.world_patch_notes set body = body || E'\n- [깊은 우물] 파수꾼이 수법을 풀기 전이라 쓰러지지 않을 때 때려도 타격 효과와 소리가 나오지 않던 것을 고쳤습니다.'
 where note_id = '5.0.0' and position('[깊은 우물] 파수꾼이 수법을 풀기 전이라' in body) = 0;
