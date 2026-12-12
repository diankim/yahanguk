import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import data as D
import lines as L

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
Q = lambda s: "'" + s.replace("'", "''") + "'"


def rules():
    order = [[v['key'], k] for v in D.VILLAGES for k in v['kinds']]
    kinds = {k: dict(name=D.KIND_NAME[k], art=D.ART[k], **D.KINDS[k]) for k in D.KINDS}
    return dict(D.RULES, villages=D.VILLAGES, order=order, kinds=kinds, natures=D.NATURES, jobs=D.JOBS, names=D.NAMES,
                slots=[dict(k=k, g=g, need=n) for k, g, n in D.SLOTS], group_of=D.SLOT_GROUP, groups=D.GROUP_NAME, act_names=D.ACT_NAME,
                yard_all=D.YARD_ALL)


def check(dsn):
    ids = set()
    for k in D.KINDS.values():
        ids.update(k['mats']); ids.add(k['ship'])
    for j in D.JOBS.values():
        ids.update(j['items']); ids.update(j['ask'])
    for v in D.VILLAGES:
        ids.update(v['cook'])
    regs = {v['region'] for v in D.VILLAGES} | {r for v in D.VILLAGES for r in v['area']} | {D.RULES['hq']}
    sql = f"""select json_build_object(
      'items', (select json_agg(item_id) from world_item_catalog where item_id in ({','.join(Q(i) for i in ids)}) and tradeable and not coalesce(market_only, false)),
      'regions', (select json_agg(region_id) from world_map_regions where region_id in ({','.join(Q(r) for r in regs)})),
      'used', (select json_object_agg(i, (select count(*) from world_crafting_recipes c where c.ingredients ? i)) from unnest(array[{','.join(Q(i) for i in ids)}]) i),
      'named', (select json_agg(fish_id) from world_fish_species where named and fish_id in ({','.join(Q(i) for i in ids)})))"""
    out = subprocess.run(['psql', '-X', '-At', '-v', 'ON_ERROR_STOP=1', dsn, '-c', sql], capture_output=True, text=True)
    if out.returncode:
        sys.exit(out.stderr)
    r = json.loads(out.stdout.strip().splitlines()[-1])
    miss = sorted(ids - set(r['items'] or []))
    rmiss = sorted(regs - set(r['regions'] or []))
    if miss or rmiss or r['named']:
        sys.exit(f'없거나 거래 불가 물품 {miss} · 없는 지역 {rmiss} · 명어 {r["named"]}')
    print('물품 쓰임(제작법 수):', ', '.join(f'{k} {v}' for k, v in sorted(r['used'].items(), key=lambda x: -x[1])))


def build():
    lines = L.parse()
    w = []
    w.append(f"""create or replace function public.world_village_rules()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return {J(rules())};
end $f$;""")
    for f in ('a_tables.sql', 'b_village.sql'):
        w.append(open(os.path.join(HERE, f), encoding='utf-8').read())
    rows = [dict(k=k, lines=v) for k, v in sorted(lines.items())]
    w.append(f"""insert into public.world_village_lines(k, lines)
select x.k, array(select jsonb_array_elements_text(x.lines)) from jsonb_to_recordset({J(rows)}) as x(k text, lines jsonb)
on conflict (k) do update set lines = excluded.lines;""")
    t = []
    for i, (key, name, ic, desc, cond, rule, grade) in enumerate(D.TITLES):
        t.append(f"({Q(key)}, {Q(name)}, {Q(ic)}, {Q(desc)}, {Q(cond)}, '{{}}', true, false, {Q(json.dumps(rule, ensure_ascii=False))}::jsonb, {4101 + i}, '마을', {grade}, false)")
    w.append('insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired) values\n '
             + ',\n '.join(t) + '\non conflict (title_key) do nothing;')
    w.append(open(os.path.join(HERE, 'c_hooks.sql'), encoding='utf-8').read())
    dst = os.path.join(HERE, '..', 'out', 'v_village.sql')
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    open(dst, 'w', encoding='utf-8').write('\n\n'.join(w) + '\n')
    print('썼음', dst, '대사', len(lines), '칸', sum(len(v) for v in lines.values()), '줄')


if __name__ == '__main__':
    if len(sys.argv) > 1:
        check(sys.argv[1])
    build()
