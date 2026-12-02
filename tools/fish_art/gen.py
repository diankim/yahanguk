import json, os, sys
from named import NAMED
from common import build

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
species = json.load(open(os.path.join(HERE, 'species.json')))

art = {}
for f in species:
    if f['named']:
        if f['id'] not in NAMED:
            sys.exit(f'명어 그림 없음: {f["id"]}')
        a = NAMED[f['id']]
    else:
        a = build(f)
    w = max(map(len, a['rows']))
    rows = [r.ljust(w, '.') for r in a['rows']]
    for r in rows:
        for ch in r:
            if ch != '.' and ch not in a['pal']:
                sys.exit(f'{f["id"]}: 색 없음 {ch}')
    art[f['id']] = {'r': rows, 'p': a['pal'], **({'n': 1} if f['named'] else {})}

out = os.path.join(ROOT, 'assets', 'js', 'housing', 'fish_art.js')
with open(out, 'w') as fp:
    fp.write('export const FISH_ART = ' + json.dumps(art, ensure_ascii=False, separators=(',', ':')) + ';\n')
print(out, len(art))

if '--preview' in sys.argv:
    from PIL import Image, ImageDraw, ImageFont
    font = ImageFont.truetype('/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc', 14)
    def tile(f, S):
        a = art[f['id']]
        w, h = len(a['r'][0]), len(a['r'])
        im = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        for y, r in enumerate(a['r']):
            for x, ch in enumerate(r):
                if ch != '.':
                    d.rectangle([x * S, y * S, x * S + S - 1, y * S + S - 1], fill=a['p'][ch])
        return im
    for group, S, cols, cw, ch in (('named', 9, 4, 230, 110), ('common', 6, 7, 150, 70)):
        fs = [f for f in species if bool(f['named']) == (group == 'named')]
        rows = (len(fs) + cols - 1) // cols
        img = Image.new('RGB', (cols * cw, rows * ch), '#2c5a72')
        d = ImageDraw.Draw(img)
        for i, f in enumerate(fs):
            x, y = (i % cols) * cw, (i // cols) * ch
            t = tile(f, S)
            img.paste(t, (x + (cw - t.width) // 2, y + 6), t)
            d.text((x + 6, y + ch - 20), f['name'], font=font, fill='#f4f4f4')
        p = os.path.join(sys.argv[sys.argv.index('--preview') + 1], f'fish_{group}.png')
        img.save(p)
        print(p)
