CREATE OR REPLACE FUNCTION public.world_tutorial_snapshot()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare uid uuid := public.fn_owner_auth_uid(); f jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if not exists (select 1 from public.world_characters where owner_id = uid) then raise exception '캐릭터를 먼저 만드세요.'; end if;
  select flags into f from public.world_tutorial_state where owner_id = uid;
  return jsonb_build_object(
    'flags', coalesce(f, '{}'::jsonb),
    'saved', f is not null,
    'ui', (select jsonb_build_object('prefs', u.prefs, 'at', u.updated_at) from public.world_ui_prefs u where u.owner_id = uid),
    'progress', jsonb_build_object(
      'supply', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'supply' limit 3) x),
      'outside', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'explore' limit 3) x)
                 + (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'travel'
                      and exists (select 1 from public.world_map_regions r where r.region_id = e.payload ->> 'region_id' and not coalesce(r.is_safe_zone, false)) limit 3) x),
      'search', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'explore' limit 3) x),
      'gather', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'gather' limit 3) x),
      'victory', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'combat' and e.payload ->> 'defeated' = 'true' limit 3) x),
      'clue', (select count(*) from (select 1 from public.world_events e where e.actor_id = uid and e.event_type = 'explore' and e.payload ->> 'outcome' = 'clue' limit 3) x)));
end $function$;
