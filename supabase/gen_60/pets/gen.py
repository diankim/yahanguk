import collections
import importlib.util
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
ART = os.path.join(ROOT, 'tools', 'pet_art')
sys.path.insert(0, HERE)
import data as D

errors, warns = [], []
J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
T = lambda s: "'" + str(s).replace("'", "''") + "'"
LIVE = json.load(open(os.path.join(HERE, '..', 'lv60', 'ref', 'live.json')))
live_pets = {p[0]: p for p in LIVE['pets']}

ns = {'E': '#2a1a14', 'I': '#ffffff', 'PK': '#f3a0a0', 'NEW': []}
ns['pet'] = lambda **kw: ns['NEW'].append(kw)
exec(open(os.path.join(ART, 'art12.py')).read(), ns)
PETS = ns['NEW']
sp = importlib.util.spec_from_file_location('skins_60', os.path.join(ART, 'skins_60.py'))
SK = importlib.util.module_from_spec(sp)
sp.loader.exec_module(SK)
SKINS = SK.SKINS

KINDS = {'ward', 'shadow', 'bird', 'wood', 'shell', 'water', 'ghost', 'mirror', 'sky', 'venom', 'swarm', 'breaker', 'giant'}
LIKES = {'treat_meat', 'treat_rice', 'treat_fish', 'treat_herb', 'treat_honey'}
new_ids = {p['id'] for p in PETS}
for p in PETS:
    if p['id'] in live_pets: errors.append(f'동무 id 겹침 {p["id"]}')
    if p['name'] in {x[1] for x in LIVE['pets']}: errors.append(f'동무 이름 겹침 {p["name"]}')
    if p['kind'] not in KINDS: errors.append(f'갈래 {p["id"]} {p["kind"]}')
    if p['likes'] not in LIKES: errors.append(f'별미 {p["id"]} {p["likes"]}')
    if p['grade'] == 3 and p['id'] not in D.QUEST: errors.append(f'진품 퀘스트 없음 {p["id"]}')
for k, q in D.QUEST.items():
    if k not in new_ids: errors.append(f'퀘스트 보상 동무 없음 {k}')
    if not re.fullmatch(r'q60_([1-9]|1[0-5])', q): errors.append(f'퀘스트 id {q}')
kc = collections.Counter(p['kind'] for p in PETS)
for k in KINDS:
    if kc[k] != 2: errors.append(f'갈래 {k} 새 동무 {kc[k]} (둘이어야)')

ev_rules, ev_types, skins, gaps = [], set(), {}, collections.Counter()
all_pets = set(live_pets) | new_ids
for s in SKINS:
    if s['pet'] not in all_pets: errors.append(f'무늬 {s["key"]} 바탕 동무 없음 {s["pet"]}')
    if s['key'] not in D.SKIN_RULES:
        errors.append(f'무늬 {s["key"]} 얻는 길 없음')
        continue
    rule, src = D.SKIN_RULES[s['key']]
    e = dict({'pet': s['pet'], 'name': s['name'], 'how': 'earn', 'src': src}, **{k: v for k, v in rule.items() if k != 'rule'})
    if rule['by'] == 'gap':
        gaps[rule['need']] += 1
        if rule['need'] not in D.GAP_NOTE: errors.append(f'gap 설명 없음 {rule["need"]}')
    if rule['by'] in ('side', 'quest') and not rule.get('q'): errors.append(f'무늬 {s["key"]}: q가 비면 셈이 0이라 바로 열림')
    if rule['by'] == 'guard' and not rule.get('regs'): errors.append(f'무늬 {s["key"]}: guard에 regs 없음')
    if rule['by'] == 'ev':
        for r in rule['rules']:
            ev_rules.append(r)
            ev_types.add(r['ev'])
    skins[s['key']] = e
for k in D.SKIN_RULES:
    if k not in {s['key'] for s in SKINS}: errors.append(f'규칙만 있고 그림 없는 무늬 {k}')
for n, c in gaps.items(): warns.append(f'엔진에 없는 셈 {n} ×{c}: {D.GAP_NOTE[n]}')

out = []
w = out.append
rows = []
for i, p in enumerate(PETS):
    how = D.HOW_TEXT[p['grade']].format(q=D.QUEST.get(p['id'], ''))
    rows.append(dict(pet_id=p['id'], pet_name=p['name'], grade=p['grade'], kind=p['kind'], likes=p['likes'], how=how, sort=D.SORT0 + i, egg=p['grade'] in (2, 3)))
w(f"""insert into public.world_pet_species(pet_id, pet_name, grade, kind, likes, how, sort, egg)
select x.pet_id, x.pet_name, x.grade, x.kind, x.likes, x.how, x.sort, x.egg
  from jsonb_to_recordset({J(rows)}) as x(pet_id text, pet_name text, grade int, kind text, likes text, how text, sort int, egg boolean)
on conflict (pet_id) do update set pet_name = excluded.pet_name, grade = excluded.grade, kind = excluded.kind, likes = excluded.likes, how = excluded.how, sort = excluded.sort, egg = excluded.egg;""")
bk = [dict(item_id='pt_' + p['id'], item_name=p['name'] + ' 바구니', description=p['desc'] + ' 쓰면 꼬마 동무가 된다(한 종은 한 번만).', pet=p['id']) for p in PETS if p['grade'] == 1]
for b in bk:
    if b['item_id'] in set(LIVE['ids']): errors.append(f'바구니 id 겹침 {b["item_id"]}')
    if b['item_name'] in set(LIVE['items']): errors.append(f'바구니 이름 겹침 {b["item_name"]}')
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size)
select x.item_id, x.item_name, 'pet', 1, x.description, false, '{{}}', 1, 'common', 1, 1, jsonb_build_object('pet', x.pet), true, {D.BASKET_PRICE}, 1
  from jsonb_to_recordset({J(bk)}) as x(item_id text, item_name text, description text, pet text)
on conflict (item_id) do nothing;
insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max)
select {T(D.SHOP)}, x.item_id, {D.BASKET_PRICE}, 1, 1 from jsonb_to_recordset({J(bk)}) as x(item_id text)
 where exists (select 1 from public.world_shop_catalog s where s.shop_id = {T(D.SHOP)})
on conflict (shop_id, item_id) do nothing;""")
src = [dict(source='quest:' + q, pet_id=k) for k, q in D.QUEST.items()]
w(f"""insert into public.world_pet_sources(source, pet_id) select x.source, x.pet_id from jsonb_to_recordset({J(src)}) as x(source text, pet_id text)
on conflict do nothing;""")
w("""create or replace function pg_temp.yh_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
  plpg boolean := (select l.lanname = 'plpgsql' from pg_proc p join pg_language l on l.oid = p.prolang where p.oid = p_fn);
begin
  execute replace(src, body, case when plpg then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;
create or replace function pg_temp.yh_fix_all(p_fn regprocedure, p_old text, p_new text, p_n int) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_fn); n int;
begin
  n := (length(d) - length(replace(d, p_old, ''))) / length(p_old);
  if n <> p_n then raise exception 'yh_fix_all % : % 번 나옴(기대 %) — %', p_fn, n, p_n, left(p_old, 60); end if;
  execute replace(d, p_old, p_new);
end $f$;""")
w(f"""select pg_temp.yh_setjson('public.world_pet_skin_rules()'::regprocedure, public.world_pet_skin_rules()
  || jsonb_build_object('skins', (public.world_pet_skin_rules() -> 'skins') || {J(skins)},
                        'ev_types', (select jsonb_agg(distinct t) from (select jsonb_array_elements_text(coalesce(public.world_pet_skin_rules() -> 'ev_types', '[]'::jsonb)) t
                                     union select jsonb_array_elements_text({J(sorted(ev_types))})) z)));""")
PROG_OLD = "  elsif by_ = 'craft' then\n"
PROG_NEW = ("  elsif by_ = 'ev' then\n"
            "    select coalesce(sum(coalesce(public.world_title_ev_count(p_uid, r), 0)), 0) into v from jsonb_array_elements(coalesce(p_rule -> 'rules', '[]'::jsonb)) r;\n"
            "  elsif by_ = 'project' then\n"
            "    select coalesce(max(p.stage), 0) into v from public.world_projects p\n"
            "     where p.project_key = p_rule ->> 'key' and exists (select 1 from public.world_project_contrib c where c.project_key = p.project_key and c.owner_id = p_uid and c.total > 0);\n"
            + PROG_OLD)
TRG_OLD = "  elsif tg_table_name = 'world_lanterns' then\n"
TRG_NEW = ("    if public.world_pet_skin_rules() -> 'ev_types' ? new.event_type and new.actor_id is not null\n"
           "       and exists (select 1 from jsonb_each(public.world_pet_skin_rules() -> 'skins') k, jsonb_array_elements(coalesce(k.value -> 'rules', '[]'::jsonb)) r\n"
           "                    where k.value ->> 'by' = 'ev' and r ->> 'ev' = new.event_type and public.world_title_ev_match(r, coalesce(new.payload, '{}'::jsonb), new.created_at)) then\n"
           "      perform public.world_pet_skin_check(new.actor_id, 'ev');\n"
           "    end if;\n" + TRG_OLD)
w(f"select pg_temp.yh_fix_all('public.world_pet_skin_prog(uuid,jsonb,jsonb)'::regprocedure, {T(PROG_OLD)}, {T(PROG_NEW)}, 1);")
GATHER_OLD = "'node_id', s.node_id, 'line', line,"
GATHER_NEW = "'node_id', s.node_id, 'region_id', rg.region_id, 'line', line,"
w(f"select pg_temp.yh_fix_all('public.world_field_gather(uuid)'::regprocedure, {T(GATHER_OLD)}, {T(GATHER_NEW)}, 1);")
w(f"select pg_temp.yh_fix_all('public.world_pet_skin_trg()'::regprocedure, {T(TRG_OLD)}, {T(TRG_NEW)}, 1);")
w(f"""select pg_temp.yh_setjson('public.world_events_keep_rules()'::regprocedure, public.world_events_keep_rules()
  || jsonb_build_object('extra', (public.world_events_keep_rules() -> 'extra') || (select coalesce(jsonb_agg(r), '[]'::jsonb) from jsonb_array_elements({J(ev_rules)}) r
                                  where not (public.world_events_keep_rules() -> 'extra') @> jsonb_build_array(r))));
select public.world_title_counts_sync();""")
od = os.path.join(ROOT, 'supabase', 'gen_60', 'out', 'pets60')
os.makedirs(od, exist_ok=True)
open(os.path.join(od, 'a_pets60.sql'), 'w').write('\n'.join(out) + '\n')
json.dump(dict(prog_old=PROG_OLD, prog_new=PROG_NEW, trg_old=TRG_OLD, trg_new=TRG_NEW, ev_rules=ev_rules, skins=skins), open(os.path.join(od, 'patch.json'), 'w'), ensure_ascii=False, indent=1)

rep = ['# 동무 26·무늬 38 얻는 길 가안', '', f'오류 {len(errors)} · 알림 {len(warns)}', ''] + [f'- 오류 {e}' for e in errors] + [f'- 알림 {x}' for x in warns]
rep += ['', '## 새 동무', '', '| 키 | 이름 | 갈래 | 등급 | 별미 | 얻는 길 |', '|---|---|---|---|---|---|']
for r_ in rows: rep.append(f"| {r_['pet_id']} | {r_['pet_name']} | {r_['kind']} | {r_['grade']} | {r_['likes']} | {r_['how']}{' · 알' if r_['egg'] else ''} |")
rep += ['', '## 무늬', '', '| 키 | 이름 | 바탕 | 얻는 길 | 규칙 |', '|---|---|---|---|---|']
for k, e in skins.items():
    rep.append(f"| {k} | {e['name']} | {e['pet']} | {e['src']} | `{json.dumps({a: b for a, b in e.items() if a not in ('pet', 'name', 'how', 'src')}, ensure_ascii=False)}` |")
by = collections.Counter(e['by'] for e in skins.values())
rep += ['', '갈래별: ' + ' · '.join(f'{k} {v}' for k, v in by.items())]
open(os.path.join(od, 'check.md'), 'w').write('\n'.join(rep) + '\n')
print(f'새 동무 {len(PETS)} · 무늬 {len(skins)} · 바구니 {len(bk)} · 퀘스트 보상 {len(src)} · ev 규칙 {len(ev_rules)} · 갈래 {dict(by)}')
print(f'오류 {len(errors)} · 알림 {len(warns)}')
for e in errors: print('  오류', e)
for x in warns: print('  알림', x)
sys.exit(1 if errors else 0)
