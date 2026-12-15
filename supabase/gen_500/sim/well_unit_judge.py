import json,subprocess,collections
ru=json.loads(subprocess.run(['su','postgres','-c',"psql -d yh_fsim_2 -Atc \"select world_well_rules()->'gm'\""],capture_output=True,text=True).stdout)
rows=collections.defaultdict(dict)
for l in open('/tmp/fs4/ut2.txt'):
    k,hz,r,a=l.rstrip('\n').split('\t'); rows[(hz,k)][int(r)]=a.split(' ')
SP={'call','back','hold','counter'}
def conv(a,tgt,hz):
    if tgt and hz=='c:toad': return 'guard' if a in SP or a in('attack','skill','item') else a
    if a=='item' and (hz=='m:seal' or (tgt and hz in('c:bound','arm:morph'))): return 'attack'
    return a
bad=[]
for (hz,k),rs in sorted(rows.items()):
    g=ru.get(k,{}); need=g.get('need',{}); t=need.get('t'); acts=need.get('acts',[])
    due=max(rs); 
    def A(r): return [(x.startswith('*'),conv(x.lstrip('*'),x.startswith('*'),hz)) for x in rs[r]]
    d=A(due); called=any(a=='call' for r in rs for tg,a in A(r))
    if k=='wash': ok=any(tg and a=='item' for r in rs for tg,a in A(r))
    elif k=='brace': ok=any(a=='guard' for _,a in d)
    elif k=='still': ok=all(a not in('attack','skill') for _,a in d)
    elif k=='name': ok=called
    elif t=='any': ok=any(a in acts for _,a in d)
    elif t=='all': ok=all(a in acts for _,a in d)
    elif t=='tgt': ok=any(tg and a in acts for r in rs for tg,a in A(r))
    elif t in('call','doom'): ok=called
    elif t=='adds': ok=True
    elif t=='split': ok=all(a in (need['tgt'] if tg else need['rest']) for tg,a in d)
    elif t=='seq': ok=all(a in need['first'] for _,a in A(due-1)) and all(a in need['then'] for _,a in d)
    elif t=='distinct': ok=len(set(a for _,a in d))==len(d)
    elif t=='pair': ok=any(tg and a in need['tgt'] for tg,a in d) and any((not tg) and a in need['rest'] for tg,a in d)
    elif t=='half': ok=sum(a in acts for _,a in d)*2>=len(d)
    else: ok=None
    if not ok: bad.append((hz,k,{r:rs[r] for r in rs}))
for b in bad: print(b)
print(len(bad),'/',len(rows))
