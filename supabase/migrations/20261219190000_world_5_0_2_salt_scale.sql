lock table public.world_gathering_spots, public.world_gathering_discoveries in share row exclusive mode;

insert into public.world_gathering_spots(spot_id, node_id, spot_name, category, loot_items, min_level, yield_min, yield_max, difficulty, active)
select gen_random_uuid(), '64a4df94-9723-4a19-a28f-8f68508ee00e', '어귀의 소금물 고인 갯웅덩이', 'water', array['river_reed','drowned_scale','drowned_scale','fd_minari'], 5, 1, 2, 1, true
 where not exists (select 1 from public.world_gathering_spots where spot_name = '어귀의 소금물 고인 갯웅덩이');

insert into public.world_gathering_spots(spot_id, node_id, spot_name, category, loot_items, min_level, yield_min, yield_max, difficulty, active)
select gen_random_uuid(), '43a8e712-d280-4385-8de8-a2fedb601d87', '짠물 스민 갈대 웅덩이', 'water', array['river_reed','river_reed','drowned_scale','drowned_scale','fd_minari'], 5, 1, 1, 4, true
 where not exists (select 1 from public.world_gathering_spots where spot_name = '짠물 스민 갈대 웅덩이');

insert into public.world_gathering_discoveries(owner_id, spot_id)
select c.owner_id, s.spot_id from public.world_characters c, public.world_gathering_spots s
 where s.spot_name = '어귀의 소금물 고인 갯웅덩이'
on conflict do nothing;

insert into public.world_gathering_discoveries(owner_id, spot_id)
select c.owner_id, s.spot_id from public.world_characters c, public.world_gathering_spots s
 where s.spot_name = '짠물 스민 갈대 웅덩이'
   and not exists (select 1 from public.world_gathering_spots o join public.world_exploration_nodes n on n.node_id = o.node_id
                    where n.region_id = 'salt_village' and o.active and o.spot_name <> '짠물 스민 갈대 웅덩이'
                      and not exists (select 1 from public.world_gathering_discoveries d where d.owner_id = c.owner_id and d.spot_id = o.spot_id))
on conflict do nothing;
