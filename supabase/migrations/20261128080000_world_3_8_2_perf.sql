create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

do $d$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p
            where p.pronamespace = 'public'::regnamespace and p.proname ~ '^world_.*_rules$' and p.pronargs = 0
              and p.prolang = (select oid from pg_language where lanname = 'sql') and p.provolatile = 'i' and not p.prosecdef
              and p.proconfig is not null and p.prosrc ~ '^\s*select\s+''[^'']*''::jsonb\s*;?\s*$' loop
    execute format('alter function %s reset search_path', f);
  end loop;
end $d$;

alter function public.world_project_rule(text) reset search_path;
alter function public.world_project_items(text, integer) reset search_path;
alter function public.world_project_urgent(text, integer, date) reset search_path;

select pg_temp.yh_fix('world_quest_board', array[
$a$fac jsonb; dn text[];$a$,
$a$fac jsonb; dn text[]; fi text[];$a$,
$a$  dn := public.world_quest_done_ids(uid);$a$,
$a$  dn := public.world_quest_done_ids(uid);
  fi := array(select s.quest_id from public.world_quest_steps s where s.step = 1 and jsonb_array_length(coalesce(s.need -> 'tasks', '[]'::jsonb)) > 0);$a$,
$a$and x.after <@ dn and public.world_quest_gate_ok(x.open_req)$a$,
$a$and x.after <@ dn and (x.open_req is null or public.world_quest_gate_ok(x.open_req))$a$,
$a$and (public.world_quest_first_tasks(x.quest_id) or x.kind = 'main'$a$,
$a$and (x.quest_id = any (fi) or x.kind = 'main'$a$,
$a$b.after <@ dn and public.world_quest_gate_ok(b.open_req)) ok$a$,
$a$b.after <@ dn and (b.open_req is null or public.world_quest_gate_ok(b.open_req))) ok$a$,
$a$not (a.ok and (public.world_quest_first_tasks(a.quest_id) or a.kind = 'main'$a$,
$a$not (a.ok and (a.quest_id = any (fi) or a.kind = 'main'$a$
]);

create or replace function public.world_my_fight(p_uid uuid) returns jsonb language plpgsql stable set search_path to 'pg_catalog', 'public' as $f$
#variable_conflict use_column
begin
  return (select coalesce(
    (select jsonb_build_object('kind', 'raid', 'id', x.raid_id, 'name', x.boss_name, 'status', x.status)
       from public.world_raid_members m join public.world_raids x on x.raid_id = m.raid_id
      where m.owner_id = p_uid and m.left_at is null and x.status in ('signup', 'fight') order by x.created_at desc limit 1),
    (select jsonb_build_object('kind', 'gw', 'id', x.fight_id, 'status', x.status)
       from public.world_gw_members m join public.world_gw_fights x on x.fight_id = m.fight_id
      where m.owner_id = p_uid and x.status in ('wait', 'fight') order by x.created_at desc limit 1),
    (select jsonb_build_object('kind', 'pfight', 'id', f.fight_id, 'name', f.monster_name, 'status', f.status)
       from public.world_pfight_members m join public.world_pfights f on f.fight_id = m.fight_id
      where m.owner_id = p_uid and m.out_reason is null and f.status in ('gather', 'fight') limit 1),
    (select jsonb_build_object('kind', 'bijang', 'id', x.run_id, 'name', public.world_bijang_map_rule(x.tier) ->> 'name', 'status', x.status)
       from public.world_bijang_runs x
      where x.status <> 'end' and (x.leader_id = p_uid or exists (select 1 from public.world_bijang_members m where m.run_id = x.run_id and m.owner_id = p_uid))
      order by x.created_at desc limit 1)));
end $f$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261128080000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
