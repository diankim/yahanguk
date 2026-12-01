select pg_temp.yh_fix('world_inventory_snapshot', array[
  $o$'tl',(select t.line from public.world_tool_lines t where t.item_id = world_item_catalog.item_id limit 1)))$o$,
  $n$'tl',(select t.line from public.world_tool_lines t where t.item_id = world_item_catalog.item_id limit 1),'sg',(select public.world_item_mat_groups()) ->> coalesce(base_item_id, item_id)))$n$
]);

create or replace function public.world_item_mat_groups() returns jsonb
 language sql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
  with f as (select fish_id id from public.world_fish_species union select 'fish_fillet'),
  g as (select distinct unnest(loot_items) id from public.world_gathering_spots),
  d as (select distinct jsonb_object_keys(drops) id from public.world_region_monsters where drops is not null union select unnest(array['seal_shard', 'neol_drop']))
  select coalesce(jsonb_object_agg(i.item_id, case
    when i.item_id in (select id from f) then 'fish'
    when i.item_id like 'fd\_%' or i.item_id like 'mt\_%' then 'food'
    when i.item_id like 'mz\_%' or i.item_id in (select id from g) then 'gather'
    when i.item_id in (select id from d) then 'loot'
    else 'etc' end), '{}'::jsonb)
  from public.world_item_catalog i where i.category = 'material' and i.base_item_id is null
$f$;
select pg_temp.yh_share('public.world_item_mat_groups()');
grant execute on function public.world_item_mat_groups() to authenticated;

create or replace function public.world_region_finds(p_region text) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := auth.uid(); p int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if not exists (select 1 from public.world_map_regions r where r.region_id = p_region) then return null; end if;
  if not public.world_region_open(uid, p_region) then return jsonb_build_object('open', false); end if;
  p := coalesce((public.world_field_survey(uid, p_region) ->> 'pct')::int, 0);
  return jsonb_build_object('open', true, 'pct', p,
    'gather', (select coalesce(jsonb_agg(distinct li), '[]'::jsonb) from public.world_gathering_spots gs join public.world_exploration_nodes gn on gn.node_id = gs.node_id join public.world_gathering_discoveries d on d.spot_id = gs.spot_id and d.owner_id = uid, unnest(gs.loot_items) li where gn.region_id = p_region and gs.active),
    'drops', case when p >= 70 then (select coalesce(jsonb_agg(distinct dd.key), '[]'::jsonb) from public.world_region_monsters dm, jsonb_each(coalesce(dm.drops, '{}'::jsonb)) dd where dm.region_id = p_region and dm.role <> 'raider') end,
    'rare', case when p >= 100 then (select coalesce(jsonb_agg(si), '[]'::jsonb) from public.world_region_profiles rp, unnest(rp.signature_items) si where rp.region_id = p_region and si not in ('courier_token', 'spirit_compass')) end,
    'fish', (select coalesce(jsonb_agg(jsonb_build_object('name', g.ground_name, 'fish', (select coalesce(jsonb_agg(s.fish_id order by s.sort), '[]'::jsonb) from public.world_fish_species s join public.world_fish_log l on l.fish_id = s.fish_id and l.owner_id = uid
        where s.active and s.habitat = g.habitat and (s.grounds is null or cardinality(s.grounds) = 0 or g.region_id = any(s.grounds)))) order by g.ground_name), '[]'::jsonb) from public.world_fish_grounds g where g.region_id = p_region),
    'meisho', (select coalesce(jsonb_agg(m.meisho_name order by m.sort), '[]'::jsonb) from public.world_meisho m join public.world_meisho_finds f on f.meisho_id = m.meisho_id and f.owner_id = uid where m.region_id = p_region and m.active));
end $f$;
revoke all on function public.world_region_finds(text) from public, anon;
grant execute on function public.world_region_finds(text) to authenticated;
