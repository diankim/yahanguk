SKINS = []
EYE = {'e': '#2a1a14', 'i': '#ffffff'}

def F(pal, idle, sleep, step=None, tail=None, **kw):
    d = dict(pal=dict(pal), idle=idle, sleep=sleep, **kw)
    if step is not None: d['step'] = step
    else: d['step_tail'] = tail
    return d

def S(key, pet, name, desc, how, baby, adult):
    SKINS.append(dict(key=key, pet=pet, name=name, desc=desc, how=how, baby=baby, adult=adult))

