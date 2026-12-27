update public.world_patch_notes set body = body || $N$

## 12월 28일 업데이트
- [별채] 꾸미기에서 바닥 가구를 고르거나 놓을 수 없던 것을 고쳤습니다.$N$
 where note_id = '5.0.0' and position('## 12월 28일 업데이트' in body) = 0 and right(rtrim(body), 60) like '%다른 사람 시점(파란 창)으로 뜨던 것을 고쳤습니다.%';
update public.world_app_meta set value = '20261228010000' where key = 'db_version';
