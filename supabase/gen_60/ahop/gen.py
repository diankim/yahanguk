import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
import data as D
import data_60 as L

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
T = lambda s: "'" + str(s).replace("'", "''") + "'"
FX0 = {'er': 0, 'hp': 0, 'mn': 0, 'sp': 0, 'stam': 0, 'buffs': [], 'cures': []}
FIELDS = {'cooking', 'sealing', 'smithing', 'artifice', 'carpentry', 'weaving', 'alchemy', 'leatherwork'}


def furniture(keys):
    js = """import { FUR } from './assets/js/housing/furniture.js';
const o = {}; for (const k of %s) { const f = FUR[k]; if (f) o[k] = { name: f.name, grade: f.grade, W: f.W, D: f.D, layer: f.layer, cat: f.cat, top: f.top || 0, pet: f.pet || null }; }
console.log(JSON.stringify(o));""" % json.dumps(keys)
    return json.loads(subprocess.check_output(['node', '--input-type=module', '-e', js], cwd=ROOT))


def check():
    err, warn = [], []
    have = {i[0] for i in L.ITEMS} | {i[0] for i in D.ITEMS}
    lv60 = open(os.path.join(ROOT, 'supabase', 'gen_part2', 'draft60', 'lv60.md')).read()
    for p in D.LV60_PENDING:
        if p not in lv60:
            err.append(f'11단계 도구 키가 lv60.md에 없음: {p}')
    known = have | set(D.LV60_PENDING) | {'seal_paper', 'charcoal', 'lumber', 'herbal_extract'}
    for i, s in enumerate(D.PROJECT['stages']):
        if len(s) != 8 or len(set(s)) != 8:
            err.append(f'{i + 1}단계 품목이 서로 다른 여덟 가지가 아님')
        for x in s:
            if x not in known:
                err.append(f'{i + 1}단계 품목을 모름: {x}')
        fish = [x for x in s if 'carp' in x or x.startswith('fish_')]
        if len(fish) > 2:
            err.append(f'{i + 1}단계 물고기 칸이 둘을 넘음')
    for x in D.PROJECT['stages'][0]:
        if x in {i[0] for i in L.ITEMS} and next(i for i in L.ITEMS if i[0] == x)[7] > 59:
            err.append(f'1단계 채집 품목 {x}이(가) Lv59 땅에서 안 나옴')
    pool = L.SPOT_POOL
    for x in {y for s in D.PROJECT['stages'] for y in s[4:]}:
        if x in {i[0] for i in L.ITEMS} and not any(x in v for r in pool.values() for v in r.values()):
            err.append(f'채집 품목인데 채집터에 없음: {x}')
    for out, n, ing, field, lv, diff in D.RECIPES:
        if field not in FIELDS:
            err.append(f'제작 분야 모름: {field}')
        for k in ing:
            if k not in known:
                err.append(f'제작 재료를 모름: {out} ← {k}')
    made = {r[0] for r in D.RECIPES}
    for i in D.ITEMS:
        if i[0] not in made:
            err.append(f'제작법 없는 새 물품: {i[0]}')
    used = {k for r in D.RECIPES for k in r[2]} | {y for s in D.PROJECT['stages'] for y in s}
    for i in D.ITEMS:
        if i[2] == 'material' and i[0] not in {k for r in D.RECIPES for k in r[2]}:
            warn.append(f'다른 제작법에 안 쓰이는 재료(사업 납품에만): {i[0]}')
        if i[0] not in used:
            err.append(f'어디에도 안 쓰이는 새 물품: {i[0]}')
    ref = json.load(open(os.path.join(ROOT, 'supabase', 'gen_500', 'world', 'ref', 'existing_names.json')))
    flat = set(ref['items']) | set(ref['regions']) | set(ref['nodes']) | set(ref['spots']) | set(ref['monsters'])
    for i in D.ITEMS:
        if i[0] in set(ref['item_ids']):
            err.append(f'물품 id 겹침: {i[0]}')
    for i in D.ITEMS:
        if i[1] in flat:
            err.append(f'이름 겹침: {i[1]}')
    for t in D.TITLES:
        if t[1] in flat:
            err.append(f'칭호 이름 겹침: {t[1]}')
    return err, warn


def build():
    err, warn = check()
    out = []
    w = out.append
    w("do $w$ declare j jsonb := public.world_weak_safe_rules(); x text; begin")
    w(f"  for x in select jsonb_array_elements_text({J(D.WEAK_SAFE_ADD)}) loop if not j ? x then j := j || to_jsonb(x); end if; end loop;")
    w("  execute format('create or replace function public.world_weak_safe_rules() returns jsonb language sql immutable as %L', format('select %L::jsonb', j::text));")
    w("end $w$;")
    st = [dict(k=k, n=n, d=d, m=m, i=ic) for k, n, m, ic, d in D.STATUSES]
    w(f"""insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon, cure, cure_items)
select x.k, x.n, 'positive', x.d, x.m, '{{}}', '{{}}'::jsonb, 1, true, x.i, null, '{{}}' from jsonb_to_recordset({J(st)}) as x(k text, n text, d text, m int, i text)
on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = excluded.duration_minutes, icon = excluded.icon;""")
    rows = []
    for iid, nm, cat, tier, stack, price, trade, lv, desc, fx in D.ITEMS:
        rows.append(dict(item_id=iid, item_name=nm, category=cat, tier=tier, description=desc, stack_size=stack, reference_price=price, tradeable=trade,
                         minimum_level=lv, use_fx=None if fx is None else dict(FX0, **fx)))
    keys = [v[0] for v in D.FURN.values()]
    fur = furniture(keys)
    shop_furn, memento = [], []
    for iid, (hk, desc, price, trade, how) in D.FURN.items():
        f = fur.get(hk)
        if not f:
            err.append(f'가구 그림 없음(furniture.js): {hk}')
            continue
        tr = {'hk': hk, 'kind': f['layer'], 'cat': f['cat'], 'grade': f['grade'], 'w': f['W'], 'd': f['D'], 'top': f['top']}
        rows.append(dict(item_id=iid, item_name=f['name'], category='furniture', tier=f['grade'], stack_size=1, reference_price=0 if how == 'stage5' else price, tradeable=trade, minimum_level=1,
                         description=f"별채 가구 · {f['cat']}. {desc} 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.", equipment_traits=tr, use_fx=None))
        if how == 'stage5':
            memento.append(iid)
            continue
        shop_furn.append(dict(item=iid, price=price))
    parts = json.load(open(os.path.join(ROOT, 'supabase', 'gen_avatar', 'parts.json')))
    for iid, (look, desc) in D.OUTFITS.items():
        if look not in parts.get('outfits', {}):
            warn.append(f'옷 그림 없음(tools/avatar_art tops_art.py): {look} — 이번 SQL에 안 넣음')
    w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, tradeable, reference_price, stack_size, equipment_traits, use_fx, minimum_level, required_stats)
select x.item_id, x.item_name, x.category, x.tier, x.description, x.stack_size > 1, x.tradeable, x.reference_price, x.stack_size, coalesce(x.equipment_traits, '{{}}'::jsonb), x.use_fx, x.minimum_level, '{{}}'::jsonb
  from jsonb_to_recordset({J(rows)}) as x(item_id text, item_name text, category text, tier int, description text, tradeable boolean, reference_price bigint, stack_size int, equipment_traits jsonb, use_fx jsonb, minimum_level int)
on conflict (item_id) do update set item_name = excluded.item_name, category = excluded.category, tier = excluded.tier, description = excluded.description, stackable = excluded.stackable,
  tradeable = excluded.tradeable, reference_price = excluded.reference_price, stack_size = excluded.stack_size, equipment_traits = excluded.equipment_traits, use_fx = excluded.use_fx, minimum_level = excluded.minimum_level;""")
    hq = [iid for iid, nm, cat, tier, stack, price, trade, lv, desc, fx in D.ITEMS if fx is not None and iid in {r[0] for r in D.RECIPES}]
    w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, required_job, required_faction, minimum_level,
  rarity, acquisition_difficulty, drop_rate_modifier, equipment_traits, crafting_specialization, tradeable, reference_price, stack_size, base_item_id, quality_grade, use_fx)
select i.item_id || '_hq', i.item_name || ' (우수)', i.category, i.tier, i.description || ' ' || public.world_item_hq_note(i.item_id, i.category), i.stackable,
  i.required_stats, i.required_job, i.required_faction, i.minimum_level, i.rarity, i.acquisition_difficulty, i.drop_rate_modifier, i.equipment_traits,
  i.crafting_specialization, i.tradeable, ceil(coalesce(i.reference_price, 0) * 1.3), i.stack_size, i.item_id, 1, i.use_fx
  from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text({J(hq)}))
on conflict (item_id) do nothing;""")
    names = {i[0]: i[1] for i in D.ITEMS}
    rc = [dict(id=f'r_{o}', name=f'{names[o]} 만들기', out=o, n=n, ing=ing, field=f, lv=lv, diff=df, loc=D.PLACE, desc=f'{names[o]}을(를) 만든다.')
          for o, n, ing, f, lv, df in D.RECIPES]
    w(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_location, description, minimum_level, recipe_difficulty, craft_field)
select x.id, x.name, x.out, x.n, x.ing, x.loc, x.desc, x.lv, x.diff, x.field from jsonb_to_recordset({J(rc)}) as x(id text, name text, out text, n int, ing jsonb, loc text, "desc" text, lv int, diff int, field text)
on conflict (recipe_id) do update set recipe_name = excluded.recipe_name, output_item = excluded.output_item, output_qty = excluded.output_qty, ingredients = excluded.ingredients,
  required_location = excluded.required_location, description = excluded.description, minimum_level = excluded.minimum_level, recipe_difficulty = excluded.recipe_difficulty, craft_field = excluded.craft_field;""")
    for _ in range(3):
        w(f"""update public.world_item_catalog i set reference_price = greatest(i.reference_price, ceil(c.cost / greatest(c.n, 1) * 1.1)::bigint)
  from (select r.output_item, r.output_qty n, sum(coalesce(ic.reference_price, 0) * (e.value)::text::int) cost
          from public.world_crafting_recipes r cross join lateral jsonb_each(r.ingredients) e join public.world_item_catalog ic on ic.item_id = e.key
         where r.recipe_id in (select jsonb_array_elements_text({J([r['id'] for r in rc])})) group by r.output_item, r.output_qty) c
 where i.item_id = c.output_item;""")
    w(f"""insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select r.shop_id, x.item, x.price, 1, 1, 2 from jsonb_to_recordset({J(shop_furn)}) as x(item text, price bigint) join public.world_map_regions r on r.region_id = {J(D.PROJECT['hubs'][0])} #>> '{{}}'
on conflict (shop_id, item_id) do update set base_price = excluded.base_price, daily_cap = excluded.daily_cap;""")
    p = D.PROJECT
    q = dict(kind=p['kind'], name=p['name'], hubs=p['hubs'], shop=p['shop'], domain=p['domain'], story=p['story'], route=p['route'], stages=[])
    if len(memento) > 1:
        err.append('5단계 기념 가구는 사업마다 하나')
    if memento:
        q['memento'] = memento[0]
    w(f"""do $d$
declare j jsonb := public.world_project_rules(); q jsonb := {J(q)}; base jsonb; s jsonb; i int; id text; bad text[] := '{{}}'; sh text[]; ids text[] := '{{}}'; src jsonb; vv jsonb := '{{}}'::jsonb; st jsonb := {J(p['stages'])};
begin
  base := j -> 'projects' -> 'c:deungdo' -> 'stages';
  for i in 0 .. 4 loop
    s := jsonb_build_object('base', base -> i -> 'base', 'craft', st -> i -> 0, 'gather', '[]'::jsonb);
    s := jsonb_build_object('base', base -> i -> 'base', 'craft', (select jsonb_agg(x) from (select x from jsonb_array_elements(st -> i) with ordinality t(x, o) where o <= 4 order by o) z),
                            'gather', (select jsonb_agg(x) from (select x from jsonb_array_elements(st -> i) with ordinality t(x, o) where o > 4 order by o) z));
    q := jsonb_set(q, '{{stages}}', (q -> 'stages') || jsonb_build_array(s));
  end loop;
  sh := array(select r.shop_id from public.world_map_regions r where r.region_id in (select jsonb_array_elements_text(q -> 'hubs')) and r.shop_id is not null order by r.shop_id);
  q := q || jsonb_build_object('shops', to_jsonb(sh));
  for i in 0 .. 4 loop
    s := q -> 'stages' -> i;
    for id in select jsonb_array_elements_text(s -> 'craft') loop
      if not exists (select 1 from public.world_crafting_recipes r where r.output_item = id) then bad := bad || ('제작법 없음: ' || id); end if;
    end loop;
    for id in select jsonb_array_elements_text(s -> 'gather') loop
      if not exists (select 1 from public.world_gathering_spots g where id = any(g.loot_items)) and not exists (select 1 from public.world_crafting_recipes r where r.output_item = id) then bad := bad || ('얻는 곳 없음: ' || id); end if;
    end loop;
    ids := ids || array(select jsonb_array_elements_text(s -> 'craft')) || array(select jsonb_array_elements_text(s -> 'gather'));
  end loop;
  for id in select jsonb_array_elements_text(q -> 'shop') loop
    if exists (select 1 from public.world_shop_catalog c where c.shop_id = any (sh) and c.item_id = id) then bad := bad || ('상점에 이미 있음: ' || id); end if;
  end loop;
  for id in select distinct unnest(ids) loop
    if not exists (select 1 from public.world_item_catalog i where i.item_id = id) then bad := bad || ('물품 없음: ' || id);
    elsif exists (select 1 from public.world_item_catalog i where i.item_id = id and (not i.tradeable or i.market_only or i.category = 'quest' or coalesce(i.reference_price, 0) <= 0)) then bad := bad || ('거래 불가·시세 0: ' || id);
    elsif exists (select 1 from jsonb_each(j -> 'projects') e, jsonb_array_elements(e.value -> 'stages') g where e.key <> {J(D.KEY)} #>> '{{}}' and ((g -> 'craft') ? id or (g -> 'gather') ? id)) then bad := bad || ('다른 사업에 있음: ' || id);
    elsif exists (select 1 from public.world_fish_species f where f.fish_id = id and f.named) then bad := bad || ('명어: ' || id); end if;
    vv := vv || jsonb_build_object(id, (select greatest(1, round(least(i.reference_price::numeric, coalesce((select min((select sum(coalesce(ic.reference_price, 0) * (e.value)::text::int)
        from jsonb_each(rc.ingredients) e join public.world_item_catalog ic on ic.item_id = e.key) / greatest(rc.output_qty, 1)::numeric * 1.2) from public.world_crafting_recipes rc where rc.output_item = id), i.reference_price::numeric))))
      from public.world_item_catalog i where i.item_id = id));
  end loop;
  if cardinality(bad) > 0 then raise exception '물레터 사업 검사: %', array_to_string(bad, ' / '); end if;
  j := jsonb_set(j, '{{projects}}', (j -> 'projects') || jsonb_build_object({J(D.KEY)} #>> '{{}}', q));
  j := jsonb_set(j, '{{v}}', (j -> 'v') || vv);
  j := jsonb_set(j, '{{titles}}', (select to_jsonb(array(select distinct x from (select jsonb_array_elements_text(j -> 'titles') x union all select jsonb_array_elements_text({J([t[0] for t in D.TITLES])})) z order by 1))));
  execute format('create or replace function public.world_project_rules() returns jsonb language plpgsql immutable set search_path = '''' as %L', ' begin return (' || quote_literal(j::text) || '::jsonb); end ');
end $d$;""")
    MEM_OLD = "        insert into public.world_character_cosmetics(owner_id, cosmetic_key) values (x.owner_id, m ->> 'seal') on conflict do nothing;\n"
    MEM_NEW = MEM_OLD + "        if p ? 'memento' then update public.world_storage set items = public.world_inv_add(items, p ->> 'memento', 1), updated_at = now() where owner_id = x.owner_id; end if;\n"
    w(f"""do $m$
declare d text := pg_get_functiondef('public.world_project_stage_up(text,uuid)'::regprocedure); o text := {T(MEM_OLD)}; n int;
begin
  if position({T("p ? 'memento'")} in d) > 0 then return; end if;
  n := (length(d) - length(replace(d, o, ''))) / length(o);
  if n <> 1 then raise exception 'world_project_stage_up 기념품 자리 % 번', n; end if;
  execute replace(d, o, {T(MEM_NEW)});
end $m$;""")
    w(f"""insert into public.world_projects(project_key, goal) values ({J(D.KEY)} #>> '{{}}', public.world_project_goal({J(D.KEY)} #>> '{{}}', 0)) on conflict (project_key) do nothing;""")
    tr = [dict(title_key=k, title_name=n, grade=g, bonus=b, rule=r, cond=c, hidden=h, description=c + '.', n=i) for i, (k, n, g, b, r, c, h) in enumerate(D.TITLES)]
    w(f"""insert into public.world_title_catalog(title_key, title_name, description, condition_text, bonus, hidden, rule, sort, category, grade, active)
select x.title_key, x.title_name, x.description, case when x.hidden then '숨겨진 조건' else x.cond end, x.bonus, x.hidden, x.rule, 3360 + x.n, '{D.TITLE_CAT}', x.grade, true
  from jsonb_to_recordset({J(tr)}) as x(title_key text, title_name text, grade int, bonus jsonb, rule jsonb, cond text, hidden boolean, description text, n int)
on conflict (title_key) do update set title_name = excluded.title_name, description = excluded.description, condition_text = excluded.condition_text, bonus = excluded.bonus,
  hidden = excluded.hidden, rule = excluded.rule, category = excluded.category, grade = excluded.grade;""")
    return '\n'.join(out), err, warn


if __name__ == '__main__':
    sql, err, warn = build()
    for x in warn:
        print('알림:', x)
    for x in err:
        print('오류:', x)
    if err:
        sys.exit(1)
    od = os.path.join(HERE, '..', 'out')
    os.makedirs(od, exist_ok=True)
    fn = os.path.join(od, 'b_project_ahop.sql')
    open(fn, 'w').write(open(os.path.join(HERE, 'a_domain_lifted.sql')).read() + '\n' + sql + '\n')
    print('썼음', os.path.relpath(fn, ROOT), os.path.getsize(fn), '바이트')
