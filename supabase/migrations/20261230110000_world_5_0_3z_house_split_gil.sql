do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_housing_unshare(uuid,text)'::regprocedure);
  a := $a$  delete from public.world_housing_shared where home_id = p_home;
  if grew or ggrew then$a$;
  b := $b$  delete from public.world_housing_shared where home_id = p_home;
  if coalesce(floor(bd * coalesce((ru -> 'split' ->> 'gil')::numeric, 0.5)), 0) >= 1 then
    update public.world_characters set gil = gil + floor(bd * coalesce((ru -> 'split' ->> 'gil')::numeric, 0.5))::bigint, updated_at = now()
     where owner_id = case when bge then p_home else sh.mate_id end;
    insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details)
    values (case when bge then p_home else sh.mate_id end, 'house_split', floor(bd * coalesce((ru -> 'split' ->> 'gil')::numeric, 0.5))::bigint, false, jsonb_build_object('home', p_home, 'diff', bd));
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (case when bge then p_home else sh.mate_id end, 'housing_merge', '집 나눔 보전',
      '함께 넓힌 집을 반씩 나누고 남은 차이의 절반 ' || to_char(floor(bd * coalesce((ru -> 'split' ->> 'gil')::numeric, 0.5)), 'FM999,999,990') || '전을 받았습니다.', jsonb_build_object('home', p_home));
  end if;
  if grew or ggrew then$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'split gil'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_app_meta set value = '20261230110000' where key = 'db_version';
