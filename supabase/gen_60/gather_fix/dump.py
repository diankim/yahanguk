import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DSN = sys.argv[1] if len(sys.argv) > 1 else 'host=/var/lib/postgresql/pg60 port=55460 user=postgres dbname=yh60'

Q = {
    'spots': """select coalesce(jsonb_agg(jsonb_build_object('id', g.spot_id, 'reg', n.region_id, 'terr', r.territory_id, 'realm', coalesce(public.world_region_realm(n.region_id), 'main'),
        'safe', r.is_safe_zone, 'hl', n.hierarchy_level, 'cat', g.category, 'loot', to_jsonb(g.loot_items), 'lv', g.min_level, 'act', g.active) order by g.spot_id), '[]')
      from public.world_gathering_spots g join public.world_exploration_nodes n on n.node_id = g.node_id join public.world_map_regions r on r.region_id = n.region_id""",
    'items': """select jsonb_object_agg(item_id, jsonb_build_array(item_name, category, tier, coalesce(market_only, false), tradeable)) from public.world_item_catalog where base_item_id is null""",
    'recipe_lv': """select jsonb_object_agg(k, lv) from (select e.key k, min(r.minimum_level) lv from public.world_crafting_recipes r, jsonb_each(r.ingredients) e group by 1) z""",
    'quest_gather': """select coalesce(jsonb_agg(distinct jsonb_build_object('q', s.quest_id, 'items', t -> 'items', 'r', coalesce(t -> 'r', '[]'::jsonb))), '[]')
      from public.world_quest_steps s, jsonb_array_elements(coalesce(s.need -> 'tasks', '[]'::jsonb)) t where t ->> 't' = 'gather' and t ? 'items'""",
    'faction_gather': """select coalesce(jsonb_agg(distinct jsonb_build_object('q', s.scene_key, 'items', t -> 'items', 'r', coalesce(t -> 'r', '[]'::jsonb))), '[]')
      from public.world_faction_scenes s, jsonb_array_elements(coalesce(s.need -> 'tasks', '[]'::jsonb)) t where t ->> 't' = 'gather' and t ? 'items'""",
    'project_gather': """select coalesce(jsonb_agg(distinct x), '[]') from jsonb_each(public.world_project_rules() -> 'projects') e, jsonb_array_elements(e.value -> 'stages') st, jsonb_array_elements_text(st -> 'gather') x""",
    'profiles': """select jsonb_object_agg(region_id, to_jsonb(signature_resources)) from public.world_region_profiles""",
}


def run(sql):
    out = subprocess.run(['psql', DSN, '-X', '-At', '-c', sql], capture_output=True, text=True)
    if out.returncode:
        sys.exit(out.stderr)
    return json.loads(out.stdout)


ref = {k: run(v) for k, v in Q.items()}
ref['version'] = subprocess.run(['psql', DSN, '-X', '-At', '-c', "select value from public.world_app_meta where key = 'db_version'"], capture_output=True, text=True).stdout.strip()
json.dump(ref, open(os.path.join(HERE, 'ref', 'live.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
print({k: len(v) if hasattr(v, '__len__') else v for k, v in ref.items()})
