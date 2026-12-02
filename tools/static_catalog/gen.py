import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'data', 'catalog.json')


def psql(dsn, q):
    return subprocess.run(['psql', *dsn.split(), '-Atc', q], check=True, capture_output=True, text=True).stdout.strip()


def main():
    if len(sys.argv) < 2:
        sys.exit('쓰는 법: gen.py "-h 소켓 -p 포트 -U postgres -d DB" [--md5]')
    dsn = sys.argv[1]
    if '--md5' in sys.argv:
        print(psql(dsn, 'select md5(public.world_static_catalog()::text)'))
        return
    v = psql(dsn, "select value from public.world_app_meta where key = 'db_version'")
    ver = json.load(open(os.path.join(ROOT, 'version.json')))['db_version']
    if v != ver:
        sys.exit(f'DB db_version {v} 와 version.json db_version {ver} 이 다릅니다')
    d = json.loads(psql(dsn, 'select public.world_static_catalog()'))
    d = {'v': v, **d}
    with open(OUT, 'w', encoding='utf-8') as fp:
        json.dump(d, fp, ensure_ascii=False, separators=(',', ':'))
    print(OUT, os.path.getsize(OUT), 'bytes', len(d['catalog']), 'items', psql(dsn, 'select md5(public.world_static_catalog()::text)'))


main()
