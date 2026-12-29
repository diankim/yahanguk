import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
db = sys.argv[1] if len(sys.argv) > 1 else 'yh_prod'
q = """select json_build_object(
 'db_version', (select value from public.world_app_meta where key = 'db_version'),
 'regions', (select json_object_agg(r.region_name, json_build_array(r.region_id, r.min_level, r.is_safe_zone,
     exists (select 1 from public.world_fish_grounds g where g.region_id = r.region_id),
     exists (select 1 from public.world_exploration_nodes x join public.world_gathering_spots s on s.node_id = x.node_id where x.region_id = r.region_id)))
   from public.world_map_regions r),
 'items', (select json_object_agg(item_name, item_id) from public.world_item_catalog where item_id not like '%\\_hq'),
 'recipes', (select json_agg(distinct output_item) from public.world_crafting_recipes),
 'alias', (select json_object_agg(n, k) from (select distinct on (n) n, k from (
     select regexp_replace(npc_name, '^.* ', '') n, npc_key k from public.world_quest_npcs
     union all select regexp_replace(npc_name, '^.* ', ''), npc_key from public.world_faction_npcs) a order by n, k) b),
 'spots', (select json_object_agg(region_id, items) from (select x.region_id, json_agg(distinct i) items
     from public.world_exploration_nodes x join public.world_gathering_spots s on s.node_id = x.node_id, unnest(s.loot_items) i group by x.region_id) z))"""
out = subprocess.run(['psql', '-d', db, '-Atc', q], capture_output=True, text=True, check=True).stdout
d = json.loads(out)
d['regions']['본부 정청'] = d['regions'].get('야행국 본부 정청')
json.dump(d, open(os.path.join(HERE, 'ref_epi.json'), 'w'), ensure_ascii=False, indent=0, sort_keys=True)
print({k: len(v) for k, v in d.items() if isinstance(v, (dict, list))})
