import json, sys, importlib.util
from pathlib import Path
ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / 'supabase' / 'gen_60' / 'jobs'))
sys.path.insert(0, str(ROOT / 'tools' / 'gamedata'))
import skills_data60 as S
import devices60 as DV
import balance60 as BL
spec = importlib.util.spec_from_file_location('gdgen', ROOT / 'tools' / 'gamedata' / 'gen.py')
G = importlib.util.module_from_spec(spec); spec.loader.exec_module(G)
p = ROOT / 'assets' / 'js' / 'gamedata.js'
s = p.read_text()
d = json.loads(s[s.index('{'):s.rindex('}') + 1])
for k, j in S.JOBS.items():
    d['jobBase'][k] = j['base']
    d['jobSkillCost'][k] = j['skill']['cost']
    d['jobSkills'][k] = {'desc': j['skill']['desc'], 'name': j['skill']['name']}
    if j['kinds']:
        for kk in j['kinds']:
            if k not in d['kindJobs'][kk]: d['kindJobs'][kk].append(k)
d['soloAid'].update(BL.SOLO)
if 'contrib' in d: d['contrib'].setdefault('job_mul', {}).update(BL.JOB_MUL)
if 'tourney' in d: d['tourney'].setdefault('job', {}).update(BL.DUEL)
if 'boss' in d: d['boss'].setdefault('mukjeok', {}).setdefault('solo', {}).update(BL.MK_SOLO)
if 'presence' in d: d['presence'].setdefault('cap', {})['banyo'] = 300
if 'weaponRules' in d: d['weaponRules'].setdefault('forms', {}).update({k: v for k, v in json.loads(open(ROOT / 'supabase/gen_60/out/jobs60/a_jobs.sql').read().split("(public.world_weapon_rules() -> 'forms') || '")[1].split("'::jsonb")[0]).items()})
have = {c['id'] for c in d.get('coop', [])}
for c in S.COOP:
    if c[0] not in have: d['coop'].append({'id': c[0], 'job': c[1], 'rank': c[2], 'name': c[3], 'desc': c[4], 'target': c[5], 'cost': c[7], 'cd': c[8]})
d['jobDevice'] = DV.rules()
G.write(d)
print('ok', len(d))
