import hashlib
import itertools
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import land
from land import L, D4, R, RID, REGION_OPEN, errors, warns, fresh

J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
U = lambda *k: 'h5land/' + '/'.join(k)
TA = lambda c: f"array(select jsonb_array_elements_text(x.{c}))"
out = []
w = out.append
CAP = 55
MON_CAP = L.MON_CAP
RARITY = {1: 'common', 2: 'uncommon', 3: 'rare', 4: 'epic'}
MECH_DESC = {
    'tide': '물살로 끌어당겨 발을 묶는다. 거리를 두고 싸우거나 묶이기 전에 끊어라.', 'aerial': '하늘에서 내리꽂는다. 원거리 사격이 잘 듣는다.',
    'spectral': '몸이 반쯤 비친다. 물리 공격이 덜 듣고 술법이 잘 듣는다.', 'toxic': '독을 뿜는다. 해독할 약초와 회복품을 챙겨라.',
    'armored': '껍질이 단단하다. 방어를 무시하는 공격이나 술법이 낫다.', 'reflect': '공격의 일부를 되돌린다. 원거리 사격이나 봉인 제압을 써라.',
    'warded': '결계를 두른다. 결계를 깨는 한 방을 모아 두어라.', 'seal_breaker': '봉인을 약하게 만든다. 부적과 봉인 재료를 챙겨라.',
    'swarm': '떼로 몰려든다. 세 번째 행동마다 강하게 반격한다.', 'ambush': '숨어 있다 먼저 친다. 낌새를 살피고 방어를 섞어라.',
    'boss': '우두머리급 위협. 세 번째 행동마다 광역급 강공격을 하므로 방어 태세를 섞어라.',
}
NODE_DESC = {
    1: '지역에 막 들어선 곳입니다. 탐색하면 안쪽으로 이어지는 길을 찾을 수 있습니다.',
    2: '지역의 바깥 권역입니다. 탐색을 이어가면 더 안쪽 구역을 찾을 수 있습니다.',
    3: '권역 안쪽의 구역입니다. 요괴의 흔적이 짙어지고 채집터가 드러납니다.',
    4: '깊숙한 곳입니다. 쓸 만한 채집터가 숨어 있지만 위험도 커집니다.',
    5: '가장 깊은 지점입니다. 희귀한 자원과 강한 요괴가 함께 있습니다.',
}
L4_KIDS = [2, 1, 2, 1]
L5_KIDS = [2, 1, 1, 2, 1, 1]
SITE_DESC = {'supply': '탐사와 제작에 필요한 물자가 남아 있는 곳이다.', 'medical': '약과 고약을 찾을 수 있는 곳이다.', 'relic': '옛 기록과 봉인 재료가 남은 곳이다.', 'abyss': '깊은 곳의 희귀한 재료가 가라앉아 있는 곳이다.'}
SITE_CAT = {'supply': ('materials', ['supply', 'craft_material']), 'medical': ('recovery', ['healing', 'medical_material']), 'relic': ('relics', ['clue', 'seal_material', 'rare_material']), 'abyss': ('materials', ['rare_material', 'craft_material'])}
SPOT_NOUN = D4.SPOT_NOUN


def bulk(table, rows, cols, conflict, upd, conv=None):
    if not rows:
        return
    conv = conv or {}
    ins = [c for c, _ in cols]
    sel = ', '.join(conv.get(c, 'x.' + c) for c in ins)
    w(f"""insert into public.{table}({', '.join(ins)})
select {sel} from jsonb_to_recordset({J(rows)}) as x({', '.join(c + ' ' + t for c, t in cols)})
on conflict ({conflict}) do {('update set ' + ', '.join(f'{u} = excluded.{u}' for u in upd)) if upd else 'nothing'};""")


w("lock table public.world_characters in access exclusive mode;")

rules = {}
for tid in L.NEW_TERRS:
    regs = [r['id'] for r in R if r['terr'] == tid]
    first = min(regs, key=lambda x: land.order[x])
    if tid in L.TERRS:
        rules[tid] = {'name': L.TERRS[tid], 'open_quest': REGION_OPEN[first], 'no_shadow': True, 'rare': L.HW, 'mon_cap': MON_CAP, 'realm': 'hanul', 'gap': D4.REALM_GAP,
                      'color': L.TERR_COLORS[tid], 'mirror_x': D4.MIRROR_X, 'twins': {rg: L.TWIN[rg] for rg in regs}, 'sea': [rg for rg in regs if rg in L.SEA_FISH_REGIONS],
                      'regions': {rg: REGION_OPEN[rg] for rg in regs}}
    else:
        rules[tid] = {'twins': {rg: L.TWIN[rg] for rg in regs}, 'regions': {rg: REGION_OPEN[rg] for rg in regs}, 'mon_caps': {rg: MON_CAP for rg in regs}}
rules['pado_hop'] = {'neoul': L.CROSS_MUL[('nk_isle', 'pd_offsea')]}
w(f"""do $d$
declare r jsonb := public.world_domain_rules(); a jsonb := {J(rules)}; k text; j jsonb;
begin
  for k in select jsonb_object_keys(a) loop
    continue when k = 'pado_hop';
    if r ? k then
      j := r -> k || jsonb_build_object('twins', coalesce(r -> k -> 'twins', '{{}}') || (a -> k -> 'twins'), 'regions', coalesce(r -> k -> 'regions', '{{}}') || (a -> k -> 'regions'),
                                         'mon_caps', coalesce(r -> k -> 'mon_caps', '{{}}') || coalesce(a -> k -> 'mon_caps', '{{}}'));
    else
      j := a -> k;
    end if;
    r := r || jsonb_build_object(k, j);
  end loop;
  r := jsonb_set(r, '{{pado,hop_mul}}', coalesce(r -> 'pado' -> 'hop_mul', '{{}}') || (a -> 'pado_hop'));
  r := jsonb_set(r, '{{neoul,hop_mul}}', jsonb_build_object('pado', a -> 'pado_hop' -> 'neoul'));
  execute format('create or replace function public.world_domain_rules() returns jsonb language sql immutable as %L', format('select %L::jsonb', r::text));
end $d$;
grant execute on function public.world_domain_rules() to anon, authenticated;""")

w("""create or replace function public.world_monster_cap(p_region text)
 returns integer language sql stable set search_path to 'public'
as $function$
  select coalesce((select coalesce((public.world_domain_rules() -> r.territory_id -> 'mon_caps' ->> p_region)::int, (public.world_domain_rules() -> r.territory_id ->> 'mon_cap')::int)
                     from public.world_map_regions r where r.region_id = p_region),
                  (public.world_level_rules() ->> 'mon_cap')::int, public.world_level_cap())
$function$;
create or replace function public.world_hop_dist(x1 double precision, y1 double precision, x2 double precision, y2 double precision, t1 text, t2 text)
 returns double precision language sql stable set search_path to 'pg_catalog', 'public'
as $function$
  select case when t1 is not distinct from t2 then sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
    else (select case when coalesce(r -> t1 ->> 'realm', 'main') = coalesce(r -> t2 ->> 'realm', 'main')
                      then sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2) * coalesce((r -> t1 -> 'hop_mul' ->> t2)::float8, 1)
      else coalesce(r -> t2 ->> 'gap', r -> t1 ->> 'gap', '78')::float8 end from (select public.world_domain_rules() r) z) end
$function$;""")

rows = []
for r in R:
    rest = r.get('rest') or ('임시 야영지', 'field_camp', 2, 1)
    shop = r.get('shop') or (None, None)
    tname = L.TERRS.get(r['terr']) or D4.TERRS[r['terr']]
    rows.append(dict(region_id=r['id'], territory_id=r['terr'], territory_name=tname, region_name=r['name'], region_type=r['type'], danger_level=r['danger'], min_level=r['lv'],
                     description=r['desc'], travel_from=r['nb'], faction_control='무주 금역', world_x=r['x'], world_y=r['y'], elevation=r['el'], terrain_cost=0.8 if r.get('safe') else 1,
                     rest_spot_type=rest[1], rest_spot_name=rest[0], rest_quality=rest[3], rest_fee=rest[2], rest_risk=0 if r.get('safe') else 30, is_safe_zone=bool(r.get('safe')),
                     shop_id=shop[0], shop_name=shop[1]))
bulk('world_map_regions', rows, [('region_id', 'text'), ('territory_id', 'text'), ('territory_name', 'text'), ('region_name', 'text'), ('region_type', 'text'), ('danger_level', 'int'),
     ('min_level', 'int'), ('description', 'text'), ('travel_from', 'jsonb'), ('gather_nodes', 'jsonb'), ('faction_control', 'text'), ('is_starting_area', 'boolean'), ('active', 'boolean'),
     ('world_x', 'int'), ('world_y', 'int'), ('elevation', 'int'), ('terrain_cost', 'numeric'), ('rest_spot_type', 'text'), ('rest_spot_name', 'text'), ('rest_quality', 'int'), ('rest_fee', 'int'),
     ('rest_risk', 'int'), ('is_safe_zone', 'boolean'), ('shop_id', 'text'), ('shop_name', 'text'), ('has_stable', 'boolean'), ('contested', 'boolean')],
     'region_id', ['travel_from', 'description', 'min_level', 'danger_level', 'world_x', 'world_y', 'rest_fee', 'shop_id', 'shop_name', 'active', 'territory_id', 'territory_name'],
     {'travel_from': TA('travel_from'), 'gather_nodes': "'{}'::text[]", 'is_starting_area': 'false', 'active': 'true', 'has_stable': 'false', 'contested': 'false'})
bulk('world_region_theme', [dict(region_id=r['id'], theme=r['theme']) for r in R], [('region_id', 'text'), ('theme', 'text')], 'region_id', ['theme'])
for a, b in land.NEW_EDGES:
    w(f"update public.world_map_regions set travel_from = array_append(travel_from, '{a}') where region_id = '{b}' and not ('{a}' = any (travel_from));")
for r in R:
    for n in r['nb']:
        if n in RID and r['id'] not in RID[n]['nb']:
            errors.append(f"이웃이 한쪽만: {r['id']} → {n}")
for tid, wts in L.CLIMATES.items():
    w(f"insert into public.world_weather_climate(territory_id, weights) values ('{tid}', {J(wts)}) on conflict (territory_id) do update set weights = excluded.weights;")

rows = []
for rid, (bn, fs, clue, ev, hz, vis) in L.PROFILES.items():
    loot = [i for c in L.SPOT_POOL[rid].values() for i in c]
    sig = list(dict.fromkeys(reversed(loot)))[:3]
    rows.append(dict(region_id=rid, biome_key=RID[rid]['theme'], biome_name=bn, faction_style=fs, signature_clue=clue, signature_event=ev,
                     signature_items=sig, survival_hazard=hz, visual_identity=vis, signature_resources=sorted(set(loot)), investigation_reward='건넛누리의 흐름 기록'))
bulk('world_region_profiles', rows, [('region_id', 'text'), ('biome_key', 'text'), ('biome_name', 'text'), ('faction_style', 'text'), ('signature_clue', 'text'), ('signature_event', 'text'),
     ('signature_items', 'jsonb'), ('survival_hazard', 'text'), ('visual_identity', 'text'), ('signature_resources', 'jsonb'), ('investigation_reward', 'text')], 'region_id',
     ['biome_name', 'faction_style', 'signature_clue', 'signature_event', 'signature_items', 'survival_hazard', 'visual_identity', 'signature_resources'],
     {'signature_items': TA('signature_items'), 'signature_resources': TA('signature_resources')})
bulk('world_region_lore', [dict(region_id=rid, lines=[{'s': None, 't': t} for t in ls]) for rid, ls in L.LORE.items()], [('region_id', 'text'), ('lines', 'jsonb')], 'region_id', ['lines'])

items = [dict(item_id=i, item_name=n, category=c, tier=t, description=d, stackable=st > 1, required_stats={}, minimum_level=lv, rarity=RARITY[t], acquisition_difficulty=t,
              drop_rate_modifier=1, equipment_traits={}, tradeable=tr, reference_price=p, stack_size=st) for i, n, c, t, st, p, tr, lv, d in L.ITEMS]
items += [dict(item_id=f[0], item_name=f[1], category='material', tier=f[3], description=f[4], stackable=True, required_stats={}, minimum_level=1, rarity=RARITY[f[3]], acquisition_difficulty=f[3],
               drop_rate_modifier=1, equipment_traits={}, tradeable=True, reference_price={1: 12, 2: 32, 3: 60}[f[3]], stack_size=50) for f in L.FISH_NEW]
bulk('world_item_catalog', items, [('item_id', 'text'), ('item_name', 'text'), ('category', 'text'), ('tier', 'int'), ('description', 'text'), ('stackable', 'boolean'), ('required_stats', 'jsonb'),
     ('minimum_level', 'int'), ('rarity', 'text'), ('acquisition_difficulty', 'int'), ('drop_rate_modifier', 'numeric'), ('equipment_traits', 'jsonb'), ('tradeable', 'boolean'),
     ('reference_price', 'bigint'), ('stack_size', 'int')], 'item_id', ['item_name', 'tier', 'description', 'reference_price', 'minimum_level'])

spot_names = set(land.REF['spots'])


def spot_name(rid, cat, k):
    adj, nouns = L.SPOT_ADJ[rid], SPOT_NOUN[cat]
    for i in range(len(adj) * len(nouns)):
        a, n = adj[(k + i) % len(adj)], nouns[(k * 3 + i) % len(nouns)]
        nm = f'{a} {n}'
        if nm not in spot_names:
            spot_names.add(nm)
            return nm
    raise SystemExit('채집터 이름이 모자람: ' + rid + cat)


SPOT_SEQ = {}


def spot_loot(rid, cat):
    pool = L.SPOT_POOL[rid][cat]
    combos = [c for n in (2, 3, 4) for c in itertools.combinations(pool, n)]
    combos.sort(key=lambda c: hashlib.md5((rid + cat + '|'.join(c)).encode()).hexdigest())
    k = SPOT_SEQ.get((rid, cat), 0)
    SPOT_SEQ[(rid, cat)] = k + 1
    if k >= len(combos): errors.append(f'채집터 재료 조합이 모자람: {rid} {cat}')
    return list(combos[k % len(combos)])


nrows, srows = [], []
for r in R:
    rid, lv = r['id'], r['lv']
    levels = L.NODES[rid]
    ids = [[U('node', rid, str(h), str(i)) for i in range(len(row))] for h, row in enumerate(levels)]
    parents = {}
    if len(levels) > 1:
        for i in range(len(levels[1])): parents[(1, i)] = ids[0][0]
    if len(levels) > 2:
        for i in range(len(levels[2])): parents[(2, i)] = ids[1][i // 2]
    if len(levels) > 3:
        k = 0
        for p, n in enumerate(L4_KIDS):
            for _ in range(n): parents[(3, k)] = ids[2][p]; k += 1
    if len(levels) > 4:
        k = 0
        for p, n in enumerate(L5_KIDS):
            for _ in range(n): parents[(4, k)] = ids[3][p]; k += 1
    cats = list(L.SPOT_POOL[rid].keys())
    sk = 0
    for h, row in enumerate(levels):
        for i, nm in enumerate(row):
            nid = ids[h][i]; hl = h + 1
            nrows.append(dict(node_id=nid, region_id=rid, parent_node_id=parents.get((h, i)), hierarchy_level=hl, node_name=nm, min_level=lv, sort_order=i))
            if hl == 1:
                en, ec = L.ENTRY_SPOT[rid]
                spot_names.add(en)
                srows.append(dict(spot_id=U('spot', rid, 'entry'), node_id=nid, spot_name=en, category=ec, loot_items=spot_loot(rid, ec), min_level=lv, yield_min=1, yield_max=2, difficulty=1))
                continue
            for j in range(2):
                cat = cats[(sk + j) % len(cats)]
                srows.append(dict(spot_id=U('spot', rid, str(h), str(i), str(j)), node_id=nid, spot_name=spot_name(rid, cat, sk + j), category=cat, loot_items=spot_loot(rid, cat),
                                  min_level=lv, yield_min=1, yield_max=2 if hl <= 3 else 3, difficulty=10 + hl))
            sk += 2
ND = "(" + J({str(k): v for k, v in NODE_DESC.items()}) + " ->> x.hierarchy_level::text)"
bulk('world_exploration_nodes', sorted(nrows, key=lambda x: x['hierarchy_level']), [('node_id', 'text'), ('region_id', 'text'), ('parent_node_id', 'text'), ('hierarchy_level', 'smallint'),
     ('node_name', 'text'), ('description', 'text'), ('min_level', 'int'), ('sort_order', 'int')], 'node_id', ['node_name', 'parent_node_id', 'min_level'],
     {'node_id': 'md5(x.node_id)::uuid', 'parent_node_id': 'md5(x.parent_node_id)::uuid', 'description': ND})
QUEST_GATHER = {('rb_spring', 'fd_hw_flat_wheat')}
for _rid, _it in QUEST_GATHER:
    _node_reg = {n['node_id']: n.get('region_id') for n in nrows}
    _mine = [s for s in srows if _node_reg.get(s['node_id']) == _rid]
    if _mine and not any(_it in s['loot_items'] for s in _mine):
        _cand = [s for s in _mine if _it in L.SPOT_POOL[_rid].get(s['category'], [])]
        if not _cand: errors.append(f'퀘스트 채집 재료를 둘 채집터가 없음: {_rid} {_it}')
        else: _cand[0]['loot_items'] = _cand[0]['loot_items'] + [_it]
bulk('world_gathering_spots', srows, [('spot_id', 'text'), ('node_id', 'text'), ('spot_name', 'text'), ('category', 'text'), ('loot_items', 'jsonb'), ('min_level', 'int'),
     ('yield_min', 'int'), ('yield_max', 'int'), ('difficulty', 'int'), ('active', 'boolean')], 'spot_id', ['spot_name', 'loot_items', 'min_level'],
     {'spot_id': 'md5(x.spot_id)::uuid', 'node_id': 'md5(x.node_id)::uuid', 'loot_items': TA('loot_items'), 'active': 'true'})

rows = []
for rid, ms in L.MONSTERS.items():
    for mid, nm, ty, role, kind, mech, desc, drops in ms:
        drops = dict(drops)
        for mt, mk in D4.HW_MEAT_DROP:
            if kind in mk: drops.setdefault(mt, 1)
        if role == 'common': lo, hi, s = 55, 56, 56
        elif role == 'main': lo, hi, s = 56, 57, 56
        else: lo, hi, s = 57, 57, 57
        if role == 'common': hp, atk, wt, dr = 70 + 14 * s, round(8 + 1.1 * s), 14, 2
        elif role == 'main': hp, atk, wt, dr = 150 * s, round(7.5 * s), 15, 5
        else: hp, atk, wt, dr = round((70 + 14 * s) * 1.5), round((8 + 1.1 * s) * 1.4), 12, 10
        rows.append(dict(monster_id=mid, region_id=rid, monster_name=nm, monster_type=ty, min_level=lo, max_level=hi, hp=hp, attack_power=atk, spawn_weight=wt, description=desc,
                         drops=drops, difficulty_rank=dr, mechanic_key=mech, mechanic_description=MECH_DESC[mech], role=role, kind=kind))
bulk('world_region_monsters', rows, [('monster_id', 'text'), ('region_id', 'text'), ('monster_name', 'text'), ('monster_type', 'text'), ('min_level', 'int'), ('max_level', 'int'),
     ('hp', 'int'), ('attack_power', 'int'), ('spawn_weight', 'int'), ('description', 'text'), ('drops', 'jsonb'), ('difficulty_rank', 'int'), ('mechanic_key', 'text'),
     ('mechanic_description', 'text'), ('role', 'text'), ('kind', 'text')], 'monster_id',
     ['monster_name', 'description', 'drops', 'min_level', 'max_level', 'hp', 'attack_power', 'mechanic_key', 'kind', 'role'])

rows = []
for rid, gs in L.GROUNDS.items():
    r = RID[rid]
    for d, (gn, gd) in enumerate(gs, 1):
        rows.append(dict(ground_id=rid + '_' + str(d), region_id=rid, ground_name=gn, description=gd, depth=d, danger=min(10, r['danger'] + d - 1), min_level=CAP, unlock_progress=[0, 30, 70][d - 1]))
bulk('world_expedition_grounds', rows, [('ground_id', 'text'), ('region_id', 'text'), ('ground_name', 'text'), ('description', 'text'), ('depth', 'int'), ('danger', 'int'), ('min_level', 'int'),
     ('unlock_progress', 'int')], 'ground_id', ['ground_name', 'description', 'min_level'])
bulk('world_fish_grounds', [dict(region_id=rid, habitat=h, ground_name=gn, description=gd) for rid, h, gn, gd in L.FISH],
     [('region_id', 'text'), ('habitat', 'text'), ('ground_name', 'text'), ('description', 'text')], 'region_id, habitat', ['ground_name', 'description'])
w(f"""insert into public.world_fish_species(fish_id, fish_name, habitat, rarity, min_level, phase, weather, size_min, size_max, description, sort, active, grounds, bait_for, named, realm)
select x.fish_id, x.fish_name, x.habitat, x.rarity, 55, null, null, x.size_min, x.size_max, x.description, (select coalesce(max(sort), 0) from public.world_fish_species) + x.n, true,
       array(select jsonb_array_elements_text(x.grounds)), '{{}}'::text[], false, 'hanul'
  from jsonb_to_recordset({J([dict(fish_id=f[0], fish_name=f[1], habitat=f[2], rarity=RARITY[f[3]], size_min=8, size_max=22 if f[3] < 3 else 30, description=f[4], grounds=f[5], n=k + 1) for k, f in enumerate(L.FISH_NEW)])})
    as x(fish_id text, fish_name text, habitat text, rarity text, size_min numeric, size_max numeric, description text, grounds jsonb, n int)
on conflict (fish_id) do update set fish_name = excluded.fish_name, description = excluded.description, grounds = excluded.grounds;""")

rows = []
for rid, sites in L.SITES.items():
    for k, (ty, nm, loot, rare) in enumerate(sites):
        lc, lcs = SITE_CAT[ty]
        rows.append(dict(site_id=rid + '_s' + str(k + 1), region_id=rid, site_name=nm, site_type=ty, bonus_item=loot[0], loot_table=loot,
                         rare_bonus={'items': rare, 'chance': 0.2, 'remote_bonus': True, 'distance_from_headquarters': 700}, description=SITE_DESC[ty], bonus_chance=18, loot_category=lc, loot_categories=lcs))
bulk('world_region_sites', rows, [('site_id', 'text'), ('region_id', 'text'), ('site_name', 'text'), ('site_type', 'text'), ('bonus_item', 'text'), ('loot_table', 'jsonb'), ('rare_bonus', 'jsonb'),
     ('description', 'text'), ('bonus_chance', 'int'), ('loot_category', 'text'), ('loot_categories', 'jsonb'), ('active', 'boolean')], 'site_id', ['site_name', 'loot_table', 'rare_bonus', 'active'],
     {'loot_categories': TA('loot_categories'), 'active': 'true'})

ids = ', '.join(f"'{r['id']}'" for r in R)
w(f"""insert into public.world_gathering_discoveries(owner_id, spot_id)
select c.owner_id, gs.spot_id from public.world_characters c
  cross join public.world_gathering_spots gs join public.world_exploration_nodes n on n.node_id = gs.node_id and n.hierarchy_level = 1 and n.region_id in ({ids})
on conflict do nothing;""")
w("""do $c$ begin
  if exists (select 1 from public.world_gathering_spots s where exists (select 1 from unnest(s.loot_items) i where not exists (select 1 from public.world_item_catalog c where c.item_id = i))) then
    raise exception '채집터에 없는 물품'; end if;
  if exists (select 1 from public.world_region_monsters m, jsonb_object_keys(m.drops) k where not exists (select 1 from public.world_item_catalog c where c.item_id = k)) then
    raise exception '요괴 전리품에 없는 물품'; end if;
end $c$;""")
import gen_quest
out += gen_quest.SQL
sys.path.insert(0, os.path.join(HERE, '..', 'side'))
import gen_side
_side_sql = gen_side.emit()[0]
errors.extend('보조: ' + e for e in gen_side.errors)
w(_side_sql)
w("select public.world_quest_label_refresh();")

import gen_food
out += gen_food.SQL
import gen_gear
out += gen_gear.SQL
import gen_skill
out += gen_skill.SQL
w(open(os.path.join(HERE, '..', '..', 'gen_portrait', 'items.sql'), encoding='utf-8').read())
w(open(os.path.join(HERE, 'lantern_bonus.sql'), encoding='utf-8').read())
w(open(os.path.join(HERE, 'task_more.sql'), encoding='utf-8').read())
w(open(os.path.join(HERE, 'gather_codex_fast.sql'), encoding='utf-8').read())
w(open(os.path.join(HERE, 'flow_drop.sql'), encoding='utf-8').read())
w("select public.world_quest_label_refresh();")
if errors:
    print('\n'.join('오류: ' + e for e in errors))
    sys.exit(1)
os.makedirs(os.path.join(HERE, '..', 'out'), exist_ok=True)
dst = os.path.join(HERE, '..', 'out', 'a_land.sql')
open(dst, 'w').write('\n'.join(out) + '\n')
for x in warns: print('알림:', x)
print('썼음', dst, sum(len(x) for x in out), '바이트')
