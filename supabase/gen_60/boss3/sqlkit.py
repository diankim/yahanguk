import json

FIXES = []


def J(v):
    s = json.dumps(v, ensure_ascii=False, sort_keys=False)
    return "'" + s.replace("'", "''") + "'::jsonb"


def T(s):
    return "'" + s.replace("'", "''") + "'"


def dq(s, tag='a'):
    t = f'${tag}$'
    if t in s:
        raise ValueError(f'달러 따옴표 {t}가 본문에 있음')
    return t + s + t


def fix(owner, fn, pairs):
    FIXES.append((owner, fn, [p[0] for p in pairs]))
    body = ',\n  '.join(f'{dq(a)}, {dq(b)}' for a, b in pairs)
    return f"select pg_temp.yh_fix('{fn}', array[\n  {body}]);"


def share(sig):
    return f"select pg_temp.yh_share('public.{sig}');"


def rules_fn(name, obj):
    return (f"create or replace function public.{name}()\n returns jsonb language plpgsql immutable set search_path to 'pg_catalog'\n"
            f"as $f$\nbegin\n  return {J(obj)};\nend $f$;")


def frag_check_sql(owner=None):
    rows = []
    for o, fn, olds in FIXES:
        if owner and o != owner:
            continue
        for i, old in enumerate(olds):
            rows.append(f"({T(o)}, {T(fn)}, {i + 1}, {dq(old, 'q')})")
    if not rows:
        return 'select 1 where false;'
    return ("with x(o, fn, i, frag) as (values\n  " + ',\n  '.join(rows) + "\n),\n"
            "d as (select x.*, (select pg_get_functiondef(p.oid) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = split_part(x.fn, '(', 1) limit 1) def from x)\n"
            "select o, fn, i, case when def is null then -1 else (length(def) - length(replace(def, frag, ''))) / length(frag) end n from d\n"
            " where def is null or (length(def) - length(replace(def, frag, ''))) / length(frag) <> 1 order by o, fn, i;")


def name_check_sql(items, regions, monsters, extra_names):
    def arr(v):
        return 'array[' + ', '.join(T(x) for x in v) + ']::text[]' if v else 'array[]::text[]'
    item_ids = [i for i, _ in items]
    item_names = [n for _, n in items]
    reg_ids = [i for i, _ in regions]
    reg_names = [n for _, n in regions]
    mon_ids = [i for i, _ in monsters]
    mon_names = [n for _, n in monsters]
    allnames = item_names + reg_names + mon_names + extra_names
    return f"""with n(v) as (select unnest({arr(allnames)})), ii(v) as (select unnest({arr(item_ids)})), ri(v) as (select unnest({arr(reg_ids)})), mi(v) as (select unnest({arr(mon_ids)}))
select 'item_id' k, v from ii where exists (select 1 from public.world_item_catalog c where c.item_id = ii.v)
union all select 'region_id', v from ri where exists (select 1 from public.world_map_regions r where r.region_id = ri.v)
union all select 'monster_id', v from mi where exists (select 1 from public.world_region_monsters m where m.monster_id = mi.v)
union all select 'name:item', v from n where exists (select 1 from public.world_item_catalog c where c.item_name = n.v)
union all select 'name:region', v from n where exists (select 1 from public.world_map_regions r where r.region_name = n.v)
union all select 'name:monster', v from n where exists (select 1 from public.world_region_monsters m where m.monster_name = n.v)
union all select 'name:title', v from n where exists (select 1 from public.world_title_catalog t where t.title_name = n.v);"""


def items_sql(items):
    rows = []
    for it in items:
        rows.append(dict(item_id=it['id'], item_name=it['name'], category=it['cat'], tier=it['tier'], description=it['desc'],
                         required_stats={}, minimum_level=it.get('lv', 1), equipment_traits=it.get('traits', {}), tradeable=it['trade'],
                         reference_price=it['price'], stack_size=it.get('stack', 50 if it['cat'] not in GEAR_CATS + ['furniture'] else 1),
                         use_fx=it.get('use_fx')))
    return f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size, use_fx)
select x.item_id, x.item_name, x.category, x.tier, x.description, x.stack_size > 1, x.required_stats, x.minimum_level, 'legendary', least(5, x.tier), 1, x.equipment_traits, x.tradeable, x.reference_price, x.stack_size, x.use_fx
  from jsonb_to_recordset({J(rows)}) as x(item_id text, item_name text, category text, tier int, description text, required_stats jsonb, minimum_level int, equipment_traits jsonb, tradeable boolean, reference_price bigint, stack_size int, use_fx jsonb)
on conflict (item_id) do update set item_name = excluded.item_name, category = excluded.category, tier = excluded.tier, description = excluded.description, required_stats = excluded.required_stats,
  minimum_level = excluded.minimum_level, equipment_traits = excluded.equipment_traits, tradeable = excluded.tradeable, reference_price = excluded.reference_price, stack_size = excluded.stack_size, use_fx = excluded.use_fx;"""


GEAR_CATS = ['weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask', 'tool']


def titles_sql(titles, cat, sort0):
    rows = [dict(k=t['key'], name=t['name'], icon=t.get('icon', 'flag'), descr=t['descr'], cond=t['cond'], bonus=t.get('bonus', {}),
                 hidden=t['hidden'], rule=t['rule'], sort=sort0 + i, grade=t.get('grade', 3)) for i, t in enumerate(titles)]
    return f"""insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade)
select x.k, x.name, x.icon, x.descr, x.cond, x.bonus, true, x.hidden, x.rule, x.sort, {T(cat)}, x.grade
  from jsonb_to_recordset({J(rows)}) as x(k text, name text, icon text, descr text, cond text, bonus jsonb, hidden boolean, rule jsonb, sort int, grade int)
on conflict (title_key) do update set title_name = excluded.title_name, icon = excluded.icon, description = excluded.description, condition_text = excluded.condition_text,
  bonus = excluded.bonus, hidden = excluded.hidden, rule = excluded.rule, sort = excluded.sort, category = excluded.category, grade = excluded.grade;"""


def cosmetics_sql(cos, titles, cat, sort0):
    tn = {t['key']: t['name'] for t in titles}
    vals = []
    for i, c in enumerate(cos):
        nm = c['name'] if c['kind'] != 'seal' else f"낙관 「{c['name']}」"
        cond = f"칭호 「{tn[c['title']]}」를 얻으면" if c.get('title') else c.get('cond', '')
        rule = {'title': c['title']} if c.get('title') else c.get('rule', {})
        vals.append(f"({T(c['key'])}, {T(c['kind'])}, 'legend', {T(nm)}, {T(cond)}, {T(cat)}, {J(rule)}, {str(c.get('hidden', False)).lower()}, {sort0 + i})")
    return ("insert into public.world_cosmetic_catalog(cosmetic_key, kind, tier, cosmetic_name, condition_text, category, rule, hidden, sort)\nvalues " +
            ',\n       '.join(vals) + "\non conflict (cosmetic_key) do update set cosmetic_name = excluded.cosmetic_name, condition_text = excluded.condition_text, rule = excluded.rule, tier = excluded.tier, category = excluded.category;")


def furn_sources_sql(furn):
    vals = ', '.join(f"({T(f['source'])}, {T(f['id'])}, 1)" for f in furn)
    return f"insert into public.world_furniture_sources(source, item_id, chance) values {vals}\non conflict (source, item_id) do update set chance = excluded.chance;"
