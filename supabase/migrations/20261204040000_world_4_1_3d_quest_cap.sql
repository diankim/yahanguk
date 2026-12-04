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

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

create or replace function public.world_quest_cap_rules()
 returns jsonb
 language plpgsql
 immutable
 set search_path to ''
as $function$ begin return '{"max": 30}'::jsonb; end $function$;
select pg_temp.yh_share('public.world_quest_cap_rules()');

create or replace function public.world_quest_is_side(p_kind text, p_cat text, p_quest text)
 returns boolean
 language sql
 immutable
as $function$ select p_kind = 'side' and coalesce(p_cat, '') not like '외전·%' and p_quest <> 'fq_sealed_lord' and p_quest !~ '^(gq|mkq|mdq|hwq)_[0-9]+$' $function$;
select pg_temp.yh_share('public.world_quest_is_side(text, text, text)');

create or replace function public.world_quest_side_cap(p_uid uuid)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare n int; mx int := (public.world_quest_cap_rules() ->> 'max')::int;
begin
  select count(*) into n from public.world_quest_progress g join public.world_quests q on q.quest_id = g.quest_id
   where g.owner_id = p_uid and g.done_at is null and coalesce(g.step, 0) >= 1 and public.world_quest_is_side(q.kind, q.cat, q.quest_id);
  return jsonb_build_object('n', n, 'max', mx, 'full', n >= mx);
end $function$;
select pg_temp.yh_share('public.world_quest_side_cap(uuid)');

select pg_temp.yh_fix('world_quest_report', array[
  $q$    if not public.world_quest_gate_ok(q.open_req) then raise exception '%', public.world_quest_gate_text(q.open_req); end if;
  end if;$q$,
  $q$    if not public.world_quest_gate_ok(q.open_req) then raise exception '%', public.world_quest_gate_text(q.open_req); end if;
    if rp.quest_id is null and public.world_quest_is_side(q.kind, q.cat, q.quest_id) and (public.world_quest_side_cap(uid) ->> 'full')::boolean then
      raise exception '진행 중인 보조 퀘스트가 %개입니다. 진행 중인 퀘스트를 마치거나 포기하면 새로 받을 수 있습니다.', public.world_quest_cap_rules() ->> 'max' using hint = 'quest_cap';
    end if;
  end if;$q$
]);

select pg_temp.yh_fix('world_quest_board', array[
  $q$dn text[]; fi text[];$q$,
  $q$dn text[]; fi text[]; sc jsonb; capped boolean;$q$,
  $q$  fi := array($q$,
  $q$  sc := public.world_quest_side_cap(uid); capped := (sc ->> 'full')::boolean;
  fi := array($q$,
  $q$and (x.quest_id = any (fi) or x.kind = 'main'$q$,
  $q$and ((x.quest_id = any (fi) and not (capped and public.world_quest_is_side(x.kind, x.cat, x.quest_id))) or x.kind = 'main'$q$,
  $q$not (a.ok and (a.quest_id = any (fi) or$q$,
  $q$not (a.ok and ((a.quest_id = any (fi) and not (capped and public.world_quest_is_side(a.kind, a.cat, a.quest_id))) or$q$,
  $q$'here', coalesce(a.a1 ? here_id, false), 'steps', a.nst)$q$,
  $q$'here', coalesce(a.a1 ? here_id, false), 'steps', a.nst, 'side', public.world_quest_is_side(a.kind, a.cat, a.quest_id))$q$,
  $q$'here', a.region_id = here_id, 'steps', a.nst)$q$,
  $q$'here', a.region_id = here_id, 'steps', a.nst, 'side', public.world_quest_is_side(a.kind, a.cat, a.quest_id))$q$,
  $q$'final_again', 'fq_sealed_lord' = any(dn));$q$,
  $q$'final_again', 'fq_sealed_lord' = any(dn), 'side_cap', sc);$q$
]);

select pg_temp.yh_fix('world_quest_journal', array[
  $q$'status', status, 'locked_reason',$q$,
  $q$'status', status, 'side', public.world_quest_is_side(q.kind, q.cat, q.quest_id), 'locked_reason',$q$,
  $q$'here_id', here_id, 'level', c.level);$q$,
  $q$'here_id', here_id, 'level', c.level, 'side_cap', public.world_quest_side_cap(uid));$q$
]);

update public.world_patch_notes set body = body || $pn$
- [퀘스트] 보조 퀘스트는 한 번에 30개까지 진행할 수 있습니다. 본편(홍인사·요인록·묵적록·명등기·도해록)과 세력 퀘스트는 따로입니다. 퀘스트 칸과 일지에 「보조 n / 30」이 보입니다. 이후 업데이트에서 최대 개수가 15~20개로 더 줄어들 수 있습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204040000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
