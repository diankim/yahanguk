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

select pg_temp.yh_fix('world_faction_task_count', array[
  $a$       and (not p_task ? 'rank' or ev.payload ->> 'rank' = p_task ->> 'rank')$a$,
  $a$       and (not p_task ? 'rank' or ev.payload ->> 'rank' = p_task ->> 'rank')
       and (not p_task ? 'quiet' or (coalesce(ev.payload ->> 'quiet_mode', '0') not in ('0', 'false')) = (p_task ->> 'quiet')::boolean)$a$]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$  delete from public.world_mount_last where owner_id = p_uid;$a$,
  $a$  delete from public.world_mount_last where owner_id = p_uid;
  delete from public.world_village_contrib where owner_id = p_uid;
  delete from public.world_village_bonds where owner_id = p_uid;
  delete from public.world_village_me where owner_id = p_uid;$a$]);

select pg_temp.yh_fix('world_field_snapshot', array[
  $a$'regular', public.world_regular_brief(uid), $a$,
  $a$'regular', public.world_regular_brief(uid), 'village', public.world_village_brief(uid), $a$]);

select pg_temp.yh_fix('world_map_me', array[
  $a$'care',care,$a$,
  $a$'care',care,'village',public.world_village_where(),$a$]);
select pg_temp.yh_fix('world_map_snapshot', array[
  $a$'current_region_id',current_region,$a$,
  $a$'current_region_id',current_region,'village',public.world_village_where(),$a$]);

select pg_temp.yh_fix('world_title_rule_ok', array[
  $a$ELSIF p_rule ? 'mentor' THEN RETURN public.world_mentor_rule_count(p_owner, p_rule) >= n;$a$,
  $a$ELSIF p_rule ? 'mentor' THEN RETURN public.world_mentor_rule_count(p_owner, p_rule) >= n;
  ELSIF p_rule ? 'village' THEN RETURN public.world_village_rule_count(p_owner, p_rule) >= n;$a$]);
select pg_temp.yh_fix('world_title_rule_progress', array[
  $a$elsif p_rule ? 'mentor' then v := public.world_mentor_rule_count(p_owner, p_rule);$a$,
  $a$elsif p_rule ? 'mentor' then v := public.world_mentor_rule_count(p_owner, p_rule); elsif p_rule ? 'village' then v := public.world_village_rule_count(p_owner, p_rule);$a$]);
select pg_temp.yh_fix('world_title_award_check', array[
  $a$    IF r ? 'mentor' AND p_event_type IS NOT NULL AND p_event_type <> 'mentor' THEN CONTINUE; END IF;$a$,
  $a$    IF r ? 'mentor' AND p_event_type IS NOT NULL AND p_event_type <> 'mentor' THEN CONTINUE; END IF;
    IF r ? 'village' AND p_event_type IS NOT NULL AND p_event_type <> 'village' THEN CONTINUE; END IF;$a$]);

do $d$ declare a text[] := public.world_sys_chat_names(); begin
  if not ('마을 소식' = any (a)) then
    execute format('create or replace function public.world_sys_chat_names() returns text[] language sql immutable as %L', 'select ' || quote_literal((a || '마을 소식'::text)::text) || '::text[]');
  end if;
end $d$;

insert into public.world_furniture_sources(source, item_id, chance)
select 'village:' || (v ->> 'key'), v ->> 'yard', 1 from jsonb_array_elements(public.world_village_rules() -> 'villages') v
 where exists (select 1 from public.world_item_catalog i where i.item_id = v ->> 'yard')
   and not exists (select 1 from public.world_furniture_sources s where s.source = 'village:' || (v ->> 'key'));
insert into public.world_furniture_sources(source, item_id, chance)
select 'village:all', public.world_village_rules() ->> 'yard_all', 1
 where exists (select 1 from public.world_item_catalog i where i.item_id = public.world_village_rules() ->> 'yard_all')
   and not exists (select 1 from public.world_furniture_sources s where s.source = 'village:all');

do $g$ declare r record; begin
  for r in with f as (select p.proname, o.rolname owner, p.prosrc from pg_proc p join pg_roles o on o.oid = p.proowner where p.prosecdef and p.pronamespace = 'public'::regnamespace and p.prosrc like '%world_village%'),
    c as (select distinct f.owner, m[1] callee from f, regexp_matches(f.prosrc, 'public\.(world_village_[a-z_]+)\(', 'g') m)
    select c.owner, q.oid::regprocedure fn from c join pg_proc q on q.proname = c.callee and q.pronamespace = 'public'::regnamespace
    where c.owner <> 'postgres' and not has_function_privilege(c.owner, q.oid, 'execute')
  loop execute format('grant execute on function %s to %I', r.fn, r.owner); end loop;
end $g$;
