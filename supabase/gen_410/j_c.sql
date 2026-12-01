select pg_temp.yh_fix('world_garden_act(text,integer,text,uuid,text)', array[
  $o$return jsonb_build_object('ok', true, 'content', '훠이! 까마귀가 날아갔습니다.');$o$,
  $n$return jsonb_build_object('ok', true, 'content', '훠이! 까마귀가 날아갔습니다.', 'view', public.world_garden_view(p_owner));$n$,
  $o$return jsonb_build_object('ok', true, 'content', msg, 'got', case when p_act = 'harvest' then got end, 'from_storage', fs);$o$,
  $n$return jsonb_build_object('ok', true, 'content', msg, 'got', case when p_act = 'harvest' then got end, 'from_storage', fs, 'view', public.world_garden_view(p_owner));$n$]);
