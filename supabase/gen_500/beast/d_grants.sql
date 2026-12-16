do $g$ declare r record; begin
  for r in with f as (select p.proname, o.rolname owner, p.prosrc from pg_proc p join pg_roles o on o.oid = p.proowner where p.prosecdef and p.pronamespace = 'public'::regnamespace and p.prosrc like '%world_beast%'),
    c as (select distinct f.owner, m[1] callee from f, regexp_matches(f.prosrc, 'public\.(world_beast_[a-z_]+)\(', 'g') m)
    select c.owner, q.oid::regprocedure fn from c join pg_proc q on q.proname = c.callee and q.pronamespace = 'public'::regnamespace
    where c.owner <> 'postgres' and not has_function_privilege(c.owner, q.oid, 'execute')
  loop execute format('grant execute on function %s to %I', r.fn, r.owner); end loop;
end $g$;

select public.world_beast_move(now());
