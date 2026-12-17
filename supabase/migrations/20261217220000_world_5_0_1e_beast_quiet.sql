do $$
declare d text;
begin
  select pg_get_functiondef('public.world_beast_act(text, jsonb)'::regprocedure) into d;
  if position('returning quiet into res' in d) = 0 then raise exception 'beast_quiet: 찾을 줄 없음'; end if;
  execute replace(d, 'returning quiet into res', 'returning to_jsonb(quiet) into res');
end $$;
