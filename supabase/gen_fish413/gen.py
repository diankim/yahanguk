import json, os, subprocess, sys
sys.path.insert(0, os.path.dirname(__file__))
from data import RULES, TIER, SORT, FISH, RARE_FIX, ALT, GAP_OK, COLORS, MOVE

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(ROOT, 'supabase', 'migrations', '20261204020000_world_4_1_3d_fish.sql')
DSN = sys.argv[1] if len(sys.argv) > 1 else None


def q(s):
    return "'" + s.replace("'", "''") + "'"


def lit(v):
    return 'null' if v is None else q(v)


def psql(sql):
    return subprocess.run(['psql', DSN, '-Atc', sql], capture_output=True, text=True, check=True).stdout


ids = [f[0] for f in FISH]
assert len(ids) == len(set(ids)), len(ids)
assert set(ids) == {a[0] for a in ALT}, set(ids) ^ {a[0] for a in ALT}
assert set(ids) <= set(COLORS), set(ids) - set(COLORS)
for a in ALT:
    assert a[0] in a[3], a

old_pool = None
if DSN:
    names = set(psql("select item_name from world_item_catalog").split('\n'))
    names |= set(psql("select fish_name from world_fish_species").split('\n'))
    for f in FISH:
        if f[1] in names:
            sys.exit(f'이름 겹침: {f[1]}')
        if f[0] in set(psql("select item_id from world_item_catalog").split('\n')):
            sys.exit(f'id 겹침: {f[0]}')
    items = set(psql("select item_id from world_item_catalog").split('\n')) | set(ids)
    lv = {f[0]: f[5] for f in FISH}
    for fid, rid, name, ing in ALT:
        row = psql(f"select minimum_level from world_crafting_recipes where recipe_id = {q(rid)}").strip()
        if not row:
            sys.exit(f'원래 제작법 없음: {rid}')
        if abs(int(row) - lv[fid]) > 4 and fid not in GAP_OK:
            sys.exit(f'레벨 차 4 넘음: {fid} Lv{lv[fid]} ↔ {rid} Lv{row}')
        for k in ing:
            if k not in items:
                sys.exit(f'재료 없음: {k} ({rid})')
    d = psql("select pg_get_functiondef('public.world_fish'::regproc)")
    a = d.index('  with p as (select s.fish_id, s.named, (')
    b = d.index('  ), t as (select coalesce(sum(p.wt) filter (where not p.named), 0) as w from p)')
    old_pool = d[a:b]
    assert d.count(old_pool) == 1

if old_pool is None:
    sys.exit('복제 DB 연결 문자열을 주세요: python3 gen.py "<dsn>"')

head = open(os.path.join(ROOT, 'supabase', 'gen_400', 'world', 'd_realm.sql')).read()
head = head[:head.index('create or replace function public.world_hop_dist')]
engine = open(os.path.join(HERE, 'engine.sql')).read()
engine = engine.replace('__RULES__', json.dumps(RULES, ensure_ascii=False)).replace('__OLD_POOL__', old_pool)

out = ['lock table public.world_fish_species, public.world_item_catalog, public.world_crafting_recipes in share row exclusive mode;', head, engine]

for fid, ph, wk, desc in RARE_FIX:
    out.append(f"update public.world_fish_species set phase = {lit(ph)}, weather = {lit(wk)}, description = {q(desc)} where fish_id = {q(fid)};")
    out.append(f"update public.world_item_catalog set description = {q(desc)} where item_id = {q(fid)};")

rows = []
for (fid, name, hab, realm, rar, lv, ph, wk, smin, smax, price, desc) in FISH:
    rows.append(f"({q(fid)}, {q(name)}, 'material', {TIER[rar]}, {q(desc)}, true, {q(rar)}, 1, true, {price}, 50)")
out.append('insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, rarity, minimum_level, tradeable, reference_price, stack_size) values\n  '
           + ',\n  '.join(rows) + ';')
rows = []
for (fid, name, hab, realm, rar, lv, ph, wk, smin, smax, price, desc) in FISH:
    rows.append(f"({q(fid)}, {q(name)}, {q(hab)}, {q(rar)}, {lv}, {lit(ph)}, {lit(wk)}, {smin}, {smax}, {q(desc)}, {SORT[rar]}, true, {q(realm)})")
out.append('insert into public.world_fish_species(fish_id, fish_name, habitat, rarity, min_level, phase, weather, size_min, size_max, description, sort, active, realm) values\n  '
           + ',\n  '.join(rows) + ';')

lv = {f[0]: f[5] for f in FISH}
for fid, rid, name, ing in ALT:
    nid = f'{rid}__{fid}'
    out.append(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select {q(nid)}, {q(name)}, r.output_item, r.output_qty, {q(json.dumps(ing, ensure_ascii=False))}::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, {lv[fid]}), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = {q(rid)};""")

for k, v in MOVE.items():
    out.append(f"update public.world_fish_species set min_level = {v} where fish_id = {q(k)} and not named;")
    out.append(f"update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, {v}) where r.ingredients ? {q(k)} and r.output_item <> 'fish_fillet';")

out.append("""do $$ declare x record; n int; begin
  for x in select s.realm, s.habitat, count(distinct s.rarity) filter (where not coalesce(s.named, false)) as k from public.world_fish_species s where s.active group by 1, 2 loop
    if x.k < 5 then raise exception '등급이 모자란 물: % %', x.realm, x.habitat; end if;
  end loop;
  select count(*) into n from public.world_fish_species s where s.active and not exists (select 1 from public.world_crafting_recipes r where r.ingredients ? s.fish_id);
  if n > 0 then raise exception '제작법에 안 쓰이는 어종 %', n; end if;
  select count(*) into n from public.world_fish_grounds g where not exists (select 1 from public.world_fish_pool(g.region_id, g.habitat));
  if n > 0 then raise exception '비는 낚시터 %', n; end if;
  for x in select g.region_id, g.habitat, r.min_level lv from public.world_fish_grounds g join public.world_map_regions r on r.region_id = g.region_id
            where r.min_level >= 36 and coalesce(public.world_region_realm(g.region_id), 'main') = 'main' loop
    select count(distinct s.rarity) into n from public.world_fish_pool(x.region_id, x.habitat) p(fid) join public.world_fish_species s on s.fish_id = p.fid
     where not s.named and s.min_level between x.lv - 10 and x.lv;
    if n < 5 then raise exception '높은 낚시터 등급 모자람: % % (%)', x.region_id, x.habitat, n; end if;
  end loop;
end $$;""")

out.append(open(os.path.join(HERE, 'patch_note.sql')).read())
out.append("insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204020000', now())\non conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;")

open(OUT, 'w').write('\n\n'.join(out) + '\n')
print(OUT)
