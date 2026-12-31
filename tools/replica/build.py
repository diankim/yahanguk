import os
import re
import sys

RAW = sys.argv[1]
OUT = sys.argv[2]
os.makedirs(OUT, exist_ok=True)

FUNC_FILES = ['f1', 'f2', 'f3']
DATA_PREFIX = ('d', 'p', 'q', 'r')


def rd(name):
    return open(os.path.join(RAW, name + '.sql'), encoding='utf-8', newline='').read()


def w(name, text):
    with open(os.path.join(OUT, name), 'w', encoding='utf-8', newline='') as f:
        f.write(text)


roles = []
for line in rd('roles').split('\n'):
    m = re.match(r"alter role (\S+) set search_path = '(.*)';$", line)
    if m:
        v = m.group(2).replace('\\$', '$')
        line = f"alter role {m.group(1)} set search_path = {v};"
    line = re.sub(r'(admin|inherit|set) t\b', r'\1 true', line)
    line = re.sub(r'(admin|inherit|set) f\b', r'\1 false', line)
    roles.append(line)
w('10_roles.sql', '\n'.join(roles) + '\n')

HEADS = [
    ('a', ('create schema', 'create sequence', 'create table')),
    ('b', ('alter table only',)),
    ('b', ('CREATE INDEX', 'CREATE UNIQUE INDEX')),
    ('c', ('create or replace view',)),
    ('d', ('alter table ', 'create policy')),
    ('e', ('alter view', 'alter sequence', 'revoke all on table', 'grant ', 'alter default privileges')),
]
parts = {k: [] for k in 'abcde'}
cur = None
for line in rd('schema').split('\n'):
    k = None
    for kk, pre in HEADS:
        if line.startswith(pre):
            k = kk
            break
    if line.startswith('alter table') and ' owner to ' in line:
        k = 'e'
    if line.startswith('create table if not exists auth.'):
        a, b = line.split(' (', 1)
        line = a + ' (' + re.sub(r' auth\.[a-z_]+', ' text', b)
    if re.match(r'create table if not exists (auth|realtime|cron)\.', line):
        line = line.replace(' not null', '')
    if k:
        cur = k
        parts[k].append(line)
    else:
        parts[cur].append(line)
w('20_tables.sql', '\n'.join(parts['a']) + '\n')
def keep_b(x):
    m = re.match(r'(?:alter table only|CREATE (?:UNIQUE )?INDEX \S+ ON (?:ONLY )?)\s*(\w+)\.', x)
    if m and m.group(1) != 'public':
        return 'PRIMARY KEY' in x
    return True


w('40_constraints.sql', '\n'.join(x for x in parts['b'] if keep_b(x)) + '\n')
w('41_views.sql', '\n'.join(parts['c']) + '\n')
w('60_rls.sql', '\n'.join(parts['d']) + '\n')
w('70_grants.sql', '\n'.join(x for x in parts['e'] if 'pg_maintain' not in x and 'MAINTAIN' not in x) + '\n')

fn = ['set check_function_bodies = off;']
for f in FUNC_FILES:
    fn.append('\n'.join(x for x in rd(f).split('\n') if not (x.startswith('grant ') and ' pg_maintain' in x)))
w('30_functions.sql', '\n'.join(fn) + '\n')

trig = rd('trig')
w('80_triggers.sql', 'set search_path = public, extensions;\n' + trig + '\n')

ident = {}
for line in parts['a']:
    m = re.match(r'create table if not exists (\S+)\.(\S+) \((.*)\);$', line)
    if m and 'generated always as identity' in m.group(3):
        ident[m.group(1) + '.' + m.group(2)] = True

seen = set()
data = ['set session_replication_role = replica;']
names = sorted(x[:-4] for x in os.listdir(RAW) if x.endswith('.sql') and x[0] in DATA_PREFIX)
for n in names:
    text = rd(n)
    for chunk in re.split(r'(?:^|\n)@@', text):
        if not chunk.strip():
            continue
        t, _, j = chunk.partition('\t')
        t = t.strip()
        if not j.strip() or j.strip() == '[]':
            continue
        full = t if '.' in t else 'public.' + t
        key = full
        if key in seen and t != 'world_quest_steps':
            continue
        seen.add(key)
        assert '$yhj$' not in j
        ov = ' overriding system value' if full in ident else ''
        data.append(f'insert into {full}{ov} select * from jsonb_populate_recordset(null::{full}, $yhj${j}$yhj$) on conflict do nothing;')
w('50_data.sql', '\n'.join(data) + '\n')
print('tables with data', len(seen))
