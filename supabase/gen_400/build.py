import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, 'supabase/migrations/20261202000000_world_4_0_0_dohaerok.sql')

PRE_FIRST = '12월 2일(수) 밤 9시, 바다 건너 새 땅의 문이 열립니다. 제2부의 첫 이야기를 미리 소개합니다.'
POST_FIRST = '바다 건너 새 땅의 문이 열렸습니다. 제2부의 첫 이야기에 함께해 주셔서 고맙습니다.'
PRE_LAST = '오늘 밤도 등불을 들고, 함께 걸어요.'
POST_LAST = '오늘 밤도 등불을 들고, 바다를 건너 함께 걸어요.'
PRE_ITEM = '초상 화첩 인물이 함께 들어옵니다.'
POST_ITEM = '초상 화첩 인물이 함께 들어왔습니다.'
NOTICE_TITLE = '[공지] 4.0 도해록 · 바다 건너 새 땅 「건넛누리」'


def q(s, tag):
    assert f'${tag}$' not in s
    return f'${tag}${s}${tag}$'


def patch_note():
    lines = open(os.path.join(HERE, 'patch_note_draft.md'), encoding='utf-8').read().split('\n')
    title = next(l for l in lines if l.startswith('제목:')).split(':', 1)[1].strip()
    start = next(i for i, l in enumerate(lines) if l.startswith('제목:')) + 1
    body = '\n'.join(lines[start:]).strip()
    for bad in ('확인할 것', '초안', '[정할 것]', 'TODO'):
        if bad in body:
            sys.exit(f'패치노트 본문에 남은 메모: {bad}')
    return (f"insert into public.world_patch_notes(note_id, title, body) values ('4.0.0', {q(title, 'pt')}, {q(body, 'pn')})\n"
            f"on conflict (note_id) do update set title = excluded.title, body = excluded.body;\n")


def notice():
    return (f"update public.world_patch_notes set title = {q(NOTICE_TITLE, 'nt')},\n"
            f"  body = replace(replace(replace(body, {q(PRE_FIRST, 'a')}, {q(POST_FIRST, 'b')}), {q(PRE_LAST, 'c')}, {q(POST_LAST, 'd')}), {q(PRE_ITEM, 'e')}, {q(POST_ITEM, 'f')})\n"
            f" where note_id = '0.0.0' and position({q(PRE_FIRST, 'g')} in body) > 0;\n")


def main():
    r = subprocess.run([sys.executable, os.path.join(HERE, 'world/gen.py')], capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(r.stderr)
    sql = r.stdout
    m = re.search(r"\ninsert into public\.world_app_meta\(key, value, changed_at\) values \('db_version'.*", sql, re.S)
    if not m:
        sys.exit('db_version 줄이 없습니다')
    head, tail = sql[:m.start()], sql[m.start():]
    out = head.rstrip('\n') + '\n\n' + patch_note() + '\n' + notice() + tail
    open(OUT, 'w', encoding='utf-8').write(out)
    sys.stderr.write(r.stderr.splitlines()[-1] + '\n')
    sys.stderr.write(f'{OUT} {len(out.encode()):,} bytes\n')


main()
