update public.world_patch_notes set body = body || $N$
- [이야기] 대사 창에서 조사원 일행으로 돌아오는 장면이 다른 사람 시점(파란 창)으로 뜨던 것을 고쳤습니다.$N$
 where note_id = '5.0.0' and position('조사원 일행으로 돌아오는 장면이 다른 사람 시점' in body) = 0 and right(rtrim(body), 60) like '%조련사의 동무 피해를 조금 낮췄습니다.%';
do $$ begin if not exists (select 1 from public.world_patch_notes where note_id = '5.0.0' and position('조사원 일행으로 돌아오는 장면이 다른 사람 시점' in body) > 0) then raise exception 'note'; end if; end $$;
update public.world_app_meta set value = '20261227150000' where key = 'db_version';
