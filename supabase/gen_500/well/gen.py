import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
import importlib.util
_sp = importlib.util.spec_from_file_location('well_data', os.path.join(HERE, 'data.py'))
D = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(D)
sys.path.insert(0, os.path.join(ROOT, 'tools', 'avatar_art'))
import well_draft as WD

HEAD = """create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;
create or replace function pg_temp.yh_wl_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_wl_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, case when (select l.lanname from pg_proc f join pg_language l on l.oid = f.prolang where f.oid = p_fn) = 'plpgsql'
    then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;
"""
PARTS = ['a_rules.sql', 'b_tables.sql', 'c_floor.sql', 'd_hook.sql', 'e_act.sql', 'f_act.sql', 'g_hooks.sql', 'h_titles.sql', 'i_grants.sql', 'j_rt.sql', 'k_rt_event.sql']


def J(o):
    return '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'


def T(s):
    return "'" + str(s).replace("'", "''") + "'"


def fail(msg):
    sys.exit('깊은 우물 생성기: ' + msg)


parts = json.load(open(os.path.join(ROOT, 'supabase', 'gen_avatar', 'parts.json'), encoding='utf-8'))
outfits = parts['outfits']
housing = os.path.join(ROOT, 'assets', 'js', 'housing')
pets_js = open(os.path.join(housing, 'pets.js'), encoding='utf-8').read()

shop, seen = [], set()
for set_name, items in D.SETS:
    for look, price in items:
        if look not in outfits:
            fail(f'옷 그림이 없음 {look} (tools/avatar_art/gen.py)')
        if look in seen:
            fail(f'두 번 적힘 {look}')
        seen.add(look)
        e = {'k': look, 'kind': 'outfit', 'name': outfits[look]['name'], 'price': price, 'set': set_name}
        if look in D.NEED_BOTTOM:
            e['need'] = 'bottom'
        shop.append(e)
for iid, hk, nm, w, d, g, price, desc in D.YARD:
    if not re.search(r'(^|[\s{,])' + re.escape(hk) + r'\s*:', open(os.path.join(housing, 'yard', 'well.js'), encoding='utf-8').read(), re.M):
        fail(f'마당 가구 그림이 없음 {hk} (assets/js/housing/yard/well.js)')
    shop.append({'k': iid, 'kind': 'item', 'name': nm, 'price': price, 'set': '마당 가구'})
for p in WD.DYE_PIECES:
    if p not in seen:
        fail(f'물빛 들이기 옷이 교환 목록에 없음 {p}')
    for dk in WD.DYES:
        sl, k = p.split(':')
        if f'{sl}:{k}_dy_{dk}' not in outfits:
            fail(f'물빛 옷 그림이 없음 {p} {dk}')
dye = {'price': D.DYE_PRICE, 'colors': [{'k': k, 'name': n, 'c': c} for k, (n, c) in WD.DYES.items()], 'pieces': WD.DYE_PIECES}
first = [{'kind': kind, 'id': k, 'name': nm, 'deep': n} for kind, k, nm, _, n, _, _ in D.FIRST]
first.append({'kind': 'name_style', 'id': D.NAME_STYLE[0], 'name': D.NAME_STYLE[1], 'deep': D.NAME_STYLE[2]})
first += [{'kind': 'skin', 'id': k, 'pet': pet, 'name': nm, 'laps': n} for k, pet, nm, n in D.SKINS]
yard = {'relic': D.YARD[0][0], 'well': D.YARD[1][0], 'steps': D.MY_WELL_STEPS}

for k, pet, nm, n in D.SKINS:
    if not re.search(r'\b' + re.escape(k) + r'\s*:', pets_js):
        fail(f'동무 무늬 그림이 없음 {k} (tools/pet_art)')

rules = open(os.path.join(HERE, 'a_rules.sql'), encoding='utf-8').read()
for key, val in (('__TOKENS__', D.TOKENS), ('__SHOP__', shop), ('__DYE__', dye), ('__FIRST__', first), ('__YARD__', yard)):
    rules = rules.replace(key, J(val))

dyed = {k: v for k, v in outfits.items() if '_dy_' in k}
mine = {k: outfits[k] for k in seen}
mine.update(dyed)
src = {k: '깊은 우물 징표 교환' for k in seen}
src.update({k: '깊은 우물 「물빛 들이기」' for k in dyed})
items = [{'item_id': iid, 'item_name': nm, 'tier': g, 'reference_price': 0, 'description': f'마당 가구 · 깊은 우물. {desc} 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.',
          'equipment_traits': {'hk': hk, 'kind': 'floor', 'w': w, 'd': d, 'top': 0, 'cat': '마당', 'grade': g, 'yard': 'only'}} for iid, hk, nm, w, d, g, price, desc in D.YARD]
cos = [{'k': k, 'kind': kind, 'tier': tier, 'nm': nm, 'c': cond, 'r': {'well': 'deep', 'n': n}, 's': s} for kind, k, nm, tier, n, cond, s in D.FIRST]
skins = {k: {'pet': pet, 'name': nm, 'how': 'earn', 'by': 'well', 'n': n, 'src': f'깊은 우물을 {n}바퀴 돌기', 'reveal': 'hwq_15'} for k, pet, nm, n in D.SKINS}

reward = f"""do $c$
begin
  if exists (select 1 from public.world_item_catalog where item_name = any (array[{', '.join(T(x[2]) for x in D.YARD)}]) and item_id not in ({', '.join(T(x[0]) for x in D.YARD)})) then
    raise exception '물품 이름 겹침: 깊은 우물 마당 가구'; end if;
  if exists (select 1 from public.world_cosmetic_catalog where cosmetic_name = any (array[{', '.join(T(c['nm']) for c in cos)}]) and cosmetic_key not in ({', '.join(T(c['k']) for c in cos)})) then
    raise exception '꾸미기 이름 겹침: 깊은 우물'; end if;
  if exists (select 1 from jsonb_each(public.world_avatar_parts() -> 'outfits') o where o.value ->> 'name' = any (array[{', '.join(T(v['name']) for v in mine.values())}]) and o.key not in ({', '.join(T(k) for k in mine)})) then
    raise exception '옷 이름 겹침: 깊은 우물'; end if;
end $c$;
insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select x.item_id, x.item_name, 'furniture', x.tier, x.description, false, '{{}}'::jsonb, 1, x.equipment_traits, false, x.reference_price, 1, 0, false
  from jsonb_to_recordset({J(items)}) as x(item_id text, item_name text, tier int, description text, equipment_traits jsonb, reference_price bigint)
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, equipment_traits = excluded.equipment_traits, tradeable = false, reference_price = excluded.reference_price;
select pg_temp.yh_wl_setjson('public.world_avatar_parts()'::regprocedure, public.world_avatar_parts()
  || jsonb_build_object('outfits', (public.world_avatar_parts() -> 'outfits') || {J(mine)}, 'masks', (public.world_avatar_parts() -> 'masks') || {J({k: parts['masks'][k] for k in seen if k in parts['masks']})}));
select pg_temp.yh_wl_setjson('public.world_outfit_rules()'::regprocedure, jsonb_set(public.world_outfit_rules(), '{{src}}', coalesce(public.world_outfit_rules() -> 'src', '{{}}'::jsonb) || {J(src)}));
select pg_temp.yh_wl_setjson('public.world_pet_skin_rules()'::regprocedure, jsonb_set(public.world_pet_skin_rules(), '{{skins}}', (public.world_pet_skin_rules() -> 'skins') || {J(skins)}));
insert into public.world_cosmetic_catalog(cosmetic_key, kind, tier, cosmetic_name, condition_text, category, rule, hidden, active, sort)
select x.k, x.kind, x.tier, x.nm, x.c, '깊은 우물', x.r, false, true, x.s from jsonb_to_recordset({J(cos)}) as x(k text, kind text, tier text, nm text, c text, r jsonb, s int)
on conflict (cosmetic_key) do update set cosmetic_name = excluded.cosmetic_name, condition_text = excluded.condition_text, rule = excluded.rule, tier = excluded.tier, category = excluded.category;
"""

out = [HEAD, rules] + [open(os.path.join(HERE, p), encoding='utf-8').read() for p in PARTS[1:]] + [reward, "select public.world_title_counts_sync();\n", "select pg_temp.yh_wl_setjson('public.world_well_rules()'::regprocedure, public.world_well_rules());\n"]
dst = os.path.join(HERE, '..', 'out', 'w_well.sql')
os.makedirs(os.path.dirname(dst), exist_ok=True)
open(dst, 'w', encoding='utf-8').write('\n'.join(out))
print('썼음', dst, sum(len(x) for x in out), '바이트 · 교환', len(shop), '· 물빛 옷', len(dyed))
