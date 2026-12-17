import argparse
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')

GENS = ['world', 'boss', 'yard', 'living', 'masil', 'lantern_pack', 'village', 'well', ('side', 'gen_side.py')]

UNITS = [
    ('land', ['out/a_land.sql']),
    ('boss', ['out/b_boss.sql']),
    ('beast', ['beast/a_beast.sql', 'beast/b_hooks.sql', 'beast/c_chat.sql', 'beast/e_titles.sql', 'beast/f_yard.sql', 'beast/d_grants.sql']),
    ('yard', ['out/m_yard.sql']),
    ('living', ['out/l_living.sql']),
    ('masil', ['out/n_masil.sql']),
    ('lantern_pack', ['out/p_lantern_pack.sql']),
    ('village', ['out/v_village.sql']),
    ('well', ['out/w_well.sql']),
    ('side', ['out/s_side.sql']),
    ('avatar', ['avatar/a_acc.sql', 'lantern_draw/a_draw.sql']),
    ('market', ['market/a_expire.sql']),
    ('skillxp', ['skillxp/a_skillxp.sql']),
    ('hwshop', ['hwshop/a_pet.sql', 'hwshop/b_home.sql']),
    ('mzt', ['mzt/a_mzt.sql', 'mzt/b_seven.sql']),
    ('fix', ['fix/a_clue_replay.sql']),
]

LOCK = 'lock table public.world_characters in access exclusive mode;\n'

FREEZE = """do $z$ declare v jsonb := public.world_domain_rules(); begin
  execute format('create or replace function public.world_domain_rules() returns jsonb language plpgsql immutable as %L', 'begin return ' || quote_literal(v::text) || '::jsonb; end');
  if public.world_domain_rules() is distinct from v then raise exception 'world_domain_rules 굳히기 실패'; end if;
end $z$;
"""
GRANTS = """do $g$ declare r record; begin
  for r in with f as (select o.rolname owner, p.prosrc from pg_proc p join pg_roles o on o.oid = p.proowner
                       where p.prosecdef and p.pronamespace = 'public'::regnamespace and o.rolname <> 'postgres'),
    c as (select distinct f.owner, m[1] callee from f, regexp_matches(f.prosrc, 'public\\.(world_[a-z0-9_]+)\\(', 'g') m
           where m[1] = any (%s))
    select c.owner, q.oid::regprocedure fn from c join pg_proc q on q.proname = c.callee and q.pronamespace = 'public'::regnamespace
    where not has_function_privilege(c.owner, q.oid, 'execute')
  loop execute format('grant execute on function %%s to %%I', r.fn, r.owner); end loop;
end $g$;
"""


def run_gens():
    for g in GENS:
        g, script = g if isinstance(g, tuple) else (g, 'gen.py')
        r = subprocess.run([sys.executable, script], cwd=os.path.join(HERE, g), capture_output=True, text=True)
        if r.returncode:
            sys.exit(f'{g} 생성기 실패\n{r.stdout}\n{r.stderr}')
        print(g, (r.stdout.strip().splitlines() or [''])[-1])


def new_functions(texts):
    names = set()
    for t in texts:
        names |= set(re.findall(r'create\s+(?:or\s+replace\s+)?function\s+public\.(world_[a-z0-9_]+)\s*\(', t, re.I))
    return sorted(names)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--no-gen', action='store_true')
    ap.add_argument('--max', type=int, default=0)
    ap.add_argument('--version')
    ap.add_argument('--dest', default=os.path.join(OUT, 'all'))
    a = ap.parse_args()
    if not a.no_gen:
        run_gens()
    texts = []
    for name, files in UNITS:
        body = ''.join(open(os.path.join(HERE, f), encoding='utf-8').read().rstrip('\n') + '\n' for f in files)
        texts.append((name, body))
    fns = new_functions(t for _, t in texts)
    tail = GRANTS % ("array['" + "','".join(fns) + "']")
    tail = FREEZE + tail
    if a.version:
        tail += f"update public.world_app_meta set value = '{a.version}' where key = 'db_version';\n"
    groups, cur, size = [], [], 0
    for name, body in texts:
        if cur and a.max and size + len(body.encode()) > a.max:
            groups.append(cur)
            cur, size = [], 0
        cur.append((name, body))
        size += len(body.encode())
    groups.append(cur)
    os.makedirs(os.path.dirname(a.dest) or '.', exist_ok=True)
    paths = []
    head = ''.join(open(os.path.join(HERE, 'yard/a_head.sql'), encoding='utf-8').read().splitlines(True)[1:13])
    for i, g in enumerate(groups, 1):
        parts = [LOCK, head]
        for name, body in g:
            parts.append(f"\nselect set_config('yh.unit', '{name}', true);\n")
            parts.append(body)
        if i == len(groups):
            parts.append(tail)
        p = a.dest + (f'_{i}' if len(groups) > 1 else '') + '.sql'
        open(p, 'w', encoding='utf-8').write(''.join(parts))
        paths.append(p)
        print('썼음', p, sum(len(x.encode()) for x in parts), '바이트 ·', ', '.join(n for n, _ in g))
    print('새·고친 함수 이름', len(fns))


main()
