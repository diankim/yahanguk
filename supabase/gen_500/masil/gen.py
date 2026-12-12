import os

HERE = os.path.dirname(os.path.abspath(__file__))
parts = [os.path.join(HERE, '..', 'yard', 'a_head.sql')] + [os.path.join(HERE, f) for f in ('a_masil.sql', 'b_hooks.sql', 'c_titles.sql', 'd_skins.sql')]
dst = os.path.join(HERE, '..', 'out', 'n_masil.sql')
os.makedirs(os.path.dirname(dst), exist_ok=True)
open(dst, 'w').write('\n'.join(open(p).read() for p in parts) + '\n')
print('썼음', dst)
