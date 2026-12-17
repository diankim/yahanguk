do $m$
declare d text; o text; n text;
begin
  d := pg_get_functiondef('public.world_well_act_in(uuid,uuid,text,jsonb)'::regprocedure);
  o := $o$then raise exception '더 찾을 곳이 없습니다. 문을 부수세요.'; end if;
    per :=$o$;
  n := $o$then raise exception '더 찾을 곳이 없습니다. 문을 부수세요.'; end if;
    if p_arg ? 'spot' then
      if (p_arg ->> 'spot')::int not between 0 and (num ->> 'key_tries')::int - 1 or coalesce(w -> 'lock' -> 'spots', '[]'::jsonb) @> to_jsonb((p_arg ->> 'spot')::int) then raise exception '이미 뒤진 곳입니다.'; end if;
      w := jsonb_set(w, '{lock,spots}', coalesce(w -> 'lock' -> 'spots', '[]'::jsonb) || to_jsonb((p_arg ->> 'spot')::int));
    end if;
    per :=$o$;
  if position(o in d) = 0 then raise exception 'anchor key'; end if;
  execute replace(d, o, n);
end $m$;
