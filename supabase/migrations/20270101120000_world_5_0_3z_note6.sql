update public.world_patch_notes set body = body || E'\n- [현장 토벌] 현장 토벌·파티 토벌 화면에서 전투 기록을 두 번 눌러 끌면 글자가 골라지던 것을 막았습니다.' where note_id = '5.0.0' and body not like '%전투 기록을 두 번 눌러 끌면%';
