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

select pg_temp.yh_fix('world_apply_activity_status', array[
$q$ perform public.world_title_award_check(new.actor_id,new.event_type);$q$,
$q$ if coalesce(current_setting('yh.defer_award', true), '') <> '1' then perform public.world_title_award_check(new.actor_id,new.event_type); end if;$q$]);

select pg_temp.yh_fix('world_craft_batch(text,integer)', array[
$q$  n := least(n, 50);$q$,
$q$  n := least(n, 50);
  perform set_config('yh.defer_award', '1', true);$q$,
$q$  if done = 0 then raise exception$q$,
$q$  perform set_config('yh.defer_award', '', true);
  if done > 0 then
    perform set_config('request.jwt.claim.sub', uid::text, true);
    perform public.world_title_award_check(uid, 'craft');
  end if;
  if done = 0 then raise exception$q$]);

create or replace function public.world_craft_qb(p_uid uuid, p_field text, p_skill text, p_line text)
 returns integer language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare k text := p_field || '|' || coalesce(p_skill, '') || '|' || p_line; c text; v int;
begin
  if coalesce(current_setting('yh.defer_award', true), '') = '1' then
    c := coalesce(current_setting('yh.cqb', true), '');
    if split_part(c, '#', 1) = k then return split_part(c, '#', 2)::int; end if;
  end if;
  v := case when exists (select 1 from public.world_character_equipment e join public.world_item_catalog i on i.item_id = e.item_id where e.owner_id = p_uid and i.crafting_specialization in (p_skill, p_line)) then 10 else 0 end
    + public.world_craft_tool_bonus(p_uid, p_field)
    + (public.world_status_effect_total('craft_quality') + public.world_title_bonus('craft_quality') + public.world_title_bonus('cq_' || p_line))::int
    + public.world_status_effect_total('action_quality_pct')::int;
  if coalesce(current_setting('yh.defer_award', true), '') = '1' then perform set_config('yh.cqb', k || '#' || v, true); end if;
  return v;
end $f$;
revoke all on function public.world_craft_qb(uuid, text, text, text) from public, anon, authenticated;
do $g$ declare o text := (select pg_get_userbyid(proowner) from pg_proc where oid = 'public.world_craft_item(text)'::regprocedure); begin
  execute format('grant execute on function public.world_craft_qb(uuid, text, text, text) to %I', o); end $g$;

select pg_temp.yh_fix('world_craft_item(text)', array[
$q$    + case when exists (select 1 from public.world_character_equipment e join public.world_item_catalog i on i.item_id = e.item_id where e.owner_id = uid and i.crafting_specialization in (r.required_skill, line)) then 10 else 0 end
    + public.world_craft_tool_bonus(uid, r.craft_field)
    + (public.world_status_effect_total('craft_quality') + public.world_title_bonus('craft_quality') + public.world_title_bonus('cq_' || line))::int
    + public.world_status_effect_total('action_quality_pct')::int$q$,
$q$    + public.world_craft_qb(uid, r.craft_field, r.required_skill, line)$q$]);

select pg_temp.yh_fix('world_craft_batch(text,integer)', array[
$q$  perform set_config('yh.defer_award', '1', true);$q$,
$q$  perform set_config('yh.defer_award', '1', true);
  perform set_config('yh.cqb', '', true);$q$,
$q$  perform set_config('yh.defer_award', '', true);$q$,
$q$  perform set_config('yh.defer_award', '', true);
  perform set_config('yh.cqb', '', true);$q$]);

update public.world_patch_notes set body = body || E'\n- [제작] 여러 개를 한꺼번에 만들 때 더 빨리 끝납니다.'
where note_id = '3.8.0' and position('[제작] 여러 개를 한꺼번에 만들 때 더 빨리' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261130000000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
