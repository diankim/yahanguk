create or replace function public.world_act(p_fn text, p_args jsonb default '{}'::jsonb, p_hud boolean default false, p_field boolean default false, p_inv boolean default false, p_lean boolean default false)
returns jsonb language plpgsql security invoker set search_path = public, pg_temp as $$
declare a jsonb := coalesce(p_args, '{}'::jsonb); f record; best oid; bn int; parts text[]; i int; nm text; ty oid; sql text; res jsonb; me jsonb;
begin
  if p_fn !~ '^world_[a-z0-9_]+$' or p_fn = 'world_act' or jsonb_typeof(a) <> 'object' then raise exception 'world_act: bad call'; end if;
  for f in select p.oid, p.proargnames, p.proargtypes::oid[] t, p.pronargs, p.pronargdefaults, p.prorettype from pg_proc p
    where p.pronamespace = 'public'::regnamespace and p.proname = p_fn and p.prokind = 'f' and p.prorettype in ('jsonb'::regtype, 'void'::regtype) loop
    if not has_function_privilege(f.oid, 'execute') then continue; end if;
    if exists (select 1 from jsonb_object_keys(a) k where not k = any(coalesce(f.proargnames[1:f.pronargs], '{}'))) then continue; end if;
    if exists (select 1 from generate_series(1, f.pronargs - f.pronargdefaults) g where not coalesce(f.proargnames[g], '') = any(array(select jsonb_object_keys(a)))) then continue; end if;
    if best is null or f.pronargs < bn then best := f.oid; bn := f.pronargs; end if;
  end loop;
  if best is null then raise exception 'world_act: no function %', p_fn; end if;
  select p.proargnames, p.proargtypes::oid[] t, p.pronargs, p.prorettype into f from pg_proc p where p.oid = best;
  parts := '{}';
  for i in 1 .. f.pronargs loop
    nm := f.proargnames[i]; ty := f.t[i - 1];
    if a ? nm then parts := parts || format('%I => %s', nm, case when ty = 'jsonb'::regtype then format('$1 -> %L', nm) when ty = 'json'::regtype then format('($1 -> %L)::json', nm) else format('($1 ->> %L)::%s', nm, format_type(ty, null)) end); end if;
  end loop;
  sql := format(case when f.prorettype = 'void'::regtype then 'select public.%I(%s), null::jsonb' else 'select null, public.%I(%s)' end, p_fn, array_to_string(parts, ', '));
  execute 'select r2 from (' || sql || ') q(r1, r2)' into res using a;
  if p_hud or p_field or p_inv then
    begin me := public.world_me(p_hud, p_field, p_inv, p_lean); exception when others then me := null; end;
  end if;
  return jsonb_build_object('r', res, 'me', me);
end $$;
revoke all on function public.world_act(text, jsonb, boolean, boolean, boolean, boolean) from public, anon;
grant execute on function public.world_act(text, jsonb, boolean, boolean, boolean, boolean) to authenticated;
update public.world_app_meta set value = '20261230010000' where key = 'db_version';
