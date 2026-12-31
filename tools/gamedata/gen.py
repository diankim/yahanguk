#!/usr/bin/env python3
"""화면·도움말이 쓰는 수치를 서버 DB에서 읽어 assets/js/gamedata.js로 쓴다.

손으로 옮겨 적던 수(동무 수·직업 기본 능력치·협동 기술·세력 가입 장소 등)가
새 콘텐츠를 넣을 때마다 어긋나지 않게, 이 파일 하나로 다시 만든다.

    python3 tools/gamedata/gen.py                       # 로컬 복제 DB(기본값)
    python3 tools/gamedata/gen.py --dsn "postgresql://…"  # 다른 DB(읽기 전용 SELECT만 한다)

psql이 PATH에 있어야 한다. 기본 접속은 로컬 복제 DB
(host /var/tmp/yhpg, port 5433, user postgres, db yh_play)이고,
YH_GAMEDATA_DSN 환경 변수로도 바꿀 수 있다. SELECT만 하므로 운영 DB에도 안전하지만
복제 DB에서 돌리는 것을 기본으로 한다.
"""
import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets' / 'js' / 'gamedata.js'
JOB_KEYS = ['artificer', 'scout', 'exorcist', 'medic', 'sealmaster', 'analyst', 'tamer', 'bloodknight', 'spearman', 'formation']
FACTION_KEYS = ['night_office', 'red_moon_cult', 'black_lotus', 'north_league',
                'river_alliance', 'southern_remnant', 'mandate_court']
HOSTILE_AT = -40  # world_faction_stance: base −40 이하 = 적대


def q(dsn, sql):
    """SQL 하나를 돌려 JSON 한 값으로 받는다."""
    cmd = ['psql', '-X', '-At', '-v', 'ON_ERROR_STOP=1']
    cmd += [dsn] if dsn.startswith('postgres') else dsn.split()
    cmd += ['-c', 'set transaction read only; ' + sql]
    out = subprocess.run(cmd, capture_output=True, text=True)
    if out.returncode:
        sys.exit(f'psql 실패: {out.stderr.strip()}\n{sql}')
    lines = [l for l in out.stdout.splitlines() if l.strip() and l.strip() != 'SET']
    return json.loads(lines[-1])


def jarr(keys):
    return 'array[' + ','.join(f"'{k}'" for k in keys) + ']'


def build(dsn):
    d = {}
    # 꼬마 동무: 등급별 종 수
    g = q(dsn, "select json_object_agg(grade, n) from (select grade, count(*) n from world_pet_species group by 1) x")
    d['pets'] = {'total': sum(g.values()), 'grades': {int(k): v for k, v in sorted(g.items())}}
    d['kinds'] = q(dsn, "select json_object_agg(kind_key, kind_name order by sort) from world_monster_kinds")
    d['kindJobs'] = q(dsn, "select json_object_agg(kind_key, job_keys order by sort) from world_monster_kinds")
    d['kindMul'] = q(dsn, "select json_object_agg(kind_key, json_build_array(melee, ranged, magic) order by sort) from world_monster_kinds")
    d['petPartner'] = q(dsn, "select world_pet_partner_rules()")
    # 직업: 기본 능력치(world_job_base) · 혼자 도전 보정(world_solo_aid)
    d['jobBase'] = q(dsn, f"select json_object_agg(j, world_job_base(j)) from unnest({jarr(JOB_KEYS)}) j")
    d['soloAid'] = q(dsn, f"select json_object_agg(j, world_solo_aid(j)) from unnest({jarr(JOB_KEYS)}) j")
    # 협동 기술(world_coop_skills)
    d['coop'] = q(dsn, """select json_agg(json_build_object('id', skill_id, 'job', job_key, 'rank', unlock_rank,
        'name', skill_name, 'desc', description, 'target', target, 'cost', cost, 'cd', cooldown_s)
        order by job_key, unlock_rank, sort) from world_coop_skills""")
    # 파티 원정 규칙 수치(world_pexp_rules: 함께 물러나는 체력·동료 한 명마다 위협·함께 다녀온 덤)
    d['partyExp'] = q(dsn, "select world_pexp_rules()")
    d['agile'] = q(dsn, "select world_agile_rules()")
    d['questXp'] = q(dsn, "select world_quest_xp_rules()")
    d['skillXp'] = q(dsn, "select world_skill_xp_rules()")
    d['factionSpread'] = q(dsn, "select world_faction_spread_rules()")
    d['care'] = q(dsn, "select world_care_rules()")
    d['merit'] = q(dsn, "select world_merit_rules() || jsonb_build_object('names', (select jsonb_object_agg(item_id, item_name) from world_item_catalog where item_id in (select jsonb_array_elements(world_merit_rules() -> 'rare' -> 'pool') ->> 'id')))")
    d['factionPerk'] = q(dsn, "select world_faction_perk_rules()")
    d['battleItems'] = q(dsn, "select world_battle_item_rules()")
    d['itemNames'] = q(dsn, """select coalesce(json_object_agg(i.item_id, i.item_name order by i.item_id), '{}') from world_item_catalog i where i.item_id in (
      select jsonb_array_elements_text(world_battle_item_rules() -> 'gw' -> 'items') union select jsonb_array_elements_text(world_battle_item_rules() -> 'tourney' -> 'items')
      union select jsonb_object_keys(b -> 'items') from jsonb_array_elements(world_pet_slot_rules() -> 'buy') b)""")
    d['busy'] = q(dsn, "select world_busy_rules()")
    d['gwiryeong'] = q(dsn, "select world_gwiryeong_rules()")
    d['contrib'] = q(dsn, "select world_contrib_rules()")
    d['shadow'] = q(dsn, "select world_shadow_rules()")
    d['neol'] = q(dsn, "select world_neol_rules()")
    d['raidMap'] = q(dsn, "select world_raid_map_rules()")
    d['coopRules'] = q(dsn, "select world_coop_rules()")
    d['expXp'] = q(dsn, "select world_expedition_xp_rules()")
    d['exg'] = q(dsn, "select world_exg_rules()")
    d['idle'] = q(dsn, "select world_idle_rules()")
    d['jobChange'] = q(dsn, "select world_job_change_rules()")
    d['spear'] = q(dsn, "select world_spear_rules()")
    d['presence'] = q(dsn, "select world_presence_rules()")
    d['jobSkillCost'] = q(dsn, f"select json_object_agg(j, world_job_skill_cost(j)) from unnest({jarr(JOB_KEYS)}) j")
    d['gearSet'] = q(dsn, "select world_gear_set_rules()")
    d['gearPocket'] = q(dsn, "select world_gear_pocket_rules()")
    d['weaponRules'] = q(dsn, "select world_weapon_rules()")
    d['weaponRank'] = q(dsn, "select world_weapon_rank_rules()")
    d['armor'] = q(dsn, "select world_armor_rules()")
    d['rescue'] = q(dsn, "select world_rescue_rules()")
    d['ride'] = q(dsn, "select world_ride_rules()")
    d['tokens'] = q(dsn, "select world_token_rules()")
    d['statusActs'] = q(dsn, "select jsonb_object_agg(status_key, triggers order by status_key) from world_status_catalog where effects ?| array['health_per_action','mental_per_action']")
    d['sparWatch'] = q(dsn, "select world_spar_watch_rules()")
    d['travel'] = q(dsn, "select world_travel_rules()")
    d['survival'] = q(dsn, "select world_survival_rules()")
    d['rate'] = q(dsn, "select world_rate_rules()")
    d['dice'] = q(dsn, "select world_dice_rules()")
    d['accMove'] = q(dsn, "select world_avatar_acc_rules()")
    d['weakSafe'] = q(dsn, "select world_weak_safe_rules()")
    d['weakSafeNames'] = q(dsn, "select jsonb_agg(g.region_name order by w.o) from jsonb_array_elements_text(world_weak_safe_rules()) with ordinality w(id, o) join world_map_regions g on g.region_id = w.id")
    d['petSlot'] = q(dsn, "select world_pet_slot_rules()")
    d['masil'] = q(dsn, "select world_masil_rules()")
    d['fishRules'] = q(dsn, "select world_fish_rules()")
    d['wedding'] = q(dsn, "select world_wedding_rules()")
    d['tourney'] = q(dsn, "select world_tourney_rules()")
    d['snowfest'] = q(dsn, "select world_snowfest_rules()")
    d['feast'] = q(dsn, "select world_feast_rules() || jsonb_build_object('feasts', (select jsonb_agg(f || jsonb_build_object('place', g.region_name) order by (f ->> 'dow')::int) from jsonb_array_elements(world_feast_rules() -> 'feasts') f join world_map_regions g on g.region_id = f ->> 'region'))")
    d['lantern'] = q(dsn, """select (r - 'titles' - 'list' - 'hanger') || jsonb_build_object('ports', world_lantern_ports(),
        'hanger', (r -> 'hanger') || jsonb_build_object('name', (select item_name from world_item_catalog where item_id = r -> 'hanger' ->> 'item')),
        'titles', (select jsonb_agg(jsonb_build_object('key', t ->> 'key', 'name', t ->> 'name', 'by', t ->> 'by', 'n', (t ->> 'n')::int, 'grade', (t ->> 'grade')::int) order by o) from jsonb_array_elements(r -> 'titles') with ordinality z(t, o) where not (t ->> 'hidden')::boolean),
        'hidden', (select count(*) from jsonb_array_elements(r -> 'titles') t where (t ->> 'hidden')::boolean))
        from (select world_lantern_rules() r) x""")
    d['harborFeast'] = q(dsn, "select world_harbor_feast_rules() || jsonb_build_object('ports', (select jsonb_agg(jsonb_build_object('port', p.port_id, 'r', p.region_id, 'name', p.port_name) order by p.port_name) from world_hfeast_ports() p), 'cap', (world_status_rules() ->> 'cap')::int)")
    d['realmBond'] = q(dsn, "select world_realm_bond_rules()")
    d['level'] = q(dsn, "select world_level_rules()")
    d['mentor'] = q(dsn, """select world_mentor_rules() || jsonb_build_object('gift_names', (select jsonb_object_agg(i.item_id, i.item_name) from world_item_catalog i
        where i.item_id in (select jsonb_object_keys(p -> 'items') from jsonb_array_elements(world_mentor_rules() -> 'gift' -> 'packs') p)))""")
    d['questReplay'] = q(dsn, "select world_quest_replay_rules()")
    d['focus'] = q(dsn, "select world_gather_focus_rules()")
    d['questCap'] = q(dsn, "select world_quest_cap_rules()")
    d['xpLead'] = q(dsn, "select world_xp_lead_rules()")
    d['domains'] = q(dsn, "select jsonb_object_agg(k, jsonb_build_object('name', v ->> 'name', 'fx', v -> 'fx', 'pin', coalesce((v ->> 'pin')::boolean, false), 'realm', coalesce(v ->> 'realm', 'main'), 'gap', (v ->> 'gap')::int, 'color', v ->> 'color', 'mirror_x', (v ->> 'mirror_x')::int, 'twins', v -> 'twins', 'sea', v -> 'sea', 'mon_cap', (v ->> 'mon_cap')::int, 'mon_caps', v -> 'mon_caps')) from jsonb_each(world_domain_rules()) e(k, v)")
    d['toolRank'] = q(dsn, "select world_tool_rank_rules()")
    d['names'] = q(dsn, "select world_name_rules()")
    d['boss'] = q(dsn, "select world_boss_rules()")
    d['bot'] = q(dsn, "select world_bot_rules()")
    d['ultimate'] = q(dsn, "select world_ultimate_rules() || jsonb_build_object('boards', (select jsonb_object_agg(k, v || jsonb_build_object('place', (select r.region_name from world_map_regions r where r.region_id = v ->> 'region'))) from jsonb_each(world_ultimate_rules() -> 'boards') e(k, v)))")
    d['bijang'] = q(dsn, "select world_bijang_rules()")
    d['well'] = q(dsn, "select world_well_rules()")
    d['hold'] = q(dsn, "select world_hold_rules()")
    d['jobSkills'] = q(dsn, "select jsonb_object_agg(k, jsonb_build_object('name', v ->> 'name', 'desc', v ->> 'desc')) from jsonb_each(world_job_skill_rules()) e(k, v)")
    # 대세력: 가입 받는 곳·세력 안전지대·관계 기준값
    d['factionJoin'] = q(dsn, f"select json_object_agg(f, world_faction_join_regions(f)) from unnest({jarr(FACTION_KEYS)}) f")
    d['factionHome'] = q(dsn, f"select json_object_agg(f, world_faction_home(f)) from unnest({jarr(FACTION_KEYS)}) f")
    rel = q(dsn, "select json_agg(json_build_array(faction_a, faction_b, base) order by faction_a, faction_b) from world_faction_relations")
    d['factionRel'] = [[a, b, float(v)] for a, b, v in rel]
    hostile = {f: [] for f in FACTION_KEYS}
    for a, b, v in d['factionRel']:
        if v <= HOSTILE_AT:
            hostile.setdefault(a, []).append(b)
            hostile.setdefault(b, []).append(a)
    d['factionHostile'] = {f: sorted(set(v), key=FACTION_KEYS.index) for f, v in hostile.items()}
    ids = sorted({r for v in list(d['factionJoin'].values()) + list(d['factionHome'].values()) for r in v})
    d['regionNames'] = q(dsn, f"select json_object_agg(region_id, region_name order by region_id) from world_map_regions where region_id = any({jarr(ids)})")
    # 가방·창고 칸
    bag = q(dsn, "select to_json(column_default) from information_schema.columns where table_schema = 'public' and table_name = 'world_characters' and column_name = 'bag_capacity'")
    d['bag'] = {'base': int(re.match(r'\d+', bag).group(0))}
    d['market'] = q(dsn, "select public.world_market_rules()")
    sr = q(dsn, "select public.world_storage_rules()")
    late = q(dsn, "select count(*) from world_story_chapters where seq between 6 and 10")
    reg_n = q(dsn, "select count(*) from world_quests where quest_id like 'rg\\_%\\_5'")
    arc_n = sum(int(v) for v in sr['arcs'].values())
    st_max = (sr['base'] + sr['step'] * len(sr['prices']) + sr['story'] * late + arc_n + sr['faction']['cells'] * len(sr['faction']['steps'])
              + sr['survey']['cells'] * sr['survey']['max'] + sr['jobs']['cells'] * sr['jobs']['max'] + sr['regular']['cells'] * reg_n)
    st_max = min(st_max, sr.get('max', st_max))
    d['storage'] = {'base': sr['base'], 'max': st_max, 'step': sr['step'], 'prices': sr['prices'], 'arc': len(sr['arcs']), 'arc_n': arc_n,
                    'story': sr['story'], 'faction': sr['faction'], 'survey': sr['survey'], 'jobs': sr['jobs'], 'regular': dict(sr['regular'], n=reg_n)}
    # 칭호 수
    t = q(dsn, """select json_build_object('total', count(*), 'public', count(*) filter (where not hidden),
        'skill', count(*) filter (where title_key ~ '^(ct|gt)_'),
        'cat', (select json_object_agg(category, n) from (select category, count(*) n from world_title_catalog
                 where active and category is not null group by 1) c)) from world_title_catalog where active""")
    d['titles'] = t
    # 낚시: 어종·낚시터
    d['fish'] = q(dsn, """select json_build_object('species', (select count(*) from world_fish_species where active), 'grounds', (select count(*) from world_fish_grounds), 'named', (select count(*) from world_fish_species where active and named),
      'hab', (select json_object_agg(h, l) from (select g.habitat h, json_agg(r.region_name order by r.min_level, r.region_name) l from world_fish_grounds g join world_map_regions r on r.region_id = g.region_id group by g.habitat) x),
      'only', (select coalesce(json_agg(json_build_object('name', s.fish_name, 'at', (select json_agg(r.region_name order by r.min_level) from unnest(s.grounds) gid join world_map_regions r on r.region_id = gid)) order by s.sort), '[]') from world_fish_species s where s.active and not s.named and coalesce(array_length(s.grounds, 1), 0) > 0),
      'named_list', (select json_agg(json_build_object('ground', g.ground_name, 'region', r.region_name, 'terr', r.territory_id, 'lv', n.min_level, 'baits', (select count(*) from world_fish_species b where b.active and n.fish_id = any (b.bait_for))) order by n.min_level, n.sort)
        from world_fish_species n join world_fish_grounds g on g.region_id = any (n.grounds) and g.habitat = n.habitat join world_map_regions r on r.region_id = g.region_id where n.active and n.named),
      'bait_rar', (select json_agg(distinct b.rarity) from world_fish_species b where b.active and exists (select 1 from world_fish_species n where n.named and n.fish_id = any (b.bait_for))))""")
    d['outfit'] = q(dsn, """select (world_outfit_rules() -> 'design') - 'weave' || jsonb_build_object('give_day', (world_drawing_rules() ->> 'give_day')::int, 'src', world_outfit_rules() -> 'src', 'feast', world_outfit_rules() -> 'feast',
        'weave', (select jsonb_object_agg(e.key, jsonb_build_object('level', r.minimum_level, 'mats', (select jsonb_agg(jsonb_build_array(i.item_name, m.value::int) order by i.item_name) from jsonb_each_text(r.ingredients) m join world_item_catalog i on i.item_id = m.key)))
          from jsonb_each_text(world_outfit_rules() -> 'design' -> 'weave') e join world_crafting_recipes r on r.recipe_id = e.value))""")
    d['furn'] = q(dsn, "select world_furn_rules() || jsonb_build_object('mat_names', (select jsonb_object_agg(i.item_id, i.item_name) from world_item_catalog i where i.item_id in (select jsonb_object_keys(world_furn_rules() -> 'mats'))))")
    d['houseMove'] = q(dsn, """select world_housing_move_rules() || jsonb_build_object('names', (select jsonb_object_agg(r.region_id, r.region_name) from world_map_regions r where r.region_id in (select jsonb_array_elements_text(world_housing_move_rules() -> 'sites'))),
        'item_names', (select jsonb_object_agg(i.item_id, i.item_name) from world_item_catalog i where i.item_id in ('lumber', 'river_reed', 'reinforced_lumber')))""")
    d['houseRooms'] = q(dsn, """select world_housing_room_rules() || jsonb_build_object('item_names', (select jsonb_object_agg(i.item_id, i.item_name) from world_item_catalog i
        where i.item_id in (select m.key from jsonb_array_elements(world_housing_room_rules() -> 'rooms') r, jsonb_each(r -> 'steps') s, jsonb_each(s.value -> 'items') m)
           or i.item_id = 'hf_' || (world_housing_room_rules() ->> 'stair')))""")
    d['meisho'] = q(dsn, """select world_meisho_rules() || jsonb_build_object(
        'list', (select jsonb_agg(jsonb_build_object('region', r.region_name, 'kind', m.kind, 'level', m.min_level) order by m.min_level, m.sort) from world_meisho m join world_map_regions r using (region_id) where m.active),
        'recipes', (select jsonb_agg(jsonb_build_array(cr.craft_field, cr.required_skill_rank, i.item_name) order by cr.craft_field, cr.required_skill_rank)
          from world_crafting_recipes cr join world_item_catalog i on i.item_id = cr.output_item where cr.required_skill_rank >= 30))""")
    d['regular'] = q(dsn, """select (world_regular_rules() - 'npcs') || jsonb_build_object('npcs', (select jsonb_object_agg(e.key, jsonb_build_object('name', e.value ->> 'name', 'short', e.value ->> 'short',
        'line', e.value ->> 'line', 'line_name', coalesce(e.value ->> 'line_label', world_line_name(e.value ->> 'line')), 'place', (select m.region_name from world_map_regions m where m.region_id = e.value ->> 'region'),
        'lv', (e.value ->> 'lv')::int, 'title', e.value ->> 'title_name', 'reward', e.value ->> 'reward', 'sort', (e.value ->> 'sort')::int,
        'kind', e.value ->> 'kind', 'line_label', e.value ->> 'line_label')) from jsonb_each(world_regular_rules() -> 'npcs') e))""")
    d['kin'] = q(dsn, """select (world_kin_rules() - 'npcs') || jsonb_build_object('rebond_h', world_wedding_rules() -> 'rebond_h',
        'npcs', (select jsonb_object_agg(e.key, jsonb_build_object('token', e.value ->> 'token', 'reward', (select i.item_name from world_item_catalog i where i.item_id = e.value ->> 'reward'), 'food', (select i.item_name from world_item_catalog i where i.item_id = world_kin_rules() -> 'food' ->> e.key)))
          from jsonb_each(world_kin_rules() -> 'npcs') e))""")
    d['food'] = q(dsn, """select jsonb_build_object('meat_ids', r -> 'meats', 'meat_p', r -> 'meat_p', 'meat_n', r -> 'meat_n', 'cap', r -> 'cap',
        'ing', (select jsonb_agg(i.item_name order by i.tier, i.reference_price, i.item_id) from world_item_catalog i where i.item_id like 'fd\\_%' and i.base_item_id is null),
        'meats', (select jsonb_agg(i.item_name order by i.reference_price, i.item_id) from world_item_catalog i where i.item_id in (select jsonb_array_elements_text(r -> 'meats'))),
        'specials', (select jsonb_agg(jsonb_build_object('faction', h.key, 'hub', h.value, 'items', (select jsonb_agg(jsonb_build_object('name', i.item_name, 'lv', (select min(c.minimum_level) from world_crafting_recipes c where c.output_item = i.item_id), 'buff', (select s.status_name from world_status_catalog s where s.status_key = i.use_fx -> 'buffs' ->> 0)) order by i.item_id) from world_item_catalog i where i.item_id in (select jsonb_array_elements_text(r -> 'specials' -> h.key)))) order by h.key) from jsonb_each_text(r -> 'hubs') h),
        'lines', r -> 'lines',
        'status', (select jsonb_agg(jsonb_build_object('key', s.status_key, 'name', s.status_name, 'min', s.duration_minutes, 'effects', s.effects - 'party_only', 'party', s.effects ? 'party_only',
            'line', r -> 'buff_line' -> s.status_key ->> 0, 'rank', (r -> 'buff_line' -> s.status_key ->> 1)::numeric,
            'foods', (select jsonb_agg(i.item_name order by i.tier, i.item_id) from world_item_catalog i where i.base_item_id is null and i.use_fx -> 'buffs' ? s.status_key))
          order by (r -> 'buff_line' -> s.status_key ->> 1)::numeric nulls last, s.status_key) from world_status_catalog s where s.status_key in (select jsonb_array_elements_text(r -> 'buffs')) or r -> 'buff_line' ? s.status_key))
        from (select world_food_rules() r) x""")
    d['bondEmote'] = q(dsn, "select world_bond_emote_rules() - 'weather'")
    d['garden'] = q(dsn, """select (r - 'crops' - 'fert' - 'expand' - 'scare') || jsonb_build_object(
        'scare', (r -> 'scare') || jsonb_build_object('name', (select item_name from world_item_catalog where item_id = r -> 'scare' ->> 'item'),
          'recipe', (select jsonb_object_agg(i.item_name, x.value) from world_crafting_recipes c, jsonb_each(c.ingredients) x join world_item_catalog i on i.item_id = x.key where c.output_item = r -> 'scare' ->> 'item')),
        'crops', (select jsonb_agg(jsonb_build_object('name', i.item_name, 'tier', i.tier) order by i.tier, o) from jsonb_array_elements_text(r -> 'crops') with ordinality c(id, o) join world_item_catalog i on i.item_id = c.id),
        'fert', (select jsonb_agg(jsonb_build_object('name', i.item_name) || f.value order by f.value ->> 'kind' desc, (coalesce(f.value ->> 'pct', f.value ->> 'n'))::int) from jsonb_each(r -> 'fert') f join world_item_catalog i on i.item_id = f.key),
        'expand', (select jsonb_agg(jsonb_build_object('size', e -> 'size', 'gil', e -> 'gil', 'items', (select jsonb_object_agg(i.item_name, x.value) from jsonb_each(e -> 'items') x join world_item_catalog i on i.item_id = x.key))) from jsonb_array_elements(r -> 'expand') e))
        from (select world_garden_rules() r) x""")
    d['trade'] = q(dsn, """select jsonb_build_object(
        'ports', (select jsonb_object_agg(p.key, jsonb_build_object('name', p.value ->> 'name', 'dock', p.value ->> 'dock', 'shipyard', (p.value ->> 'shipyard')::boolean, 'realm', p.value ->> 'realm', 'good', p.value ->> 'good')) from jsonb_each(r -> 'ports') p),
        'goods', r -> 'goods',
        'foods', (select jsonb_object_agg(i.item_id, jsonb_build_object('name', i.item_name, 'base', i.reference_price)) from unnest(world_food_fixed()) f(id) join world_item_catalog i on i.item_id = f.id),
        'ships', r -> 'ships', 'part_names', r -> 'part_names',
        'parts', (select jsonb_object_agg(t.key, (select jsonb_object_agg(c.key, (select jsonb_object_agg(coalesce(i.item_name, x.key), x.value) from jsonb_each(c.value) x left join world_item_catalog i on i.item_id = x.key)) from jsonb_each(t.value) c)) from jsonb_each(r -> 'parts') t),
        'seek', r -> 'price' -> 'seek', 'events', r -> 'price' -> 'event' -> 'names',
        'day_cap', r -> 'day_cap', 'slot_n', r -> 'slot_n', 'sail', r -> 'sail', 'bonus', r -> 'bonus',
        'raid', jsonb_build_object('p', r -> 'raid' -> 'p', 'p_far', r -> 'raid' -> 'p_far', 'far_min', r -> 'raid' -> 'far_min'), 'cross', (select jsonb_agg(jsonb_build_array(x ->> 0, x ->> 1)) from jsonb_array_elements(r -> 'cross') x),
        'lose_pct', r -> 'raid' -> 'lose_pct', 'send_lose', r -> 'raid' -> 'send_lose', 'dur', r -> 'dur', 'name_max', r -> 'name_max',
        'title_cat', r -> 'title_cat',
        'titles', (select jsonb_agg(jsonb_build_object('key', t ->> 'key', 'name', t ->> 'name', 'cond', t ->> 'cond', 'grade', (t ->> 'grade')::int, 'bonus', t -> 'bonus') order by o) from jsonb_array_elements(r -> 'titles') with ordinality z(t, o) where not (t ->> 'hidden')::boolean),
        'titles_hidden', (select count(*) from jsonb_array_elements(r -> 'titles') t where (t ->> 'hidden')::boolean),
        'cosmetics', (select jsonb_agg(jsonb_build_object('key', c.cosmetic_key, 'kind', c.kind, 'name', c.cosmetic_name, 'cond', c.condition_text) order by c.sort) from world_cosmetic_catalog c where c.category = r ->> 'title_cat'))
        from (select world_trade_rules() r) x""")
    d['cabin'] = q(dsn, """select (r - 'sources' - 'craft') || jsonb_build_object(
        'sources', jsonb_build_object('cross', (select jsonb_agg(i.item_name) from jsonb_array_elements_text(r -> 'sources' -> 'cross' -> 'items') x join world_item_catalog i on i.item_id = x),
          'raid', (select jsonb_agg(i.item_name) from jsonb_object_keys(r -> 'sources' -> 'raid' -> 'items') x join world_item_catalog i on i.item_id = x)))
        from (select world_cabin_rules() r) x""")
    d['village'] = q(dsn, """select jsonb_build_object('hq', r -> 'hq', 'day_div', r -> 'day_div', 'share_min', r -> 'share_min', 'aff', r -> 'aff', 'style', r -> 'style', 'style_name', r -> 'style_name',
        'villages', (select jsonb_agg(jsonb_build_object('key', v ->> 'key', 'name', v ->> 'name', 'region', v ->> 'region', 'stages', (v ->> 'stages')::int, 'cap', (v ->> 'cap')::int, 'kinds', v -> 'kinds', 'why', v ->> 'why')) from jsonb_array_elements(r -> 'villages') v),
        'kinds', (select jsonb_object_agg(k, jsonb_build_object('name', x ->> 'name', 'art', x ->> 'art', 'act', x -> 'act')) from jsonb_each(r -> 'kinds') e(k, x)),
        'natures', r -> 'natures', 'jobs', (select jsonb_object_agg(k, jsonb_build_object('name', x ->> 'name', 'prop', x ->> 'prop')) from jsonb_each(r -> 'jobs') e(k, x)),
        'slots', r -> 'slots', 'group_of', r -> 'group_of', 'groups', r -> 'groups', 'act_names', r -> 'act_names',
        'titles', (select count(*) from world_title_catalog where category = '마을'))
      from (select world_village_rules() r) z""")
    d['project'] = q(dsn, """select (world_project_rules() - 'projects' - 'v' - 'vault' - 'vault_faction' - 'f_shop' - 'c_shop' - 'titles') || jsonb_build_object(
        'titles', jsonb_array_length(world_project_rules() -> 'titles'),
        'vault', (select jsonb_agg(jsonb_build_object('name', i.item_name, 'price', (v ->> 'price')::int, 'rank', (v ->> 'rank')::int, 'stage', (v ->> 'stage')::int) order by (v ->> 'stage')::int, (v ->> 'price')::int)
          from jsonb_array_elements(world_project_rules() -> 'vault') v join world_item_catalog i on i.item_id = v ->> 'id'),
        'f_shop', world_project_rules() -> 'f_shop', 'c_shop', world_project_rules() -> 'c_shop',
        'projects', (select jsonb_object_agg(k, jsonb_build_object('kind', p ->> 'kind', 'name', p ->> 'name', 'faction', p ->> 'faction', 'domain', p ->> 'domain', 'story', p ->> 'story',
            'story_name', (select split_part(q.cat, '·', 2) from world_quests q where q.quest_id = p ->> 'story'),
            'hubs', (select jsonb_agg(m.region_name order by m.region_name) from world_map_regions m where m.region_id in (select jsonb_array_elements_text(p -> 'hubs'))),
            'hub_ids', p -> 'hubs', 'base', (select jsonb_agg((s ->> 'base')::int) from jsonb_array_elements(p -> 'stages') s),
            'area_fx', p -> 'area_fx', 'cut', (select max(value::text::numeric) from jsonb_each(p -> 'route')),
            'shop', (select jsonb_agg(i.item_name order by x.o) from jsonb_array_elements_text(p -> 'shop') with ordinality x(v, o) join world_item_catalog i on i.item_id = x.v),
            'pattern', p -> 'pattern' ->> 1))
          from jsonb_each(world_project_rules() -> 'projects') e(k, p)))""")
    return d


def write(d):
    def dump(v):
        return json.dumps(v, ensure_ascii=False, separators=(',', ':'))

    def entry(k, v):
        if isinstance(v, list) and v and isinstance(v[0], dict):  # 목록은 한 줄에 하나
            return f'  {dump(k)}: [\n' + ',\n'.join('    ' + dump(x) for x in v) + '\n  ]'
        if isinstance(v, dict) and all(isinstance(x, (dict, list)) for x in v.values()):  # 키마다 한 줄
            return f'  {dump(k)}: {{\n' + ',\n'.join(f'    {dump(a)}: {dump(b)}' for a, b in v.items()) + '\n  }'
        return f'  {dump(k)}: {dump(v)}'
    body = '{\n' + ',\n'.join(entry(k, v) for k, v in d.items()) + '\n}'
    OUT.write_text(
        f'export const GAMEDATA = {body};\n'
        'export default GAMEDATA;\n', encoding='utf-8')
    print(f'{OUT.relative_to(ROOT)} 씀: 동무 {d["pets"]["total"]}종 · 협동 기술 {len(d["coop"])} · 칭호 {d["titles"]["total"]} · 어종 {d["fish"]["species"]}')


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--dsn', default=os.environ.get('YH_GAMEDATA_DSN', '-h /var/tmp/yhpg -p 5433 -U postgres -d yh_play'))
    write(build(ap.parse_args().dsn))
