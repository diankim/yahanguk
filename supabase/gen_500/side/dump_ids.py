import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
db = sys.argv[1] if len(sys.argv) > 1 else 'yh_prod'
q = """select json_build_object(
 'regions', (select json_object_agg(region_name, region_id) from public.world_map_regions),
 'items', (select json_object_agg(item_name, item_id) from public.world_item_catalog where item_id not like '%\\_hq'),
 'monsters', (select json_object_agg(monster_name, monster_id) from (select distinct on (monster_name) monster_name, monster_id from public.world_region_monsters order by monster_name, monster_id) m),
 'fish', (select json_object_agg(fish_name, fish_id) from public.world_fish_species),
 'npcs', (select json_object_agg(npc_name, npc_key) from (select npc_name, npc_key from public.world_quest_npcs union all select npc_name, npc_key from public.world_faction_npcs) n))"""
out = subprocess.run(['psql', '-d', db, '-Atc', q], capture_output=True, text=True, check=True).stdout
json.dump(json.loads(out), open(os.path.join(HERE, 'ref_ids.json'), 'w'), ensure_ascii=False, indent=0, sort_keys=True)
print({k: len(v) for k, v in json.loads(out).items()})
