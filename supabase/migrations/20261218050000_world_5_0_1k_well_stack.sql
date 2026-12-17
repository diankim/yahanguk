do $m$
declare d text;
  o1 text := $q$if jsonb_array_length(hand) >= (ru ->> 'slots')::int then raise exception '도구 칸 %개가 찼습니다. 버릴 도구를 고르세요.', ru ->> 'slots'; end if;$q$;
  n1 text := $q$if not hand ? k and (select count(distinct h) from jsonb_array_elements_text(hand) h) >= (ru ->> 'slots')::int then raise exception '도구 칸 %개가 찼습니다. 버릴 도구를 고르세요.', ru ->> 'slots'; end if;$q$;
  o2 text := $q$if jsonb_array_length(hand) >= (ru ->> 'slots')::int then raise exception '도구 칸이 찼습니다. 버릴 도구를 고르세요.'; end if;$q$;
  n2 text := $q$if not hand ? (p_arg ->> 'take') and (select count(distinct h) from jsonb_array_elements_text(hand) h) >= (ru ->> 'slots')::int then raise exception '도구 칸이 찼습니다. 버릴 도구를 고르세요.'; end if;$q$;
begin
  d := pg_get_functiondef('public.world_well_act_in(uuid, uuid, text, jsonb)'::regprocedure);
  if position(o1 in d) = 0 or position(o2 in d) = 0 then raise exception 'stack anchor'; end if;
  d := replace(replace(d, o1, n1), o2, n2);
  execute d;
end $m$;
