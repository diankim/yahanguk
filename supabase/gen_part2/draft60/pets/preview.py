import os, sys, importlib.util, math
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.abspath(os.path.join(HERE, '..', '..', '..', '..', 'tools', 'pet_art'))
src = open(os.path.join(ART, 'gen.py')).read().rsplit('\nmain()', 1)[0]
G = {'__file__': os.path.join(ART, 'gen.py')}
exec(src, G)
build_form = G['build_form']

def load_old():
    spec = importlib.util.spec_from_file_location('data', os.path.join(ART, 'data.py'))
    d = importlib.util.module_from_spec(spec); spec.loader.exec_module(d)
    return d

def load_new():
    ns = {'E': '#2a1a14', 'I': '#ffffff', 'PK': '#f3a0a0', 'NEW': []}
    ns['pet'] = lambda **kw: ns['NEW'].append(kw)
    exec(open(os.path.join(HERE, 'art60.py')).read(), ns)
    return ns['NEW']

def load_skins():
    ns = {'__file__': os.path.join(HERE, 'skins60.py')}
    exec(open(os.path.join(HERE, 'skins60.py')).read(), ns)
    return ns['SKINS']

def hexc(h):
    h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

def frame_img(fr, rows, S):
    pal = fr['pal']; h = len(rows); w = len(rows[0])
    im = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0)); dr = ImageDraw.Draw(im)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != '.':
                dr.rectangle([x * S, y * S, x * S + S - 1, y * S + S - 1], fill=hexc(pal[ch]))
    return im

def strip(e, S=6, frames=('idle', 'blink', 'step', 'sleep')):
    ims = []
    for form in ('baby', 'adult'):
        for f in frames:
            ims.append(frame_img(e[form], e[form][f], S))
        ims.append(None)
    W = sum((i.width if i else S * 4) + S * 2 for i in ims)
    H = max(i.height for i in ims if i)
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0)); x = 0
    for i in ims:
        if i:
            out.paste(i, (x, H - i.height), i); x += i.width + S * 2
        else:
            x += S * 4
    return out

def sheet(items, path, S=6, cols=1, bg=(236, 230, 214)):
    cells = []
    for label, e in items:
        st = strip(e, S)
        c = Image.new('RGB', (st.width + 20, st.height + 30), bg)
        c.paste(st, (10, 24), st)
        ImageDraw.Draw(c).text((10, 6), label, fill=(40, 30, 20))
        cells.append(c)
    if not cells: return
    rows = math.ceil(len(cells) / cols)
    cw = max(c.width for c in cells); chh = max(c.height for c in cells)
    out = Image.new('RGB', (cw * cols, chh * rows), bg)
    for n, c in enumerate(cells):
        out.paste(c, ((n % cols) * cw, (n // cols) * chh))
    out.save(path)

def built(p, tag):
    return {f: build_form(p[f], f'{tag}.{f}') for f in ('baby', 'adult')}

def main():
    d = load_old()
    old = {p['id']: p for p in d.PETS}
    new = load_new()
    KO = {'ward': 'ward', 'shadow': 'shadow', 'bird': 'bird', 'wood': 'wood', 'shell': 'shell', 'water': 'water', 'ghost': 'ghost', 'mirror': 'mirror', 'sky': 'sky', 'venom': 'venom', 'swarm': 'swarm', 'breaker': 'breaker', 'giant': 'giant'}
    allp = []
    for p in new:
        allp.append((p['kind'], f"{p['kind']} / {p['id']} / g{p['grade']}", built(p, p['id'])))
    for k in KO:
        sheet([(l, e) for kk, l, e in allp if kk == k], os.path.join(HERE, 'preview', f'pets_{k}.png'))
    sheet([(l, e) for kk, l, e in allp], os.path.join(HERE, 'preview', 'all_pets.png'), S=4, cols=2)
    if os.path.exists(os.path.join(HERE, 'skins60.py')) and '--noskin' not in sys.argv:
        sk = load_skins()
        allk = []
        for s in sk:
            base = old[s['pet']]
            allk.append((base['kind'], f"{base['kind']} / {s['key']} <- {s['pet']} [{s['how'].split(':')[0]}]", built(s, s['key']), (f"  base {s['pet']}", built(base, s['pet']))))
        for k in KO:
            items = []
            for kk, l, e, b in allk:
                if kk == k: items += [b, (l, e)]
            sheet(items, os.path.join(HERE, 'preview', f'skins_{k}.png'))
        sheet([(l, e) for kk, l, e, b in allk], os.path.join(HERE, 'preview', 'all_skins.png'), S=4, cols=3)
        print('skins', len(sk))
    print('pets', len(new))

main()
