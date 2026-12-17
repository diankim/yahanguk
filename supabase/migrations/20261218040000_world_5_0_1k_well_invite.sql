do $m$
declare d text; a text := $q$from public.world_party_members pm where pm.party_id = pid and pm.owner_id <> uid and public.world_bijang_here(pm.owner_id, ru ->> 'region');$q$;
begin
  d := pg_get_functiondef('public.world_well_act(text, jsonb)'::regprocedure);
  if position(a in d) = 0 then raise exception 'invite anchor'; end if;
  d := replace(d, a, $q$from public.world_party_members pm where pm.party_id = pid and pm.owner_id <> uid and public.world_bijang_here(pm.owner_id, ru ->> 'region')
        and not exists (select 1 from public.world_bijang_members b join public.world_bijang_runs x on x.run_id = b.run_id
          where b.owner_id = pm.owner_id and x.kind = 'well' and x.status <> 'end' and coalesce(b.well ->> 'out', 'fallen') = 'fallen' and x.run_id <> rid);$q$);
  execute d;
end $m$;
