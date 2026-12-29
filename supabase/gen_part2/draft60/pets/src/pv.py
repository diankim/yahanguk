import sys,os
os.chdir('/home/user/wt60/supabase/gen_part2/draft60/pets/')
exec(open('preview.py').read().replace('\nmain()','').replace('HERE = os.path.dirname(os.path.abspath(__file__))','HERE = os.getcwd()'))
keys=sys.argv[1:]
sk={s['key']:s for s in load_skins()}
items=[(k,built(sk[k],k)) for k in keys]
sheet(items,'/tmp/claude-0/s/784368830391/scratchpad/sk/pv.png',S=5,cols=1)
