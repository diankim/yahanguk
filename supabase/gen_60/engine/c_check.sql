\if :{?part}
\else
\set part before
\endif

select :'part' = 'before' as is_before \gset

\if :is_before
do $f$ begin
  execute replace(pg_get_functiondef('public.world_quest_lines_for(jsonb,text,text,jsonb)'::regprocedure), 'public.world_quest_lines_for(', 'public.yh_old_lines_for(');
  execute replace(pg_get_functiondef('public.world_domain_fx(uuid)'::regprocedure), 'public.world_domain_fx(', 'public.yh_old_domain_fx(');
end $f$;
drop table if exists public.yh_chk_scene;
create table public.yh_chk_scene as
  select p.owner_id, q.quest_id, s.step, md5(public.world_quest_scene(q.quest_id, s.step)::text) h
    from public.world_quest_progress p
    join public.world_quests q on q.quest_id = p.quest_id
    join public.world_quest_steps s on s.quest_id = q.quest_id and s.step <= coalesce(p.step, 0)
   where false;
do $f$
declare r record;
begin
  for r in select p.owner_id, s.quest_id, s.step from public.world_quest_progress p
             join public.world_quest_steps s on s.quest_id = p.quest_id and (p.done_at is not null or s.step <= p.step)
            where s.lines::text ~ '"(grp|job|affil|fac|fac_not)": ' or (hashtext(p.owner_id::text || s.quest_id) % 20) = 0 loop
    perform set_config('request.jwt.claims', json_build_object('sub', r.owner_id, 'role', 'authenticated')::text, true);
    perform set_config('request.jwt.claim.sub', r.owner_id::text, true);
    begin
      insert into public.yh_chk_scene values (r.owner_id, r.quest_id, r.step, md5(public.world_quest_scene(r.quest_id, r.step)::text));
    exception when others then
      insert into public.yh_chk_scene values (r.owner_id, r.quest_id, r.step, 'ERR ' || sqlerrm);
    end;
  end loop;
end $f$;
select count(*) as scene_rows_saved from public.yh_chk_scene;
\else
with rd as (
  select distinct public.world_reader_fac(c.owner_id) rd from public.world_characters c
  union select '{}'::jsonb union select '{"fac": null, "rank": null}'::jsonb),
 jb as (select distinct job_key j from public.world_characters union select null),
 af as (select distinct faction_key a from public.world_characters union select null),
 ln as (
  select s.quest_id || ':' || s.step k, s.lines l from public.world_quest_steps s
  union all select q.quest_id || ':0', q.epilogue from public.world_quests q where jsonb_typeof(q.epilogue) = 'array'),
 m as (
  select ln.k, jb.j, af.a, rd.rd, ln.l from ln
    join lateral (select * from jb where ln.l::text ~ '"job": ' union all select null where ln.l::text !~ '"job": ') jb on true
    join lateral (select * from af where ln.l::text ~ '"affil": ' union all select null where ln.l::text !~ '"affil": ') af on true
    join lateral (select * from rd where ln.l::text ~ '"(fac|fac_not)": ' union all select '{}'::jsonb where ln.l::text !~ '"(fac|fac_not)": ') rd on true)
select count(*) as compared,
       count(*) filter (where public.yh_old_lines_for(l, j, a, rd) is distinct from public.world_quest_lines_for(l, j, a, rd)) as lines_diff
  from m;

do $f$
declare r record; bad int := 0; n int := 0; s text; o text; v text;
begin
  for r in select y.owner_id, y.quest_id, y.step, y.h from public.yh_chk_scene y loop
    perform set_config('request.jwt.claims', json_build_object('sub', r.owner_id, 'role', 'authenticated')::text, true);
    perform set_config('request.jwt.claim.sub', r.owner_id::text, true);
    begin s := md5(public.world_quest_scene(r.quest_id, r.step)::text); exception when others then s := 'ERR ' || sqlerrm; end;
    n := n + 1;
    if s is distinct from r.h then bad := bad + 1; end if;
  end loop;
  raise notice 'scene compared % diff %', n, bad;
end $f$;

do $f$
declare c record; g record; bad int := 0; n int := 0; loc text; a jsonb; b jsonb;
begin
  lock table public.world_characters in access exclusive mode;
  for c in select owner_id, location from public.world_characters loop
    for g in select r.region_name from public.world_map_regions r
               where (public.world_domain_rules() -> r.territory_id) ? 'fx' loop
      update public.world_characters set location = g.region_name where owner_id = c.owner_id;
      a := public.yh_old_domain_fx(c.owner_id); b := public.world_domain_fx(c.owner_id);
      n := n + 1;
      if a is distinct from b then bad := bad + 1; raise notice 'fx diff % %: % / %', c.owner_id, g.region_name, a, b; end if;
    end loop;
  end loop;
  raise notice 'domain_fx compared % diff %', n, bad;
  raise exception 'ROLLBACK_TEST domain_fx compared % diff %', n, bad;
end $f$;
\endif
