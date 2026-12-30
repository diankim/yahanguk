import json
import subprocess
import sys
import time

DB = sys.argv[1]
SIM = sys.argv[2]
JOBS = ['banyo', 'monk', 'diviner', 'gunner', 'painter']
P = ['psql', '-X', '-q', '-At', '-h', '/var/lib/postgresql/pg60', '-p', '55460', '-U', 'postgres', '-d', DB]
ENV = {'PGOPTIONS': '-c search_path=public,extensions', 'PATH': '/usr/bin:/bin'}


def run(sql):
    r = subprocess.run(P, input=sql, capture_output=True, text=True, env=ENV)
    return (r.stdout + r.stderr).strip()


def as_user(uid, sql):
    return run(f"select set_config('request.jwt.claim.sub', '{uid}', false), set_config('request.jwt.claims', '{{\"sub\":\"{uid}\",\"role\":\"authenticated\"}}', false) \\g /dev/null\nset role authenticated;\n{sql}")


def err(r):
    return r.split('ERROR:')[-1].strip()[:120] if 'ERROR' in r else None


uids = run("select string_agg(owner_id::text, ' ' order by owner_id) from (select owner_id from world_characters where not is_dead and level >= 50 order by owner_id limit 5) z").split()
rname = run("select region_name from world_map_regions where region_id = 'ah_mid'")
print('사람', len(uids), rname)
spec = [f"\\i {SIM}/gw_sim.sql", f"update world_characters set inventory = '{{}}'::jsonb where owner_id in ({','.join("'" + u + "'" for u in uids)});"] + [f"select pg_temp.yh_spec('{u}', '{j}', 60, 10, 0, '{rname}', '{{\"tonic\": 10, \"herb_salve\": 10}}'::jsonb);" for u, j in zip(uids, JOBS)]
spec.append(f"""update world_characters c set current_exploration_node_id = n.node_id, stamina = 40, stamina_at = now()
  from world_exploration_nodes n where n.region_id = 'ah_mid' and n.parent_node_id is null and c.owner_id in ({','.join("'" + u + "'" for u in uids)});
delete from world_active_encounters where owner_id in ({','.join("'" + u + "'" for u in uids)});
update world_expeditions set status = 'done' where owner_id in ({','.join("'" + u + "'" for u in uids)}) and status = 'active';
update world_idle_activities set status = 'claimed' where owner_id in ({','.join("'" + u + "'" for u in uids)}) and status = 'active';
select job_key, (select string_agg(slot || '=' || item_id, ' ' order by slot) from world_character_equipment e where e.owner_id = c.owner_id and slot in ('weapon','armor')) from world_characters c where owner_id in ({','.join("'" + u + "'" for u in uids)}) order by job_key;""")
print(run('\n'.join(spec))[-900:])
JOB = dict(zip(uids, JOBS))

print('\n## 합동 토벌(서버 보스 shadow) — 다섯 직업, 20박자')
run("update world_raids set status = 'failed', ended_at = now() where status in ('announced','signup','fight');")
rid = run("""insert into world_raids(kind, boss_key, boss_name, region_id, status, signup_until, spawn_at)
values ('world', 'shadow', '사슬 벗은 그림자', 'ah_mid', 'signup', now() + interval '1 minute', now()) returning raid_id""").split('\n')[-1].strip()
for u in uids:
    r = as_user(u, f"select left(world_raid_join('{rid}')::text, 80);")
    if err(r): print(' join', JOB[u], err(r))
print(' begin', run(f"select left(world_raid_begin_fight('{rid}')::text, 120);")[-120:])
coops = {u: run(f"select string_agg(skill_id, ',' order by unlock_rank) from world_coop_skills where job_key = '{JOB[u]}' and coalesce(once, false) = false and unlock_rank <= 36").split(',') for u in uids}
errs = {}
for b in range(20):
    for i, u in enumerate(uids):
        k = (b + i) % 6
        if k == 3:
            sql = f"select left(world_raid_action('{rid}', 'guard')::text, 60);"
        elif k == 5 and coops[u] and coops[u][0]:
            c = coops[u][b % len(coops[u])]
            sql = f"select left(world_raid_action('{rid}', 'coop', '{c}', null, null)::text, 60);"
        else:
            sql = f"select left(world_raid_action('{rid}', 'attack')::text, 60);"
        e = err(as_user(u, sql))
        if e: errs[e[:70]] = errs.get(e[:70], 0) + 1
        time.sleep(0.25)
print(' 오류', errs)
print(run(f"select status || ' hp=' || round(hp * 100.0 / max_hp, 1) || '%' from world_raids where raid_id = '{rid}'"))
print(run(f"select t || ' ×' || n from (select left(regexp_replace(text, '\\d+', '#', 'g'), 80) t, count(*) n from world_raid_log where raid_id = '{rid}' and text ~ '질풍|번짐|요기|길운|장전|점괘|발묵|화승|연환|몰아|점지' group by 1) q order by n desc limit 12"))
print(run(f"select job_key || ' ' || (select coalesce(string_agg(k, ','), '') from jsonb_object_keys(fx) k) || ' taken=' || taken || ' heal=' || heal || ' dmg=' || dmg from world_raid_members m where raid_id = '{rid}' order by job_key"))
print(run(f"select 'boss fx ' || (select string_agg(k, ',') from jsonb_object_keys(fx) k) || ' ink=' || coalesce((fx -> 'ink')::text, '-') from world_raids where raid_id = '{rid}'"))
run(f"update world_raids set status = 'failed', ended_at = now() where raid_id = '{rid}'")

print('\n## 비무(world_duel_run) — 직업마다 무도승과')
m = [u for u in uids if JOB[u] == 'monk'][0]
for u in uids:
    if u == m: continue
    r = run(f"select (r ->> 'winner') || ' 줄 ' || jsonb_array_length(r -> 'log') || ' 질풍덤 ' || (select count(*) from jsonb_array_elements(r -> 'log') x where x ->> 't' like '%질풍걸음%') from (select public.world_duel_run(array['{m}','{u}']::uuid[], array[1,2], array['{{}}','{{}}']::jsonb[]) r) z;")
    print(' monk vs', JOB[u], r[-200:])

print('\n## 파티 현장 토벌(world_pfight_*) — 다섯 직업 넷씩, 차례 18번')
L = ','.join("'" + u + "'" for u in uids)
run(f"""delete from world_party_members where owner_id in ({L});
delete from world_active_encounters where owner_id in ({L});
update world_characters set health = 100, spiritual_power = 100, stamina = 40, stamina_at = now() where owner_id in ({L});""")
lead = [u for u in uids if JOB[u] == 'painter'][0]
pid = run(f"insert into world_parties(leader_id) values ('{lead}') returning party_id").split('\n')[-1].strip()
run('\n'.join(f"insert into world_party_members(party_id, owner_id, role) values ('{pid}', '{u}', '{'leader' if u == lead else 'member'}');" for u in uids))
node = run("select node_id from world_exploration_nodes where region_id = 'ah_mid' and parent_node_id is null limit 1").strip()
print(' open', run(f"select left(public.world_battle_open('{lead}', 'ah_mid', '{node}', 0, 60)::text, 100);")[-120:])
run(f"update world_active_encounters set max_hp = max_hp * 30, current_hp = max_hp * 30 where owner_id = '{lead}'")
r = as_user(lead, "select left(world_pfight_call()::text, 200);")
print(' call', r[-200:])
fid = run(f"select fight_id from world_pfights where leader_id = '{lead}' order by created_at desc limit 1").strip()
for u in [x for x in uids if x != lead and JOB[x] != 'banyo']:
    if u != lead:
        e = err(as_user(u, f"select left(world_pfight_join('{fid}')::text, 60);"))
        if e: print(' join', JOB[u], e)
print(' start', run(f"select left(public.world_pfight_start('{fid}', true)::text, 120);")[-160:])
errs = {}
seen = {}
for step in range(40):
    t = run(f"select coalesce(turn_id::text, '') || '|' || status from world_pfights where fight_id = '{fid}'")
    tid, st = (t.split('|') + [''])[:2]
    if st != 'fight' or not tid: print(' 끝', st); break
    seen[JOB.get(tid, tid)] = seen.get(JOB.get(tid, tid), 0) + 1
    a = 'guard' if seen[JOB.get(tid, tid)] % 3 == 0 else 'attack'
    e = err(as_user(tid, f"select left(world_pfight_act('{fid}', '{a}', null)::text, 80);"))
    if e: errs[e[:70]] = errs.get(e[:70], 0) + 1
    time.sleep(1.05)
print(' 차례', seen, '오류', errs)
print(run(f"select left(x, 90) from world_pfights f, jsonb_array_elements_text(f.log) x where fight_id = '{fid}' and x ~ '질풍|번짐|요기|길운|장전|점괘|발묵|화승|연환|몰아' limit 14"))
print(run(f"select status || ' hp=' || hp || '/' || max_hp from world_pfights where fight_id = '{fid}'"))

print('\n## 원정(world_expedition_settle) — 직업마다 1시간 원정 정산')
exp_node = run("select node_id from world_exploration_nodes where region_id = 'ah_mid' and hierarchy_level >= 2 order by min_level, hierarchy_level limit 1").strip()
run(f"insert into world_exploration_discoveries(owner_id, node_id) select u, '{exp_node}'::uuid from unnest(array[{L}]::uuid[]) u on conflict do nothing; update world_characters set mount_tokens = 50, inventory = inventory || '{{\"tonic\": 5}}' where owner_id in ({L});")
run(f"delete from world_party_members where owner_id in ({L}); delete from world_active_encounters where owner_id in ({L});")
for u in uids:
    r = as_user(u, f"select left(world_expedition_start('{exp_node}', 60, 'balanced')::text, 100);")
    e = err(r)
    if e: print(' start', JOB[u], e); continue
    eid = run(f"select expedition_id from world_expeditions where owner_id = '{u}' and status = 'active' order by started_at desc limit 1").strip()
    run(f"update world_expeditions set started_at = now() - interval '61 minutes', ends_at = now() - interval '1 minute' where expedition_id = '{eid}'")
    r = run(f"select public.world_expedition_settle('{eid}', null);")
    e = err(r)
    if e: print(' settle', JOB[u], e)
    print(' ', JOB[u], run(f"select count(*) || '줄 · 직업 줄 ' || count(*) filter (where x ->> 'kind' = 'skill') || ' · ' || coalesce(string_agg(distinct left(x ->> 'text', 26), ' / ') filter (where x ->> 'kind' = 'skill'), '') from world_expeditions e, jsonb_array_elements(e.journal) x where expedition_id = '{eid}'"))
