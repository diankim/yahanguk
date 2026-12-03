create or replace function pg_temp.yh_fixn(p_name text, p_pairs text[], p_counts int[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> coalesce(p_counts[i], 1) then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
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

create or replace function pg_temp.yh_own(p_fn text, p_role text) returns void language plpgsql as $f$
declare g boolean := not has_schema_privilege(p_role, 'public', 'CREATE');
begin
  if g then execute format('grant create on schema public to %I', p_role); end if;
  execute format('alter function %s owner to %I', p_fn, p_role);
  if g then execute format('revoke create on schema public from %I', p_role); end if;
end $f$;

create or replace function public.world_quest_done(p_uid uuid, p_quest text) returns boolean
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
begin
  return exists (select 1 from public.world_quests x where x.quest_id = p_quest
    and case when x.quest_id like 'mq\_%' then public.world_quest_chapter_done(p_uid, substr(x.quest_id, 4))
             else exists (select 1 from public.world_quest_progress g where g.owner_id = p_uid and g.quest_id = x.quest_id and g.done_at is not null) end);
end $f$;

select pg_temp.yh_fixn('world_quest_gate_reached(uuid,text)', array[
  $o$q = any (public.world_quest_done_ids(p_uid))$o$, $n$public.world_quest_done(p_uid, q)$n$], array[3]);
select pg_temp.yh_fixn('world_deungdo_night(uuid,text)', array[
  $o$q = any (public.world_quest_done_ids(p_uid))$o$, $n$public.world_quest_done(p_uid, q)$n$], array[1]);
select pg_temp.yh_fixn('world_kin_view(text)', array[
  $o$(nr ->> 'key') || '_5' = any (public.world_quest_done_ids(uid))$o$, $n$public.world_quest_done(uid, (nr ->> 'key') || '_5')$n$], array[1]);
select pg_temp.yh_fixn('world_portrait_take(text)', array[
  $o$(r ->> 'q') = any(public.world_quest_done_ids(uid))$o$, $n$public.world_quest_done(uid, r ->> 'q')$n$], array[1]);

select pg_temp.yh_fixn('world_project_brief(uuid)', array[
  $o$  for x in select key from jsonb_each(public.world_project_rules() -> 'projects') loop
    if (x = 'f:' || coalesce(fac, '')) or (x like 'c:%' and public.world_project_member(p_uid, x)) then
      select array(select u from unnest(public.world_project_urgent(x, least(public.world_project_stage(x), 4), today)) u
                    where u = any (array(select jsonb_array_elements_text(public.world_project_rule(x) -> 'stages' -> least(public.world_project_stage(x), 4) -> 'gather')))) || urg into urg;
    end if;
  end loop;$o$,
  $n$  for x, v in select e.key, e.value from jsonb_each(public.world_project_rules() -> 'projects') e loop
    if (x = 'f:' || coalesce(fac, '')) or (x like 'c:%' and public.world_project_member(p_uid, x)) then
      stg := least(public.world_project_stage(x), 4);
      gat := array(select jsonb_array_elements_text(v -> 'stages' -> stg -> 'gather'));
      urg := array(select u from unnest(public.world_project_urgent(x, stg, today)) u where u = any (gat)) || urg;
    end if;
  end loop;$n$,
  $o$declare k text := public.world_project_at(p_uid);$o$,
  $n$declare k text := public.world_project_at(p_uid); v jsonb; stg int; gat text[];$n$
], array[1, 1]);

create or replace function public.world_project_urgent(p_key text, p_stage integer, p_day date) returns text[]
 language plpgsql immutable
as $f$
begin
  return array(select x from unnest(public.world_project_items(p_key, p_stage)) x
                order by md5(p_key || ':' || p_stage || ':' || p_day::text || ':' || x)
                limit (public.world_project_rules() -> 'urgent' ->> 'n')::int);
end $f$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203200000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
