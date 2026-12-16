create or replace function public.world_skill_xp_rules() returns jsonb language sql immutable set search_path to 'pg_catalog' as $$
  select '{"combat": {"floor": 10, "base": 4, "per": 0.3}, "craft": {"floor": 12, "base": 5, "per": 0.28}, "gather": {"floor": 8, "base": 3, "per": 0.32}, "rank": {"normal": 1, "elite": 1.8, "guardian": 3}}'::jsonb
$$;
revoke all on function public.world_skill_xp_rules() from public, anon, authenticated;
grant execute on function public.world_skill_xp_rules() to authenticated, fn_owner_field;
select pg_temp.yh_fix('world_event_char_apply', array[
$s$sk text; sk_xp int := 0; rcp text; rare text;$s$,
$s$sk text; sk_xp int := 0; rcp text; rare text; slv int; skr jsonb;$s$,
$s$      select public.world_craft_line_of(craft_field)
        into rcp from public.world_crafting_recipes$s$,
$s$      select public.world_craft_line_of(craft_field), minimum_level
        into rcp, slv from public.world_crafting_recipes$s$,
$s$    if sk_xp <= 0 then sk := null; end if;$s$,
$s$    if k = 'combat' and coalesce(p ->> 'action', '') not in ('analyze', 'support', 'guard') then slv := nullif(p ->> 'level', '')::int;
    elsif k = 'gather' and p ? 'meisho_id' then select min_level into slv from public.world_meisho where meisho_id = p ->> 'meisho_id';
    elsif k = 'gather' and p ? 'spot_id' then select min_level into slv from public.world_gathering_spots where spot_id::text = p ->> 'spot_id';
    elsif k <> 'craft' then slv := null; end if;
    if sk_xp <= 0 then sk := null; end if;$s$,
$s$  if not found or coalesce(c.is_dead, false) then return new; end if;$s$,
$s$  if not found or coalesce(c.is_dead, false) then return new; end if;
  if sk is not null and slv is not null and k in ('combat', 'craft', 'gather') then
    skr := public.world_skill_xp_rules() -> k;
    sk_xp := greatest(1, round(greatest((skr ->> 'floor')::numeric, (skr ->> 'base')::numeric + slv * (skr ->> 'per')::numeric)
      * case when k = 'combat' then coalesce((public.world_skill_xp_rules() -> 'rank' ->> coalesce(p ->> 'rank', 'normal'))::numeric, 1) else 1 end
      * public.world_xp_gap_mul(slv - c.level))::int);
  end if;$s$]);
