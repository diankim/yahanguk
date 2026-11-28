create or replace function public.world_sp_save(p_uid uuid) returns boolean language plpgsql volatile security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return random() * 100 < least(coalesce((public.world_armor_rules() ->> 'sp_save_cap')::numeric, 50), public.world_gear_total(p_uid, 'sp_save_pct'));
end $f$;
select pg_temp.yh_share('public.world_sp_save(uuid)');

select pg_temp.yh_fix('world_battle_action', array[
$a$IF coalesce((inv ->> ammo_k)::int, 0) > 0 THEN inv := public.world_inv_add(inv, ammo_k, -1);$a$,
$a$IF coalesce((inv ->> ammo_k)::int, 0) > 0 THEN IF NOT public.world_sp_save(uid) THEN inv := public.world_inv_add(inv, ammo_k, -1); END IF;$a$,
$a$IF sp >= 3 THEN sp := sp - 3; ELSE$a$, $a$IF sp >= 3 THEN IF NOT public.world_sp_save(uid) THEN sp := sp - 3; END IF; ELSE$a$,
$a$IF sp >= 2 THEN sp := sp - 2; ELSE base$a$, $a$IF sp >= 2 THEN IF NOT public.world_sp_save(uid) THEN sp := sp - 2; END IF; ELSE base$a$
]);

select pg_temp.yh_fix('world_raid_action', array[
$a$then if sp >= 2 then sp := sp - 2; else mul$a$, $a$then if sp >= 2 then if not public.world_sp_save(uid) then sp := sp - 2; end if; else mul$a$,
$a$then inv := public.world_inv_add(inv, ammo, -1); if (inv ->> ammo)::int <= 0 then inv := inv - ammo; end if;$a$,
$a$then if not public.world_sp_save(uid) then inv := public.world_inv_add(inv, ammo, -1); if (inv ->> ammo)::int <= 0 then inv := inv - ammo; end if; end if;$a$,
$a$else if sp >= 2 then sp := sp - 2; else$a$, $a$else if sp >= 2 then if not public.world_sp_save(uid) then sp := sp - 2; end if; else$a$
]);

update public.world_item_catalog set required_stats = '{}'::jsonb
 where base_item_id is null and category in ('hat', 'shoes', 'norigae', 'amulet', 'mask') and required_stats is distinct from '{}'::jsonb;
update public.world_item_catalog set
  equipment_traits = (equipment_traits - 'magic_pct' - 'combat_damage_pct')
    || case when equipment_traits ? 'magic_pct' then jsonb_build_object('sp_save_pct', (equipment_traits ->> 'magic_pct')::numeric) else '{}'::jsonb end
    || case when not equipment_traits ? 'combat_damage_pct' then '{}'::jsonb
         when coalesce((equipment_traits ->> 'presence')::numeric, 0) > 0
           then jsonb_build_object('incoming_damage_pct', coalesce((equipment_traits ->> 'incoming_damage_pct')::numeric, 0) - round((equipment_traits ->> 'combat_damage_pct')::numeric / 2, 1))
         else jsonb_build_object('encounter_pct', coalesce((equipment_traits ->> 'encounter_pct')::numeric, 0) - (equipment_traits ->> 'combat_damage_pct')::numeric) end,
  description = replace(replace(replace(replace(description,
    '술법이 세진다.', '공격할 때 영력·기력·탄을 아낀다.'),
    '요괴가 먼저 덤비지만 기세가 오른다.', '요괴가 먼저 덤비지만, 맞아도 덜 다친다.'),
    '술법을 돋우고', '기운을 아끼고'),
    '술법과 칼끝이 함께 매서워진다.', '기운을 아끼고 맞아도 덜 다친다.')
 where base_item_id is null and category in ('hat', 'shoes', 'norigae', 'amulet', 'mask')
   and (equipment_traits ? 'magic_pct' or equipment_traits ? 'combat_damage_pct');

select pg_temp.yh_fix('world_meisho_rules', array[$a$"mz_soil_pct": "비장고가 열릴 확률"$a$, $a$"mz_soil_pct": "비장도에서 비장고가 열릴 확률"$a$]);

update public.world_item_catalog set equipment_traits = equipment_traits || jsonb_build_object('mz_soil_pct', case tier when 7 then 10 when 8 then 20 end)
 where base_item_id is null and category in ('hat', 'shoes', 'norigae', 'amulet', 'mask') and equipment_traits ? 'mz_soil_pct' and tier in (7, 8);
