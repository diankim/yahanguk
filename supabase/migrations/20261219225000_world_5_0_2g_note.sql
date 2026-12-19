update public.world_patch_notes set body = body || E'\n- [탈것] 이동 화면과 마구간의 가진 탈것에 「외형」 단추를 더했습니다. 본토·건넛누리마다 그 땅 탈것 하나를 고르면 이동할 때 그 탈것 모습으로 보입니다. 속도·정원·운임은 실제로 탄 탈것 그대로입니다.\n- [연담] 연담 주문에서 제작법을 보러 갔다 돌아오면 보던 일지 탭·스크롤·연담 창이 그대로 돌아옵니다.'
 where note_id = '5.0.0' and position('[탈것] 이동 화면과 마구간의 가진 탈것에 「외형」' in body) = 0;
update public.world_app_meta set value = '20261219225000' where key = 'db_version';
