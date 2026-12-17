CREATE OR REPLACE FUNCTION public.world_boss_fight_rules(p_fight uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare
  v_boss text;
  v_md text;
  r jsonb;
begin
  select f.boss_id, f.mode into v_boss, v_md from public.world_gw_fights f where f.fight_id = p_fight;
  r := public.world_boss_rules() -> coalesce(v_boss, 'mukjeok');
  if v_md = 'story' then
    return (r - 'story') || ((r -> 'story') - 'board') || jsonb_build_object('board', coalesce(r -> 'board', '{}'::jsonb) || coalesce(r -> 'story' -> 'board', '{}'::jsonb));
  elsif v_md = 'ultimate' and r ? 'ultimate' then
    return (r - 'story' - 'ultimate') || ((r -> 'ultimate') - 'board' - 'acts') || jsonb_build_object('board', coalesce(r -> 'board', '{}'::jsonb) || coalesce(r -> 'ultimate' -> 'board', '{}'::jsonb));
  end if;
  return r;
end
$function$;

CREATE OR REPLACE FUNCTION public.world_mb_on(p_boss text)
 RETURNS boolean
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
begin
  return coalesce(public.world_boss_rules() -> p_boss ->> 'engine', '') = 'mb';
end
$function$;

update public.world_app_meta set value = '20261219130000' where key = 'db_version';
