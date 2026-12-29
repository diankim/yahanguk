do $d$
declare r record; m bigint;
begin
  for r in select s.oid::regclass seq, c.oid::regclass tbl, a.attname col
             from pg_class s join pg_depend d on d.objid = s.oid and d.classid = 'pg_class'::regclass and d.refclassid = 'pg_class'::regclass
             join pg_class c on c.oid = d.refobjid join pg_attribute a on a.attrelid = c.oid and a.attnum = d.refobjsubid
            where s.relkind = 'S' and c.relnamespace = 'public'::regnamespace loop
    execute format('select max(%I) from %s', r.col, r.tbl) into m;
    if m is not null then perform setval(r.seq, greatest(m, (select last_value from pg_sequences where format('%I.%I', schemaname, sequencename)::regclass = r.seq))); end if;
  end loop;
end $d$;
