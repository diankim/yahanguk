import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
STAMP = '20261202100000'
OUT = os.path.join(ROOT, f'supabase/migrations/{STAMP}_world_4_1_0_bots.sql')


def q(s, tag):
    assert f'${tag}$' not in s
    return f'${tag}${s}${tag}$'


def patch_note():
    lines = open(os.path.join(HERE, 'patch_note.md'), encoding='utf-8').read().split('\n')
    title = next(l for l in lines if l.startswith('제목:')).split(':', 1)[1].strip()
    start = next(i for i, l in enumerate(lines) if l.startswith('제목:')) + 1
    body = '\n'.join(lines[start:]).strip()
    for bad in ('확인할 것', '초안', '[정할 것]', 'TODO'):
        if bad in body:
            sys.exit(f'패치노트 본문에 남은 메모: {bad}')
    sec = f"\n\n## {title}\n" + '\n'.join(l for l in body.split('\n') if not l.startswith('## '))
    return (f"update public.world_patch_notes set body = body || {q(sec, 'pn')}\n"
            f" where note_id = '4.0.0' and position({q('## ' + title, 'pk')} in body) = 0;\n"
            f"delete from public.world_patch_notes where note_id = '4.1.0';\n")


def main():
    r = subprocess.run([sys.executable, os.path.join(HERE, 'gen.py')], capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(r.stderr)
    out = (r.stdout.rstrip('\n') + '\n\n' + patch_note() + '\n'
           + f"insert into public.world_app_meta(key, value, changed_at) values ('db_version', '{STAMP}', now())\n"
           + "on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;\n")
    open(OUT, 'w', encoding='utf-8').write(out)
    sys.stderr.write(f'{OUT} {len(out.encode()):,} bytes\n')
    m = os.path.join(ROOT, 'supabase/maintenance')
    lock = ('lock table public.world_gw_fights, public.world_gw_members, public.world_tourneys, public.world_tourney_entries, '
            'public.world_title_catalog, public.world_patch_notes, public.world_app_meta in access exclusive mode;\n')
    bundle = (open(os.path.join(m, 'owner_inherit_begin.sql'), encoding='utf-8').read() + '\n' + lock + '\n' + out + '\n'
              + open(os.path.join(m, 'owner_inherit_end.sql'), encoding='utf-8').read())
    open(os.path.join(m, 'bundle_4_1_0.sql'), 'w', encoding='utf-8').write(bundle)
    sys.stderr.write(f'bundle_4_1_0.sql {len(bundle.encode()):,} bytes\n')


main()
