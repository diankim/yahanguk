import argparse
import os

HERE = os.path.dirname(os.path.abspath(__file__))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--date', required=True)
    ap.add_argument('--out', default=os.path.join(HERE, 'out', 'patch_note.sql'))
    a = ap.parse_args()
    lines = open(os.path.join(HERE, 'patch_note_draft.md'), encoding='utf-8').read().split('\n')
    title, body = None, []
    for ln in lines:
        if ln.startswith('# '):
            continue
        if ln.startswith('제목:'):
            title = ln.split(':', 1)[1].strip()
            continue
        body.append('#' + ln if ln.startswith('## ') else ln)
    text = f'## {a.date} 업데이트 · 5.0 수결전\n' + '\n'.join(body).strip() + '\n'
    assert title and '$N$' not in text
    sql = ("insert into public.world_patch_notes(note_id, title, body) values ('5.0.0', $N$" + title + "$N$, $N$" + text + "$N$)\n"
           "on conflict (note_id) do nothing;\n")
    os.makedirs(os.path.dirname(a.out), exist_ok=True)
    open(a.out, 'w', encoding='utf-8').write(sql)
    print('썼음', a.out, len(sql.encode()), '바이트')


main()
