import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SUP = os.path.join(HERE, '..', '..')
OUT = os.path.join(SUP, 'gen_60', 'out', 'boss3')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(SUP, 'gen_400', 'world'))
sys.path.insert(0, os.path.join(SUP, 'gen_500', 'world'))
sys.path.insert(0, os.path.join(SUP, 'gen_60', 'world'))
import data as P
import sqlkit as K
from sqlkit import fix, J, T

errors = []
warns = []
report = []


def load_pairs():
    import data_world as D4
    import data_land as L5
    import data_60 as L6
    safe = {r['id'] for r in D4.REGIONS if r.get('safe')} | {r['id'] for r in L5.REGIONS if r.get('safe')} | {r['id'] for r in L6.REGIONS if r.get('safe')}
    pairs = {}
    for src in (D4.MIRROR, L5.TWIN, L6.TWIN):
        for h, m in src.items():
            if h in safe:
                continue
            if h in pairs and pairs[h] != m:
                errors.append(f'짝 겹침: {h} → {pairs[h]} / {m}')
            pairs[h] = m
    back = {}
    for h, m in pairs.items():
        back.setdefault(m, []).append(h)
    for m, hs in back.items():
        if len(hs) > 1:
            warns.append(f'본토 {m}에 건넛누리 짝이 여럿: {hs} (반대 땅으로 갈 때 첫 짝만 씀)')
    return pairs


PAIRS = load_pairs()
report.append(f'짝 지역 {len(PAIRS)}곳 (안전지대 뺌, 영역 no_shadow는 일정 고를 때 SQL이 뺌)')


def rules():
    r = dict(P.PASU)
    r['pairs'] = PAIRS
    r['notice'] = P.NOTICE
    return r


def check_rules():
    mk = P.PASU['mk2']
    for ph, w in mk['ward']['phases'].items():
        if set(w['pat']) - set('SOH'):
            errors.append(f'세움과 거둠 꼴 {ph}에 모르는 칸: {w["pat"]}')
        eff = sum({'S': mk['ward']['shut_mul'], 'O': w['open_mul'], 'H': mk['ward']['half_mul']}[c] for c in w['pat']) / len(w['pat'])
        report.append(f'세움과 거둠 {ph}단계 {w["pat"]}: 늘 공격할 때 평균 효율 {eff:.2f}')
    if mk['miss']['regrow'] or mk['miss']['regrow_none']:
        errors.append('파수꾼은 되살아남이 0이어야 함(0-5)')
    if mk['layer']['cap'] * mk['layer']['pct'] > 30:
        errors.append('결 겹 상한이 −30%를 넘음')
    for k in ('bell', 'echo'):
        if mk[k]['every'] == mk['one']['swing'] or mk[k]['off'] >= mk[k]['every']:
            errors.append(f'수법 {k} 시계 값 이상')
    if P.PASU['from'] != '12:00' or P.PASU['to'] != '23:00':
        errors.append('세 보스 시간대는 12~23시(결정)')
    if P.ROTATION['order'][-1] != P.KEY:
        errors.append('차례 끝이 파수꾼이 아님')
    for t in P.TITLES:
        if t['rule']['raid'] not in ('pasu_win', 'pasu_o', 'pasu_b', 'pasu_clean', 'pasu_zero', 'three'):
            errors.append(f'칭호 규칙 셈 없음: {t["key"]}')
    tk = {t['key'] for t in P.TITLES}
    for c in P.COSMETICS:
        if c['title'] not in tk:
            errors.append(f'꾸미기가 없는 칭호를 봄: {c["key"]}')
    for it in P.ITEMS:
        if it['cat'] in ('hat', 'shoes') and not it.get('traits'):
            warns.append(f'{it["id"]} 장비 수치 비어 있음(11단계 장신구 표가 정해지면 채움 — README 정할 것)')
    for line in P.NOTICE.values():
        for tag in ('{boss}',):
            if tag not in line:
                errors.append(f'알림 문구에 {tag} 없음: {line[:20]}')


check_rules()

ACT = 'world_raid_action'
COMMON_FIX = [
    fix('common', ACT, [
        ("if act not in ('attack', 'guard', 'item', 'coop') then raise exception '알 수 없는 행동입니다.'; end if;",
         "if act not in ('attack', 'guard', 'item', 'coop', 'bell', 'high', 'side', 'echo') then raise exception '알 수 없는 행동입니다.'; end if;"),
        ("  if rd.status <> 'fight' then raise exception '지금은 싸울 수 없습니다.'; end if;\n",
         "  if rd.status <> 'fight' then raise exception '지금은 싸울 수 없습니다.'; end if;\n"
         "  if act in ('bell', 'high', 'side', 'echo') then perform public.world_raid_special(p_raid, uid, act, p_skill); act := case when act = 'echo' then 'attack' else 'guard' end; end if;\n"),
        ("elsif bnow >= (rfx ->> 'beat_at')::numeric + 2 then", "elsif bnow >= (rfx ->> 'beat_at')::numeric + coalesce((rfx ->> 'beat_s')::numeric, 2) then"),
        ("  if rd.kind = 'world' and rd.boss_key = 'neol' then\n    rfx := public.world_neol_beat(p_raid, rfx, tick, bt, bnow, ph_mul, rd.phase);",
         "  if rd.kind = 'world' and (rd.boss_key in ('neol', 'pasu') or rd.boss_key like 'isle\\_%') then\n"
         "    rfx := case when rd.boss_key = 'neol' then public.world_neol_beat(p_raid, rfx, tick, bt, bnow, ph_mul, rd.phase)\n"
         "                when rd.boss_key = 'pasu' then public.world_pasu_beat(p_raid, rfx, tick, bt, bnow, ph_mul, rd.phase)\n"
         "                else public.world_isle_beat(p_raid, rfx, tick, bt, bnow, ph_mul, rd.phase) end;"),
        ("    mul := mul * psolo;\n", "    mul := mul * psolo;\n    if rd.boss_key = 'pasu' or rd.boss_key like 'isle\\_%' then mul := mul * coalesce((rfx ->> 'pm')::numeric, 1); end if;\n"),
        ("  if rd.boss_key = 'neol' then perform public.world_neol_after(p_raid, uid, act, mb.heal > nl0); end if;\n",
         "  if rd.boss_key = 'neol' then perform public.world_neol_after(p_raid, uid, act, mb.heal > nl0); end if;\n"
         "  if rd.boss_key = 'pasu' or rd.boss_key like 'isle\\_%' then\n"
         "    update public.world_raid_members set fx = fx || jsonb_build_object('pa', jsonb_build_object('a', act, 't', round(extract(epoch from now())::numeric, 2))) where raid_id = p_raid and owner_id = uid;\n"
         "    if rd.boss_key = 'pasu' and act = 'attack' and rfx ->> 'ps' = 'O' then perform public.world_neol_cnt(p_raid, uid, 'o'); end if;\n"
         "  end if;\n"),
    ]),
    fix('common', 'world_raid_settle', [
        ("nl := rd.kind = 'world' and rd.boss_key = 'neol';", "nl := rd.kind = 'world' and (rd.boss_key in ('neol', 'pasu') or rd.boss_key like 'isle\\_%');"),
        ("least((sr ->> 'gil_cap')::numeric, 300 * stay + 1700 * share)",
         "least((sr ->> 'gil_cap')::numeric, coalesce((sr ->> 'gil_stay')::numeric, 300) * stay + coalesce((sr ->> 'gil_share')::numeric, 1700) * share)"),
        ("xp := round(public.world_xp_need(m.clv) * least(0.35, 0.10 * stay + 0.6 * share));\n        items := jsonb_build_object(nd ->> 'item'",
         "xp := round(public.world_xp_need(m.clv) * least(coalesce((sr ->> 'xp_cap')::numeric, 0.35), 0.10 * stay + 0.6 * share));\n        items := jsonb_build_object(nd ->> 'item'"),
        ("case when nl then rd.boss_name || case when p_won then ' 흩어 보냄' else ' 놓침' end",
         "case when nl then rd.boss_name || case when p_won then coalesce(sr ->> 'won_word', ' 흩어 보냄') else coalesce(sr ->> 'lost_word', ' 놓침') end"),
        ("  if nl then\n    nxt := public.world_raid_schedule_next();",
         "  if rd.boss_key like 'isle\\_%' then\n    perform public.world_isle_after(p_raid, p_won);\n  elsif rd.boss_key = 'pasu' then\n    perform public.world_pasu_after(p_raid, p_won);\n  elsif nl then\n    nxt := public.world_raid_schedule_next();"),
        ("nxt + make_interval(hours => (sr ->> 'gap_h')::int) + interval '3 hours'", "public.world_raid_lock_until('neol', nxt)"),
        ("on conflict (region_id) do update set raid_id = excluded.raid_id, until = excluded.until, kind = excluded.kind;",
         "on conflict (region_id, kind) do update set raid_id = excluded.raid_id, until = excluded.until;"),
        ("nxt + interval '3 hours'\n        + case when (select r.boss_key from public.world_raids r where r.kind = 'world' and r.status = 'announced' order by r.created_at desc limit 1) = 'neol'\n"
         "               then make_interval(hours => (public.world_neol_rules() ->> 'gap_h')::int) else interval '0' end)\n"
         "      on conflict (region_id) do update set raid_id = excluded.raid_id, until = excluded.until;",
         "public.world_raid_lock_until('shadow', nxt))\n      on conflict (region_id, kind) do update set raid_id = excluded.raid_id, until = excluded.until;"),
    ]),
    fix('common', 'world_raid_begin_fight', [
        ("  if n = 0 and rd.kind = 'final' then",
         "  if rd.boss_key like 'isle\\_%' and n < coalesce((public.world_raid_boss_rules(p_raid) ->> 'min_n')::int, 1) then\n"
         "    update public.world_raids set status = 'failed', ended_at = now(), fx = fx || '{\"slept\": true}'::jsonb, updated_at = now() where raid_id = p_raid;\n"
         "    perform public.world_raid_say(p_raid, 'phase', rd.boss_name || '이(가) 모인 사람이 모자라 다시 깊이 잠들었습니다.');\n"
         "    return;\n  end if;\n  if n = 0 and rd.kind = 'final' then"),
        ("ends_at = now() + case when kind = 'world' then interval '2 hours' else interval '20 minutes' end",
         "ends_at = now() + case when kind = 'world' then coalesce(make_interval(mins => (public.world_raid_boss_rules(p_raid) ->> 'limit_min')::int), interval '2 hours') else interval '20 minutes' end"),
        ("  if rd.kind = 'world' then\n    if rd.boss_key = 'neol' then", "  if rd.kind = 'world' and rd.boss_key not like 'isle\\_%' then\n    if rd.boss_key in ('neol', 'pasu') then"),
        ("perform public.world_raid_chat_k('neol', '「' || rd.boss_name || '」 흩어 보내기가 시작되었습니다(참가 '",
         "perform public.world_raid_chat_k(rd.boss_key, '「' || rd.boss_name || '」 ' || coalesce(public.world_raid_boss_rules(p_raid) ->> 'begin_word', '흩어 보내기') || '가 시작되었습니다(참가 '"),
        ("현장의 너울 띠에서 진행을 볼 수 있습니다.');",
         "현장의 ' || coalesce(public.world_raid_boss_rules(p_raid) ->> 'short', '너울') || ' 띠에서 진행을 볼 수 있습니다.');"),
    ]),
    fix('common', 'world_raid_brief', [
        ("select * into rd from public.world_raids where kind = 'world' and status in ('announced', 'signup', 'fight') order by created_at desc limit 1;",
         "select * into rd from public.world_raids where kind = 'world' and boss_key not like 'isle\\_%' and status in ('announced', 'signup', 'fight') order by created_at desc limit 1;"),
    ]),
    fix('common', 'world_sys_chat_names', [('"너울 소식",', '"너울 소식","파수꾼 소식","섬 소식",')]),
]

PASU_FIX = [
    fix('pasu', 'world_raid_snapshot_core', [
        ("'neol', case when rd.boss_key = 'neol' and rd.status = 'fight' then public.world_neol_view(rd.raid_id) end,",
         "'neol', case when rd.boss_key = 'neol' and rd.status = 'fight' then public.world_neol_view(rd.raid_id) end, 'pasu', case when rd.boss_key = 'pasu' and rd.status = 'fight' then public.world_pasu_view(rd.raid_id) end,"),
    ]),
    fix('pasu', 'world_raid_tick', [
        ("declare rd public.world_raids%rowtype; reg text; names text; hm text; nl boolean;", "declare rd public.world_raids%rowtype; reg text; names text; hm text; nl boolean; pn jsonb;"),
        ("    nl := rd.boss_key = 'neol';\n",
         "    nl := rd.boss_key = 'neol';\n"
         "    if rd.boss_key = 'pasu' then\n"
         "      pn := public.world_pasu_rules() -> 'notice';\n"
         "      if rd.spawn_at <= now() then\n"
         "        update public.world_raids set status = 'signup', signup_until = now() + interval '30 minutes', notices = notices || '{spawn}', updated_at = now() where raid_id = rd.raid_id;\n"
         "        perform public.world_raid_say(rd.raid_id, 'phase', replace(replace(pn ->> 'spawn', '{boss}', rd.boss_name), '{reg}', reg));\n"
         "        perform public.world_raid_broadcast(rd.raid_id, rd.boss_name || ' 출현', replace(replace(pn ->> 'spawn', '{boss}', rd.boss_name), '{reg}', reg));\n"
         "      elsif rd.spawn_at - interval '3 hours' <= now() and not ('3h' = any (rd.notices)) then\n"
         "        update public.world_raids set notices = notices || '{3h,6h,12h,24h}' where raid_id = rd.raid_id;\n"
         "        perform public.world_raid_broadcast(rd.raid_id, '파수꾼 · 세 시간 전', replace(replace(replace(pn ->> 'h3', '{boss}', rd.boss_name), '{reg}', reg), '{hm}', hm));\n"
         "      elsif rd.spawn_at - interval '6 hours' <= now() and not ('6h' = any (rd.notices)) then\n"
         "        update public.world_raids set notices = notices || '{6h,12h,24h}' where raid_id = rd.raid_id;\n"
         "        perform public.world_raid_broadcast(rd.raid_id, '파수꾼 · 여섯 시간 전', replace(replace(replace(pn ->> 'h6', '{boss}', rd.boss_name), '{reg}', reg), '{hm}', hm));\n"
         "      elsif rd.spawn_at - interval '12 hours' <= now() and not ('12h' = any (rd.notices)) then\n"
         "        update public.world_raids set notices = notices || '{12h,24h}' where raid_id = rd.raid_id;\n"
         "        perform public.world_raid_broadcast(rd.raid_id, '파수꾼 · 깨는 곳 확정', replace(replace(replace(pn ->> 'h12', '{boss}', rd.boss_name), '{reg}', reg), '{hm}', hm));\n"
         "      elsif not ('24h' = any (rd.notices)) then\n"
         "        select string_agg(x.region_name, ', ') into names from unnest(rd.candidates) c join public.world_map_regions x on x.region_id = c;\n"
         "        update public.world_raids set notices = notices || '{24h}' where raid_id = rd.raid_id;\n"
         "        perform public.world_raid_broadcast(rd.raid_id, '옛 결계 술이 뒤척입니다', replace(replace(pn ->> 'h24', '{boss}', rd.boss_name), '{names}', names));\n"
         "      end if;\n"
         "      continue;\n"
         "    end if;\n"),
        ("case when rd.boss_key = 'neol' then '이(가) 다른 곳으로 흘러갔습니다.'",
         "case when rd.boss_key = 'pasu' then '이(가) 잠들지 못한 채 다른 곳으로 떠났습니다.' when rd.boss_key like 'isle\\_%' then '이(가) 물러갔습니다.' when rd.boss_key = 'neol' then '이(가) 다른 곳으로 흘러갔습니다.'"),
    ]),
    fix('pasu', 'world_raid_rule_count', [
        ("  end if;\n  return coalesce(v, 0);",
         "  elsif rk in ('pasu_win', 'pasu_zero', 'pasu_clean') then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id\n"
         "    where m.owner_id = p_owner and r.boss_key = 'pasu' and r.status = 'won' and m.acts > 0 and coalesce((m.reward ->> 'share')::numeric, 0) >= 1\n"
         "      and (rk <> 'pasu_zero' or coalesce((r.fx ->> 'lymax')::int, 0) = 0) and (rk <> 'pasu_clean' or coalesce((m.reward -> 'nc' ->> 'h')::int, 0) = 0));\n"
         "  elsif rk in ('pasu_o', 'pasu_b') then v := (select sum(coalesce((m.reward -> 'nc' ->> substr(rk, 6))::int, 0)) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id\n"
         "    where m.owner_id = p_owner and r.boss_key = 'pasu');\n"
         "  elsif rk = 'three' then v := (select least(count(*) filter (where r.boss_key = 'shadow'), count(*) filter (where r.boss_key = 'neol'), count(*) filter (where r.boss_key = 'pasu'))\n"
         "    from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'world' and r.status = 'won' and m.acts > 0);\n"
         "  end if;\n  return coalesce(v, 0);"),
    ]),
    fix('pasu', 'world_housing_raid_trg', [
        ("if new.boss_key = 'neol' then perform public.world_housing_grant_once(m.owner_id, 'raid_neol_first', new.boss_name || ' 첫 흩어 보냄'); end if;",
         "if new.boss_key = 'neol' then perform public.world_housing_grant_once(m.owner_id, 'raid_neol_first', new.boss_name || ' 첫 흩어 보냄'); end if;\n"
         "      if new.boss_key = 'pasu' then perform public.world_housing_grant_once(m.owner_id, 'raid_pasu_first', new.boss_name || ' 첫 재움'); end if;\n"
         "      if new.boss_key like 'isle\\_%' then continue; end if;"),
    ]),
]


def rd(name):
    return open(os.path.join(HERE, 'sql', name), encoding='utf-8').read()


def rewards():
    out = [K.items_sql(P.ITEMS)]
    out.append(f"""insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool_tier, required_location, description, minimum_level, recipe_difficulty, quality_bonus, required_skill_rank, craft_field)
select x.recipe_id, x.recipe_name, x.output_item, 1, x.ingredients, 1, (select region_name from public.world_map_regions where region_id = {T(P.GEAR_RECIPE['place'])}), x.description, 60, 10, 0, 1, x.craft_field
  from jsonb_to_recordset({J([dict(recipe_id='r_' + i, recipe_name=n, output_item=i, ingredients=P.GEAR_RECIPE['mats'], description=d, craft_field=f)
    for i, n, d, f in [('raid3_hat', '파수꾼 결 관 엮기', '파수꾼 부스러기를 굳은 물빛 조각에 꿰어 결 관을 엮는다.', 'weaving'),
                       ('raid3_shoes', '파수꾼 종 짚신 삼기', '옛 종걸이 끈과 파수꾼 부스러기로 종 짚신을 삼는다.', 'leatherwork')]])}) as x(recipe_id text, recipe_name text, output_item text, ingredients jsonb, description text, craft_field text)
on conflict (recipe_id) do update set recipe_name = excluded.recipe_name, output_item = excluded.output_item, ingredients = excluded.ingredients, required_location = excluded.required_location,
  description = excluded.description, minimum_level = excluded.minimum_level, recipe_difficulty = excluded.recipe_difficulty, craft_field = excluded.craft_field;""")
    hq = [i['id'] for i in P.ITEMS if i['cat'] in K.GEAR_CATS]
    out.append(f"""insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, required_job, required_faction, minimum_level,
  rarity, acquisition_difficulty, drop_rate_modifier, equipment_traits, crafting_specialization, tradeable, reference_price, stack_size, base_item_id, quality_grade, use_fx)
select i.item_id || '_hq', i.item_name || ' (우수)', i.category, i.tier, i.description || ' ' || public.world_item_hq_note(i.item_id, i.category), i.stackable,
  i.required_stats, i.required_job, i.required_faction, i.minimum_level, i.rarity, i.acquisition_difficulty, i.drop_rate_modifier, public.world_item_hq_traits(i.equipment_traits),
  i.crafting_specialization, i.tradeable, ceil(coalesce(i.reference_price, 0) * 1.3), i.stack_size, i.item_id, 1, i.use_fx
  from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text({J(hq)}))
on conflict (item_id) do nothing;""")
    out.append(K.furn_sources_sql(P.FURNITURE))
    out.append(K.titles_sql(P.TITLES, '토벌', 421))
    out.append(K.cosmetics_sql(P.COSMETICS, P.TITLES, '토벌', 1795))
    return '\n\n'.join(out)


def build():
    parts = {
        'a_rules.sql': K.rules_fn('world_pasu_rules', rules()) + '\n\n' + K.rules_fn('world_raid_rotation_rules', P.ROTATION),
        'b_common.sql': rd('a_common.sql').replace('@@LOCK_KINDS@@', "array[" + ', '.join(T(k) for k in P.LOCK_KINDS) + "]") + '\n\n' + '\n\n'.join(COMMON_FIX),
        'c_pasu.sql': rd('b_pasu.sql') + '\n\n' + rd('c_schedule.sql') + '\n\n' + rd('d_lock.sql') + '\n\n' + '\n\n'.join(PASU_FIX),
        'd_rewards.sql': rewards(),
    }
    return parts


def names():
    items = [(i['id'], i['name']) for i in P.ITEMS] + [(f['id'], f['name']) for f in P.FURNITURE]
    extra = [P.PASU['name']] + [t['name'] for t in P.TITLES]
    return items, extra


def local_names():
    ref = json.load(open(os.path.join(SUP, 'gen_500', 'world', 'ref', 'existing_names.json'), encoding='utf-8'))
    items, extra = names()
    for i, n in items:
        if i in ref['item_ids']:
            errors.append(f'물품 id 겹침(5.0 사전): {i}')
        if n in ref['items']:
            errors.append(f'물품 이름 겹침(5.0 사전): {n}')
    for n in extra:
        if n in ref['items'] or n in ref['monsters'] or n in ref['regions']:
            errors.append(f'이름 겹침(5.0 사전): {n}')
    import data_60 as L6
    six = {it[1] for it in L6.ITEMS} | {m[1] for ms in L6.MONSTERS.values() for m in ms} | {it[0] for it in L6.ITEMS}
    for n in [n for _, n in items] + [i for i, _ in items] + extra:
        if n in six:
            errors.append(f'6.0 땅 표와 겹침: {n}')


local_names()
parts = build()
for name, sql in parts.items():
    if '--' in sql.replace("'--'", ''):
        errors.append(f'{name}: 주석처럼 보이는 -- 가 있음')

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for name, sql in parts.items():
        open(os.path.join(OUT, name), 'w', encoding='utf-8').write(sql + '\n')
    open(os.path.join(OUT, 'check_fragments.sql'), 'w', encoding='utf-8').write(K.frag_check_sql())
    it, ex = names()
    open(os.path.join(OUT, 'check_names.sql'), 'w', encoding='utf-8').write(K.name_check_sql(it, [], [], ex))
    for r in report:
        print(r)
    for w in warns:
        print('알림:', w)
    for e in errors:
        print('오류:', e)
    print(f'보스 셋째: 오류 {len(errors)} · 알림 {len(warns)} · 고치는 함수 {len({f for _, f, _ in K.FIXES})} · 조각 {sum(len(o) for _, _, o in K.FIXES)}')
    sys.exit(1 if errors else 0)
