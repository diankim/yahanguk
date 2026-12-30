update public.world_map_regions set travel_from = array_append(travel_from, 'nk_isle') where region_id = 'bs_town' and not ('nk_isle' = any(travel_from));
update public.world_map_regions set travel_from = array_append(travel_from, 'bs_town') where region_id = 'nk_isle' and not ('bs_town' = any(travel_from));
update public.world_app_meta set value = '20261230060000' where key = 'db_version';
