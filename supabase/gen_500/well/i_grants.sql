do $g$ declare r record; begin
  for r in select p.oid::regprocedure fn from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'world\_well\_%' loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    execute format('grant execute on function %s to service_role', r.fn);
  end loop;
  grant execute on function public.world_well_view(uuid) to authenticated;
  grant execute on function public.world_well_act(text, jsonb) to authenticated;
  for r in with f as (select p.proname, o.rolname owner, p.prosrc from pg_proc p join pg_roles o on o.oid = p.proowner where p.prosecdef and p.pronamespace = 'public'::regnamespace and p.prosrc like '%world_well%'),
    c as (select distinct f.owner, m[1] callee from f, regexp_matches(f.prosrc, 'public\.(world_well_[a-z_]+)\(', 'g') m)
    select c.owner, q.oid::regprocedure fn from c join pg_proc q on q.proname = c.callee and q.pronamespace = 'public'::regnamespace
    where c.owner <> 'postgres' and not has_function_privilege(c.owner, q.oid, 'execute')
  loop execute format('grant execute on function %s to %I', r.fn, r.owner); end loop;
end $g$;
