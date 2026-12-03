import subprocess, sys, json, re
DSN = sys.argv[1].split()
def q(s): return subprocess.run(['psql', *DSN, '-At', '-c', s], check=True, capture_output=True, text=True).stdout
OWN = {'world_bijang_give': 'p_uid', 'world_garden_act': 'uid', 'world_letter_claim': 'uid', 'world_meisho_dig': 'uid',
       'world_overflow_snapshot': 'c.owner_id', 'world_overflow_take': 'c.owner_id', 'world_raid_settle': 'm.owner_id',
       'world_report_reward_give': 'p_uid', 'world_reward_items': 'p_uid', 'world_expedition_complete': 'uid',
       'world_story_combine': 'uid', 'world_ucomm_collect': 'uid', 'world_ug_settle': 'm.owner_id', 'world_storage_snapshot': 'uid'}
SKIP = {'world_bag_room', 'world_enforce_bag_capacity', 'world_storage_put', 'world_storage_snapshot', 'world_bag_count', 'world_bag_parts'}
def calls(src, name):
    out = []; i = 0; pat = 'public.' + name + '('
    while True:
        j = src.find(pat, i)
        if j < 0: return out
        k = j + len(pat); d = 1; args = []; a0 = k
        while d:
            ch = src[k]
            if ch == '(': d += 1
            elif ch == ')':
                d -= 1
                if d == 0: args.append(src[a0:k].strip())
            elif ch == ',' and d == 1: args.append(src[a0:k].strip()); a0 = k + 1
            elif ch == "'":
                k = src.index("'", k + 1)
            k += 1
        out.append((src[j:k], args)); i = k
names = q("select string_agg(distinct proname, ' ') from pg_proc where pronamespace = 'public'::regnamespace and prosrc ~ 'world_bag_count\\(|world_bag_room\\('").split()
blocks = []
for fn in sorted(names):
    if fn in SKIP: continue
    src = q(f"select pg_get_functiondef(oid) from pg_proc where proname = '{fn}' and pronamespace = 'public'::regnamespace")
    pairs = {}
    for name, n in (('world_bag_room', 3), ('world_bag_count', 1)):
        for text, args in calls(src, name):
            if len(args) != n: continue
            own = None
            for a in args:
                m = re.search(r'public\.world_bag_limit\(([\w.]+)\)', a)
                if m: own = m.group(1)
            if fn == 'world_trade_direct_respond':
                own = 'a.owner_id' if re.match(r'(ainv|a\.inventory)$', args[0]) else 'b.owner_id'
            own = own or OWN.get(fn)
            if not own: sys.exit(f'{fn}: 주인을 모름 {text}')
            pairs[text] = text[:-1] + ', ' + own + ')'
    if not pairs: continue
    arr = []; cnt = []
    for o, n in pairs.items():
        arr += [o, n]; cnt.append(src.count(o))
    lit = lambda s: "$q$" + s + "$q$"
    blocks.append(f"select pg_temp.yh_fixn('{fn}', array[\n  " + ',\n  '.join(lit(x) for x in arr) + f"\n], array[{', '.join(map(str, cnt))}]);")
print('\n\n'.join(blocks))
