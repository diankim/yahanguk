update public.world_patch_notes set body = body || E'\n\n## 12월 22일 업데이트\n- [큰 짐승 쉼터] 휴대폰에서 동무 맡기기를 누른 뒤 동무를 고를 수 없던 것을 고쳤습니다.'
 where note_id = '5.0.0' and position('## 12월 22일 업데이트' in body) = 0;

update public.world_app_meta set value = '20261222010000' where key = 'db_version';
