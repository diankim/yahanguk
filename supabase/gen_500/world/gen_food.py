import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import data_land as L
from land import RID, REF, errors

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
out = []
w = out.append
FX0 = {'er': 0, 'hp': 0, 'mn': 0, 'sp': 0, 'stam': 0, 'buffs': [], 'cures': []}
items, recipes, ids, hubs = [], [], {}, {}
for realm, hub, n1, m1, d1, n2, m2, d2 in L.SPECIALS:
    hubs[realm] = RID[hub]['name']
    for k, (nm, mats, desc) in enumerate([(n1, m1, d1), (n2, m2, d2)]):
        iid = f'sp_{realm}_{k + 1}'
        fx = dict(FX0); fx.update(L.SPECIAL_FX[k]); fx['buffs'] = [f'fs_{realm}']
        items.append(dict(item_id=iid, item_name=nm, category='consumable', tier=3 + k, description=desc, minimum_level=L.SPECIAL_LV, rarity={3: 'rare', 4: 'epic'}[3 + k], use_fx=fx))
        recipes.append(dict(recipe_id='r_' + iid, recipe_name=nm + ' 만들기', output_item=iid, output_qty=2, ingredients=mats, required_location=RID[hub]['name'],
                            description=nm + '을(를) 만든다.', minimum_level=L.SPECIAL_LV, recipe_difficulty=3, craft_field='cooking'))
        ids.setdefault(realm, []).append(iid)
        L.SHOPS[hub].append((iid, 0, L.SPECIAL_CAP))
names = set(REF['items'])
for i in items:
    if i['item_name'] in names: errors.append('물품 이름 겹침: ' + i['item_name'])
    if i['item_id'] in REF['item_ids']: errors.append('물품 id 겹침: ' + i['item_id'])

w(f"""insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, effects, icon)
select x.k, x.n, x.p, x.d, x.m, x.e, x.i from jsonb_to_recordset({J([dict(k=s[0], n=s[1], p=s[2], m=s[3], e=s[4], i=s[5], d=s[6]) for s in L.STATUSES])})
  as x(k text, n text, p text, m int, e jsonb, i text, d text)
on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = excluded.duration_minutes, effects = excluded.effects, icon = excluded.icon;""")
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size, use_fx)
select x.item_id, x.item_name, x.category, x.tier, x.description, true, '{{}}', x.minimum_level, x.rarity, x.tier, 1, '{{}}', true, 0, 50, x.use_fx
  from jsonb_to_recordset({J(items)}) as x(item_id text, item_name text, category text, tier int, description text, minimum_level int, rarity text, use_fx jsonb)
on conflict (item_id) do update set item_name = excluded.item_name, description = excluded.description, use_fx = excluded.use_fx, minimum_level = excluded.minimum_level;""")
w(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool_tier, required_location, description, minimum_level,
  recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select x.recipe_id, x.recipe_name, x.output_item, x.output_qty, x.ingredients, 1, x.required_location, x.description, x.minimum_level, x.recipe_difficulty, 0, null, 1, x.craft_field
  from jsonb_to_recordset({J(recipes)}) as x(recipe_id text, recipe_name text, output_item text, output_qty int, ingredients jsonb, required_location text, description text,
       minimum_level int, recipe_difficulty int, craft_field text)
on conflict (recipe_id) do update set ingredients = excluded.ingredients, recipe_name = excluded.recipe_name, required_location = excluded.required_location, minimum_level = excluded.minimum_level;""")
alts = []
for fid, base, extra, n in L.FISH_ALT:
    alts.append(dict(fid=fid, base=base, rid=f'{base}__{fid}', extra=extra, n=n))
w(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool_tier, required_location, description, minimum_level,
  recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select x.rid, b.recipe_name, b.output_item, b.output_qty, x.extra || jsonb_build_object(x.fid, x.n), b.required_tool_tier, b.required_location, b.description, greatest(b.minimum_level, 55),
       b.recipe_difficulty, b.quality_bonus, b.required_skill, b.required_skill_rank, b.craft_field
  from jsonb_to_recordset({J(alts)}) as x(fid text, base text, rid text, extra jsonb, n int) join public.world_crafting_recipes b on b.recipe_id = x.base
on conflict (recipe_id) do update set ingredients = excluded.ingredients;""")
w(f"""update public.world_item_catalog i set reference_price = greatest(i.reference_price,
    ceil(1.1 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)))
 where i.item_id in (select jsonb_array_elements_text({J([i['item_id'] for i in items])}));""")
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, required_job, required_faction, minimum_level,
  rarity, acquisition_difficulty, drop_rate_modifier, equipment_traits, crafting_specialization, tradeable, reference_price, stack_size, base_item_id, quality_grade, use_fx)
select i.item_id || '_hq', i.item_name || ' (우수)', i.category, i.tier, i.description || ' ' || public.world_item_hq_note(i.item_id, i.category), i.stackable,
  i.required_stats, i.required_job, i.required_faction, i.minimum_level, i.rarity, i.acquisition_difficulty, i.drop_rate_modifier, i.equipment_traits,
  i.crafting_specialization, i.tradeable, ceil(coalesce(i.reference_price, 0) * 1.3), i.stack_size, i.item_id, 1, null
  from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text({J([i['item_id'] for i in items])}))
on conflict (item_id) do nothing;""")
for rid, lst in L.SHOPS.items():
    sid = RID[rid]['shop'][0]
    rows = [dict(item_id=i, price=p, cap=c) for i, p, c in lst]
    w(f"""insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select '{sid}', x.item_id, case when x.price > 0 then x.price else (select greatest(1, round(i.reference_price * 1.3)) from public.world_item_catalog i where i.item_id = x.item_id) end, 1, 1, x.cap
  from jsonb_to_recordset({J(rows)}) as x(item_id text, price bigint, cap int)
on conflict (shop_id, item_id) do update set base_price = excluded.base_price, daily_cap = excluded.daily_cap;""")
w("""create or replace function pg_temp.yh_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
  plpg boolean := (select l.lanname = 'plpgsql' from pg_proc p join pg_language l on l.oid = p.prolang where p.oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, case when plpg then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;""")
fixed = [i for v in ids.values() for i in v]
w(f"""select pg_temp.yh_setjson('public.world_food_rules()'::regprocedure, public.world_food_rules()
  || jsonb_build_object('fixed', (select jsonb_agg(distinct x) from jsonb_array_elements_text((public.world_food_rules() -> 'fixed') || {J(fixed)}) x),
                        'specials', (public.world_food_rules() -> 'specials') || {J(ids)},
                        'hubs', (public.world_food_rules() -> 'hubs') || {J(hubs)},
                        'buffs', (select jsonb_agg(distinct x) from jsonb_array_elements_text((public.world_food_rules() -> 'buffs') || {J([s[0] for s in L.STATUSES])}) x)));""")
w("""do $c$ begin
  if exists (select 1 from public.world_crafting_recipes r, jsonb_object_keys(r.ingredients) k where r.recipe_id like 'r_sp_%' and not exists (select 1 from public.world_item_catalog c where c.item_id = k)) then
    raise exception '특선 재료가 없음'; end if;
end $c$;""")
SQL = out
