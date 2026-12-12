import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
FILES = {'catalog': 'world_static_catalog', 'map': 'world_static_map', 'titles': 'world_static_titles', 'prices': 'world_static_prices'}


def psql(dsn, q):
    return subprocess.run(['psql', *dsn.split(), '-Atc', q], check=True, capture_output=True, text=True).stdout.strip()


def main():
    if len(sys.argv) < 2:
        sys.exit('쓰는 법: gen.py "-h 소켓 -p 포트 -U postgres -d DB" [--md5]')
    dsn = sys.argv[1]
    if '--md5' in sys.argv:
        for fn in FILES.values():
            print(fn, psql(dsn, f'select md5(public.{fn}()::text)'))
        return
    v = psql(dsn, "select value from public.world_app_meta where key = 'db_version'")
    ver = json.load(open(os.path.join(ROOT, 'version.json')))['db_version']
    if v != ver:
        sys.exit(f'DB db_version {v} 와 version.json db_version {ver} 이 다릅니다')
    for name, fn in FILES.items():
        out = os.path.join(ROOT, 'assets', 'data', name + '.json')
        d = {'v': v, **json.loads(psql(dsn, f'select public.{fn}()'))}
        with open(out, 'w', encoding='utf-8') as fp:
            json.dump(d, fp, ensure_ascii=False, separators=(',', ':'))
        print(out, os.path.getsize(out), 'bytes', fn, psql(dsn, f'select md5(public.{fn}()::text)'))


main()
