import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
STAMP = '20261202110000'
OUT = os.path.join(ROOT, f'supabase/migrations/{STAMP}_world_4_1_1_tank.sql')


def q(s, tag):
    assert f'${tag}$' not in s
    return f'${tag}${s}${tag}$'


def header():
    s = open(os.path.join(ROOT, 'supabase/gen_410/a_core.sql'), encoding='utf-8').read()
    return s[:s.index('alter table public.world_gw_members add column if not exists bot text;')]


def patch_note():
    body = open(os.path.join(HERE, 'patch_note.md'), encoding='utf-8').read().strip()
    head = body.split('\n', 1)[0]
    return (f"update public.world_patch_notes set body = body || {q(chr(10) + chr(10) + body, 'pn')}\n"
            f" where note_id = '4.0.0' and position({q(head, 'pk')} in body) = 0;\n")


def main():
    out = (header() + '\n' + open(os.path.join(HERE, 'tank.sql'), encoding='utf-8').read() + '\n' + open(os.path.join(HERE, 'cabin.sql'), encoding='utf-8').read() + '\n' + open(os.path.join(HERE, 'static.sql'), encoding='utf-8').read() + '\n' + open(os.path.join(HERE, 'skill.sql'), encoding='utf-8').read() + '\n' + patch_note() + '\n'
           + f"insert into public.world_app_meta(key, value, changed_at) values ('db_version', '{STAMP}', now())\n"
           + "on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;\n")
    open(OUT, 'w', encoding='utf-8').write(out)
    m = os.path.join(ROOT, 'supabase/maintenance')
    lock = 'lock table public.world_housing, public.world_ship_cabins, public.world_skill_catalog, public.world_patch_notes, public.world_app_meta in access exclusive mode;\n'
    bundle = (open(os.path.join(m, 'owner_inherit_begin.sql'), encoding='utf-8').read() + '\n' + lock + '\n' + out + '\n'
              + open(os.path.join(m, 'owner_inherit_end.sql'), encoding='utf-8').read())
    open(os.path.join(m, 'bundle_4_1_1.sql'), 'w', encoding='utf-8').write(bundle)
    sys.stderr.write(f'{OUT} {len(out.encode()):,} bytes\n')


main()
