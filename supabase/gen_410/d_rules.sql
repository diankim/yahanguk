select pg_temp.yh_setjson('public.world_boss_rules()'::regprocedure, (
  select jsonb_object_agg(k, case when k in ('gwiheo', 'mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul') then v || '{"hard_min": 2}'::jsonb else v end)
  from jsonb_each(public.world_boss_rules()) e(k, v)));
