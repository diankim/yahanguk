update public.world_patch_notes set body = body || $N$
- [별채] 바닥에 까는 가구 가운데 다리·바위처럼 솟은 부분에는 검은 테두리를 그대로 둡니다.$N$
 where note_id = '5.0.0' and position('다리·바위처럼 솟은 부분' in body) = 0 and right(rtrim(body), 200) like '%모두 적습니다.%';
update public.world_app_meta set value = '20261226120000' where key = 'db_version';
