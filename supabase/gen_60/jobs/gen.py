import json, math, os, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'gen_340'))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'gen_500', 'world'))
import skills_data60 as S
import weapons60 as W
import data_60 as D60
from skills_data import LINES as L340

OUT = os.path.join(HERE, '..', 'out', 'jobs60')
REF = json.load(open(os.path.join(HERE, '..', '..', 'gen_500', 'world', 'ref', 'existing_names.json')))
TPL = json.load(open(os.path.join(HERE, 'ref', 'weapon_templates.json')))['rows']
STATS = ['strength', 'agility', 'vitality', 'perception', 'willpower', 'spirit_affinity']
COEF = {'melee': {'strength': 1.0}, 'magic': {'spirit_affinity': 0.75, 'willpower': 0.4}, 'ranged': {'agility': 0.6, 'perception': 0.45}}
KINDS = {'sky': '천상', 'bird': '비금', 'ward': '금주', 'wood': '목령', 'ghost': '영귀', 'giant': '거괴', 'shell': '갑각', 'swarm': '군충',
         'venom': '독충', 'water': '수귀', 'mirror': '경요', 'shadow': '은형', 'breaker': '파봉'}
KIND_JOBS = {'sky': ['analyst', 'spearman'], 'bird': ['scout', 'spearman'], 'ward': ['sealmaster', 'formation'], 'wood': ['artificer'],
             'ghost': ['exorcist'], 'giant': ['sealmaster', 'bloodknight'], 'shell': ['artificer', 'bloodknight'], 'swarm': ['tamer'],
             'venom': ['medic'], 'water': ['medic', 'formation'], 'mirror': ['analyst'], 'shadow': ['scout', 'tamer'], 'breaker': ['exorcist']}
OLD_COOP_IDS = {'art_mend', 'art_supply', 'art_shield', 'art_array', 'an_share', 'exo_cover', 'an_break', 'exo_guardian', 'bk_drink', 'bk_mantle',
                'bk_brace', 'bk_undying', 'an_point', 'exo_mantra', 'exo_barrier', 'an_command', 'fm_point', 'fm_gate', 'fm_reckon', 'fm_nine',
                'med_aid', 'med_needle', 'med_revive', 'med_pulse', 'sc_mark', 'sc_path', 'sc_smoke', 'sc_signal', 'seal_ward', 'seal_might',
                'seal_chain', 'seal_bagua', 'sp_aim', 'sp_wall', 'sp_hook', 'sp_charge', 'tm_fetch', 'tm_guard', 'tm_herd', 'tm_pack'}
CRAFT_FIELDS = {'smithing', 'carpentry', 'artifice', 'wardcraft', 'weaving', 'leatherwork', 'alchemy', 'cooking'}
DUEL_KINDS = {'heal', 'crit', 'focus', 'burst', 'pierce', 'bind'}
BASE_R = [3, 8, 13, 18, 24, 30, 36, 43, 50]
CHOICE_R = [13, 24, 30, 43]
ERR, WARN = [], []


def err(m):
    ERR.append(m)


def warn(m):
    WARN.append(m)


def T(s):
    return 'null' if s is None else "'" + str(s).replace("'", "''") + "'"


def J(o):
    return T(json.dumps(o, ensure_ascii=False)) + '::jsonb'


def num(x):
    return int(x) if float(x) == int(x) else round(x, 2)


ALL_JOBS = S.OLD_JOBS + list(S.JOBS)
item_names = set(REF['items'])
item_ids = set(REF['item_ids'])
import gear_50
for g in gear_50.G:
    item_names.add(g[2]); item_ids.add(g[1])
for it in D60.ITEMS:
    item_ids.add(it[0]); item_names.add(it[1])

for j, d in S.JOBS.items():
    if j in S.OLD_JOBS:
        err(f'직업 키 겹침 {j}')
    if sorted(d['base']) != sorted(STATS) or sum(d['base'].values()) != 30:
        err(f'{j} 기본 능력치 합 {sum(d["base"].values())}(30이어야)')
    if len(set(d['alloc'])) != 3 or not set(d['alloc']) <= set(STATS):
        err(f'{j} 주 능력치 셋이 아님')
    if d['line'] in S.EXISTING_CATS or d['line'] in S.OLD_LINES.values():
        err(f'{j} 계열 키 {d["line"]}가 이미 있음')
    if d['line'] not in S.LINES:
        err(f'{j} 계열 표 없음')
    if d['role'] not in S.ROLE_ORDER:
        err(f'{j} 역할 {d["role"]}')
    for k in d['kinds']:
        if k not in KINDS:
            err(f'{j} 갈래 {k} 없음')
    if d['skill']['duel']['kind'] not in DUEL_KINDS:
        err(f'{j} 비무 kind {d["skill"]["duel"]["kind"]}')
    for slot in ('weapon', 'armor', 'amulet', 'shoes', 'tool'):
        x = d['start'].get(slot)
        if x and slot != 'weapon' and x not in item_ids:
            err(f'{j} 시작 장비 {x} 없음')
    if d['start']['weapon'] != W.item_id(j, 0, 0):
        err(f'{j} 시작 무기 {d["start"]["weapon"]} ≠ {W.item_id(j, 0, 0)}')
    for x in d['start'].get('items', {}):
        if x not in item_ids:
            err(f'{j} 시작 물품 {x} 없음')
kind_jobs = {k: list(v) for k, v in KIND_JOBS.items()}
for j, d in S.JOBS.items():
    for k in d['kinds']:
        kind_jobs[k].append(j)
for k, v in kind_jobs.items():
    if len(v) < 2:
        err(f'갈래 {KINDS[k]} 맡은 직업 {len(v)}')

ids = Counter()
used_fx = set()
for line, (nm, cat, base, choices, master, t55, peak) in S.LINES.items():
    if [b[0] for b in base] != BASE_R:
        err(f'{line} 기본 기술 단계 {[b[0] for b in base]}')
    if [c[0] for c in choices] != CHOICE_R:
        err(f'{line} 택일 단계')
    for r, n, fx, dsc in base:
        ids[f'{line}_t{r}'] += 1
        for k in fx:
            used_fx.add(k)
            if k not in S.KNOWN_FX and k not in S.NEW_FX:
                err(f'{line}_t{r} 효과 키 {k} 모름')
    for r, a, b in choices:
        for slot, c in (('a', a), ('b', b)):
            ids[f'{line}_c{r}{slot}'] += 1
            if len(c) != 4 or set(c[3]) != {'atk', 'guard', 'win', 'heal', 'kind', 'txt'} or not c[3]['txt']:
                err(f'{line}_c{r}{slot} 원정 칸 빠짐')
        if a[1] == b[1]:
            err(f'{line}_c{r} 두 갈래 이름이 같음')
    ids[f'{line}_m50'] += 1; ids[f'{line}_t55'] += 1; ids[f'{line}_p60'] += 1
for k in S.NEW_FX:
    if k not in used_fx:
        warn(f'새 효과 키 {k}를 기본 기술이 안 씀(직업 장치에서만)')
for k, v in ids.items():
    if v > 1:
        err(f'기술 id 겹침 {k}')
names = Counter()
for line, v in S.LINES.items():
    for r, n, fx, d in v[2]:
        names[n] += 1
    for r, a, b in v[3]:
        names[a[0]] += 1; names[b[0]] += 1
    names[v[4][0]] += 1; names[v[5]] += 1; names[v[6][0]] += 1
for line, (n, c) in S.PEAK_OLD.items():
    names[n] += 1
for k, v in names.items():
    if v > 1:
        warn(f'기술 이름 겹침 「{k}」 {v}번')

coop_by_job = {}
for row in S.COOP:
    cid, job, r, n, dsc, tgt, eff, cost, cd, xw, xh, xt = row
    if cid in OLD_COOP_IDS:
        err(f'협동 기술 id 겹침 {cid}')
    if eff['type'] not in S.KNOWN_COOP and eff['type'] not in S.NEW_COOP:
        err(f'{cid} 종류 {eff["type"]} 모름')
    for f in eff:
        if f not in ('type', 'n', 'pct', 'amt', 'pres', 'miss', 'hp', 'heal', 'strike', 'stagger', 'secs', 'pet_x2') and f not in S.NEW_COOP_FIELDS:
            err(f'{cid} 칸 {f} 모름')
    if tgt not in ('self', 'ally', 'boss', 'all'):
        err(f'{cid} 대상 {tgt}')
    coop_by_job.setdefault(job, []).append(row)
for j in S.JOBS:
    rs = [x[2] for x in coop_by_job.get(j, [])]
    if rs != [3, 8, 18, 36]:
        err(f'{j} 협동 기술 단계 {rs}')
    line = S.JOBS[j]['line']
    want = [x[0] for x in coop_by_job[j] if x[2] == 36][0]
    if S.LINES[line][6][1] != want:
        err(f'{line} 60단계 고유가 36단계 협동 기술({want})이 아님')
cids = Counter(x[0] for x in S.COOP)
for k, v in cids.items():
    if v > 1:
        err(f'협동 기술 id 겹침 {k}')


def awake(eff):
    o = {}
    for k, v in eff.items():
        if k in S.AWAKE['scale'] and isinstance(v, (int, float)) and not isinstance(v, bool):
            x = v * S.AWAKE['mul']
            cap = S.AWAKE['caps'].get(k)
            if cap is not None and x > cap:
                warn(f'깨친 판 {k} {x}가 상한 {cap}을 넘어 자름')
                x = cap
            o[k] = num(round(x, 2) if isinstance(v, float) else round(x))
        elif isinstance(v, dict):
            o[k] = awake(v)
        else:
            o[k] = v
    return o


AWAKE_ROWS = []
for line, (pname, cid) in list(S.PEAK_OLD.items()) + [(d['line'], (S.LINES[d['line']][6][0], S.LINES[d['line']][6][1])) for d in S.JOBS.values()]:
    if cid in S.OLD_COOP36:
        job, n, tgt, eff, cost, cd = S.OLD_COOP36[cid]
    else:
        row = [x for x in S.COOP if x[0] == cid][0]
        job, n, tgt, eff, cost, cd = row[1], row[3], row[5], row[6], row[7], row[8]
    e2 = dict(awake(eff), once=True)
    cd2 = max(S.AWAKE['cd_min'], cd - S.AWAKE['cd_cut'])
    AWAKE_ROWS.append(dict(id=f'{cid}_aw', job=job, line=line, peak=pname, base=cid, name=f'깨친 {n}', target=tgt, eff=e2, cost=cost, cd=cd2,
                           old_eff=eff, old_cd=cd))

form_names = Counter()
plan = []
tpl = {}
for iid, job, v, t, r, dcount in TPL:
    tpl.setdefault((job, v, t), []).append((iid, r, dcount))
for (j, k), (oj, ov) in W.TEMPLATE_JOB.items():
    form, wt, v, field, flavor = W.FORMS60[j][k]
    if wt != S.JOBS[j]['wtype']:
        err(f'{j} 무기 {form} 종류 {wt} ≠ 직업 {S.JOBS[j]["wtype"]}')
    if field not in CRAFT_FIELDS:
        err(f'{form} 제작 분야 {field}')
    if len(W.NAMES[(j, k)]) != 11:
        err(f'{j} {form} 이름 {len(W.NAMES[(j, k)])}개(11이어야)')
    for t in range(11):
        iid, nm = W.item_id(j, k, t), W.name_of(j, k, t)
        form_names[nm] += 1
        if nm in item_names:
            err(f'무기 이름 겹침 「{nm}」')
        if iid in item_ids:
            err(f'무기 id 겹침 {iid}')
        if t < 10:
            c = sorted(tpl.get((oj, ov, t + 1), []), key=lambda x: (not x[1], -x[2], not x[0].startswith('w_')))
            if not c:
                err(f'{iid} 틀 무기 없음({oj} {ov} {t + 1}단계)')
                continue
            src = c[0][0]
            rsrc = src if c[0][1] else next((x[0] for x in sorted(sum((tpl.get((jj, vv, t + 1), []) for (jj, vv, tt) in tpl if tt == t + 1 and jj == oj), []), key=lambda x: not x[1]) if x[1]), None)
            if not c[0][1]:
                warn(f'{iid}: 틀 {src}에 제작법이 없어 같은 단계 {oj} 무기 {rsrc}의 제작법을 빌림')
            plan.append(dict(t=t, id=iid, name=nm, job=j, k=k, src=src, rsrc=rsrc, drops=src, field=field))
        else:
            src = sorted(tpl[(oj, ov, 10)], key=lambda x: (not x[1], -x[2]))[0][0]
            for m in W.MATS11[(j, k)]:
                if m not in {it[0] for it in D60.ITEMS}:
                    err(f'{iid} 재료 {m}이(가) data_60 ITEMS에 없음')
            plan.append(dict(t=t, id=iid, name=nm, job=j, k=k, src=src, rsrc=src, drops=None, field=field, mats=W.MATS11[(j, k)]))
for k, v in form_names.items():
    if v > 1:
        err(f'새 무기 이름 안에서 겹침 「{k}」')

os.makedirs(OUT, exist_ok=True)
HEAD = open(os.path.join(HERE, '..', '..', 'gen_340', 'sql', '0_head.sql')).read() + '''
create or replace function pg_temp.yh_rules(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text; lang text;
begin
  select p.prosrc, l.lanname into body, lang from pg_proc p join pg_language l on l.oid = p.prolang where p.oid = p_fn;
  if position(body in src) = 0 then raise exception 'yh_rules %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, case when lang = 'plpgsql' then ' begin return (' || quote_literal(p_j::text) || ')::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;
'''

a = []
w = a.append
w("alter table public.world_characters drop constraint world_characters_job_key_check;")
w("alter table public.world_characters add constraint world_characters_job_key_check\n  check (job_key = any (array[" + ', '.join(T(x) for x in ALL_JOBS) + "]));")
nb = ''.join(f"\n    when {T(j).ljust(12)} then '{json.dumps({s: d['base'][s] for s in STATS}, separators=(',', ':'))}'" for j, d in S.JOBS.items())
w("select pg_temp.yh_fix('world_job_base', array[$q$\n    when 'analyst'    then$q$, $q$" + nb + "\n    when 'analyst'    then$q$]);")
ne = ''
for j, d in S.JOBS.items():
    cases = ' '.join(f"when '{k}' then {v}" for k, v in d['effect'].items())
    ne += f"\n      when {T(j).ljust(12)} then " + (f"case p_key {cases} else 0 end" if cases else '0')
old_f = "\n      when 'formation'  then case p_key when 'shield_pct' then 15 when 'healing_pct' then -10 when 'mental_loss_pct' then -5 else 0 end"
w("select pg_temp.yh_fix('world_job_effect', array[$q$" + old_f + "$q$, $q$" + old_f + ne + "$q$]);")
lab = ' '.join(f"when '{j}' then '{d['name']}'" for j, d in S.JOBS.items())
w("select pg_temp.yh_fix('world_job_label', array[$q$ when 'formation' then '진법가' end$q$, $q$ when 'formation' then '진법가' " + lab + " end$q$]);")
w("select pg_temp.yh_fix('world_job_name', array[$q$ when 'formation' then '진법가' else$q$, $q$ when 'formation' then '진법가' " + lab + " else$q$]);")
lines = dict(S.OLD_LINES, **{j: d['line'] for j, d in S.JOBS.items()})
w("create or replace function public.world_job_line(p_job text)\n returns text language sql immutable\nas $function$\n  select case p_job " + ' '.join(f"when '{j}' then '{l}'" for j, l in lines.items()) + " end\n$function$;")
w("create or replace function public.world_combat_lines()\n returns text[] language sql immutable\nas $function$\n  select array[" + ', '.join(T(lines[j]) for j in ALL_JOBS) + "]\n$function$;")
cost = {j: d['skill']['cost'] for j, d in S.JOBS.items()}
byc = {}
for j, c in cost.items():
    byc.setdefault(c, []).append(j)
cc = ' '.join(f"when p_job in ({', '.join(T(x) for x in js)}) then {c}" for c, js in sorted(byc.items(), reverse=True))
w("create or replace function public.world_job_skill_cost(p_job text) returns integer language sql immutable as $$\n  select case when p_job in ('medic', 'formation') then 25 when p_job in ('bloodknight', 'spearman') then 20 " + cc + " else 12 end\n$$;")
sk = {j: {'name': d['skill']['name'], 'desc': d['skill']['desc'], 'duel': d['skill']['duel'], 'line': d['skill']['line']} for j, d in S.JOBS.items()}
w("select pg_temp.yh_rules('public.world_job_skill_rules()'::regprocedure, public.world_job_skill_rules() || " + J(sk) + ");")
w("select pg_temp.yh_rules('public.world_job_change_rules()'::regprocedure, jsonb_set(public.world_job_change_rules(), '{alloc}', (public.world_job_change_rules() -> 'alloc') || " + J({j: d['alloc'] for j, d in S.JOBS.items()}) + "));")
caps = {j: d['pres_cap'] for j, d in S.JOBS.items() if d['pres_cap'] != 160}
w("select pg_temp.yh_rules('public.world_presence_rules()'::regprocedure, jsonb_set(public.world_presence_rules(), '{cap}', (public.world_presence_rules() -> 'cap') || " + J(caps) + "));")
forms = {j: [[f[0], f[2]] for f in W.FORMS60[j]] for j in S.JOBS}
w("select pg_temp.yh_rules('public.world_weapon_rules()'::regprocedure, jsonb_set(public.world_weapon_rules(), '{forms}', (public.world_weapon_rules() -> 'forms') || " + J(forms) + "));")
bytype = {'melee': ['artificer', 'analyst', 'bloodknight', 'spearman'], 'ranged': ['scout', 'tamer'], 'magic': ['exorcist', 'sealmaster', 'medic', 'formation']}
for j, d in S.JOBS.items():
    bytype[d['wtype']].append(j)
w("create or replace function public.world_weapon_jobs_of(p_type text)\n returns jsonb language sql immutable\nas $function$\n  select case coalesce(p_type, 'melee') when 'ranged' then " + J(bytype['ranged']) + " when 'magic' then " + J(bytype['magic']) + "\n    else " + J(bytype['melee']) + " end\n$function$;")
for j, d in S.JOBS.items():
    w(f"update public.world_monster_kinds set job_keys = job_keys || array['{j}'] where kind_key in ({', '.join(T(k) for k in d['kinds'])}) and not '{j}' = any (job_keys);")
arm = {}
for j, d in S.JOBS.items():
    arm.setdefault(S.ARMOR_LINE[d['role']], []).append(j)
w("select pg_temp.yh_rules('public.world_armor_rules()'::regprocedure, public.world_armor_rules() || jsonb_build_object('lines', (select jsonb_object_agg(k, v || jsonb_build_object('name', n.name, 'jobs', (v -> 'jobs') || n.jobs)) from jsonb_each(public.world_armor_rules() -> 'lines') e(k, v) join (select key, value ->> 'name' as name, value -> 'jobs' as jobs from jsonb_each("
  + J({k: {'name': S.ARMOR_NAME[k], 'jobs': v} for k, v in arm.items()}) + ")) n on n.key = e.k)));")
for line, js in arm.items():
    w(f"update public.world_item_catalog set equipment_traits = jsonb_set(equipment_traits, '{{jobs}}', (equipment_traits -> 'jobs') || {J(js)}) where category = 'armor' and equipment_traits ->> 'armor_line' = '{line}' and equipment_traits ? 'jobs' and not (equipment_traits -> 'jobs') ?| array[{', '.join(T(x) for x in js)}];")

kits = ''.join(f"\n    when '{j}'{' ' * max(1, 10 - len(j))}then '" + json.dumps({k: v for k, v in d['start'].items() if k != 'items'}, ensure_ascii=False, separators=(',', ':')) + "'" for j, d in S.JOBS.items())
invs = ''.join(f"\n    when '{j}'{' ' * max(1, 10 - len(j))}then '" + json.dumps(d['start'].get('items', {}), ensure_ascii=False, separators=(',', ':')) + "'" for j, d in S.JOBS.items())
w("select pg_temp.yh_fix('world_create_character_v2', array[$q$\n    else                   '{\"weapon\":\"w_melee1_keen\"$q$, $q$" + kits + "\n    else                   '{\"weapon\":\"w_melee1_keen\"$q$, $q$\n    when 'formation'  then '{\"ward_talisman\":2,\"seal_paper\":2}'$q$, $q$\n    when 'formation'  then '{\"ward_talisman\":2,\"seal_paper\":2}'" + invs + "$q$]);")
w("select pg_temp.yh_rules('public.world_avatar_parts()'::regprocedure, public.world_avatar_parts() || jsonb_build_object('job', (public.world_avatar_parts() -> 'job') || " + J({j: {'top': t, 'bottom': b_} for j, (t, b_) in S.AVATAR_DEFAULT.items()}) + "));")

b = []
w = b.append
rows = []
for line, (nm, cat, base, choices, master, t55, peak) in S.LINES.items():
    for r, n, fx, dsc in base:
        rows.append((f'{line}_t{r}', n, line, dsc, fx, r, 'base'))
    for r, x, y in choices:
        for slot, (n, grp, dsc, ex) in (('a', x), ('b', y)):
            rows.append((f'{line}_c{r}{slot}', n, line, f'택일 기술({grp}) · {dsc}', {}, r, slot))
    rows.append((f'{line}_m50', master[0], line, '숙달 기술 · ' + master[1], {}, 50, 'master'))
    g = {}
    for r, n, fx, dsc in base:
        for k, v in fx.items():
            g[k] = g.get(k, 0) + v
    rows.append((f'{line}_t55', t55, line, '갈무리 · 앞서 익힌 기본 기술의 효과가 모두 10% 강해집니다.', {k: num(round(v * 0.1, 1)) for k, v in g.items()}, 55, 'base'))
for ar in AWAKE_ROWS:
    rows.append((f"{ar['line']}_p60", ar['peak'], ar['line'], f"고유 기술 · 36단계 협동 기술 「{ar['name'][3:]}」이(가) 깨친 판 「{ar['name']}」으로 바뀝니다 — 한 싸움에 한 번, 효과 1.5배·다시 쓰기 {ar['old_cd']}초 → {ar['cd']}초. 쓴 뒤로는 원래 판을 씁니다.", {'coop_up': ar['base']}, 60, 'peak'))
w("insert into public.world_skill_catalog(skill_id, skill_name, category, description, passive_effect, unlock_rank, slot) values\n" + ",\n".join(
    f"({T(i)}, {T(n)}, {T(c)}, {T(d)}, {J(fx)}, {r}, {T(s)})" for i, n, c, d, fx, r, s in rows)
  + "\non conflict (skill_id) do update set skill_name = excluded.skill_name, description = excluded.description, passive_effect = excluded.passive_effect, unlock_rank = excluded.unlock_rank, slot = excluded.slot;")
ex = []
for line, (nm, cat, base, choices, master, t55, peak) in S.LINES.items():
    for r, x, y in choices:
        for slot, c in (('a', x), ('b', y)):
            ex.append((f'{line}_c{r}{slot}', c[3]))
    ex.append((f'{line}_m50', master[2]))
w("insert into public.world_exp_skill_def(skill_id, atk, guard, win, loot, find, heal, ward, kind, txt) values\n" + ",\n".join(
    f"({T(i)}, {e['atk']}, {e['guard']}, {e['win']}, 0, 0, {e['heal']}, 0, {T(e['kind'])}, {T(e['txt'])})" for i, e in ex)
  + "\non conflict (skill_id) do update set atk = excluded.atk, guard = excluded.guard, win = excluded.win, heal = excluded.heal, kind = excluded.kind, txt = excluded.txt;")

c = []
w = c.append
w("alter table public.world_coop_skills add column if not exists replaces text, add column if not exists once boolean not null default false;")
vals = []
sort = dict(S.COOP_SORT0)
for cid, job, r, n, dsc, tgt, eff, cost_, cd, xw, xh, xt in S.COOP:
    vals.append(f"({T(cid)}, {T(job)}, {r}, {T(n)}, {T(dsc)}, {T(tgt)}, {J(eff)}, {cost_}, {cd}, {xw}, {xh}, {T(xt)}, {sort[job]}, null, false)")
    sort[job] += 1
for i, ar in enumerate(AWAKE_ROWS):
    dsc = f"{ar['name'][3:]}의 깨친 판 — 한 싸움에 한 번만 쓰고, 효과가 1.5배입니다. 쓴 뒤로는 원래 판을 씁니다."
    vals.append(f"({T(ar['id'])}, {T(ar['job'])}, 60, {T(ar['name'])}, {T(dsc)}, {T(ar['target'])}, {J(ar['eff'])}, {ar['cost']}, {ar['cd']}, 0.08, 0, {T('깨친 기술로 판을 뒤집었습니다')}, {600 + i}, {T(ar['base'])}, true)")
w("insert into public.world_coop_skills(skill_id, job_key, unlock_rank, skill_name, description, target, effect, cost, cooldown_s, exp_win, exp_heal, exp_text, sort, replaces, once) values\n" + ",\n".join(vals)
  + "\non conflict (skill_id) do update set job_key = excluded.job_key, unlock_rank = excluded.unlock_rank, skill_name = excluded.skill_name, description = excluded.description,\n  target = excluded.target, effect = excluded.effect, cost = excluded.cost, cooldown_s = excluded.cooldown_s, exp_win = excluded.exp_win, exp_text = excluded.exp_text, sort = excluded.sort, replaces = excluded.replaces, once = excluded.once;")

dw = []
w = dw.append
for p in plan:
    tr = W.traits(p['job'], p['k'], p['t'])
    ov = {'item_id': p['id'], 'item_name': p['name'], 'description': W.desc(p['job'], p['k']), 'equipment_traits': tr, 'required_job': None, 'base_item_id': None, 'quality_grade': 0}
    extra = ''
    if p['t'] == 10:
        ov.update({'tier': 11, 'minimum_level': W.LEVELS[10]})
        extra = f" || jsonb_build_object('reference_price', ceil(coalesce(c.reference_price, 0) * {W.T11['price_mul']}))"
    w(f"insert into public.world_item_catalog select (jsonb_populate_record(null::public.world_item_catalog, to_jsonb(c) || {J(ov)}{extra})).* from public.world_item_catalog c where c.item_id = {T(p['src'])} on conflict (item_id) do nothing;")
    rov = {'recipe_id': 'r_' + p['id'], 'recipe_name': p['name'] + ' 만들기', 'description': p['name'] + '을(를) 만든다.', 'output_item': p['id'], 'craft_field': p['field'], 'required_job': None}
    if p['t'] == 10:
        rov.update({'ingredients': p['mats'], 'minimum_level': W.LEVELS[10], 'required_location': W.T11['location'], 'recipe_difficulty': W.T11['difficulty']})
    if p['rsrc']:
        w(f"insert into public.world_crafting_recipes select (jsonb_populate_record(null::public.world_crafting_recipes, to_jsonb(r) || {J(rov)})).* from public.world_crafting_recipes r where r.output_item = {T(p['rsrc'])} order by r.recipe_id limit 1 on conflict (recipe_id) do nothing;")
    if p['drops']:
        w(f"insert into public.world_gear_drops(item_id, mechanic_key, level_min, level_max, chance_normal, chance_elite, chance_guardian) select {T(p['id'])}, mechanic_key, level_min, level_max, chance_normal, chance_elite, chance_guardian from public.world_gear_drops where item_id = {T(p['drops'])};")
    elif p['t'] == 10:
        lo, hi, cn, ce, cg = W.T11['drop']
        w(f"insert into public.world_gear_drops(item_id, mechanic_key, level_min, level_max, chance_normal, chance_elite, chance_guardian) select {T(p['id'])}, k.mechanic_key, {lo}, {hi}, {cn}, {ce}, {cg} from (select distinct mechanic_key from public.world_gear_drops where item_id = {T(p['src'])}) k on conflict (item_id, mechanic_key) do nothing;")
w("set local yh.hq_sync = 'off';")
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, rarity, description, stackable, tradeable, reference_price, stack_size, minimum_level, required_stats, required_job, required_faction, equipment_traits, drop_rate_modifier, acquisition_difficulty, crafting_specialization, market_only, quality_grade, base_item_id)
select i.item_id || '_hq', i.item_name || ' (우수)', i.category, i.tier, i.rarity, i.description || ' ' || public.world_item_hq_note(i.item_id, i.category), i.stackable, i.tradeable, ceil(coalesce(i.reference_price, 0) * 1.3), i.stack_size, i.minimum_level, i.required_stats, i.required_job, i.required_faction, public.world_item_hq_traits(i.equipment_traits), i.drop_rate_modifier, i.acquisition_difficulty, i.crafting_specialization, i.market_only, 1, i.item_id
  from public.world_item_catalog i where i.item_id = any(array[{', '.join(T(p['id']) for p in plan)}]) and exists (select 1 from public.world_crafting_recipes r where r.output_item = i.item_id) on conflict (item_id) do nothing;""")
w("set local yh.hq_sync = 'on';")

import devices60 as DV
import balance60 as BL
DEV_R = DV.rules()
DEV_P = DV.patches(DEV_R)
ev = DV.helpers(DEV_R) + [DV.yh_fix_sql(f, p) for f, p in DEV_P] + DV.grants()
dw.append("insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)\nselect s.shop_id, i.item_id, i.reference_price, s.stock_min, s.stock_max, s.daily_cap from public.world_shop_catalog s cross join public.world_item_catalog i\n where s.item_id = 'iron_sword' and i.item_id in (" + ', '.join(T(d['start']['weapon']) for d in S.JOBS.values()) + ")\non conflict (shop_id, item_id) do nothing;")
open(os.path.join(OUT, 'e_check.sql'), 'w').write(DV.check_sql(DEV_P) + '\n')
fb = [BL.sql()]
open(os.path.join(OUT, 'sim_bot60.sql'), 'w').write(HEAD + BL.bot_sql())
open(os.path.join(OUT, 'balance.md'), 'w').write(BL.report_md())
for fn, body in (('a_jobs.sql', a), ('b_skills.sql', b), ('c_coop.sql', c), ('d_weapons.sql', dw), ('e_device.sql', ev), ('f_balance.sql', fb)):
    open(os.path.join(OUT, fn), 'w').write('\n'.join(body) + '\n')
open(os.path.join(OUT, '0_head.sql'), 'w').write(HEAD)
open(os.path.join(OUT, 'all_jobs60.sql'), 'w').write(HEAD + '\n'.join('\n'.join(x) for x in (a, b, c, dw, ev, fb)) + '\n')

def gale_sim(c, dev, runs=4000, seed=7):
    import random
    rnd = random.Random(seed)
    net = dev['net_s']
    per = dev['per'] / 100
    mx = dev['max']
    tm = c.get('time')
    atk_t = t_t = ctr = acts = extra = 0
    dist = [0] * (mx + 1)
    for _ in range(runs):
        n, k, now, tc = 0, 0, 0.0, -9.0
        for _s in range(c['L']):
            if rnd.random() < c['p']:
                atk_t += 1
                n = min(mx, n + 1)
            else:
                n = 0
            dist[n] += 1
            acts += 1
            if tm:
                if now - tc >= 1.0 - 1e-9:
                    ctr += 1
                    tc = now
                now += max(dev['gap_min'], 1 - per * n) + net
            else:
                k = k + 1 if n == mx else 0
                if k >= c['K']:
                    k = 0
                    extra += 1
                    atk_t += 1
        t_t += now if tm else c['L']
    base_atk = c['p'] * c['L'] * runs
    base_t = c['L'] * runs * ((1 + net) if tm else 1)
    turns = (atk_t / t_t) / (base_atk / base_t)
    rate = turns
    if c.get('sp'):
        rate = (1 - dev['sp_weight']) * turns + dev['sp_weight'] * (1 + 0.5 * (turns - 1))
    hurt = (ctr / t_t) * (1 + net) if c.get('clock') else None
    return dict(turns=turns, rate=rate, sp=turns, hurt=hurt, dist=[x / acts * 100 for x in dist], extra=extra / runs)


MD = S.JOBS['monk']['device']
GALE = {k: gale_sim(c, MD) for k, c in MD['rate'].items()}
S.JOBS['monk']['dev'] = round(sum(v['rate'] for v in GALE.values()) / len(GALE), 3)

ALLD = {j: dict(name=d['name'], role=d['role'], wtype=d['wtype'], base=d['base'], alloc=d['alloc'], mul=d['mul'], dmg=d['dmg'], crit=d['crit'], dev=d.get('dev', 1.0),
                forms=[(f[0], f[2]) for f in W.FORMS60[j]], new=True, line=d['line']) for j, d in S.JOBS.items()}
for j, d in S.OLD.items():
    ALLD[j] = dict(d, new=False, line=S.OLD_LINES[j])
line_fx = {}
for line, v in list(L340.items()):
    g = {}
    for r, n, fx, dd in v[2]:
        for k, x in fx.items():
            g[k] = g.get(k, 0) + x
    line_fx[line] = g
for line, v in S.LINES.items():
    g = {}
    for r, n, fx, dd in v[2]:
        for k, x in fx.items():
            g[k] = g.get(k, 0) + x
    line_fx[line] = g


def stats60(d):
    s = dict(d['base'])
    pts = 3 * 59
    co = COEF[d['wtype']]
    for st in sorted(d['alloc'], key=lambda x: -co.get(x, 0)):
        add = min(90, pts)
        s[st] += add
        pts -= add
    return s


def expect(d, form_v, t=10, skill=True, dev=False):
    s = stats60(d)
    co = COEF[d['wtype']]
    atk = (sum(s[k] * v for k, v in co.items()) + W.POWER[t]) * d['mul']
    sub = W.SUB[form_v](t)
    dmg = sub.get('combat_damage_pct', 0) + d['dmg']
    crit = 5 + sub.get('crit_pct', 0) + d['crit']
    g = line_fx.get(d['line'], {}) if skill else {}
    if skill:
        dmg += g.get('damage_pct', 0) * 1.1
        crit += g.get('crit_pct', 0) * 1.1
    return atk * (1 + dmg / 100) * (1 + min(60, crit) / 100 * 0.5) * (d.get('dev', 1.0) if dev else 1.0)


rep = ['# 6.0 새 직업 다섯 — 검사 결과 (gen.py가 씀)', '', f'오류 {len(ERR)} · 알림 {len(WARN)}', '']
rep += ['## 오류'] + [f'- {x}' for x in ERR] + ([] if ERR else ['- 없음']) + ['', '## 알림'] + [f'- {x}' for x in WARN] + ([] if WARN else ['- 없음']) + ['']
rep += ['## Lv60 · 11단계 무기 어림 기대 피해 (역할마다)', '',
        '식(엔진 식이 아닌 어림): (공격 능력치 계수 합 + 무기 위력) × 직업 공격력 배수 × (1 + 주는 피해%) × (1 + 치명타율×0.5). 능력치는 Lv60 점수 177을 주 능력치 가운데 공격 계수가 큰 것부터 상한(+90)까지 몰아 찍음(0-4 몰빵 기준). 「기술 포함」은 계열 기본 기술 피해·치명타 합 ×1.1(55단계 갈무리)을 더한 것 — 기본 기술 표가 생성기에 있는 계열(새 다섯·혈투·창술·진법)만, 나머지는 「—」. 현장 기술·협동 기술은 넣지 않음.', '',
        '「장치 포함」은 무기만 값에 직업 장치 어림 배수(dev — 무도승 질풍걸음·화승 장전·도화가 먹 번짐·반요 요기 실은 한 방·창객 창끝 기세; 나머지 기존 직업은 1.0, 조련사 동무 몫은 안 넣음)를 곱한 것, 「장치 포함 대비」는 그 값끼리 역할 평균과 견줌.', '',
        '| 역할 | 직업 | 무기(갈래) | 무기만 | 역할 평균 대비 | 장치 배수 | 장치 포함 | 장치 포함 대비 | 기술 포함 |', '|---|---|---|---|---|---|---|---|---|']
DEVCMP = {}
DEVATK = {}
dvals_all = {}
for role in S.ROLE_ORDER:
    js = [j for j in ALLD if ALLD[j]['role'] == role]
    vals = {(j, f): expect(ALLD[j], v, skill=False) for j in js for f, v in ALLD[j]['forms']}
    dvals = {(j, f): expect(ALLD[j], v, skill=False, dev=True) for j in js for f, v in ALLD[j]['forms']}
    dvals_all.update(dvals)
    avg = sum(vals.values()) / len(vals)
    davg = sum(dvals.values()) / len(dvals)
    for j in js:
        for f, v in ALLD[j]['forms']:
            sk_ = expect(ALLD[j], v, dev=True) if ALLD[j]['line'] in line_fx else None
            mark = ' **(새)**' if ALLD[j]['new'] else ''
            atk_keys = [k for k in dvals if dict(ALLD[k[0]]['forms'])[k[1]] in ('base', 'keen')]
            DEVATK[(j, f)] = dvals[(j, f)] / (sum(dvals[k] for k in atk_keys) / len(atk_keys)) * 100
            DEVCMP[(j, f)] = dvals[(j, f)] / davg * 100
            rep.append(f"| {role} | {ALLD[j]['name']}{mark} | {f}({v}) | {vals[(j, f)]:.0f} | {vals[(j, f)] / avg * 100:.0f}% | ×{ALLD[j].get('dev', 1.0):.2f} | {dvals[(j, f)]:.0f} | {DEVCMP[(j, f)]:.0f}% | {'—' if sk_ is None else f'{sk_:.0f}'} |")
for j in S.JOBS:
    for f, v in ALLD[j]['forms']:
        if v in ('base', 'keen') and not 90 <= DEVATK[(j, f)] <= 110:
            warn(f'{S.JOBS[j]["name"]} {f} 장치 포함 기대 피해가 같은 역할 공격 갈래(기본·예리) 평균의 {DEVATK[(j, f)]:.0f}%(90~110% 밖)')
rep += ['', '같은 역할 공격 갈래(기본·예리 무기만) 평균과 견준 새 직업 값(장치 포함):', '']
rep += [f"- {S.JOBS[j]['name']} {f}: {DEVATK[(j, f)]:.0f}%" for j in S.JOBS for f, v in ALLD[j]['forms'] if v in ('base', 'keen')]
rep += ['', '## 무도승 같은 시간 피해 (엔진마다 — 질풍걸음 세 겹 글쿨을 굴린 값)', '',
        f"굴림: 싸움마다 공격을 고를 확률 p·싸움 길이 L(행동 또는 라운드)로 4000판, 처음 겹 0. 공격이면 한 겹(세 겹까지), 공격 아닌 행동이면 겹이 모두 사라짐. 글쿨 엔진(혼자 현장 토벌·합동 토벌)은 행동 간격 1초 × (1 − {MD['per']}%×겹)(최저 {MD['gap_min']}초) + 손·통신 {MD['net_s']}초로 같은 시간에 친 수. 라운드 엔진은 라운드를 마칠 때 세 겹이면 유지 한 칸, K칸이면 덤 공격 하나(같은 라운드 수에 친 수). 합동 토벌은 공격마다 기력 2라 기력도 그만큼 빨리 닳으므로 「기력 넉넉」과 「늘어난 몫이 절반 피해(기력 없음)」를 {MD['sp_weight']}씩 섞음. 혼자 토벌 받는 반격은 「마지막 반격 뒤 1초가 지나야 반격」(확정 12/29) 기준, 다른 직업(1초 + 손 0.25초마다 반격)을 1로 둔 초당 값. 대비 = 무기만 값 × 피해 배율 ÷ 같은 역할 다른 근접 공격 갈래(창객 언월도·장창 ×1.20 창끝 기세, 암영 수리검·단도) 장치 포함 평균. 공격력 배수 ×{S.JOBS['monk']['mul']}.", '',
        '| 엔진 | p | L | K | 겹 0·1·2·3 비율 | 판마다 덤 행동 | 같은 시간 친 수 | 기력 소모 빠르기 | 피해 배율(기력 몫 넣음) | 받는 반격(초당) | 철장갑 대비 | 쌍절곤 대비 |', '|---|---|---|---|---|---|---|---|---|---|---|---|']
oth = [k for k in dvals_all if ALLD[k[0]]['role'] == '근접' and dict(ALLD[k[0]]['forms'])[k[1]] in ('base', 'keen') and k[0] != 'monk']
oavg = sum(dvals_all[k] for k in oth) / len(oth)
for k, v in GALE.items():
    c = MD['rate'][k]
    cells = []
    for f, fv in ALLD['monk']['forms']:
        x = expect(ALLD['monk'], fv, skill=False) * v['rate'] / oavg * 100
        cells.append(f'{x:.0f}%')
        if not 90 <= x <= 110:
            warn(f'무도승 {c["name"]} {f} 같은 시간 피해가 다른 근접 공격 갈래 평균의 {x:.0f}%(90~110% 밖)')
    rep.append(f"| {c['name']} | {c['p']} | {c['L']} | {c.get('K', '—')} | {'·'.join(f'{x:.0f}' for x in v['dist'])}% | {'—' if c.get('time') else format(v['extra'], '.1f')} | ×{v['turns']:.3f} | ×{v['sp']:.3f} | ×{v['rate']:.3f} | {'—' if v['hurt'] is None else '×' + format(v['hurt'], '.3f')} | {cells[0]} | {cells[1]} |")
rep += ['', f"장치 배수(dev) = 다섯 엔진 피해 배율 평균 ×{S.JOBS['monk']['dev']:.3f} — 위 역할 표의 「장치 포함」이 이 값."]
rep += ['', '## 기본 기술 3~50단계 합 (같은 꼴 3.4.0 계열과 견줌)', '', '| 계열 | 효과 합 |', '|---|---|']
for line in ['bloodcraft', 'spear', 'formation'] + [d['line'] for d in S.JOBS.values()]:
    rep.append(f"| {line} | {' · '.join(f'{k} {num(v)}' for k, v in sorted(line_fx[line].items()))} |")
rep += ['', '## 60단계 고유 — 깨친 판 (36단계 협동 기술 ×1.5 · 다시 쓰기 −5초 · 한 싸움 한 번)', '', '| 계열 | 고유 기술 | 원래 협동 기술 | 원래 효과 | 깨친 효과 | 다시 쓰기 |', '|---|---|---|---|---|---|']
for ar in AWAKE_ROWS:
    o = {k: v for k, v in ar['old_eff'].items()}
    e = {k: v for k, v in ar['eff'].items() if k != 'once'}
    rep.append(f"| {ar['line']} | {ar['peak']} | {ar['base']} | `{json.dumps(o, ensure_ascii=False)}` | `{json.dumps(e, ensure_ascii=False)}` | {ar['old_cd']}→{ar['cd']}초 |")
rep += ['', '## 갈래 상성 뒤 셈', '', ' · '.join(f'{KINDS[k]} {len(v)}' for k, v in kind_jobs.items()), '']
rep += ['## 만든 것 수', '', f'- 기술 줄 {len(rows)}(새 계열 다섯 × 기본 9·택일 8·숙달·갈무리 55 = 각 19, 고유 60 열다섯) · 원정 기술 줄 {len(ex)}',
        f'- 협동 기술 {len(S.COOP)} + 깨친 판 {len(AWAKE_ROWS)}', f'- 무기 {len(plan)}(다섯 직업 × 두 갈래 × 1~11단계), 우수품은 제작법 있는 것만']
i0, i1 = rep.index('## 오류'), rep.index('## Lv60 · 11단계 무기 어림 기대 피해 (역할마다)')
rep[2] = f'오류 {len(ERR)} · 알림 {len(WARN)}'
rep[i0:i1] = ['## 오류'] + [f'- {x}' for x in ERR] + ([] if ERR else ['- 없음']) + ['', '## 알림'] + [f'- {x}' for x in WARN] + ([] if WARN else ['- 없음']) + ['']
open(os.path.join(OUT, 'check.md'), 'w').write('\n'.join(rep) + '\n')
print(f'오류 {len(ERR)} · 알림 {len(WARN)}')
for x in ERR:
    print(' 오류', x)
for x in WARN:
    print(' 알림', x)
print('->', os.path.relpath(OUT, HERE))
sys.exit(1 if ERR else 0)
