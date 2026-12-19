update public.world_patch_notes set body = body || E'\n- [별채] 내 모습과 별채 동무가 고른 여러 방(마당 포함)을 10분마다 오가게 할 수 있습니다. 별채 「방 쓰임」의 「여러 방 오가기」와 동무 칸의 「여러 방 오가기」에서 고르고, 방이 바뀔 때는 문 쪽으로 걸어 나가고 들어옵니다.'
 where note_id = '5.0.0' and position('[별채] 내 모습과 별채 동무가 고른 여러 방' in body) = 0;
update public.world_app_meta set value = '20261219234000' where key = 'db_version';
