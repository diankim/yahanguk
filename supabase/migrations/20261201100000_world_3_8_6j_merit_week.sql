do $m$
declare f regprocedure; src text; n int;
begin
  foreach f in array array['public.world_faction_vault_rare(text)'::regprocedure, 'public.world_merit_rare_now(uuid)'::regprocedure] loop
    src := pg_get_functiondef(f);
    n := (length(src) - length(replace(src, 'b.day = dy', ''))) / length('b.day = dy');
    if n <> 1 then raise exception '%: b.day = dy 가 % 번', f, n; end if;
    src := replace(src, 'b.day = dy', 'b.day >= wk');
    if f = 'public.world_faction_vault_rare(text)'::regprocedure then
      if position('오늘 이미 샀습니다. 세력을 옮겨도 하루에 하나입니다.' in src) = 0 then raise exception 'vault_rare 문구를 못 찾음'; end if;
      src := replace(src, '오늘 이미 샀습니다. 세력을 옮겨도 하루에 하나입니다.', '이번 주에 이미 샀습니다. 세력을 옮겨도 한 주에 하나입니다.');
    end if;
    execute src;
  end loop;
end $m$;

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

update public.world_patch_notes
   set body = replace(body, '한 사람이 품목마다 하루에 하나씩만 살 수 있고, 세력을 옮겨도 그날은 다시 살 수 없습니다.', '한 사람이 품목마다 한 주에 하나씩만 살 수 있고, 세력을 옮겨도 그 주에는 다시 살 수 없습니다.')
 where note_id = '3.8.0' and body like '%품목마다 하루에 하나씩만%';

update public.world_patch_notes set body = body
  || E'- [세력] 귀한 진열은 품목마다 한 주에 하나씩 살 수 있습니다(하루에 하나로 잘못 들어가 있던 것을 바로잡음).\n'
  || E'- [현장] 행동 칸에서 「지도」를 뺐습니다. 지도는 아래 탭에서 엽니다.\n'
  || E'- [접속] 접속할 때 불러오는 처음 안내 정보를 가볍게 해, 여럿이 한꺼번에 새로고침할 때 느려지던 것을 줄였습니다.\n'
 where note_id = '3.8.0' and position('한 주에 하나씩 살 수 있습니다(하루에 하나로' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261201100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
