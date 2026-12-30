import subprocess
import sys
import time

DB = sys.argv[1]
P = ['psql', '-X', '-q', '-At', '-h', '/var/lib/postgresql/pg60', '-p', '55460', '-U', 'postgres', '-d', DB]
ENV = {'PGOPTIONS': '-c search_path=public,extensions', 'PATH': '/usr/bin:/bin'}


def run(sql):
    r = subprocess.run(P, input=sql, capture_output=True, text=True, env=ENV)
    return (r.stdout + r.stderr).strip()


u = run("select owner_id from world_characters where job_key = 'monk' and level >= 50 order by owner_id limit 1")
node = run("select node_id from world_exploration_nodes where region_id = 'ah_mid' and parent_node_id is null limit 1")
run(f"""delete from world_party_members where owner_id = '{u}'; delete from world_pfight_members where owner_id = '{u}'; delete from world_active_encounters where owner_id = '{u}';
update world_characters set health = 100, spiritual_power = 100 where owner_id = '{u}';""")
run(f"select public.world_battle_open('{u}', 'ah_mid', '{node}', 0, 60)")
run(f"update world_active_encounters set max_hp = max_hp * 50, current_hp = max_hp * 50, last_action_at = now() - interval '5 seconds' where owner_id = '{u}'")
J = f"select set_config('request.jwt.claim.sub', '{u}', false), set_config('request.jwt.claims', '{{\"sub\":\"{u}\",\"role\":\"authenticated\"}}', false) \\g /dev/null\nset role authenticated;\n"
for gap in (1.05, 0.76):
    hits = saved = rej = 0
    for i in range(14):
        run(f"update world_characters set health = 100 where owner_id = '{u}'; update world_active_encounters set intent = 'strike' where owner_id = '{u}'")
        r = run(J + "select coalesce(r ->> 'taken', '0') || '|' || coalesce((r -> 'battle' -> 'pfx' -> 'gale' ->> 'n'), '-') || '|' || coalesce(r ->> 'gap_ms', '') || '|' || (r ->> 'lines') from (select world_battle_action('attack', null) r) z;")
        if 'ERROR' in r:
            rej += 1; msg = r.split('ERROR:')[-1].split('\n')[0].strip()
        else:
            t, n, g, ln = (r.split('|', 3) + ['', '', '', ''])[:4]
            if int(t or 0) > 0: hits += 1
            if '따라오지 못했다' in ln: saved += 1
        time.sleep(gap)
    print(f'간격 {gap}s: 맞음 {hits} · 반격 막힘(질풍) {saved} · 간격 거절 {rej}' + (f' ({msg})' if rej else ''))
run(f"delete from world_active_encounters where owner_id = '{u}'")
