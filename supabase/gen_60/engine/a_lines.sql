create or replace function public.world_reader_rg(p_uid uuid)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  select jsonb_build_object(
    'rg', coalesce((select jsonb_object_agg(z.k, z.n) from (
        select substring(p.quest_id from '^rg_([a-z]+)_[1-5]$') k, max(substring(p.quest_id from '_([1-5])$')::int) n
          from public.world_quest_progress p
         where p.owner_id = p_uid and p.done_at is not null and p.quest_id ~ '^rg_[a-z]+_[1-5]$'
         group by 1) z), '{}'::jsonb),
    'kin', (select k.npc from public.world_kin k where k.owner_id = p_uid and k.ended_at is null and k.npc is not null))
$function$;
revoke all on function public.world_reader_rg(uuid) from public, anon, authenticated;
grant execute on function public.world_reader_rg(uuid) to fn_owner_field, service_role;

do $f$
declare src text; a text; b text; i int;
  pa text[] := array[
$a1$    select x, o,
$a1$,
$a2$               else true end ok
$a2$,
$a3$  select coalesce(jsonb_agg(case when x ->> 't' like '%{등급}%' then jsonb_set(x, '{t}', to_jsonb(replace(x ->> 't', '{등급}', coalesce(p_reader ->> 'rank_name', '조사원')))) else x end
           - 'grp' - 'spec' order by o), '[]'::jsonb)
    from t
   where ok and (not x ? 'grp' or (x ->> 'spec')::int = (select min((y.x ->> 'spec')::int) from t y where y.ok and y.x ->> 'grp' = t.x ->> 'grp'))
$a3$];
  pb text[] := array[
$b1$    select x, o,
      coalesce(
$b1$,
$b2$               else true end
      and (not x ? 'kin' or p_reader ->> 'kin' is not distinct from x ->> 'kin')
      and (not x ? 'rg' or coalesce((p_reader -> 'rg' ->> (x -> 'rg' ->> 'npc'))::int, 0)
             between coalesce((x -> 'rg' ->> 'min')::int, 0) and coalesce((x -> 'rg' ->> 'max')::int, 5)), false) ok
$b2$,
$b3$  , u as (select t.*, min((x ->> 'spec')::int) filter (where ok) over (partition by x ->> 'grp') ms from t)
  , v as (select u.*, min((x ->> 'alt')::int) filter (where ok and (x ->> 'spec')::int = ms) over (partition by x ->> 'grp') ma from u)
  select coalesce(jsonb_agg(case when x ->> 't' like '%{등급}%' then jsonb_set(x, '{t}', to_jsonb(replace(x ->> 't', '{등급}', coalesce(p_reader ->> 'rank_name', '조사원')))) else x end
           - 'grp' - 'spec' - 'alt' - 'rg' - 'kin' order by o), '[]'::jsonb)
    from v
   where ok and (not x ? 'grp' or ((x ->> 'spec')::int = ms and (not x ? 'alt' or (x ->> 'alt')::int = ma)))
$b3$];
begin
  src := pg_get_functiondef('public.world_quest_lines_for(jsonb,text,text,jsonb)'::regprocedure);
  for i in 1 .. array_length(pa, 1) loop
    if (length(src) - length(replace(src, pa[i], ''))) / length(pa[i]) <> 1 then raise exception 'lines_for %', i; end if;
    src := replace(src, pa[i], pb[i]);
  end loop;
  execute src;
end $f$;

do $f$
declare src text; f text; n int;
  a text := $a$public.world_quest_lines_for(s.lines, c.job_key, c.faction_key, public.world_reader_fac(c.owner_id))$a$;
  b text := $b$public.world_quest_lines_for(s.lines, c.job_key, c.faction_key, public.world_reader_fac(c.owner_id) || case when s.lines::text ~ '"(rg|kin)": ' then public.world_reader_rg(c.owner_id) else '{}'::jsonb end)$b$;
  a2 text := $a$public.world_quest_lines_for(ln, c.job_key, c.faction_key, public.world_reader_fac(c.owner_id))$a$;
  b2 text := $b$public.world_quest_lines_for(ln, c.job_key, c.faction_key, public.world_reader_fac(c.owner_id) || case when ln::text ~ '"(rg|kin)": ' then public.world_reader_rg(c.owner_id) else '{}'::jsonb end)$b$;
begin
  foreach f in array array['public.world_quest_report(text)', 'public.world_quest_scene(text,integer)'] loop
    src := pg_get_functiondef(f::regprocedure);
    if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'call % s.lines', f; end if;
    src := replace(src, a, b);
    if f like '%scene%' then
      if (length(src) - length(replace(src, a2, ''))) / length(a2) <> 1 then raise exception 'call % ln', f; end if;
      src := replace(src, a2, b2);
    end if;
    execute src;
  end loop;
end $f$;

do $$ begin
  if position($p$- 'alt' - 'rg' - 'kin'$p$ in pg_get_functiondef('public.world_quest_lines_for(jsonb,text,text,jsonb)'::regprocedure)) = 0 then raise exception 'lines_for not patched'; end if;
  if (select count(*) from pg_proc p where p.oid in ('public.world_quest_report(text)'::regprocedure, 'public.world_quest_scene(text,integer)'::regprocedure)
        and p.prosrc like '%world_reader_rg(c.owner_id)%') <> 2 then raise exception 'callers not patched'; end if;
  if (length(pg_get_functiondef('public.world_quest_scene(text,integer)'::regprocedure)) - length(replace(pg_get_functiondef('public.world_quest_scene(text,integer)'::regprocedure), 'world_reader_rg', ''))) / 15 <> 2 then raise exception 'scene callers'; end if;
end $$;
