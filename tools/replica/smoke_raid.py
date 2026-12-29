import subprocess
import sys
import time

DB, BOSS, REGION = sys.argv[1], sys.argv[2], sys.argv[3]
N = int(sys.argv[4]) if len(sys.argv) > 4 else 4
BEATS = int(sys.argv[5]) if len(sys.argv) > 5 else 30
P = ['psql', '-X', '-q', '-At', '-h', '/var/lib/postgresql/pg60', '-p', '55460', '-U', 'postgres', '-d', DB]
ENV = {'PGOPTIONS': '-c search_path=public,extensions', 'PATH': '/usr/bin:/bin'}


def run(sql):
    r = subprocess.run(P, input=sql, capture_output=True, text=True, env=ENV)
    return (r.stdout + r.stderr).strip()


def as_user(uid, sql):
    return run(f"select set_config('request.jwt.claim.sub', '{uid}', false), set_config('request.jwt.claims', '{{\"sub\":\"{uid}\",\"role\":\"authenticated\"}}', false) \\g /dev/null\nset role authenticated;\n{sql}")


uids = run(f"select string_agg(owner_id::text, ' ' order by level desc, owner_id) from (select owner_id, level from world_characters where not is_dead order by level desc, owner_id limit {N}) z").split()
print('참가', len(uids))
run(f"""update world_raids set status = 'failed', ended_at = now() where status in ('announced','signup','fight');
update world_characters c set location = r.region_name, current_exploration_node_id = n.node_id, health = 100, mental = 100, spiritual_power = 100, downed_at = null,
  travel_destination = null, travel_arrives_at = null, level = greatest(level, 60)
  from world_map_regions r join world_exploration_nodes n on n.region_id = r.region_id and n.parent_node_id is null
 where r.region_id = '{REGION}' and c.owner_id in ({','.join("'" + u + "'" for u in uids)});
update world_expeditions set status = 'done' where owner_id in ({','.join("'" + u + "'" for u in uids)}) and status = 'active';
update world_idle_activities set status = 'claimed' where owner_id in ({','.join("'" + u + "'" for u in uids)}) and status = 'active';""")
if BOSS.startswith('isle_'):
    rid = run(f"select world_isle_open('{BOSS}', '{REGION}', 60)")
else:
    rid = run(f"""insert into world_raids(kind, boss_key, boss_name, region_id, status, signup_until, spawn_at)
values ('world', '{BOSS}', (select coalesce(public.world_raid_boss_key_rules('{BOSS}') ->> 'name', '{BOSS}')), '{REGION}', 'signup', now() + interval '1 minute', now()) returning raid_id""")
rid = rid.split('\n')[-1].strip()
print('raid', rid)
for u in uids:
    print(' join', as_user(u, f"select left(world_raid_join('{rid}')::text, 120);")[-160:])
print('begin', run(f"select left(world_raid_begin_fight('{rid}')::text, 200);")[-200:])
print(' 상태', run(f"select status || ' hp=' || hp || '/' || max_hp || ' phase=' || phase from world_raids where raid_id = '{rid}'"))
errs = {}
acts = 0
for b in range(BEATS):
    for i, u in enumerate(uids):
        act = 'guard' if (b + i) % 4 == 3 else 'attack'
        r = as_user(u, f"select coalesce(r ->> 'ok', '') || ' ' || left(coalesce(r ->> 'say', r ->> 'content', ''), 60) from (select world_raid_action('{rid}', '{act}') r) z;")
        acts += 1
        if 'ERROR' in r:
            k = r.split('ERROR:')[-1].strip()[:90]
            errs[k] = errs.get(k, 0) + 1
        time.sleep(0.5)
    if b % 5 == 4:
        print(f' 박자 {b + 1}', run(f"select status || ' hp=' || hp || '/' || max_hp || ' phase=' || phase || ' fx=' || coalesce((select string_agg(k, ',') from jsonb_object_keys(fx) k), '') from world_raids where raid_id = '{rid}'"))
print('행동', acts, '오류', errs)
print(run(f"select kind || ' ' || count(*) from world_raid_log where raid_id = '{rid}' group by kind order by 1"))
print(run(f"select left(text, 90) from world_raid_log where raid_id = '{rid}' and kind not in ('hit','dmg','atk') order by id desc limit 15"))
print('snapshot', as_user(uids[0], f"select left((world_raid_snapshot('{rid}') -> 'raid')::text, 400);")[-400:])
