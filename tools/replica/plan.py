import sys

KEEP = "(select owner_id from public.world_characters order by level desc, owner_id limit 4)"
GW = "(select fight_id from public.world_gw_fights order by created_at desc limit 20)"
PF = "(select fight_id from public.world_pfights order by created_at desc limit 150)"
BJ = "(select run_id from public.world_bijang_runs order by created_at desc limit 80)"
RAID = "(select raid_id from public.world_raids order by created_at desc nulls last limit 3)"

BIG = {
    'world_events': "where id > (select max(id) - 2500 from public.world_events)",
    'world_gw_log': f"where fight_id in {GW}",
    'world_gw_fights': f"where fight_id in {GW}",
    'world_gw_members': f"where fight_id in {GW}",
    'world_economy_ledger': "where id > (select max(id) - 1500 from public.world_economy_ledger)",
    'world_gathering_discoveries': f"where owner_id in {KEEP}",
    'world_exploration_discoveries': f"where owner_id in {KEEP}",
    'world_item_acquired': f"where owner_id in {KEEP}",
    'world_monster_codex': f"where owner_id in {KEEP}",
    'world_expeditions': "where status not in ('done','finished','cancelled') or expedition_id in (select expedition_id from public.world_expeditions order by started_at desc limit 40)",
    'world_notifications': "where id > (select max(id) - 800 from public.world_notifications)",
    'world_travel_history': "where id > (select max(id) - 1500 from public.world_travel_history)",
    'world_raid_log': f"where raid_id in {RAID} and id > (select max(id) - 2000 from public.world_raid_log)",
    'world_pfights': f"where fight_id in {PF}",
    'world_pfight_members': f"where fight_id in {PF}",
    'world_bijang_runs': f"where run_id in {BJ}",
    'world_bijang_members': f"where run_id in {BJ}",
    'world_bijang_fights': f"where run_id in {BJ}",
    'world_chat_messages': "where id > (select max(id) - 300 from public.world_chat_messages)",
    'world_circle_messages': "where id > (select max(id) - 200 from public.world_circle_messages)",
    'world_party_messages': "where message_id > (select max(message_id) - 200 from public.world_party_messages)",
    'world_spars': "where spar_id in (select spar_id from public.world_spars order by created_at desc limit 80)",
    'world_pet_guest': f"where owner_id in {KEEP} or day >= current_date - 2",
    'world_trade_offers': "where status = 'active' or offer_id in (select offer_id from public.world_trade_offers order by created_at desc limit 300)",
}
SPLIT = {'world_quest_steps': ["where quest_id < 'g'", "where quest_id >= 'g' and quest_id < 'n'", "where quest_id >= 'n' and quest_id < 's'", "where quest_id >= 's'"]}
LIMIT = 1300000


def groups(countfile):
    rows = []
    for line in open(countfile).read().split('\n'):
        if not line.strip():
            continue
        name, n, tot, heap, toast = line.split()
        rows.append((name, int(heap) + int(toast)))
    out, cur, size = [], [], 0
    for name, sz in sorted(rows):
        if name in BIG:
            out.append([f"{name}:{BIG[name]}"])
            continue
        if name in SPLIT:
            for w in SPLIT[name]:
                out.append([f"{name}:{w}"])
            continue
        if size + sz > LIMIT and cur:
            out.append(cur)
            cur, size = [], 0
        cur.append(name)
        size += sz
    if cur:
        out.append(cur)
    merged, buf = [], []
    for g in out:
        if len(g) == 1 and ':' in g[0] and g[0].split(':')[0] in BIG:
            buf.append(g[0])
            if len(buf) == 4:
                merged.append(buf)
                buf = []
        else:
            merged.append(g)
    if buf:
        merged.append(buf)
    return merged


if __name__ == '__main__':
    import json
    print(json.dumps(groups(sys.argv[1]), ensure_ascii=False, indent=0))
