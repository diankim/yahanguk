CREATE OR REPLACE FUNCTION public.world_raid_snapshot(p_raid uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare s jsonb; rid uuid; v public.world_raid_votes%rowtype; need int;
begin
  s := public.world_raid_snapshot_core(p_raid);
  rid := nullif(s #>> '{raid,id}', '')::uuid;
  if rid is not null and (s #>> '{raid,status}') = 'signup' then
    s := s || jsonb_build_object('folks', public.world_scene_folks(coalesce((select jsonb_agg(jsonb_build_object('id', m.owner_id, 'n', jsonb_build_object('join', 1)) order by (m.owner_id = auth.uid()) desc, m.joined_at)
      from public.world_raid_members m where m.raid_id = rid and m.left_at is null), '[]'::jsonb)));
  end if;
  if rid is null or (s #>> '{raid,status}') not in ('signup', 'fight') then return s; end if;
  select * into v from public.world_raid_votes where raid_id = rid and expires_at > now();
  if not found then return s; end if;
  select count(*) into need from public.world_raid_members where raid_id = rid;
  return s || jsonb_build_object('vote', jsonb_build_object(
    'by', (select name from public.world_raid_members where raid_id = rid and owner_id = v.proposer),
    'by_me', v.proposer = auth.uid(), 'mine', auth.uid() = any (v.yes),
    'yes', cardinality(v.yes), 'need', need, 'until', v.expires_at));
end
$function$

