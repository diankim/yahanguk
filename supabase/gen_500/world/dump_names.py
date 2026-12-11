import json, subprocess, sys
dsn = sys.argv[1]
Q = {
    'regions': "select region_name from world_map_regions", 'region_ids': "select region_id from world_map_regions",
    'territories': "select distinct territory_id from world_map_regions", 'nodes': "select node_name from world_exploration_nodes",
    'spots': "select spot_name from world_gathering_spots", 'monsters': "select monster_name from world_region_monsters",
    'monster_ids': "select monster_id from world_region_monsters", 'grounds': "select ground_name from world_expedition_grounds",
    'fish_grounds': "select ground_name from world_fish_grounds", 'sites': "select site_name from world_region_sites",
    'items': "select item_name from world_item_catalog", 'item_ids': "select item_id from world_item_catalog",
    'fish': "select fish_name from world_fish_species", 'fish_ids': "select fish_id from world_fish_species",
}
out = {}
for k, q in Q.items():
    r = subprocess.run(['psql', dsn, '-Atc', q], capture_output=True, text=True, check=True)
    out[k] = sorted(set(x for x in r.stdout.split('\n') if x))
json.dump(out, open('ref/existing_names.json', 'w'), ensure_ascii=False, indent=0)
print({k: len(v) for k, v in out.items()})
