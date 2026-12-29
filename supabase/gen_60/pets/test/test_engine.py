import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
P = json.load(open(os.path.join(HERE, '..', '..', 'out', 'pets60', 'patch.json')))
DB = sys.argv[1] if len(sys.argv) > 1 else 'yh60_content_pet'
Q = lambda s: "'" + s.replace("'", "''") + "'"
J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False) + '$J$::jsonb'
subprocess.run(['sudo', '-u', 'postgres', 'dropdb', '--if-exists', DB], check=True)
subprocess.run(['sudo', '-u', 'postgres', 'createdb', DB], check=True)
ev_types = sorted({r['ev'] for r in P['ev_rules']})
rules = {'skins': P['skins'], 'ev_types': ev_types}
prog = ("create function public.world_pet_skin_prog(p_uid uuid, p_rule jsonb, p_full jsonb default null) returns int language plpgsql as $f$\n"
        "declare by_ text := p_rule ->> 'by'; v int;\nbegin\n  if by_ = 'boss' then v := -1;\n" + P['prog_old'] + "    v := -2;\n  end if;\n  return coalesce(v, 0);\nend $f$;")
trg = ("create function public.world_pet_skin_trg() returns trigger language plpgsql as $f$\nbegin\n  if tg_table_name = 'world_events' then\n    null;\n"
       + P['trg_old'] + "    null;\n  end if;\n  return null;\nend $f$;")
sql = f"""
create table public.world_title_counts(owner_id uuid, base text, n int, primary key (owner_id, base));
create table public.world_projects(project_key text primary key, stage int);
create table public.world_project_contrib(project_key text, owner_id uuid, total bigint);
create table public.yh_calls(uid uuid, by_ text);
create table public.world_events(actor_id uuid, event_type text, payload jsonb, created_at timestamptz default now());
create function public.world_title_base(r jsonb) returns text language sql immutable as $$ select md5((r - 'n')::text) $$;
create function public.world_title_ev_count(p_owner uuid, p_rule jsonb) returns int language sql as $$ select n from public.world_title_counts where owner_id = p_owner and base = public.world_title_base(p_rule) $$;
create function public.world_time_phase(at timestamptz) returns text language sql as $$ select 'noon' $$;
create function public.world_title_ev_match(r jsonb, pl jsonb, at timestamptz) returns boolean language sql as $$
  select (not r ? 'p' or pl @> (r -> 'p')) and (not r ? 'has' or pl ? (r ->> 'has'))
     and (not r ? 'phase' or coalesce(pl ->> 'env_phase', public.world_time_phase(at)) = r ->> 'phase') $$;
create function public.world_pet_skin_rules() returns jsonb language sql immutable as $$ select {J(rules)} $$;
create function public.world_pet_skin_check(p_uid uuid, p_by text) returns int language plpgsql as $$ begin insert into public.yh_calls values (p_uid, p_by); return 0; end $$;
{prog}
{trg}
create trigger trg_world_pet_skin after insert on public.world_events for each row execute function public.world_pet_skin_trg();
create or replace function pg_temp.yh_fix_all(p_fn regprocedure, p_old text, p_new text, p_n int) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_fn); n int;
begin
  n := (length(d) - length(replace(d, p_old, ''))) / length(p_old);
  if n <> p_n then raise exception 'yh_fix_all % : %', p_fn, n; end if;
  execute replace(d, p_old, p_new);
end $f$;
select pg_temp.yh_fix_all('public.world_pet_skin_prog(uuid,jsonb,jsonb)'::regprocedure, {Q(P['prog_old'])}, {Q(P['prog_new'])}, 1);
select pg_temp.yh_fix_all('public.world_pet_skin_trg()'::regprocedure, {Q(P['trg_old'])}, {Q(P['trg_new'])}, 1);
"""
u = '00000000-0000-0000-0000-000000000001'
fish = P['skins']['ah_ninewater_dragon']
rr = fish['rules']
sql += f"""
insert into public.world_title_counts select '{u}', public.world_title_base(r), (row_number() over ())::int * 10 from jsonb_array_elements({J(rr)}) r;
insert into public.world_projects values ('c:ahop', 4);
insert into public.world_project_contrib values ('c:ahop', '{u}', 100);
insert into public.world_events(actor_id, event_type, payload) values
 ('{u}', 'fish', '{{"region_id": "ah_mill", "fish": "x"}}'),
 ('{u}', 'fish', '{{"region_id": "pd_shore"}}'),
 ('{u}', 'explore', '{{"region_id": "x", "env_weather": "snow"}}'),
 ('{u}', 'explore', '{{"region_id": "x", "env_weather": "rain", "env_phase": "dusk"}}'),
 ('{u}', 'explore', '{{"region_id": "x", "env_weather": "rain", "env_phase": "dawn"}}'),
 ('{u}', 'battle_fled', '{{"sneak": false}}'),
 ('{u}', 'battle_fled', '{{"sneak": true}}'),
 ('{u}', 'combat', '{{"region_id": "ah_mill"}}'),
 ('{u}', 'shop_buy', '{{"shop": "ah_mill_shop"}}'),
 ('{u}', 'craft', '{{"line": "smithing"}}'),
 ('{u}', 'craft', '{{"line": "cooking"}}');
select json_build_object(
  'fish_prog', public.world_pet_skin_prog('{u}', {J(fish)}),
  'fish_want', (select sum(n) from public.world_title_counts),
  'project', public.world_pet_skin_prog('{u}', {J(P['skins']['ah_tank_mountain_turtle'])}),
  'boss', public.world_pet_skin_prog('{u}', '{{"by": "boss"}}'),
  'craft', public.world_pet_skin_prog('{u}', '{{"by": "craft"}}'),
  'calls', (select count(*) from public.yh_calls where by_ = 'ev'));
"""
r = subprocess.run(['sudo', '-u', 'postgres', 'psql', '-X', '-q', '-At', '-v', 'ON_ERROR_STOP=1', '-d', DB], input=sql, capture_output=True, text=True)
if r.returncode: sys.exit(r.stderr)
res = json.loads(r.stdout.strip().splitlines()[-1])
print(res)
want = dict(fish_prog=res['fish_want'], project=4, boss=-1, craft=-2, calls=6)
bad = {k: (res[k], v) for k, v in want.items() if res[k] != v}
print('맞음' if not bad else f'틀림 {bad}')
sys.exit(1 if bad else 0)
