do $f$
declare src text; reps text[][] := array[
  array[$a$price int; val int := 0;$a$, $b$price int; q int; lft jsonb := '{}'::jsonb; val int := 0;$b$],
  array[$a$    val := val + price * (e.value)::text::int;
    top := greatest(top, price);
    n := n + (e.value)::text::int; kinds := kinds + 1;
    inv := case when (inv ->> e.key)::int - (e.value)::text::int <= 0 then inv - e.key else jsonb_set(inv, array[e.key], to_jsonb((inv ->> e.key)::int - (e.value)::text::int)) end;$a$,
  $b$    q := (e.value)::text::int;
    if val >= room * rate then q := 0; elsif coalesce(price, 0) > 0 then q := least(q, ceil((room * rate - val) / price)::int); end if;
    if q < (e.value)::text::int then lft := lft || jsonb_build_object(e.key, (e.value)::text::int - q); end if;
    if q > 0 then
    val := val + price * q;
    top := greatest(top, price);
    n := n + q; kinds := kinds + 1;
    inv := case when (inv ->> e.key)::int - q <= 0 then inv - e.key else jsonb_set(inv, array[e.key], to_jsonb((inv ->> e.key)::int - q)) end;
    end if;$b$],
  array[$a$'value', val, 'card'$a$, $b$'value', val, 'left', lft, 'card'$b$],
  array[$a$      || case when g < amt then ' · 오늘 쌓을 수 있는 몫에 닿았습니다.' else '' end);$a$,
  $b$      || case when g < amt or lft <> '{}'::jsonb then ' · 오늘 쌓을 수 있는 몫에 닿았습니다.' else '' end
      || case when lft <> '{}'::jsonb then ' 넘치는 ' || (select sum(value::int) from jsonb_each_text(lft)) || '개는 넘기지 않고 가방에 그대로 두었습니다.' else '' end);$b$]];
  i int;
begin
  src := pg_get_functiondef('public.world_realm_bond_donate(jsonb)'::regprocedure);
  for i in 1 .. array_length(reps, 1) loop
    if (length(src) - length(replace(src, reps[i][1], ''))) / length(reps[i][1]) <> 1 then raise exception 'realm donate %', i; end if;
    src := replace(src, reps[i][1], reps[i][2]);
  end loop;
  execute src;
end $f$;
do $$ begin if position('lft jsonb' in pg_get_functiondef('public.world_realm_bond_donate(jsonb)'::regprocedure)) = 0 then raise exception 'realm donate'; end if; end $$;
update public.world_app_meta set value = '20261229030000' where key = 'db_version';
