do $$
declare d text := pg_get_functiondef('public.world_well_hook(uuid,uuid,text,jsonb)'::regprocedure);
  o1 text := $a$jsonb_build_object('id', g, 'name', ru -> 'adds' ->> 'boss_name',$a$;
  n1 text := $a$jsonb_build_object('id', gs.i, 'name', ru -> 'adds' ->> 'boss_name',$a$;
  o2 text := $b$+ (ru -> 'adds' ->> 'n_extra')::int) g));$b$;
  n2 text := $b$+ (ru -> 'adds' ->> 'n_extra')::int) gs(i)));$b$;
begin
  if (length(d) - length(replace(d, o1, ''))) <> length(o1) or (length(d) - length(replace(d, o2, ''))) <> length(o2) then raise exception 'well_hook adds not found once'; end if;
  execute replace(replace(d, o1, n1), o2, n2);
end $$;

update public.world_patch_notes set body = body || E'\n- [깊은 우물] 20층 우두머리가 새끼를 불러내는 순간 싸움이 멈추던 것을 고쳤습니다.'
 where note_id = '5.0.0' and position('새끼를 불러내는 순간 싸움이 멈추던' in body) = 0 and position('## 12월 21일 업데이트' in body) > 0;

update public.world_app_meta set value = '20261221040000' where key = 'db_version';
