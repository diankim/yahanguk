import re, json, sys, glob
sys.path.insert(0,'/home/user/wt60/supabase/gen_500/world')
import data_land as L
ref=json.load(open('/home/user/wt60/supabase/gen_500/world/ref/existing_names.json'))
items=set(ref['item_ids'])|{i[0] for i in L.ITEMS}|{f[0] for f in L.FISH_NEW}|{f'sp_{r}_{k}' for r in ('gureum','pulbaram','bamul','neoul') for k in (1,2)}
mons={m[0] for ms in L.MONSTERS.values() for m in ms}
regs={r['id'] for r in L.REGIONS}|{'gr_pavilion'}
CONJ=('그런데','그러나','그러자','그리고','하지만')
SND=re.compile(r'(탁|쿵|쾅|철썩|딸깍|휘익|쏴아|끼익|톡톡|사각사각|웅)[.!]?$')
tot={}
for f in sorted(glob.glob('/home/user/wt60/supabase/gen_part2/draft60/realm_bond/script_*.md')):
    t=open(f).read()
    body=t.split('\n## 인물')[0]
    npcs=re.findall(r'^- ([^:]+):', t.split('\n## 인물')[1].split('###')[0], re.M)
    c=dict(conj=0,ilreo=0,hon=0,noun=0,snd=0,quote=0,chim=0,spk=0,need=0,ids=0)
    sec=False; nq=0; ns=0; nl=0
    for ln in body.splitlines():
        if ln.startswith('## rb_'): sec=True; nq+=1; continue
        if not sec: continue
        if ln.startswith('### '): ns+=1; continue
        if ln.startswith('요약:') or ln.startswith('받는 곳:') or not ln.strip() or ln.startswith('- 할 일'): continue
        if ln.startswith('need:'):
            try: n=json.loads(ln[5:])
            except Exception as e: c['need']+=1; print('NEED',f,ln); continue
            for r in n.get('at',[]):
                if r not in regs: c['ids']+=1; print('REG',r)
            for tk in n.get('tasks',[]):
                for r in tk.get('r',[]):
                    if r not in regs: c['ids']+=1; print('REG',r)
                for i in tk.get('items',[])+tk.get('f',[]):
                    if i not in items: c['ids']+=1; print('ITEM',i)
                for m in tk.get('m',[]):
                    if m not in mons: c['ids']+=1; print('MON',m)
            for i in n.get('give',{}):
                if i not in items: c['ids']+=1; print('GIVE',i)
            continue
        nl+=1
        if re.search('라는 것이었다|라고 일러|라고 일렀다',ln): c['ilreo']+=1
        if re.search('형님|누님|오빠|언니',ln): c['hon']+=1; print('HON',ln[:40])
        if '침을 묻' in ln: c['chim']+=1
        m=re.match(r'^([가-힣 ]{1,10}): (.*)$',ln)
        if m:
            if m.group(1) not in npcs: c['spk']+=1; print('SPK',m.group(1))
            if SND.search(m.group(2).strip()): c['snd']+=1; print('SND',ln[:50])
            continue
        # narration
        for sent in re.split(r'(?<=[.!?])\s+',ln.strip()):
            if sent.startswith(CONJ): c['conj']+=1; print('CONJ',sent[:30])
        if not re.search(r'다\.$',ln.strip()): c['noun']+=1; print('END',ln[-30:])
        if ln.startswith('나는') and re.search('[“"]',ln): c['quote']+=1
    print(f.split('/')[-1], f'편 {nq} 장면 {ns} 줄 {nl}', c)
