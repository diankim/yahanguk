do $$ begin
if position('"state": 2' in pg_get_functiondef('public.world_kin_rules()'::regprocedure)) > 0 then
execute replace(pg_get_functiondef('public.world_kin_rules()'::regprocedure), '"state": 2', '"state": 1');
end if; end $$;
