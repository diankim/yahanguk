import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
PARTS = os.path.join(ROOT, 'supabase', 'gen_avatar', 'parts.json')
HOUSING = os.path.join(ROOT, 'assets', 'js', 'housing')
MOUNT_ART = os.path.join(ROOT, 'assets', 'js', 'mount')

ARC = '수결전'
BOARD = 'cheonhyeong'
SRC = '무용담 교환 · 무용담 · 천형수'
PRICE = {4: 800, 5: 2400}

UG_FURN = [
    ('hf_ug_breath_bellows', '숨결 풀무', 4, 'floor', 1, 1, '장치', 16),
    ('hf_ug_sand_glass', '벽 쪽으로 흐르는 모래시계', 4, 'floor', 1, 1, '장치', 16),
    ('hf_ug_light_reel', '빛줄기 감개', 4, 'floor', 1, 1, '장치', 18),
    ('hf_ug_rift_stone', '벽 너머 틈돌', 4, 'floor', 1, 1, '벽 너머', 24),
    ('hf_ug_net_hammock', '산호석 그물 침상', 5, 'floor', 2, 1, '함께 쓰는 자리', 40),
    ('hp_ug_breath', '들숨 날숨 벽지', 4, 'paper', 0, 0, '벽지', 10),
    ('hg_ug_sand', '쓸리는 모래 바닥', 4, 'ground', 0, 0, '바닥재', 10),
]
UG_OUTFITS = [('top:ug_breath_coat', '숨결 두른 대상 겉옷', 26), ('bottom:ug_pulled_skirt', '벽 쪽으로 당겨진 자락 치마', 20), ('acc:ug_light_sash', '빛줄기 어깨끈', 18)]
UG_COSM = [('fr_ug_cheonhyeong', 'frame', '무용담 · 숨결', 22), ('sl_ug_heup', 'seal', '낙관 「吸」', 18)]
UG_NAME = [('ns:1051', '이름 색 「들숨」', 32)]
UG_ITEMS = [('furn_pattern', '가구 그리기 도안', 8)]
UG_SKINS = [('ug_breath_frog', 'little_toad', '숨 부푼 맹꽁이', 45), ('ug_wall_stonelion', 'baby_haetae', '성문 아기 돌사자', 40),
            ('ug_light_firefly', 'bj_silkmoth', '빛꽁지 아기 반딧불이', 36), ('ug_sand_fennec', 'hare', '모래바람 아기 사막여우', 32)]
UG_TITLES = [('ug_cheonhyeong_1', '무용담 속 보관실을 건넌 이', 1, '무용담 · 천형수를 깬다'), ('ug_cheonhyeong_10', '숨과 당김을 다스린 이', 10, '무용담 · 천형수를 10번 깬다')]

BOSS_FIRST = {'cheonhyeong': ('cx_first', 'hf_cx_vault_shelf', '갈무리 보관함', 'cx_vault_shelf', '천형수 첫 진정', 'floor', 1, 1, '장치',
                              '깊은 보관실에서 천형수의 숨을 처음 돌려준 이에게 남는 보관함입니다.'),
              'sugyeja': ('sg_first', 'hf_sg_hand_stone', '바위손 받침돌', 'sg_hand_stone', '수계자 첫 진정', 'floor', 1, 1, '벽 너머',
                          '깊은 방벽에서 수계자의 당김을 처음 끊은 이에게 남는 받침돌입니다.')}
BOSS_SKIN = ('cx_grain_chest', 'cracked_jar', '갈무리 뒤주 정령', 'cheonhyeong', 'nrq_6', '천형수 「깊은 보관실」을 처음 진정시키기')
TITLES = [
    ('cx_kill1', '숨을 돌려준 이', '깊은 보관실에서 천형수의 숨을 돌려주었다.', '깊은 보관실에서 천형수의 숨을 돌려준다', {'presence': 6, 'erosion_pct': -6, 'combat_damage_pct': 3}, {'n': 1, 'ev': 'cx_win'}, 3301),
    ('sg_kill1', '당김을 끊은 이', '깊은 방벽에서 수계자의 당김을 끊었다.', '깊은 방벽에서 수계자의 당김을 끊는다', {'presence': 6, 'erosion_pct': -6, 'combat_damage_pct': 3}, {'n': 1, 'ev': 'sg_win'}, 3302),
    ('nr_boss_both', '수결전의 끝', '보관실의 숨과 방벽의 당김을 모두 제 자리로 돌려보냈다.', '깊은 보관실의 천형수와 깊은 방벽의 수계자를 모두 진정시킨다', {}, {'all': [{'ev': 'cx_win'}, {'ev': 'sg_win'}]}, 3303),
]
COSM = [('sl_sik', 'seal', 'legend', '낙관 「息」', '깊은 보관실에서 천형수의 숨을 10번 돌려준다', {'n': 10, 'ev': 'cx_win'}, 1150),
        ('fr_bangbyeok', 'frame', 'legend', '방벽', '깊은 방벽에서 수계자의 당김을 끊는다', {'ev': 'sg_win'}, 1151)]

BOSS_MOUNT = ('sg_coral_crab', '산호석 소라게', 'dh_wave_skiff', 55,
              '수계자의 당김을 끊은 조사원을 태우는 큰 소라게. 방벽 너머에서 흰 산호석 한 덩이를 등딱지 삼아 지고 돌아왔고, 끊어진 빛줄기가 그 돌에 금빛으로 감겨 있다. 바위손을 닮은 돌 집게로 앞을 더듬으며 물 빠진 턱도 곧장 걸어 넘는다. 운임은 구간당 노정패 1.')

PENDING = []


def T(s):
    return "'" + str(s).replace("'", "''") + "'"


def furn_art(hk):
    pat = re.compile(r'(^|[\s{,])' + re.escape(hk) + r'\s*[:=]', re.M)
    for f in os.listdir(HOUSING):
        if f.endswith('.js') and pat.search(open(os.path.join(HOUSING, f), encoding='utf-8').read()):
            return True
    return False


def skin_art(k):
    p = os.path.join(HOUSING, 'pets.js')
    return os.path.exists(p) and re.search(r'["\']?' + re.escape(k) + r'["\']?\s*:', open(p, encoding='utf-8').read()) is not None


def mount_art(mid):
    pat = re.compile(r'(^|[\s{,])' + re.escape(mid) + r'\s*:', re.M)
    return any(f.endswith('kin.js') and pat.search(open(os.path.join(MOUNT_ART, f), encoding='utf-8').read()) for f in os.listdir(MOUNT_ART))


def boss_mount(J, SG, warn):
    mid, nm, like, lv, desc = BOSS_MOUNT
    if not mount_art(mid):
        warn.append(f'수계자 탈것 {mid} 「{nm}」: 그림 대기(assets/js/mount) — 주지 않음')
        return ''
    SG['first'].update({'mount': mid, 'mount_name': nm})
    return f"""do $m$
begin
  if exists (select 1 from public.world_mount_catalog where mount_name = {T(nm)} and mount_id <> {T(mid)}) then raise exception '탈것 이름 겹침: {nm}'; end if;
  if not exists (select 1 from public.world_mount_catalog where mount_id = {T(like)}) then
    raise exception '수계자 탈것: 본보기 탈것이 없음'; end if;
end $m$;
insert into public.world_mount_catalog(mount_id, mount_name, speed_multiplier, unlock_level, unlock_reputation, unlock_faction, unlock_region, unlock_item, price, description, tier, passenger_capacity, fare_tokens, fare_free, acquire_method)
select {T(mid)}, {T(nm)}, m.speed_multiplier, {lv}, m.unlock_reputation, m.unlock_faction, m.unlock_region, m.unlock_item, m.price, {T(desc)}, m.tier, m.passenger_capacity, m.fare_tokens, m.fare_free, m.acquire_method
  from public.world_mount_catalog m where m.mount_id = {T(like)}
on conflict (mount_id) do update set mount_name = excluded.mount_name, speed_multiplier = excluded.speed_multiplier, unlock_level = excluded.unlock_level, description = excluded.description,
  tier = excluded.tier, passenger_capacity = excluded.passenger_capacity, fare_tokens = excluded.fare_tokens, fare_free = excluded.fare_free, acquire_method = excluded.acquire_method;
select pg_temp.yh_cx_setjson('public.world_mount_realm_rules()'::regprocedure, jsonb_set(public.world_mount_realm_rules(), '{{mounts}}',
  (public.world_mount_realm_rules() -> 'mounts') || jsonb_build_object({T(mid)}, public.world_region_realm({T(SG['region'])}))));"""


def ug_shop(warn):
    parts = json.load(open(PARTS, encoding='utf-8'))
    shop, rows, outfits, masks = [], [], {}, {}
    for iid, nm, g, kind, w, d, cat, price in UG_FURN:
        if not furn_art(iid[3:]):
            warn.append(f'무용담 · 천형수 가구 {iid} 「{nm}」: 그림 대기(교환 목록에서 뺌)')
            continue
        tr = {'hk': iid[3:], 'cat': cat, 'kind': kind, 'grade': g}
        if kind in ('floor', 'rug'):
            tr.update({'w': w, 'd': d, 'top': 0})
        rows.append({'item_id': iid, 'item_name': nm, 'tier': g, 'reference_price': PRICE[g], 'equipment_traits': tr,
                     'description': f'별채 가구 · {cat}. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.'})
        shop.append({'id': iid, 'key': f'{BOARD}:{iid}', 'kind': 'item', 'name': nm, 'board': BOARD, 'price': price})
    for look, nm, price in UG_OUTFITS:
        if look not in parts['outfits']:
            warn.append(f'무용담 · 천형수 옷 {look} 「{nm}」: 그림 대기(tools/avatar_art)')
            continue
        outfits[look] = parts['outfits'][look]
        if look in parts.get('masks', {}):
            masks[look] = parts['masks'][look]
        shop.append({'id': look, 'key': f'{BOARD}:{look}', 'kind': 'outfit', 'name': outfits[look]['name'], 'board': BOARD, 'price': price})
    for k, kind, nm, price in UG_COSM:
        shop.append({'id': k, 'key': f'{BOARD}:{k}', 'kind': kind, 'name': nm, 'board': BOARD, 'price': price})
    for k, nm, price in UG_NAME:
        shop.append({'id': k, 'key': f'{BOARD}:{k}', 'kind': 'name_style', 'name': nm, 'board': BOARD, 'price': price})
    for k, nm, price in UG_ITEMS:
        shop.append({'id': k, 'key': f'{BOARD}:{k}', 'kind': 'item', 'name': nm, 'board': BOARD, 'price': price})
    for k, pet, nm, price in UG_SKINS:
        if not skin_art(k):
            warn.append(f'무용담 · 천형수 동무 무늬 {k} 「{nm}」({pet}): 그림 대기(tools/pet_art)')
            continue
        shop.append({'id': k, 'key': f'{BOARD}:{k}', 'kind': 'skin', 'pet': pet, 'name': nm, 'board': BOARD, 'price': price})
    return shop, rows, outfits, masks


def emit(J, CX, SG, warn):
    out = []
    shop, rows, outfits, masks = ug_shop(warn)
    mount_sql = boss_mount(J, SG, warn)
    if rows:
        out.append(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select x.item_id, x.item_name, 'furniture', x.tier, x.description, false, '{{}}'::jsonb, 1, x.equipment_traits, false, x.reference_price, 1, 0, false
  from jsonb_to_recordset({J(rows)}) as x(item_id text, item_name text, tier int, description text, equipment_traits jsonb, reference_price bigint)
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, equipment_traits = excluded.equipment_traits, tradeable = false, reference_price = excluded.reference_price;""")
    out.append("""create or replace function pg_temp.yh_cx_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_cx_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, case when (select l.lanname from pg_proc f join pg_language l on l.oid = f.prolang where f.oid = p_fn) = 'plpgsql'
    then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;""")
    if mount_sql:
        out.append(mount_sql)
    skins = {k: {'pet': pet, 'name': nm, 'how': 'earn', 'by': 'shop', 'src': SRC} for k, pet, nm, _ in UG_SKINS if skin_art(k)}
    sk, spet, snm, sboss, srev, ssrc = BOSS_SKIN
    if skin_art(sk):
        skins[sk] = {'pet': spet, 'name': snm, 'how': 'earn', 'by': 'boss', 'boss': sboss, 'n': 1, 'reveal': srev, 'src': ssrc}
    else:
        warn.append(f'천형수 동무 무늬 {sk} 「{snm}」: 그림 대기(tools/pet_art)')
    if skins:
        out.append(f"""select pg_temp.yh_cx_setjson('public.world_pet_skin_rules()'::regprocedure, jsonb_set(public.world_pet_skin_rules(), '{{skins}}', (public.world_pet_skin_rules() -> 'skins') || {J(skins)}));""")
    if outfits:
        out.append(f"""select pg_temp.yh_cx_setjson('public.world_avatar_parts()'::regprocedure, public.world_avatar_parts()
  || jsonb_build_object('outfits', (public.world_avatar_parts() -> 'outfits') || {J(outfits)}, 'masks', (public.world_avatar_parts() -> 'masks') || {J(masks)}));
select pg_temp.yh_cx_setjson('public.world_outfit_rules()'::regprocedure, jsonb_set(public.world_outfit_rules(), '{{src}}',
  coalesce(public.world_outfit_rules() -> 'src', '{{}}'::jsonb) || {J({look: SRC for look in outfits})}));""")
    cos = [{'k': k, 'kind': kind, 'nm': nm, 's': 1715 + i} for i, (k, kind, nm, _) in enumerate(UG_COSM)]
    out.append(f"""do $c$
begin
  if exists (select 1 from public.world_title_catalog where title_name = any (array[{', '.join(T(t[1]) for t in UG_TITLES + TITLES)}])
      and title_key not in ({', '.join(T(t[0]) for t in UG_TITLES + TITLES)})) then raise exception '칭호 이름 겹침: 5.0 우두머리'; end if;
  if exists (select 1 from public.world_cosmetic_catalog where cosmetic_name = any (array[{', '.join(T(c[2]) for c in UG_COSM)}, {', '.join(T(c[3]) for c in COSM)}])
      and cosmetic_key not in ({', '.join(T(c[0]) for c in UG_COSM + COSM)})) then raise exception '꾸미기 이름 겹침: 5.0 우두머리'; end if;
  if exists (select 1 from public.world_item_catalog where item_name = any (array[{', '.join(T(f[1]) for f in UG_FURN)}, {', '.join(T(v[2]) for v in BOSS_FIRST.values())}])
      and item_id not in ({', '.join(T(f[0]) for f in UG_FURN)}, {', '.join(T(v[1]) for v in BOSS_FIRST.values())})) then raise exception '물품 이름 겹침: 5.0 우두머리 가구'; end if;
end $c$;
insert into public.world_cosmetic_catalog (cosmetic_key, kind, tier, cosmetic_name, condition_text, category, rule, hidden, active, sort)
select x.k, x.kind, 'legend', x.nm, '무용담 교환', '무용담', '{{"shop": "ultimate"}}'::jsonb, false, true, x.s
  from jsonb_to_recordset({J(cos)}) as x(k text, kind text, nm text, s int)
on conflict (cosmetic_key) do update set kind = excluded.kind, cosmetic_name = excluded.cosmetic_name, condition_text = excluded.condition_text, category = excluded.category, rule = excluded.rule;
do $$
begin
  execute format('create or replace function public.world_ultimate_rules() returns jsonb language plpgsql immutable set search_path = '''' as $g$ begin return %L::jsonb; end $g$',
    jsonb_set(public.world_ultimate_rules(), '{{shop}}', coalesce((select jsonb_agg(e) from jsonb_array_elements(public.world_ultimate_rules() -> 'shop') e where e ->> 'board' <> {T(BOARD)}), '[]'::jsonb) || {J(shop)}));
end $$;
insert into public.world_title_catalog(title_key, title_name, description, condition_text, bonus, active, hidden, rule, sort, category, grade)
select x.k, x.nm, x.cond || '.', x.cond, '{{}}'::jsonb, true, false, jsonb_build_object('n', x.n, 'ev', 'ug_win', 'p', jsonb_build_object('board', {T(BOARD)})), x.s, '무용담', 5
  from jsonb_to_recordset({J([{'k': k, 'nm': nm, 'n': n, 'cond': c, 's': 3995 + i} for i, (k, nm, n, c) in enumerate(UG_TITLES)])}) as x(k text, nm text, n int, cond text, s int)
on conflict (title_key) do update set title_name = excluded.title_name, description = excluded.description, condition_text = excluded.condition_text, rule = excluded.rule, category = excluded.category, grade = excluded.grade;""")
    trows = [{'k': k, 'nm': nm, 'd': d, 'c': c, 'b': b, 'r': r, 's': s} for k, nm, d, c, b, r, s in TITLES]
    crows = [{'k': k, 'kind': kind, 'tier': tier, 'nm': nm, 'c': c, 'r': r, 's': s} for k, kind, tier, nm, c, r, s in COSM]
    out.append(f"""insert into public.world_title_catalog(title_key, title_name, description, condition_text, bonus, active, hidden, rule, sort, category, grade)
select x.k, x.nm, x.d, x.c, x.b, true, false, x.r, x.s, {T(ARC)}, 5 from jsonb_to_recordset({J(trows)}) as x(k text, nm text, d text, c text, b jsonb, r jsonb, s int)
on conflict (title_key) do update set title_name = excluded.title_name, description = excluded.description, condition_text = excluded.condition_text, bonus = excluded.bonus,
  rule = excluded.rule, sort = excluded.sort, category = excluded.category, grade = excluded.grade;
insert into public.world_cosmetic_catalog(cosmetic_key, kind, tier, cosmetic_name, condition_text, category, rule, hidden, active, sort)
select x.k, x.kind, x.tier, x.nm, x.c, {T(ARC)}, x.r, false, true, x.s from jsonb_to_recordset({J(crows)}) as x(k text, kind text, tier text, nm text, c text, r jsonb, s int)
on conflict (cosmetic_key) do update set cosmetic_name = excluded.cosmetic_name, condition_text = excluded.condition_text, rule = excluded.rule, tier = excluded.tier, category = excluded.category;
select pg_temp.yh_patch('public.world_gwiryeong_chance(text,jsonb)',
  $q$'dh_win', 'du_win')$q$, $q$'dh_win', 'du_win', 'cx_win', 'sg_win')$q$);
drop trigger if exists trg_world_gwiryeong_roll on public.world_events;
create trigger trg_world_gwiryeong_roll after insert on public.world_events for each row
  when (new.event_type = any (array['gather', 'combat', 'expedition_end', 'gw_win', 'mk_win', 'gg_win', 'by_win', 'dh_win', 'du_win', 'cx_win', 'sg_win'])) execute function public.world_gwiryeong_roll();""")
    furn_rows, srcs, hooks = [], [], []
    for boss, (src, iid, nm, hk, why, kind, w, d, cat, desc) in BOSS_FIRST.items():
        if not furn_art(hk):
            warn.append(f'{nm} {iid}: 그림 대기 — 첫 진정 가구를 주지 않음(처치 알림에서도 뺌)')
            (CX if boss == 'cheonhyeong' else SG)['first'].pop('furniture_name', None)
            continue
        furn_rows.append({'item_id': iid, 'item_name': nm, 'description': f'별채 가구 · {cat}. {desc} 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.',
                          'equipment_traits': {'hk': hk, 'cat': cat, 'kind': kind, 'grade': 5, 'w': w, 'd': d, 'top': 0}})
        srcs.append((src, iid))
        hooks.append((('cx_win' if boss == 'cheonhyeong' else 'sg_win'), src, why))
    if furn_rows:
        out.append(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select x.item_id, x.item_name, 'furniture', 5, x.description, false, '{{}}'::jsonb, 1, x.equipment_traits, false, 2000, 1, 0, false
  from jsonb_to_recordset({J(furn_rows)}) as x(item_id text, item_name text, description text, equipment_traits jsonb)
on conflict (item_id) do update set item_name = excluded.item_name, description = excluded.description, equipment_traits = excluded.equipment_traits, tradeable = false, reference_price = excluded.reference_price;
insert into public.world_furniture_sources(source, item_id, chance) values {', '.join(f'({T(a)}, {T(b)}, 1)' for a, b in srcs)} on conflict do nothing;""")
        add = ''.join(f"  elsif new.event_type = {T(ev)} then\n    perform public.world_housing_grant_once(new.actor_id, {T(src)}, {T(why)});\n" for ev, src, why in hooks)
        out.append(f"""select pg_temp.yh_patch('public.world_housing_event_trg()',
  $q$  elsif new.event_type = 'du_win' then
    perform public.world_housing_grant_once(new.actor_id, 'du_first', '땅울이 첫 진정');
$q$,
  $q$  elsif new.event_type = 'du_win' then
    perform public.world_housing_grant_once(new.actor_id, 'du_first', '땅울이 첫 진정');
{add}$q$);
drop trigger if exists trg_world_housing_event on public.world_events;
create trigger trg_world_housing_event after insert on public.world_events for each row
  when (new.event_type = any (array['combat', 'expedition_end', 'story', 'gw_win', 'mk_win', 'gg_win', 'by_win', 'dh_win', 'du_win', 'cx_win', 'sg_win'])) execute function public.world_housing_event_trg();""")
    out.append("select public.world_title_counts_sync();")
    return '\n'.join(out)


if __name__ == '__main__':
    w = []
    ug_shop(w)
    print('\n'.join(w + ['그림 대기(새로 그려야 함): ' + p for p in PENDING]))
