create or replace function public.world_raid_lock_effect(p_key text)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare here text; v numeric := 0; l record; d int; rs jsonb;
begin
  if p_key not in ('erosion_pct', 'encounter_pct', 'gather_qty_pct', 'incoming_damage_pct', 'rare_loot_pct', 'healing_pct', 'clue_bonus_pct', 'travel_time_pct') then return 0; end if;
  if not exists (select 1 from public.world_raid_locks where until > now()) then return public.world_beast_fx(p_key); end if;
  select r.region_id into here from public.world_characters c join public.world_map_regions r on r.region_name = c.location
   where c.owner_id = public.fn_owner_auth_uid() and not coalesce(r.is_safe_zone, false) limit 1;
  if here is null then return 0; end if;
  for l in select region_id, kind from public.world_raid_locks where until > now() and kind <> 'lock' loop
    d := case when here = l.region_id then 0
              when here in (select n from public.world_region_neighbors(l.region_id) n join public.world_map_regions a on a.region_id = n join public.world_map_regions b on b.region_id = l.region_id where a.territory_id = b.territory_id) then 1 end;
    if d is null then continue; end if;
    rs := case when l.kind in ('calm', 'rise') then public.world_pasu_rules() -> 'result' -> case l.kind when 'calm' then 'win' else 'fail' end
               else public.world_neol_rules() -> 'result' -> case l.kind when 'flow' then 'win' else 'fail' end end;
    v := v + coalesce((rs -> case d when 0 then 'here' else 'near' end ->> p_key)::numeric, 0);
  end loop;
  if p_key in ('rare_loot_pct', 'healing_pct', 'clue_bonus_pct', 'travel_time_pct') then return v + public.world_beast_fx(p_key); end if;
  for l in select region_id from public.world_raid_locks where until > now() and kind = 'lock' loop
    d := case when here = l.region_id then 0
              when here in (select public.world_region_neighbors(l.region_id)) then 1
              when here in (select public.world_region_neighbors(n) from public.world_region_neighbors(l.region_id) n) then 2 end;
    if d is null then continue; end if;
    v := greatest(v, case p_key
      when 'erosion_pct' then case d when 2 then 10 else 30 end
      when 'encounter_pct' then case d when 2 then 5 else 10 end
      when 'gather_qty_pct' then case d when 0 then -25 else 0 end
      else case d when 0 then 10 else 0 end end);
    if p_key = 'gather_qty_pct' and d = 0 then v := -25; end if;
  end loop;
  return v + public.world_beast_fx(p_key);
end $f$;
