do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_storage_rules()'::regprocedure);
  if position($a$'base', 90, 'step', 4,$a$ in d) = 0 then raise exception 'world_storage_rules shape changed'; end if;
  d := replace(d, $a$'base', 90, 'step', 4,$a$, $a$'base', 90, 'max', 250, 'step', 4,$a$);
  execute d;
  d := pg_get_functiondef('public.world_storage_capacity(uuid)'::regprocedure);
  if position($a$'total', (r.j ->> 'base')::int + b.v + st.v + ar.v + fa.v + sv.v + jb.v + rg.v,$a$ in d) = 0 then raise exception 'world_storage_capacity shape changed'; end if;
  d := replace(d, $a$'total', (r.j ->> 'base')::int + b.v + st.v + ar.v + fa.v + sv.v + jb.v + rg.v,$a$,
                  $a$'total', least(coalesce((r.j ->> 'max')::int, 100000), (r.j ->> 'base')::int + b.v + st.v + ar.v + fa.v + sv.v + jb.v + rg.v),$a$);
  execute d;
end $m$;

create or replace function public.world_bag_rules()
 returns jsonb language sql immutable set search_path to 'pg_catalog', 'public'
as $$ select '{"max": 150}'::jsonb $$;

create or replace function public.world_bag_cap()
 returns trigger language plpgsql set search_path to 'pg_catalog', 'public'
as $$
declare cap int := (public.world_bag_rules() ->> 'max')::int;
begin
  if new.bag_capacity > old.bag_capacity and new.bag_capacity > cap then
    new.bag_capacity := greatest(old.bag_capacity, cap);
  end if;
  return new;
end $$;
revoke all on function public.world_bag_cap() from public, anon, authenticated;
grant execute on function public.world_bag_rules() to authenticated;

drop trigger if exists trg_world_bag_cap on public.world_characters;
create trigger trg_world_bag_cap before update of bag_capacity on public.world_characters
  for each row when (new.bag_capacity > old.bag_capacity) execute function public.world_bag_cap();

do $c$ begin
  if (public.world_storage_rules() ->> 'max') is distinct from '250' then raise exception 'storage max not applied'; end if;
end $c$;
