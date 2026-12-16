import json, os

def J(x):
    return "'" + json.dumps(x, ensure_ascii=False).replace("'", "''") + "'::jsonb"

MATS = [
    ('mz_herb_ho', '연잎 서린 명초', 'herb', '해오름성 연밥 둑 명소에서만 나는 명초다. 이슬이 굴러 떨어진 자리마다 잎에 연잎 무늬가 비친다.'),
    ('mz_herb_nk', '물보라 서린 명초', 'herb', '너울끝섬 재갈대숲 명소에서만 나는 명초다. 마른 잎에서도 짠 물보라 냄새가 난다.'),
    ('mz_wood_dm', '달그늘 서린 명목', 'wood', '달맞이성 달그늘 대숲 명소에서만 나는 명목이다. 한낮에도 결 사이에 달그늘이 고여 있다.'),
    ('mz_wood_rb', '모래바람 서린 명목', 'wood', '붉은바람벌 철엇갈 숲 명소에서만 나는 명목이다. 겉은 모래에 깎이고 속은 쇠처럼 단단하다.'),
    ('mz_stone_gr', '구름 서린 명석', 'stone', '구름성 그늘잰 벼랑 명소에서만 나는 명석이다. 손에 쥐면 구름이 지나가듯 빛이 옅어졌다 짙어진다.'),
    ('mz_stone_bu', '울림 서린 명석', 'stone', '밤울림골 종잦은 굽이 명소에서만 나는 명석이다. 두드리면 한참 뒤에 굴 저편에서 종소리가 돌아온다.'),
]
MEISHO = [
    ('mz_hw_lotus_bank', '연잎 덮인 이슬 둑', 'ho_outer', 'b1855ffc-1c2a-6518-ce8a-02ad509e1e1e', 'herb', 'dawn', 'drizzle', 'rain', 55,
     '연잎이 빈틈없이 덮인 못가 둑이다. 가랑비나 비가 내리는 해돋이에만 잎 밑에서 약풀이 고개를 든다.', 203, 'mz_herb_ho'),
    ('mz_hw_spray_reed', '물보라 맞는 잿갈대 골', 'nk_reed', 'd0c5867c-a00c-750d-c59d-83bc8472ffbb', 'herb', 'noon', 'drizzle', 'rain', 55,
     '물이 드나드는 갈대 골이다. 가랑비나 비가 오는 한낮에 물보라가 갈대 뿌리를 씻어 약풀이 드러난다.', 204, 'mz_herb_nk'),
    ('mz_hw_moonshade_bamboo', '달그늘 우는 대줄기', 'dm_bamboo', 'b8431bf5-8693-b996-d128-4d0a8e5ee87d', 'wood', 'dusk', 'cloudy', 'fog', 54,
     '바람이 없어도 대줄기가 우는 길이다. 흐리거나 안개 낀 땅거미에만 마디 사이로 달그늘이 스민다.', 205, 'mz_wood_dm'),
    ('mz_hw_crossed_iron', '큰 엇철 나무 밑동', 'rb_iron', '71aed9b6-6ae1-3df9-96bc-57de711fc62b', 'wood', 'dawn', 'wind', 'fog', 55,
     '숲 한가운데 선 엇철 나무 밑동이다. 바람이 불거나 안개 낀 해돋이에 껍질이 갈라져 속결이 보인다.', 206, 'mz_wood_rb'),
    ('mz_hw_cloud_cliff', '구름 밑 깎은 낭떠러지', 'gr_cliff', 'f4793c1b-559e-5835-6e07-8d1cd31088aa', 'stone', 'noon', 'wind', 'snow', 55,
     '구름 바로 밑까지 깎아지른 낭떠러지다. 바람이 세거나 눈 내리는 한낮에만 벼랑 돌결이 희게 빛난다.', 207, 'mz_stone_gr'),
    ('mz_hw_echo_bend', '울림 모이는 둥근 방', 'bu_bend', 'bc2a5a39-cdd1-cb01-f58d-45b58fcfae45', 'stone', 'dusk', 'fog', 'drizzle', 55,
     '굽이마다 울린 종소리가 모여드는 둥근 방이다. 안개 끼거나 가랑비 내리는 땅거미에 벽이 떨며 돌을 내준다.', 208, 'mz_stone_bu'),
]

TIER = {8: dict(lv_acc=47, lv_tool=45, loc='남문 수로 선착', common='lamp_wick_core'),
        9: dict(lv_acc=53, lv_tool=50, loc='달맞이성', common='flow_essence'),
        10: dict(lv_acc=55, lv_tool=55, loc='밤울림골', common='flow_essence')}
SKILL = {'weaving': 'weaving', 'sealing': 'wardcraft', 'carpentry': 'carpentry', 'smithing': 'smithing', 'artifice': 'artifice', 'leatherwork': 'leatherwork'}

def rec(slot, t, field, ser, land, extra=None):
    c = TIER[t]['common']
    if slot == 'mask':
        return {extra['j']: 2, ser: 1, c: 3, land: 4}
    if slot == 'nori':
        return {ser: 1, extra['n']: 1, c: 3, land: 4}
    if slot == 'night':
        return {ser: 1, extra['n']: 1, c: 2, land: 2}
    if slot in ('hat', 'amulet', 'shoes'):
        return {extra['j']: 1, ser: 1, c: 2, land: 2}
    if slot == 'tool':
        return {extra['j']: 2, ser: 1, c: 2, land: 3}
    if slot == 'lantern':
        d = {s: 1 for s in ser}
        d.update({c: 3, land: 2})
        return d

T = 'trait'
ITEMS = [
    (8, 'tool', 'lt_rod_mzl', '등불 서린 명목 낚싯대', 'carpentry', 'mz_wood_l', 'waterlogged_plank', {'j': 'mz_wood_j'},
     {T: '낚시', 'req_line': 'fishing', 'req_rank': 38, 'life_slot': 'fishing', 'fish_bite_pct': 25, 'fish_rare_pct': 20, 'fish_size_pct': 14, 'named_wt': 0.13},
     '등불 서린 명목을 깎아 세운 낚싯대다. 명어가 미끼를 더 잘 문다.', 'rod'),
    (9, 'hat', 'h_mzf_herb', '흐름 서린 명초 관', 'weaving', 'mz_herb_f', 'yak_wool', {'j': 'mz_herb_j'},
     {T: '관모', 'erosion_pct': -32, 'mental_loss_pct': -48}, '흐름 서린 명초를 엮어 짠 관이다.', None),
    (9, 'amulet', 'm_mzf_stone', '흐름 서린 명석 호패', 'sealing', 'mz_stone_f', 'cold_ember_filings', {'j': 'mz_stone_j'},
     {T: '호신부', 'presence': 32, 'incoming_damage_pct': -16, 'mz_n_pct': 2}, '흐름 서린 명석을 깎은 호패다. 명소에서 「이름 서린」 재료를 더 잘 찾는다.', None),
    (9, 'norigae', 'n_mzf_tide', '물때 명소 노리개', 'weaving', 'mz_herb_f', 'dawn_scale', {'n': 'mz_herb_n'},
     {T: '노리개', 'mz_j_all': 10, 'rare_loot_pct': 13}, '흐름 서린 명초와 이름 서린 명초를 함께 꿴 노리개다. 명소에서 「…의 정」을 더 잘 찾는다.', 'night'),
    (9, 'shoes', 's_mzf_wood', '흐름 서린 명목 짚신', 'leatherwork', 'mz_wood_f', 'coconut_fiber', {'j': 'mz_wood_j'},
     {T: '신', 'travel_time_pct': -32, 'mz_extra_pct': 20}, '흐름 서린 명목 껍질로 바닥을 댄 짚신이다. 명소 재료가 하나 더 나올 때가 있다.', None),
    (9, 'tool', 'lt_knife_mzf', '흐름 서린 채집도', 'carpentry', 'mz_herb_f', 'coconut_fiber', {'j': 'mz_wood_j'},
     {T: '정밀 채집', 'req_line': 'gathering_rank', 'req_rank': 44, 'rare_loot_pct': 12, 'gathering_bonus_pct': 41, 'mz_j_herb': 3, 'mz_j_wood': 15},
     '흐름 서린 명초를 자루에 감은 채집도다. 명소에서 「…의 정」을 더 잘 가려낸다.', 'knife'),
    (9, 'tool', 'lt_pick_mzf', '흐름 서린 곡괭이', 'smithing', 'mz_stone_f', 'volcanic_glass', {'j': 'mz_stone_j'},
     {T: '정밀 채집', 'req_line': 'gathering_rank', 'req_rank': 44, 'rare_loot_pct': 11, 'gathering_bonus_pct': 39, 'mz_extra': 1, 'mz_j_stone': 18},
     '흐름 서린 명석을 날에 박은 곡괭이다. 명소에서 「명석의 정」을 더 잘 캐낸다.', 'pick'),
    (9, 'tool', 'lt_sickle_mzf', '흐름 서린 낫', 'smithing', 'mz_wood_f', 'bamboo_shoot_husk', {'j': 'mz_herb_j'},
     {T: '정밀 채집', 'req_line': 'gathering_rank', 'req_rank': 44, 'sig_pct': 12, 'sig_where': 'herb', 'gathering_bonus_pct': 34, 'mz_n_pct': 1, 'mz_j_herb': 15, 'mz_j_wood': 3},
     '흐름 서린 명목 자루를 단 낫이다. 명소에서 「명초의 정」을 더 잘 가려낸다.', 'sickle'),
    (9, 'tool', 'lt_lantern_mzf', '흐름지기 등', 'artifice', ['mz_herb_f', 'mz_wood_f', 'mz_stone_f'], 'pooled_light_shard', {},
     {T: '정밀 채집', 'req_line': 'gathering_rank', 'req_rank': 44, 'sig_pct': 15, 'sig_where': 'dark', 'gathering_bonus_pct': 32, 'mz_n_pct': 3, 'mz_sense': 1},
     '흐름 서린 재료 셋을 한 심지에 모은 등이다. 열린 명소의 기척을 짚는다.', 'lantern'),
    (9, 'tool', 'lt_rod_mzf', '흐름 서린 명목 낚싯대', 'carpentry', 'mz_wood_f', 'bamboo_shoot_husk', {'j': 'mz_wood_j'},
     {T: '낚시', 'req_line': 'fishing', 'req_rank': 44, 'life_slot': 'fishing', 'fish_bite_pct': 27, 'fish_rare_pct': 22, 'fish_size_pct': 16, 'named_wt': 0.15},
     '흐름 서린 명목을 깎아 세운 낚싯대다. 명어가 미끼를 더 잘 문다.', 'rod'),
    (10, 'hat', 'h_mzt_herb', '연잎 서린 명초 관', 'weaving', 'mz_herb_ho', 'hill_felt', {'j': 'mz_herb_j'},
     {T: '관모', 'erosion_pct': -34, 'mental_loss_pct': -51}, '연잎 서린 명초를 엮어 짠 관이다.', None),
    (10, 'mask', 'k_mzt_herb', '물보라 서린 명초 탈', 'weaving', 'mz_herb_nk', 'white_thread_grass', {'j': 'mz_herb_j'},
     {T: '탈', 'presence': -86, 'encounter_pct': -28, 'mz_soil_pct': 40}, '물보라 서린 명초 섬유를 겹쳐 굳힌 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.', None),
    (10, 'mask', 'k_mzt_stone', '구름 서린 명석 탈', 'smithing', 'mz_stone_gr', 'star_iron_flake', {'j': 'mz_stone_j'},
     {T: '탈', 'presence': -86, 'encounter_pct': -28, 'mz_soil_pct': 40}, '구름 서린 명석을 얇게 두드려 편 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.', None),
    (10, 'mask', 'k_mzt_wood', '달그늘 서린 명목 탈', 'leatherwork', 'mz_wood_dm', 'hill_felt', {'j': 'mz_wood_j'},
     {T: '탈', 'presence': -86, 'encounter_pct': -28, 'mz_soil_pct': 40}, '달그늘 서린 명목에 가죽을 씌운 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.', None),
    (10, 'amulet', 'm_mzt_stone', '울림 서린 명석 호패', 'sealing', 'mz_stone_bu', 'barrier_plate_shard', {'j': 'mz_stone_j'},
     {T: '호신부', 'presence': 34, 'incoming_damage_pct': -17, 'mz_n_pct': 2}, '울림 서린 명석을 깎은 호패다. 명소에서 「이름 서린」 재료를 더 잘 찾는다.', None),
    (10, 'norigae', 'n_mzt_dawn', '해돋이 명소 노리개', 'weaving', 'mz_herb_ho', 'glow_pebble', {'n': 'mz_herb_n'},
     {T: '노리개', 'mz_j_all': 10, 'rare_loot_pct': 14}, '연잎 서린 명초와 이름 서린 명초를 함께 꿴 노리개다. 명소에서 「…의 정」을 더 잘 찾는다.', 'night'),
    (10, 'norigae', 'n_mztw_herb', '물보라 서린 명초 술 노리개', 'artifice', 'mz_herb_nk', 'mirror_glass_shard', {'n': 'mz_herb_n'},
     {T: '노리개', 'mz_j_herb': 10, 'rare_loot_pct': 28}, '물보라 서린 명초로 술을 단 노리개다. 명소에서 「명초의 정」을 더 잘 찾는다.', 'nori'),
    (10, 'norigae', 'n_mztw_stone', '울림 서린 명석 구슬 노리개', 'smithing', 'mz_stone_bu', 'star_iron_flake', {'n': 'mz_stone_n'},
     {T: '노리개', 'mz_j_stone': 10, 'rare_loot_pct': 28}, '울림 서린 명석을 구슬로 깎아 꿴 노리개다. 명소에서 「명석의 정」을 더 잘 찾는다.', 'nori'),
    (10, 'norigae', 'n_mztw_wood', '모래바람 서린 명목 패 노리개', 'carpentry', 'mz_wood_rb', 'thin_reed', {'n': 'mz_wood_n'},
     {T: '노리개', 'mz_j_wood': 10, 'rare_loot_pct': 28}, '모래바람 서린 명목으로 패를 깎은 노리개다. 명소에서 「명목의 정」을 더 잘 찾는다.', 'nori'),
    (10, 'shoes', 's_mzt_wood', '모래바람 서린 명목 짚신', 'leatherwork', 'mz_wood_rb', 'hill_felt', {'j': 'mz_wood_j'},
     {T: '신', 'travel_time_pct': -34, 'mz_extra_pct': 25}, '모래바람 서린 명목 껍질로 바닥을 댄 짚신이다. 명소 재료가 하나 더 나올 때가 있다.', None),
    (10, 'tool', 'lt_knife_mzt', '물보라 서린 채집도', 'carpentry', 'mz_herb_nk', 'thin_reed', {'j': 'mz_wood_j'},
     {T: '정밀 채집', 'req_line': 'gathering_rank', 'req_rank': 50, 'rare_loot_pct': 13, 'gathering_bonus_pct': 44, 'mz_j_herb': 3, 'mz_j_wood': 15},
     '물보라 서린 명초를 자루에 감은 채집도다. 명소에서 「…의 정」을 더 잘 가려낸다.', 'knife'),
    (10, 'tool', 'lt_pick_mzt', '구름 서린 곡괭이', 'smithing', 'mz_stone_gr', 'star_iron_flake', {'j': 'mz_stone_j'},
     {T: '정밀 채집', 'req_line': 'gathering_rank', 'req_rank': 50, 'rare_loot_pct': 12, 'gathering_bonus_pct': 42, 'mz_extra': 1, 'mz_j_stone': 18},
     '구름 서린 명석을 날에 박은 곡괭이다. 명소에서 「명석의 정」을 더 잘 캐낸다.', 'pick'),
    (10, 'tool', 'lt_sickle_mzt', '달그늘 서린 낫', 'smithing', 'mz_wood_dm', 'white_thread_grass', {'j': 'mz_herb_j'},
     {T: '정밀 채집', 'req_line': 'gathering_rank', 'req_rank': 50, 'sig_pct': 13, 'sig_where': 'herb', 'gathering_bonus_pct': 36, 'mz_n_pct': 1, 'mz_j_herb': 15, 'mz_j_wood': 3},
     '달그늘 서린 명목 자루를 단 낫이다. 명소에서 「명초의 정」을 더 잘 가려낸다.', 'sickle'),
    (10, 'tool', 'lt_lantern_mzt', '누리지기 등', 'artifice', ['mz_herb_ho', 'mz_wood_rb', 'mz_stone_bu'], 'glow_pebble', {},
     {T: '정밀 채집', 'req_line': 'gathering_rank', 'req_rank': 50, 'sig_pct': 16, 'sig_where': 'dark', 'gathering_bonus_pct': 34, 'mz_n_pct': 3, 'mz_sense': 1},
     '건넛누리 세 고장의 서린 재료를 한 심지에 모은 등이다. 열린 명소의 기척을 짚는다.', 'lantern'),
    (10, 'tool', 'lt_rod_mzt', '달그늘 서린 명목 낚싯대', 'carpentry', 'mz_wood_dm', 'thin_reed', {'j': 'mz_wood_j'},
     {T: '낚시', 'req_line': 'fishing', 'req_rank': 50, 'life_slot': 'fishing', 'fish_bite_pct': 29, 'fish_rare_pct': 23, 'fish_size_pct': 17, 'named_wt': 0.17},
     '달그늘 서린 명목을 깎아 세운 낚싯대다. 명어가 미끼를 더 잘 문다.', 'rod'),
]

items, recipes, lines = [], [], []
for t, cat, iid, name, field, ser, land, ex, traits, desc, kind in ITEMS:
    slot = {'mask': 'mask', 'hat': 'hat', 'amulet': 'amulet', 'shoes': 'shoes'}.get(cat)
    if cat == 'norigae':
        slot = 'night' if kind == 'night' else 'nori'
    if cat == 'tool':
        slot = 'lantern' if kind == 'lantern' else 'tool'
    lv = TIER[t]['lv_tool'] if cat == 'tool' else TIER[t]['lv_acc']
    items.append(dict(item_id=iid, item_name=name, category=cat, tier=t, description=desc, minimum_level=lv, equipment_traits=traits))
    recipes.append(dict(recipe_id='r_' + iid, recipe_name=name, output_item=iid, ingredients=rec(slot, t, field, ser, land, ex),
                        required_location=TIER[t]['loc'], description=desc, minimum_level=lv, recipe_difficulty=t,
                        craft_field=field, required_skill=SKILL[field]))
    if kind and kind != 'night':
        lines.append(dict(item_id=iid, line=kind))

mats = [dict(item_id=i, item_name=n, description=d) for i, n, k, d in MATS]
mei = [dict(meisho_id=a, meisho_name=b, region_id=c, node_id=d, kind=e, phase=f, weather=g, weather2=h, min_level=k, description=l, sort=m)
       for a, b, c, d, e, f, g, h, k, l, m, _ in MEISHO]
by = {m[0]: m[11] for m in MEISHO}
ids = [i['item_id'] for i in items]

out = []
w = out.append
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size)
select x.item_id, x.item_name, 'material', 10, x.description, true, '{{}}', 1, 'legendary', 5, 0.015, '{{}}', true, ceil(f.reference_price * 1.15), 50
  from jsonb_to_recordset({J(mats)}) as x(item_id text, item_name text, description text)
  join public.world_item_catalog f on f.item_id = 'mz_herb_f'
on conflict (item_id) do nothing;""")
w(f"""insert into public.world_meisho(meisho_id, meisho_name, region_id, node_id, kind, phase, weather, weather2, min_level, description, sort, active)
select x.meisho_id, x.meisho_name, x.region_id, x.node_id, x.kind, x.phase, x.weather, x.weather2, x.min_level, x.description, x.sort, true
  from jsonb_to_recordset({J(mei)}) as x(meisho_id text, meisho_name text, region_id text, node_id uuid, kind text, phase text, weather text, weather2 text, min_level int, description text, sort int)
on conflict (meisho_id) do nothing;""")
w("""create or replace function pg_temp.yh_setjson_mz(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
  plpg boolean := (select l.lanname = 'plpgsql' from pg_proc p join pg_language l on l.oid = p.prolang where p.oid = p_fn);
begin
  execute replace(src, body, case when plpg then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;""")
w(f"""select pg_temp.yh_setjson_mz('public.world_meisho_rules()'::regprocedure, jsonb_set(public.world_meisho_rules(), '{{flow,by}}', {J(by)}));""")
w("""select pg_temp.yh_fix('world_meisho_dig', array[
  $o$and (select r.territory_id from public.world_map_regions r where r.region_id = m.region_id) in (select jsonb_array_elements_text(ru -> 'flow' -> 'territory')) then$o$,
  $n$and ((ru -> 'flow' -> 'by') ? m.meisho_id or (select r.territory_id from public.world_map_regions r where r.region_id = m.region_id) in (select jsonb_array_elements_text(ru -> 'flow' -> 'territory'))) then$n$,
  $o$extra := extra || jsonb_build_object(ru -> 'flow' -> 'items' ->> m.kind, 1);$o$,
  $n$extra := extra || jsonb_build_object(coalesce(ru -> 'flow' -> 'by' ->> m.meisho_id, ru -> 'flow' -> 'items' ->> m.kind), 1);$n$]);""")
w("""select pg_temp.yh_fix('world_item_sources_all', array[
  $o$or (public.world_item_base(p_item) = public.world_meisho_rules() -> 'flow' -> 'items' ->> x.kind and r.territory_id in (select jsonb_array_elements_text(public.world_meisho_rules() -> 'flow' -> 'territory')))$o$,
  $n$or (public.world_item_base(p_item) = public.world_meisho_rules() -> 'flow' -> 'items' ->> x.kind and not (public.world_meisho_rules() -> 'flow' -> 'by') ? x.meisho_id and r.territory_id in (select jsonb_array_elements_text(public.world_meisho_rules() -> 'flow' -> 'territory')))
                 or (public.world_item_base(p_item) = public.world_meisho_rules() -> 'flow' -> 'by' ->> x.meisho_id)$n$]);""")
w("""select pg_temp.yh_fix('world_regular_rare', array[
  $o$union select l.value #>> '{}' from jsonb_each(m -> 'flow' -> 'items') l$o$,
  $n$union select l.value #>> '{}' from jsonb_each(m -> 'flow' -> 'items') l union select l.value #>> '{}' from jsonb_each(coalesce(m -> 'flow' -> 'by', '{}')) l$n$]);""")
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, rarity, acquisition_difficulty, drop_rate_modifier,
  equipment_traits, tradeable, reference_price, stack_size)
select x.item_id, x.item_name, x.category, x.tier, x.description, false, '{{}}', x.minimum_level, 'legendary', 5, 0.02, x.equipment_traits, true, 0, 1
  from jsonb_to_recordset({J(items)}) as x(item_id text, item_name text, category text, tier int, description text, minimum_level int, equipment_traits jsonb)
on conflict (item_id) do nothing;""")
w(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool_tier, required_location, description, minimum_level,
  recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select x.recipe_id, x.recipe_name, x.output_item, 1, x.ingredients, 1, x.required_location, x.description, x.minimum_level, x.recipe_difficulty, 0, x.required_skill, 50, x.craft_field
  from jsonb_to_recordset({J(recipes)}) as x(recipe_id text, recipe_name text, output_item text, ingredients jsonb, required_location text, description text,
       minimum_level int, recipe_difficulty int, craft_field text, required_skill text)
on conflict (recipe_id) do nothing;""")
w(f"""insert into public.world_tool_lines(item_id, line) select x.item_id, x.line from jsonb_to_recordset({J(lines)}) as x(item_id text, line text)
 where not exists (select 1 from public.world_tool_lines t where t.item_id = x.item_id);""")
w("""update public.world_item_catalog set minimum_level = 45 where item_id in ('lt_knife_mzl', 'lt_pick_mzl', 'lt_sickle_mzl', 'lt_lantern_mzl', 'lt_knife_mzl_hq', 'lt_pick_mzl_hq', 'lt_sickle_mzl_hq', 'lt_lantern_mzl_hq');
update public.world_crafting_recipes set minimum_level = 45 where recipe_id in ('r_lt_knife_mzl', 'r_lt_pick_mzl', 'r_lt_sickle_mzl', 'r_lt_lantern_mzl');
update public.world_crafting_recipes set required_skill_rank = 50 where recipe_id in ('r_lt_knife_mzl', 'r_lt_pick_mzl', 'r_lt_sickle_mzl', 'r_mz_lamp_incense');""")
PREV = {'lt_rod_mzl': 'lt_rod_mz', 'h_mzf_herb': 'h_mzl_herb', 'm_mzf_stone': 'm_mzl_stone', 'n_mzf_tide': 'n_mzl_night', 's_mzf_wood': 's_mzl_wood',
        'lt_knife_mzf': 'lt_knife_mzl', 'lt_pick_mzf': 'lt_pick_mzl', 'lt_sickle_mzf': 'lt_sickle_mzl', 'lt_lantern_mzf': 'lt_lantern_mzl', 'lt_rod_mzf': 'lt_rod_mzl',
        'h_mzt_herb': 'h_mzf_herb', 'k_mzt_herb': 'k_mzf_herb', 'k_mzt_stone': 'k_mzf_stone', 'k_mzt_wood': 'k_mzf_wood', 'm_mzt_stone': 'm_mzf_stone',
        'n_mzt_dawn': 'n_mzf_tide', 'n_mztw_herb': 'n_mzfw_herb', 'n_mztw_stone': 'n_mzfw_stone', 'n_mztw_wood': 'n_mzfw_wood', 's_mzt_wood': 's_mzf_wood',
        'lt_knife_mzt': 'lt_knife_mzf', 'lt_pick_mzt': 'lt_pick_mzf', 'lt_sickle_mzt': 'lt_sickle_mzf', 'lt_lantern_mzt': 'lt_lantern_mzf', 'lt_rod_mzt': 'lt_rod_mzf'}
assert set(PREV) == set(ids)
for tier in (8, 9, 10):
    pairs = [{'id': k, 'prev': v} for k, v in PREV.items() if next(i for i in items if i['item_id'] == k)['tier'] == tier]
    w(f"""update public.world_item_catalog i set reference_price = greatest(
    ceil(1.2 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)),
    ceil(1.15 * (select f.reference_price from public.world_item_catalog f where f.item_id = p.prev)))
  from jsonb_to_recordset({J(pairs)}) as p(id text, prev text) where i.item_id = p.id;""")
w(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, required_job, required_faction, minimum_level,
  rarity, acquisition_difficulty, drop_rate_modifier, equipment_traits, crafting_specialization, tradeable, reference_price, stack_size, base_item_id, quality_grade, use_fx)
select i.item_id || '_hq', i.item_name || ' (우수)', i.category, i.tier, i.description || ' ' || public.world_item_hq_note(i.item_id, i.category), i.stackable,
  i.required_stats, i.required_job, i.required_faction, i.minimum_level, i.rarity, i.acquisition_difficulty, i.drop_rate_modifier, public.world_item_hq_traits(i.equipment_traits),
  i.crafting_specialization, i.tradeable, ceil(coalesce(i.reference_price, 0) * 1.3), i.stack_size, i.item_id, 1, null
  from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text({J(ids)}))
on conflict (item_id) do nothing;""")
d = os.path.dirname(os.path.abspath(__file__))
open(os.path.join(d, 'a_mzt.sql'), 'w').write('\n'.join(out) + '\n')
print(len(items), len(recipes), len(lines))

C7 = 'drifting_name_thread'
SEVEN = {
    'r_h_mz_herb': {'mz_herb_j': 1, 'mz_herb_n': 1, C7: 2, 'blank_hanji': 2},
    'r_m_mz_stone': {'mz_stone_j': 1, 'mz_stone_n': 1, C7: 2, 'mirror_shard': 2},
    'r_m_mz_wood': {'mz_wood_j': 1, 'mz_wood_n': 1, C7: 2, 'shadow_fang': 2},
    'r_a_mz_robe': {'mz_herb_j': 2, 'mz_herb_n': 1, C7: 3, 'moonless_silk': 4},
    'r_a_mz_shade': {'mz_stone_j': 2, 'mz_stone_n': 1, C7: 3, 'meokgwi_lump': 4},
    'r_k_mz_wood': {'mz_wood_j': 2, 'mz_wood_n': 1, C7: 3, 'shadow_fang': 4},
    'r_w_form_mz': {'mz_herb_n': 2, C7: 3, 'rune_plate': 4},
    'r_w_blood_mz': {'mz_stone_n': 2, C7: 3, 'steel_ingot': 4},
    'r_w_ranged_mz': {'mz_wood_n': 2, C7: 3, 'meokbi_ebony': 4},
    'r_n_mz_herb': {'mz_herb_n': 2, C7: 2, 'moonless_silk': 2},
    'r_n_mz_iron': {'mz_stone_n': 2, C7: 2, 'gwiheo_iron': 2},
    'r_s_mz_herb': {'mz_herb_j': 1, 'mz_herb_n': 1, C7: 2, 'reed_silk': 2},
    'r_s_mz_stone': {'mz_stone_j': 1, 'mz_stone_n': 1, C7: 2, 'meokgwi_lump': 2},
    'r_lt_knife_mz': {'mz_herb_n': 1, 'mz_wood_j': 2, C7: 2, 'meokbi_ebony': 3},
    'r_lt_pick_mz': {'mz_stone_j': 2, 'mz_stone_n': 1, C7: 2, 'erased_plate': 3},
    'r_lt_sickle_mz': {'mz_herb_j': 2, 'mz_wood_n': 1, C7: 2, 'steel_ingot': 3},
    'r_lt_lantern_mz': {'mz_herb_n': 1, 'mz_wood_n': 1, 'mz_stone_n': 1, C7: 3, 'shad_oil': 2},
    'r_lt_compass_mz': {'mz_stone_j': 2, 'mz_stone_n': 1, C7: 2, 'register_slip': 3},
    'r_lt_rod_mz': {'mz_wood_j': 2, 'mz_wood_n': 1, C7: 2, 'carp_glue': 3},
}
seven = [{'id': k, 'ing': v} for k, v in SEVEN.items()]
s7 = [f"""update public.world_crafting_recipes r set ingredients = x.ing, required_skill_rank = 50, recipe_difficulty = 7, required_location = '묵창 나루',
  minimum_level = case when i.category = 'tool' then 40 else 42 end
  from jsonb_to_recordset({J(seven)}) as x(id text, ing jsonb), public.world_item_catalog i where r.recipe_id = x.id and i.item_id = r.output_item;""",
      f"""update public.world_item_catalog i set reference_price = greatest(i.reference_price,
    ceil(1.2 * (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.recipe_id = s.id)))
  from jsonb_to_recordset({J(seven)}) as s(id text, ing jsonb), public.world_crafting_recipes r where r.recipe_id = s.id and i.item_id = r.output_item;
update public.world_item_catalog h set reference_price = ceil(b.reference_price * 1.3) from public.world_item_catalog b, public.world_crafting_recipes r
 where h.base_item_id = b.item_id and b.item_id = r.output_item and r.recipe_id in (select jsonb_array_elements_text({J(list(SEVEN))}));"""]
open(os.path.join(d, 'b_seven.sql'), 'w').write('\n'.join(s7) + '\n')
print('seven', len(seven))
