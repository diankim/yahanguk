import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gear_50 as GR
from land import RID, REF, errors

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
out = []
w = out.append
PLACE = 'bu_town'
TIER = 10
STEPS = [1, 5, 10, 15, 20, 25, 33, 38, 44, 50, 50]
RARITY = 'legendary'


def item(iid, nm, cat, desc, traits, lv=GR.LV):
    return dict(item_id=iid, item_name=nm, category=cat, tier=TIER, description=desc, minimum_level=lv, equipment_traits=traits)


items, recipes, drows, tool_lines = [], [], [], []
for g in GR.GEAR:
    items.append(item(g['id'], g['name'], g['cat'], g['desc'], g['traits']))
    recipes.append(dict(recipe_id='r_' + g['id'], recipe_name=g['name'] + ' 만들기', output_item=g['id'], output_qty=1, ingredients=g['mats'], required_location=RID[PLACE]['name'],
                        description=g['name'] + '을(를) 만든다.', minimum_level=GR.LV, recipe_difficulty=10, craft_field=g['field']))
    for mk in g['drop']:
        drows.append(dict(item_id=g['id'], mechanic_key=mk, chance_normal=0 if mk == 'boss' else 0.001, chance_elite=0.006 if mk == 'boss' else 0.004))
for t in GR.TOOLS:
    tr = dict(t['traits'])
    tr['req_rank'] = STEPS[TIER - 1]
    if t['kind'] == 'rod': tr['req_line'] = 'fishing'
    items.append(item(t['id'], t['name'], 'tool', t['desc'], tr))
    recipes.append(dict(recipe_id='r_' + t['id'], recipe_name=t['name'] + ' 만들기', output_item=t['id'], output_qty=1, ingredients=t['mats'], required_location=RID[PLACE]['name'],
                        description=t['desc'], minimum_level=GR.LV, recipe_difficulty=9, craft_field=t['field']))
    tool_lines.append(dict(item_id=t['id'], line=t['kind']))
names = set(REF['items'])
for i in items:
    if i['item_name'] in names: errors.append('장비 이름 겹침: ' + i['item_name'])
    if i['item_id'] in REF['item_ids']: errors.append('장비 id 겹침: ' + i['item_id'])

w("""alter table public.world_item_catalog drop constraint world_item_catalog_tier_check;
alter table public.world_item_catalog add constraint world_item_catalog_tier_check check (tier >= 1 and tier <= 11);
create or replace function public.world_normalize_item_rarity()
 returns trigger language plpgsql set search_path to 'public'
as $function$
begin
 new.tier:=least(11,greatest(1,coalesce(new.tier,1)));
 new.rarity:=case new.tier when 1 then 'common' when 2 then 'uncommon' when 3 then 'rare' when 4 then 'epic' else 'legendary' end;
 new.acquisition_difficulty:=least(5,new.tier);
 new.drop_rate_modifier:=case new.tier when 1 then 1.0 when 2 then 0.72 when 3 then 0.42 when 4 then 0.20 when 5 then 0.08 when 6 then 0.05 when 7 then 0.03 when 8 then 0.02 when 9 then 0.015 else 0.012 end;
 new.stack_size:=case when new.stack_size in (20, 25, 40) then 50 else new.stack_size end;
 return new;
end $function$;
create or replace function public.world_weapon_rank_rules()
 returns jsonb language sql immutable set search_path to 'pg_catalog', 'public'
as $function$ select '{"steps":[[1,1],[5,5],[10,10],[15,15],[20,20],[32,25],[42,33],[47,38],[53,44],[55,50]]}'::jsonb $function$;
grant execute on function public.world_weapon_rank_rules() to anon, authenticated;""")
w(f"""create or replace function public.world_tool_rank_rules()
 returns jsonb language sql immutable set search_path to 'pg_catalog', 'public'
as $function$ select {J({'steps': STEPS, 'lines': {'rod': 'fishing'}})} $function$;
grant execute on function public.world_tool_rank_rules() to anon, authenticated;""")

w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size)
select x.item_id, x.item_name, x.category, x.tier, x.description, false, '{{}}', x.minimum_level, '{RARITY}', 5, 1, x.equipment_traits, true, 0, 1
  from jsonb_to_recordset({J(items)}) as x(item_id text, item_name text, category text, tier int, description text, minimum_level int, equipment_traits jsonb)
on conflict (item_id) do update set item_name = excluded.item_name, description = excluded.description, equipment_traits = excluded.equipment_traits, minimum_level = excluded.minimum_level;""")
w(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool_tier, required_location, description, minimum_level,
  recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select x.recipe_id, x.recipe_name, x.output_item, x.output_qty, x.ingredients, 1, x.required_location, x.description, x.minimum_level, x.recipe_difficulty, 0, null, 1, x.craft_field
  from jsonb_to_recordset({J(recipes)}) as x(recipe_id text, recipe_name text, output_item text, output_qty int, ingredients jsonb, required_location text, description text,
       minimum_level int, recipe_difficulty int, craft_field text)
on conflict (recipe_id) do update set ingredients = excluded.ingredients, recipe_name = excluded.recipe_name, required_location = excluded.required_location, minimum_level = excluded.minimum_level;""")
w(f"""insert into public.world_tool_lines(item_id, line) select x.item_id, x.line from jsonb_to_recordset({J(tool_lines)}) as x(item_id text, line text)
 where not exists (select 1 from public.world_tool_lines t where t.item_id = x.item_id);""")
w(f"""insert into public.world_gear_drops(item_id, mechanic_key, level_min, level_max, chance_normal, chance_elite, chance_guardian)
select x.item_id, x.mechanic_key, 55, 57, x.chance_normal, x.chance_elite, 0.02 from jsonb_to_recordset({J(drows)}) as x(item_id text, mechanic_key text, chance_normal numeric, chance_elite numeric)
on conflict (item_id, mechanic_key) do nothing;""")
ids = [i['item_id'] for i in items]
gear_ids = [g['id'] for g in GR.GEAR] + [t['id'] for t in GR.TOOLS]
w(f"""update public.world_item_catalog i set reference_price = greatest(
    ceil(1.2 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)),
    coalesce(ceil(1.15 * (select max(f.reference_price) from public.world_item_catalog f where f.tier = 9 and f.category = i.category and f.base_item_id is null
      and f.item_id not like 'raid%' and f.equipment_traits::text !~ '"mz_' and coalesce((f.equipment_traits ->> 'life_slot'), '') = coalesce((i.equipment_traits ->> 'life_slot'), ''))), 0))
 where i.item_id in (select jsonb_array_elements_text({J(gear_ids)}));""")
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, required_job, required_faction, minimum_level,
  rarity, acquisition_difficulty, drop_rate_modifier, equipment_traits, crafting_specialization, tradeable, reference_price, stack_size, base_item_id, quality_grade, use_fx)
select i.item_id || '_hq', i.item_name || ' (우수)', i.category, i.tier, i.description || ' ' || public.world_item_hq_note(i.item_id, i.category), i.stackable,
  i.required_stats, i.required_job, i.required_faction, i.minimum_level, i.rarity, i.acquisition_difficulty, i.drop_rate_modifier, public.world_item_hq_traits(i.equipment_traits),
  i.crafting_specialization, i.tradeable, ceil(coalesce(i.reference_price, 0) * 1.3), i.stack_size, i.item_id, 1, null
  from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text({J(ids)}))
on conflict (item_id) do nothing;""")
w("""create or replace function pg_temp.yh_setjson2(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
  plpg boolean := (select l.lanname = 'plpgsql' from pg_proc p join pg_language l on l.oid = p.prolang where p.oid = p_fn);
begin
  execute replace(src, body, case when plpg then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;
select pg_temp.yh_setjson2('public.world_armor_rules()'::regprocedure, public.world_armor_rules()
  || jsonb_build_object('levels', (public.world_armor_rules() -> 'levels') || '[55]'::jsonb));""")

w("""update public.world_item_catalog i set equipment_traits = i.equipment_traits
     || jsonb_build_object('req_rank', (public.world_tool_rank_rules() -> 'steps' ->> (least(i.tier, 11) - 1))::int)
     || case when q.line = 'rod' then '{"req_line": "fishing"}'::jsonb
             when i.equipment_traits ? 'req_line' then '{}'::jsonb
             when i.equipment_traits ->> 'life_slot' = 'explore' then '{"req_line": "investigation_rank"}'::jsonb
             when i.equipment_traits ->> 'life_slot' = 'craft' then '{"req_line": "crafting_rank"}'::jsonb
             else '{"req_line": "gathering_rank"}'::jsonb end
  from (select i2.item_id, (select t.line from public.world_tool_lines t where t.item_id = coalesce(i2.base_item_id, i2.item_id) limit 1) line
          from public.world_item_catalog i2 where i2.category = 'tool') q
 where q.item_id = i.item_id;
do $c$ begin
  if exists (select 1 from public.world_item_catalog where category = 'tool' and equipment_traits ->> 'life_slot' = 'fishing' and coalesce(equipment_traits ->> 'req_line', '') <> 'fishing') then
    raise exception '낚시 조건이 안 붙은 낚싯대가 있음'; end if;
end $c$;
create or replace function pg_temp.yh_fix_all(p_fn regprocedure, p_old text, p_new text, p_n int) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_fn); n int;
begin
  n := (length(d) - length(replace(d, p_old, ''))) / length(p_old);
  if n <> p_n then raise exception 'yh_fix_all % : % 번 나옴(기대 %) — %', p_fn, n, p_n, left(p_old, 60); end if;
  execute replace(d, p_old, p_new);
end $f$;
select pg_temp.yh_fix_all('public.world_equip_item(text)'::regprocedure,
  'coalesce((to_jsonb(c)->>(it.equipment_traits->>''req_line''))::int, 1)',
  'coalesce((to_jsonb(c)->>(it.equipment_traits->>''req_line''))::int, (c.skill_progress -> (it.equipment_traits->>''req_line'') ->> ''rank'')::int, 1)', 2);
select pg_temp.yh_fix_all('public.world_equip_item(text)'::regprocedure,
  'when ''investigation_rank'' then ''조사 숙련'' else',
  'when ''investigation_rank'' then ''조사 숙련'' when ''fishing'' then ''낚시 기술'' else', 1);""")
SQL = out
