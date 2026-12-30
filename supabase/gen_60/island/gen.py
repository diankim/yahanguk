import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SUP = os.path.join(HERE, '..', '..')
OUT = os.path.join(SUP, 'gen_60', 'out', 'island')
sys.path.insert(0, os.path.join(SUP, 'gen_400', 'world'))
sys.path.insert(0, os.path.join(SUP, 'gen_500', 'world'))
sys.path.insert(0, os.path.join(SUP, 'gen_60', 'world'))
sys.path.insert(0, os.path.join(SUP, 'gen_60', 'boss3'))
import sqlkit as K
from sqlkit import fix, J, T
import importlib.util


def _load(name, path):
    sp = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


I = _load('isle_data', os.path.join(HERE, 'data.py'))
B3 = _load('boss3_data', os.path.join(SUP, 'gen_60', 'boss3', 'data.py'))

errors = []
warns = []
report = []
REF = json.load(open(os.path.join(SUP, 'gen_500', 'world', 'ref', 'existing_names.json'), encoding='utf-8'))
MECHS_SMALL = {'brand', 'tide', 'grip', 'ink', 'weight'}
MECHS_FINAL = {'pair', 'tide', 'song', 'wave'}
CNT_KEYS = {'final', 'clean', 'duo', 'last', 'both', 'gold', 'link'}
STORIES = ['isle_1', 'isle_2', 'isle_3', 'isle_4']


def en_when(w):
    out = {}
    for ph in w.get('phase', []):
        if ph not in I.PHASE:
            errors.append(f'모르는 시간대: {ph}')
        out.setdefault('phase', []).append(I.PHASE.get(ph, ph))
    for we in w.get('weather', []):
        if we not in I.WEATHER:
            errors.append(f'섬에 없는 날씨: {we}')
        out.setdefault('weather', []).append(I.WEATHER.get(we, we))
    return out


def fight_rules(key, f):
    ln = f['link']
    mul = I.LINK_MUL['gil'][ln - 1]
    r = dict(name=f['name'], zone=f['zone'], link=ln, last=bool(f.get('last')), mech=f['mech'],
             gil_share=round(I.FIGHT_BASE['gil_share'] * mul), gil_cap=round(I.FIGHT_BASE['gil_cap'] * mul))
    if f.get('last'):
        r['gear'] = {'items': ['isle_pair_pearl'], 'p': 1, 'p_share': 0}
    return r


def build_rules():
    zones = {str(z['n']): dict(region=z['region'], grade=z['grade'], cap=z['cap'], stage=z['stage'], enter=z['enter'], sync=z['sync']) for z in I.ZONES}
    by_name = {r['name']: r['zone'] for r in I.REGIONS}
    by_id = {r['id']: r['zone'] for r in I.REGIONS}
    heads = [dict(key=h['key'], zone=h['zone'], kind=I.KIND[h['kind']], when=en_when(h['when']), fight=h['fight'], next=h['next']) for h in I.HEADS]
    fights = {k: fight_rules(k, f) for k, f in I.FIGHTS.items()}
    fin = dict(I.FINAL)
    fights[fin['key']] = {k: v for k, v in fin.items() if k not in ('key', 'region', 'rest_h', 'gather_min', 'notice_days', 'from', 'to', 'project', 'skill')} | {'zone': 4, 'link': 0}
    jobs = {k: dict(name=v['name'], each=v['each'], coop=v['coop']['id']) for k, v in I.JOBS.items()}
    return dict(lv=I.LV, terr=I.TERR, realm=I.REALM, project=I.PROJECT, news=I.NEWS,
                ports=[dict(id=r['id'], name=r['name']) for r in I.REGIONS if r['safe']],
                by_name=by_name, by_id=by_id, zones=zones, skill=I.SKILL, jobs=jobs, job_max=I.JOB_MAX, job_step=1000, habit=I.HABIT,
                chain=I.CHAIN, heads=heads, next=I.NEXT, fight_base=I.FIGHT_BASE, fights=fights, link_mul=I.LINK_MUL,
                final={k: fin[k] for k in ('key', 'region', 'rest_h', 'gather_min', 'notice_days', 'from', 'to', 'project', 'min_n', 'max_n')},
                hunt=I.HUNT, sparkle=I.SPARKLE, chest=I.CHEST, stages={str(k): v for k, v in I.STAGES.items()}, stories=STORIES)


def check():
    ids = {r['id'] for r in I.REGIONS}
    for z in I.ZONES:
        if z['region'] not in ids:
            errors.append(f'구역 지역 없음: {z["region"]}')
    st = [z['stage'] for z in I.ZONES]
    if st != sorted(st):
        errors.append('구역 열림 단계가 차례가 아님')
    if [z['cap'] for z in I.ZONES] != [5, 10, 15, 20]:
        errors.append('섬 숙련 상한은 5·10·15·20(정함)')
    for g in I.GATES:
        if g['a'] not in REF['region_ids']:
            errors.append(f'들어가는 길 본토/건넛누리 쪽 지역 없음: {g["a"]}')
        if g['b'] not in ids:
            errors.append(f'들어가는 길 섬 쪽 지역 없음: {g["b"]}')
    c = I.CHAIN
    want = dict(p=0.6, rest_min=30, roll_p=0.02, gather_s=300, limit_min=10)
    for k, v in want.items():
        if c[k] != v:
            errors.append(f'소동 사슬 {k}={c[k]} — 12/29 정한 값 {v}')
    if I.FIGHT_BASE['hp_mul'] != 220 or I.FIGHT_BASE['limit_min'] != 10 or I.FIGHT_BASE['min_n'] != 1:
        errors.append('작은 소동: 체력 220·한도 10분·혼자 가능(정함)')
    if I.FIGHT_BASE['mk2']['miss']['regrow'] or I.FIGHT_BASE['mk2']['miss']['regrow_none']:
        errors.append('작은 소동은 되살아남 없음(가안 그대로)')
    f = I.FINAL
    if f['rest_h'] != 3 or f['min_n'] < 2 or (f['from'], f['to']) != ('12:00', '23:00') or f['limit_min'] != 18:
        errors.append('섬지기: 3시간 쉼·2명부터·12~23시·18분(정함)')
    if f['mk2']['miss']['cap'] > 12:
        errors.append('섬지기 되살아남 상한은 12%(가안)')
    for k, v in I.FIGHTS.items():
        if not k.startswith('isle_') or k == I.FINAL['key']:
            errors.append(f'소동 키 꼴: {k}')
        if set(v['mech']) - MECHS_SMALL:
            errors.append(f'{k}: 모르는 수법 {set(v["mech"]) - MECHS_SMALL}')
        if len(v['mech']) > (2 if v.get('last') else 1):
            errors.append(f'{k}: 수법은 한 판에 하나(마지막 고리만 둘)')
    for ph, ms in I.FINAL['mk2']['order'].items():
        if set(ms) - MECHS_FINAL:
            errors.append(f'섬지기 {ph}단계 모르는 수법: {set(ms) - MECHS_FINAL}')
    seen = set()
    for h in I.HEADS:
        if h['fight'] not in I.FIGHTS or I.FIGHTS[h['fight']]['link'] != 1 or I.FIGHTS[h['fight']]['zone'] != h['zone']:
            errors.append(f'머리 {h["key"]}의 첫 고리가 맞지 않음')
        if h['kind'] not in I.KIND:
            errors.append(f'머리 {h["key"]}: 모르는 갈래 {h["kind"]}')
        if '삼경' in h['when'].get('phase', []):
            errors.append(f'머리 {h["key"]}: 삼경 조건(0-6)')
        seen.add(h['fight'])
        cur, n = h['next'], 1
        while cur:
            n += 1
            if cur not in I.FIGHTS:
                errors.append(f'사슬 고리 없음: {cur}')
                break
            seen.add(cur)
            if I.FIGHTS[cur]['link'] != n:
                errors.append(f'{cur} 고리 번호 {I.FIGHTS[cur]["link"]} ≠ {n}')
            if I.FIGHTS[cur].get('last'):
                break
            cur = I.NEXT.get(cur)
        want_len = 2 if h['zone'] <= 2 else 3
        if n != want_len:
            errors.append(f'구역 {h["zone"]} 사슬 길이 {n} ≠ {want_len}')
    for k in I.FIGHTS:
        if k not in seen:
            errors.append(f'어느 사슬에도 안 쓰는 소동: {k}')
    zc = {}
    for h in I.HEADS:
        zc.setdefault(h['zone'], []).append(h)
    for z, hs in zc.items():
        if len(hs) != 2 or sum(1 for h in hs if not h['when']) != 1:
            errors.append(f'구역 {z} 머리는 둘(조건 없음 하나 + 조건 하나)')
    phases = [p for h in I.HEADS for p in h['when'].get('phase', [])]
    cnt = {p: phases.count(p) for p in I.PHASE}
    report.append('머리 시간대 조건: ' + ' · '.join(f'{p} {n}' for p, n in cnt.items()) + (' — 삼경 0' if cnt['삼경'] == 0 else ''))
    wsum = sum(I.CLIMATE[w] for h in I.HEADS for w in set(h['when'].get('weather', [])))
    report.append(f'머리 날씨 조건 셋이 걸리는 날씨 몫 합: {sum(I.CLIMATE[w] for w in {w for h in I.HEADS for w in h["when"].get("weather", [])})}%')
    if sum(I.CLIMATE.values()) != 100:
        errors.append('섬 기후 합 100 아님')
    for d in (I.HUNT['grade'], I.SPARKLE['grade']):
        if sum(d.values()) != 100:
            errors.append(f'상자 등급 합 100 아님: {d}')
    item_ids = {i['id'] for i in I.ITEMS}
    for g, ch in I.CHEST.items():
        for it in list(ch['items']) + list(ch.get('rare', {})):
            if it not in item_ids and it not in REF['item_ids'] and not it.startswith('pt_'):
                errors.append(f'상자 물품 없음: {it}')
    for k in ('drop',):
        for it in (I.FIGHT_BASE[k]['item'], I.FINAL[k]['item']):
            if it not in item_ids:
                errors.append(f'떨굼 물품 없음: {it}')
    skeys = {s['key'] for s in I.STATUSES}
    for it in I.ITEMS:
        fx = it.get('use_fx') or {}
        for b in fx.get('buffs', []) + fx.get('cures', []):
            if b not in skeys:
                errors.append(f'{it["id"]}: 상태 없음 {b}')
    for t in I.TITLES:
        if t['rule'].get('isle') not in CNT_KEYS:
            errors.append(f'칭호 셈 없음: {t["key"]}')
    tk = {t['key'] for t in I.TITLES}
    for c in I.COSMETICS:
        if c.get('title') and c['title'] not in tk:
            errors.append(f'꾸미기가 없는 칭호를 봄: {c["key"]}')
    acts = set(B3.SPECIAL_ACTS)
    for a in ('high', 'side', 'echo'):
        if a not in acts:
            errors.append(f'보스 셋째 공용 특수 행동에 {a} 없음')
    s = I.SKILL
    tot = sum(s['step_base'] + s['step_k'] * l for l in range(1, s['max']))
    report.append(f'섬 숙련 20까지 합 경험 {tot:,} (단계 L→L+1 = {s["step_base"]}+{s["step_k"]}L)')
    base_h = 14 * s['gain']['combat']['normal'] + 30 * s['gain']['explore'] + 5 * s['gain']['gather']
    for fights in (1, 1.5, 2):
        per_h = base_h + fights * s['gain']['link'][0] * (s['gain']['share_base'] + 0.5)
        report.append(f'한 시간 어림(토벌 14·탐색 30·채집 5·소동 첫 고리 {fights}판, 몫 50%) {per_h:.0f} → 20까지 약 {tot / per_h:.0f}시간 (draft 「대략 40시간」)')
    solo = 30 * I.FIGHT_BASE['hp_mul']
    report.append(f'작은 소동 혼자 체력 어림: 공격 30 × {I.FIGHT_BASE["hp_mul"]} = {solo:,} (바닥 {I.FIGHT_BASE["hp_min"]:,})')
    if I.HUNT['seen_p'] <= I.HUNT['unseen_p']:
        errors.append('순찰 칸 들킴이 안 보는 칸보다 낮음')


def recipes_sql():
    price = {i['id']: i['price'] for i in I.ITEMS + I.DISHES}
    price.update(I.MAT_PRICE_EXTRA)
    used = set()
    rows = []
    for r in I.RECIPES:
        cost = sum(price.get(m, 0) * n for m, n in r['mats'].items())
        for m in r['mats']:
            if m not in price:
                errors.append(f"제작법 {r['out']}: 재료 값 모름 {m}")
            used.add(m)
        if round(cost / r['qty'] * 1.1, 6) > r['out_price']:
            errors.append(f"제작법 {r['out']}: 재료값 {cost}÷{r['qty']}×1.1 > 시세 {r['out_price']}")
        rid = ('r_' + r['out']) if r['kind'] == 'new' else (r['base'] + '__isle')
        rows.append(dict(tag=next(i['name'] for i in I.ITEMS if i['id'] == next(m for m in r['mats'] if m.startswith('isle_'))), id=rid, kind=r['kind'], base=r.get('base') or I.RECIPE_TPL[r['field']], out=r['out'], qty=r['qty'], mats=r['mats'],
                         lv=r.get('lv'), diff=r.get('diff'), loc=r.get('loc'), field=r.get('field')))
    for it in I.ITEMS:
        if it['cat'] == 'material' and it['id'] not in used and it['id'] not in I.MAT_USE_ELSEWHERE:
            errors.append(f"섬 재료 쓰임 없음: {it['id']}")
    report.append(f"섬 재료 제작법 {len(rows)}개(새 {sum(r['kind'] == 'new' for r in rows)} · 물고기만 들던 것 {sum(r['kind'] == 'fish' for r in rows)} · 가구·옷 갈래 {sum(r['kind'] == 'alt' for r in rows)}) · 쓰이는 섬 재료 {len([m for m in used if m.startswith('isle_')])}")
    return f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description,
  minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select x.id, case when x.kind = 'new' then c.item_name else c.item_name || '(' || x.tag || ')' end, x.out, x.qty, x.mats, case when x.kind = 'new' then null else b.required_tool end, b.required_tool_tier,
       case when x.kind = 'new' then x.loc else null end,
       case when x.kind = 'new' then c.description else b.description end,
       case when x.kind = 'new' then x.lv else b.minimum_level end, b.required_job,
       case when x.kind = 'new' then x.diff else greatest(1, b.recipe_difficulty - {I.RECIPE_EASIER}) end,
       b.quality_bonus, b.required_skill, b.required_skill_rank, coalesce(x.field, b.craft_field)
  from jsonb_to_recordset({J(rows)}) as x(tag text, id text, kind text, base text, out text, qty int, mats jsonb, lv int, diff int, loc text, field text)
  join public.world_crafting_recipes b on b.recipe_id = x.base
  join public.world_item_catalog c on c.item_id = x.out
on conflict (recipe_id) do update set recipe_name = excluded.recipe_name, output_qty = excluded.output_qty, ingredients = excluded.ingredients, required_location = excluded.required_location,
  minimum_level = excluded.minimum_level, recipe_difficulty = excluded.recipe_difficulty;"""


def names():
    items = [(i['id'], i['name']) for i in I.ITEMS + I.DISHES]
    regs = [(r['id'], r['name']) for r in I.REGIONS]
    mons = [(gid, nm) for gid, nm in I.HUNT['guards'].values()]
    extra = [f['name'] for f in I.FIGHTS.values()] + [I.FINAL['name']] + [t['name'] for t in I.TITLES] + [s['name'] for s in I.STATUSES] + ['쌍둥이섬', '맏섬', '아우섬']
    return items, regs, mons, extra


def local_names():
    items, regs, mons, extra = names()
    import data_60 as L6
    import data_land as L5
    l6 = {r['name'] for r in L6.REGIONS} | {r['name'] for r in L5.REGIONS}
    for i, n in items:
        if i in REF['item_ids']:
            errors.append(f'물품 id 겹침: {i}')
        if n in REF['items']:
            errors.append(f'물품 이름 겹침: {n}')
    for i, n in regs:
        if i in REF['region_ids']:
            errors.append(f'지역 id 겹침: {i}')
        if n in REF['regions'] or n in l6:
            errors.append(f'지역 이름 겹침: {n}')
    for i, n in mons:
        if i in REF['monster_ids'] or n in REF['monsters']:
            errors.append(f'요괴 겹침: {i} {n}')
    allnames = [n for _, n in items + regs + mons] + extra
    dup = {n for n in allnames if allnames.count(n) > 1}
    if dup:
        errors.append(f'섬 안 이름 겹침: {dup}')
    for n in extra:
        if n in REF['items'] or n in REF['monsters'] or n in REF['regions']:
            errors.append(f'이름 겹침(5.0 사전): {n}')
    six = {it[1] for it in L6.ITEMS} | {m[1] for ms in L6.MONSTERS.values() for m in ms} | {it[0] for it in L6.ITEMS} | {m[0] for ms in L6.MONSTERS.values() for m in ms}
    for n in allnames + [i for i, _ in items + regs + mons]:
        if n in six:
            errors.append(f'6.0 땅 표와 겹침: {n}')
    b3 = {i['name'] for i in B3.ITEMS} | {t['name'] for t in B3.TITLES}
    for n in allnames:
        if n in b3:
            errors.append(f'보스 셋째와 이름 겹침: {n}')


FIXES = [
    fix('isle', 'world_raid_hit', [
        ("if p_kind not in ('grip', 'ink', 'dry', 'ebb') and f ? 'cover'", "if p_kind not in ('grip', 'ink', 'dry', 'ebb', 'soak') and f ? 'cover'"),
        ("if p_kind in ('grip', 'ink', 'dry', 'ebb') then st := '{}'::jsonb; end if;", "if p_kind in ('grip', 'ink', 'dry', 'ebb', 'soak') then st := '{}'::jsonb; end if;"),
        ("if rk = 'world' and p_kind not in ('grip', 'ink', 'dry') then", "if rk = 'world' and p_kind not in ('grip', 'ink', 'dry', 'soak') then"),
        ("when 'ebb' then 'hit_ebb' else 'hit' end", "when 'ebb' then 'hit_ebb' when 'soak' then 'hit_soak' else 'hit' end"),
        ("when 'ebb' then '되밀린 물에 ' else '' end", "when 'ebb' then '되밀린 물에 ' when 'soak' then '섬 물살에 ' else '' end"),
    ]),
    fix('isle', 'world_raid_snapshot_core', [
        ("'boss', rd.boss_name, 'status', rd.status,", "'isle', case when rd.boss_key like 'isle\\_%' then public.world_isle_view(rd.raid_id) end, 'boss', rd.boss_name, 'status', rd.status,"),
    ]),
    fix('isle', 'world_raid_snapshot', [
        ("  s := public.world_raid_snapshot_core(p_raid);",
         "  if exists (select 1 from public.world_raids where raid_id = p_raid and boss_key like 'isle\\_%' and status = 'signup' and signup_until <= now()) then perform public.world_raid_begin_fight(p_raid); end if;\n"
         "  if exists (select 1 from public.world_raids where raid_id = p_raid and boss_key like 'isle\\_%' and status = 'fight' and ends_at <= now()) then perform public.world_raid_settle(p_raid, false); end if;\n"
         "  s := public.world_raid_snapshot_core(p_raid);"),
    ]),
    fix('isle', 'world_raid_brief', [("return jsonb_build_object('world', w, 'final', mine,", "return jsonb_build_object('world', w, 'final', mine, 'isle', public.world_isle_brief(uid),")]),
    fix('isle', 'world_event_char_apply', [
        ("  if rare is not null then\n    insert into public.world_events(actor_id, actor_name, event_type, content, payload)",
         "  if k in ('combat', 'explore', 'gather', 'fish') and public.world_isle_zone(c.location) is not null then perform public.world_isle_on_event(uid, k, p, won, c.location); end if;\n"
         "  if rare is not null then\n    insert into public.world_events(actor_id, actor_name, event_type, content, payload)"),
    ]),
    fix('isle', 'world_status_effect_total', [("+ public.world_island_effect(p_effect_key)\n", "+ public.world_island_effect(p_effect_key) + public.world_isle_fx(p_effect_key)\n")]),
    fix('isle', 'world_combat_stats', [
        ("  lv := c.level;\n  IF (p_delta ->> 'lv_cap') IS NOT NULL AND c.level > (p_delta ->> 'lv_cap')::int THEN",
         "  IF (p_delta ->> 'lv_cap') IS NULL AND public.world_isle_zone(c.location) IS NOT NULL THEN p_delta := coalesce(p_delta, '{}'::jsonb) || jsonb_build_object('lv_cap', (public.world_isle_rules() ->> 'lv')::int); END IF;\n"
         "  lv := c.level;\n  IF (p_delta ->> 'lv_cap') IS NOT NULL AND c.level > (p_delta ->> 'lv_cap')::int THEN"),
    ]),
    fix('isle', 'world_notify_group', [("    when p_kind in ('rescue_request') then 'rescue'", "    when p_kind in ('isle_fight', 'isle_boss', 'isle_hunt') then 'isle'\n    when p_kind in ('rescue_request') then 'rescue'")]),
    fix('isle', 'world_notify_prefs_set', [("'project', 'spar_watch');", "'project', 'spar_watch', 'isle');")]),
    fix('isle', 'world_use_item', [
        ("  cbfx := public.world_item_fx(v_base);\n",
         "  cbfx := public.world_item_fx(v_base);\n"
         "  IF EXISTS (SELECT 1 FROM public.world_item_catalog ui WHERE ui.item_id = v_base AND coalesce((ui.use_fx ->> 'isle_only')::boolean, false)) THEN\n"
         "    IF NOT EXISTS (SELECT 1 FROM public.world_raid_members m JOIN public.world_raids r ON r.raid_id = m.raid_id WHERE m.owner_id = uid AND r.boss_key LIKE 'isle\\_%' AND r.status = 'fight' AND m.left_at IS NULL) THEN\n"
         "      RAISE EXCEPTION '섬에서만 쓸 수 있습니다.' USING HINT = 'isle_only'; END IF;\n"
         "    UPDATE public.world_raid_members m SET fx = m.fx || '{\"isle_item\": true}'::jsonb FROM public.world_raids r\n"
         "     WHERE r.raid_id = m.raid_id AND m.owner_id = uid AND r.boss_key LIKE 'isle\\_%' AND r.status = 'fight' AND NOT (m.fx ? 'isle_item');\n"
         "    IF NOT FOUND THEN RAISE EXCEPTION '섬 한정 물품은 한 싸움에 하나만 씁니다.' USING HINT = 'isle_once'; END IF;\n"
         "  END IF;\n"),
    ]),
    fix('isle', 'world_title_rule_ok', [("ELSIF p_rule ? 'raid' THEN RETURN public.world_raid_rule_count(p_owner, p_rule) >= n;",
                                          "ELSIF p_rule ? 'isle' THEN RETURN public.world_isle_rule_count(p_owner, p_rule) >= n; ELSIF p_rule ? 'raid' THEN RETURN public.world_raid_rule_count(p_owner, p_rule) >= n;")]),
    fix('isle', 'world_title_rule_progress', [("  elsif p_rule ? 'raid' then\n    v := public.world_raid_rule_count(p_owner, p_rule);",
                                                "  elsif p_rule ? 'isle' then\n    v := public.world_isle_rule_count(p_owner, p_rule);\n  elsif p_rule ? 'raid' then\n    v := public.world_raid_rule_count(p_owner, p_rule);")]),
] + [
    fix('isle', 'world_quest_gate_reached', [
        ("  if left(p_q, 1) = '+' then",
         "  if left(p_q, 5) = 'isle:' then\n"
         "    return coalesce((select x.stage from public.world_projects x where x.project_key = public.world_isle_rules() ->> 'project'), 0) >= split_part(p_q, ':', 2)::int\n"
         "       and public.world_isle_lvl(p_uid, false) >= split_part(p_q, ':', 3)::int;\n"
         "  end if;\n  if left(p_q, 1) = '+' then"),
    ]),
    fix('isle', 'world_raid_action', [
        ("    if not found or sk.job_key <> c.job_key then raise exception '쓸 수 없는 협동 기술입니다.'; end if;",
         "    if not found or (sk.job_key <> c.job_key and not (rd.boss_key like 'isle\\_%' and sk.job_key = 'isle:' || coalesce((select ik.job from public.world_isle_marks ik where ik.owner_id = uid), ''))) then raise exception '쓸 수 없는 협동 기술입니다.'; end if;"),
        ("    k := sk.effect ->> 'type'; v := sk.effect;\n",
         "    k := sk.effect ->> 'type'; v := sk.effect;\n"
         "    if sk.job_key like 'isle:%' then perform set_config('yh.isle_coop', '1', true); rfx := public.world_isle_act('coop', sk.skill_id, tgt::text, rfx); perform set_config('yh.isle_coop', '', true); end if;\n"),
        ("    if rd.kind = 'world' and rd.boss_key = 'shadow' then\n      mk := public.world_shadow_rules() -> 'mk2';",
         "    if rd.kind = 'world' and (rd.boss_key = 'shadow' or rd.boss_key like 'isle\\_%') then\n      mk := public.world_raid_boss_rules(p_raid) -> 'mk2';"),
    ]),
    fix('isle', 'world_raid_snapshot_core', [
        ("      into coop from public.world_coop_skills s where s.job_key = c.job_key;",
         "      into coop from public.world_coop_skills s where s.job_key = c.job_key or (rd.boss_key like 'isle\\_%' and s.job_key = 'isle:' || coalesce((select ik.job from public.world_isle_marks ik where ik.owner_id = c.owner_id), ''));"),
    ]),
    fix('isle', 'world_raid_settle', [
        ("        end if;\n      end if;\n    elsif rd.kind = 'world' then",
         "        end if;\n      end if;\n"
         "      if rd.boss_key = (public.world_isle_rules() -> 'final' ->> 'key') and exists (select 1 from public.world_isle_marks ik where ik.owner_id = m.owner_id and ik.boss_day = (now() at time zone 'Asia/Seoul')::date) then\n"
         "        rw_gil := 0; xp := 0; items := '{}'::jsonb;\n      end if;\n    elsif rd.kind = 'world' then"),
        ("      || case when share < 0.01 and rd.kind = 'world' then ' · 기여도 1% 미만이라 보상이 없습니다' else '' end,",
         "      || case when share < 0.01 and rd.kind = 'world' then ' · 기여도 1% 미만이라 보상이 없습니다' else '' end\n"
         "      || case when p_won and share >= 0.01 and rw_gil = 0 and rd.boss_key = (public.world_isle_rules() -> 'final' ->> 'key') then ' · 오늘은 이미 달래 보내 보상이 없습니다(하루 한 번)' else '' end,"),
    ]),
    fix('isle', 'world_field_move', [
        ("  UPDATE public.world_characters SET current_exploration_node_id = n.node_id, updated_at = now() WHERE owner_id = uid;\n",
         "  UPDATE public.world_characters SET current_exploration_node_id = n.node_id, updated_at = now() WHERE owner_id = uid;\n"
         "  IF public.world_isle_zone(c.location) IS NOT NULL THEN PERFORM public.world_isle_on_event(uid, 'move', jsonb_build_object('node_id', n.node_id, 'region_id', r.region_id), true, c.location); END IF;\n"),
    ]),
    fix('isle', 'world_quest_title_trg', [
        ("  end loop;\n  return new;",
         "  end loop;\n"
         "  if new.quest_id like 'isle\\_%' then\n"
         "    insert into public.world_isle_marks(owner_id, xp) select new.owner_id, sum((s.reward ->> 'isle_xp')::int) from public.world_quest_steps s where s.quest_id = new.quest_id and s.reward ? 'isle_xp' having sum((s.reward ->> 'isle_xp')::int) > 0\n"
         "    on conflict (owner_id) do update set xp = public.world_isle_marks.xp + excluded.xp, updated_at = now();\n"
         "  end if;\n  return new;"),
    ]),
    fix('isle', 'world_character_purge', [
        ("  delete from public.world_exg_off where owner_id = p_uid;\n", "  delete from public.world_exg_off where owner_id = p_uid;\n  delete from public.world_isle_marks where owner_id = p_uid;\n"),
    ]),
]

SIDE_SQL = """create or replace function public.world_quest_is_side(p_kind text, p_cat text, p_quest text)
 returns boolean language sql immutable set search_path to 'pg_catalog'
as $f$ select p_kind = 'side' and coalesce(p_cat, '') not like '외전·%' and coalesce(p_cat, '') <> '쌍둥이섬' and p_quest <> 'fq_sealed_lord' and p_quest !~ '^(gq|mkq|mdq|hwq|nrq)_[0-9]+$' $f$;"""


def data_sql():
    out = []
    d = dict(I.DOMAIN)
    d['fx'] = None
    out.append("do $$ declare cur jsonb := public.world_domain_rules(); begin\n"
               f"  execute format('create or replace function public.world_domain_rules() returns jsonb language plpgsql immutable set search_path to %L as $x$ begin return %L::jsonb; end $x$', 'pg_catalog', (cur || jsonb_build_object({T(I.TERR)}, {J({k: v for k, v in I.DOMAIN.items()})}))::text);\n"
               "end $$;")
    out.append(K.items_sql(I.ITEMS + I.DISHES))
    rows = [dict(status_key=s['key'], status_name=s['name'], polarity=s['polarity'], description=s['name'], duration_minutes=s['minutes'], effects=s['effects']) for s in I.STATUSES]
    out.append(f"""insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, effects, max_stacks, active)
select x.status_key, x.status_name, x.polarity, x.description, x.duration_minutes, x.effects, 2, true
  from jsonb_to_recordset({J(rows)}) as x(status_key text, status_name text, polarity text, description text, duration_minutes int, effects jsonb)
on conflict (status_key) do update set status_name = excluded.status_name, polarity = excluded.polarity, duration_minutes = excluded.duration_minutes, effects = excluded.effects;""")
    rows = [dict(skill_id=v['coop']['id'], job_key='isle:' + k, skill_name=v['coop']['name'], description=v['coop']['desc'], target=v['coop']['target'],
                 effect=v['coop']['effect'], cost=v['coop']['cost'], cooldown_s=v['coop']['cd'], sort=900 + i) for i, (k, v) in enumerate(I.JOBS.items())]
    out.append(f"""insert into public.world_coop_skills(skill_id, job_key, unlock_rank, skill_name, description, target, effect, cost, cooldown_s, sort, exp_text)
select x.skill_id, x.job_key, 0, x.skill_name, x.description, x.target, x.effect, x.cost, x.cooldown_s, x.sort, ''
  from jsonb_to_recordset({J(rows)}) as x(skill_id text, job_key text, skill_name text, description text, target text, effect jsonb, cost int, cooldown_s int, sort int)
on conflict (skill_id) do update set skill_name = excluded.skill_name, description = excluded.description, target = excluded.target, effect = excluded.effect, cost = excluded.cost, cooldown_s = excluded.cooldown_s;""")
    out.append(K.titles_sql(I.TITLES, '쌍둥이섬', 2300))
    out.append(K.cosmetics_sql(I.COSMETICS, I.TITLES, '쌍둥이섬', 2300))
    out.append(K.furn_sources_sql([dict(source='isle_final_first', id='hf_isle_shell_lamp'), dict(source='isle_stage5', id='hf_isle_knot')]))
    out.append(SIDE_SQL + "\n" + K.share('world_quest_is_side(text, text, text)'))
    return '\n\n'.join(out)


GI = _load('gen_isle', os.path.join(SUP, 'gen_60', 'world', 'gen_isle.py'))
errors.extend('땅: ' + e for e in GI.errors)
report.extend(GI.report)
if GI.GATES != I.DOMAIN['regions']:
    errors.append(f'영역 규칙 지역 열림 {I.DOMAIN["regions"]} ≠ 구역 표 {GI.GATES}')
QS = _load('isle_quests', os.path.join(HERE, 'quests.py'))
errors.extend('이야기: ' + e for e in QS.errors)
check()
local_names()
RULES = build_rules()
ZONE_FN = ("create or replace function public.world_isle_zone(p_loc text)\n returns int language plpgsql immutable set search_path to 'pg_catalog'\n"
           f"as $f$\nbegin\n  return ({J(RULES['by_name'])} ->> p_loc)::int;\nend $f$;")
parts = {
    'a_rules.sql': K.rules_fn('world_isle_rules', RULES) + '\n' + K.share('world_isle_rules()') + '\n' + ZONE_FN + '\n' + K.share('world_isle_zone(text)'),
    'b_engine.sql': open(os.path.join(HERE, 'sql', 'b_engine.sql'), encoding='utf-8').read(),
    'c_patch.sql': '\n\n'.join(FIXES),
    'd_data.sql': data_sql(),
    'g_recipes.sql': recipes_sql(),
}
for name, sql in parts.items():
    if '--' in sql:
        errors.append(f'{name}: 주석처럼 보이는 -- 가 있음')

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for name, sql in parts.items():
        open(os.path.join(OUT, name), 'w', encoding='utf-8').write(sql + '\n')
    open(os.path.join(OUT, 'check_fragments.sql'), 'w', encoding='utf-8').write(K.frag_check_sql('isle'))
    it, rg, mo, ex = names()
    open(os.path.join(OUT, 'check_names.sql'), 'w', encoding='utf-8').write(K.name_check_sql(it, rg, mo, ex))
    open(os.path.join(OUT, 'e_land.sql'), 'w', encoding='utf-8').write('\n'.join(GI.out) + '\n')
    open(os.path.join(OUT, 'f_quests.sql'), 'w', encoding='utf-8').write(QS.sql)
    open(os.path.join(OUT, 'rules.json'), 'w', encoding='utf-8').write(json.dumps(RULES, ensure_ascii=False, indent=1))
    for r in report:
        print(r)
    for w in warns:
        print('알림:', w)
    for e in errors:
        print('오류:', e)
    print(f'쌍둥이섬: 오류 {len(errors)} · 알림 {len(warns)} · 소동 {len(I.FIGHTS)} + 섬지기 · 고치는 함수 {len({f for _, f, _ in K.FIXES})} · 조각 {sum(len(o) for _, _, o in K.FIXES)}')
    sys.exit(1 if errors else 0)
