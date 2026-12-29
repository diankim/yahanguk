import subprocess
import sys

DB = sys.argv[1]
JOBS = sys.argv[2].split(',') if len(sys.argv) > 2 else ['banyo', 'monk', 'diviner', 'gunner', 'painter']
REGION = sys.argv[3] if len(sys.argv) > 3 else 'field_outskirts'
P = ['psql', '-X', '-q', '-At', '-h', '/var/lib/postgresql/pg60', '-p', '55460', '-U', 'postgres', '-d', DB]
ENV = {'PGOPTIONS': '-c search_path=public,extensions', 'PATH': '/usr/bin:/bin'}
WEAPON = {'banyo': 'w_banyo1_a', 'monk': 'w_monk1_a', 'diviner': 'w_divin1_a', 'gunner': 'w_gun1_a', 'painter': 'w_paint1_a'}


def run(sql):
    r = subprocess.run(P, input=sql, capture_output=True, text=True, env=ENV)
    return r.stdout + r.stderr


out = []
for job in JOBS:
    uid = run(f"select owner_id from world_characters where job_key = '{job}' order by updated_at desc limit 1;").strip()
    if not uid:
        print(job, '캐릭터 없음')
        continue
    wpn = WEAPON.get(job)
    s = [f"""update world_characters c set location = r.region_name, current_exploration_node_id = n.node_id, health = 100, stamina = 40, stamina_at = now(),
  inventory = coalesce(c.inventory, '{{}}') || jsonb_build_object('{wpn}', 1, 'herb_salve', 3)
  from world_map_regions r join world_exploration_nodes n on n.region_id = r.region_id and n.parent_node_id is null
 where r.region_id = '{REGION}' and c.owner_id = '{uid}';""",
         f"select set_config('request.jwt.claim.sub', '{uid}', false), set_config('request.jwt.claims', '{{\"sub\":\"{uid}\",\"role\":\"authenticated\"}}', false);",
         "set role authenticated;",
         f"select 'equip ' || left(world_equip_item('{wpn}')::text, 80);",
         "select 'stats ' || left((world_combat_profile(false))::text, 300);"]
    for i in range(14):
        s.append("select 'search ' || coalesce(r ->> 'outcome', '') || ' ' || left(coalesce(r ->> 'content', ''), 40) from (select world_field_search() r) z;")
        s.append("select pg_sleep(1.0);")
        s.append("select case when exists (select 1 from world_active_encounters where owner_id = fn_owner_auth_uid() and result is null and not defeated and not coalesce(fled, false)) then 'IN_BATTLE' else '' end;")
    s.append("\\echo -- fight")
    for i in range(30):
        s.append("select 'atk ' || coalesce(r ->> 'outcome', '') || ' hp=' || coalesce(r #>> '{me,health}', '') || ' ' || left((r - 'me' - 'loot')::text, 190) from (select world_battle_action('attack', null) r) z;")
        s.append("select pg_sleep(1.05);")
    s.append("reset role;")
    s.append(f"select 'after level=' || level || ' hp=' || health || ' sp=' || spiritual_power || ' xp=' || experience || ' skill=' || coalesce((skill_progress -> (select line from (select public.world_job_line('{job}') line) q))::text, '-') from world_characters where owner_id = '{uid}';")
    res = run('\n'.join(s))
    lines = [x for x in res.split('\n') if x and x != 'IN_BATTLE' and 'pg_sleep' not in x]
    print('=====', job, uid)
    seen_fight = False
    for x in lines:
        if x.startswith('search') or x.startswith('atk') or x.startswith('ERROR') or x.startswith('equip') or x.startswith('stats') or x.startswith('after') or x.startswith('--'):
            if x.startswith('ERROR') and ('no_battle' in x or '전투' in x and seen_fight):
                continue
            if x.startswith('atk'):
                seen_fight = True
            print(' ', x[:220])
