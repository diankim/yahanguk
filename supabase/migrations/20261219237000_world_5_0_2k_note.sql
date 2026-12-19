update public.world_patch_notes set body = body || E'\n- [별채] 방 이름을 「2층 방1」·「2층 방2」로 바꾸고, 휴대폰에서도 방 단추가 한 줄에 들어가게 했습니다.'
 where note_id = '5.0.0' and position('[별채] 방 이름을 「2층 방1」' in body) = 0;
update public.world_patch_notes set body = body || E'\n- [별채] 두 칸 넓이 눕는 가구에서는 정인과 나란히 눕고, 가구 도안에서 눕기를 고르면 머리 방향도 고를 수 있습니다.'
 where note_id = '5.0.0' and position('[별채] 두 칸 넓이 눕는 가구' in body) = 0;
update public.world_app_meta set value = '20261219237000' where key = 'db_version';
