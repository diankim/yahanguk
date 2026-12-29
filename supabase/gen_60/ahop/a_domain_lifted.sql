do $f$
declare src text; i int;
  pa text[] := array[
$a1$  if d ? 'lift_quest' and public.world_quest_gate_reached(p_uid, d ->> 'lift_quest') then return null; end if;
$a1$,
$a2$    if sk >= jsonb_array_length(sx) then return null; end if;
$a2$];
  pb text[] := array[
$b1$  if d ? 'lift_quest' and public.world_quest_gate_reached(p_uid, d ->> 'lift_quest') then
    return case when d ? 'lifted_name' then jsonb_build_object('name', d ->> 'lifted_name', 'kind', d -> 'kind', 'lifted', true, 'effects', '{}'::jsonb, 'territory', t) end;
  end if;
$b1$,
$b2$    if sk >= jsonb_array_length(sx) then
      return case when d ? 'lifted_name' then jsonb_build_object('name', d ->> 'lifted_name', 'kind', d -> 'kind', 'lifted', true, 'effects', '{}'::jsonb, 'territory', t) end;
    end if;
$b2$];
begin
  src := pg_get_functiondef('public.world_domain_fx(uuid)'::regprocedure);
  for i in 1 .. array_length(pa, 1) loop
    if (length(src) - length(replace(src, pa[i], ''))) / length(pa[i]) <> 1 then raise exception 'domain_fx lifted %', i; end if;
    src := replace(src, pa[i], pb[i]);
  end loop;
  execute src;
end $f$;

do $$ begin
  if position('lifted_name' in pg_get_functiondef('public.world_domain_fx(uuid)'::regprocedure)) = 0 then raise exception 'domain_fx lifted not patched'; end if;
end $$;
