do $$ declare d text := pg_get_functiondef('public.world_status_effect_total'::regproc); a text := 'public.world_env_total(public.fn_owner_auth_uid(), p_effect_key)';
begin
  if position('case when yh_nf then 0 else public.world_env_total' in d) = 0 then
    if (length(d) - length(replace(d, a, ''))) / length(a) <> 1 then raise exception 'world_status_effect_total 모양이 예상과 다릅니다'; end if;
    execute replace(d, a, 'case when yh_nf then 0 else ' || a || ' end');
  end if;
end $$;
