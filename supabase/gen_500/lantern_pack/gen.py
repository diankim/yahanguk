import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'out', 'p_lantern_pack.sql')

PACKS = [
    {"key": "small", "name": "작은 꾸러미", "price": 250, "items": {"travel_ration": 3}, "gil": 0, "merit": 1},
    {"key": "road", "name": "길 채비 꾸러미", "price": 800, "items": {"travel_ration": 4, "fish_porridge": 2, "tonic_hq": 2}, "gil": 0, "merit": 2},
    {"key": "hearty", "name": "든든 꾸러미", "price": 2000, "items": {"dried_croaker_hq": 3, "fish_porridge": 3, "tonic_hq": 4, "ward_talisman_hq": 2, "spirit_qi_pill_hq": 1}, "gil": 0, "merit": 4},
    {"key": "big", "name": "큰 꾸러미", "price": 5000, "items": {"travel_ration": 6, "dried_croaker_hq": 4, "tonic_hq": 6, "spirit_qi_pill_hq": 3, "ward_talisman_hq": 3, "revival_charm": 1, "tk_bundle": 2}, "gil": 1000, "merit": 8},
    {"key": "rare", "name": "귀한 꾸러미", "price": 20000, "items": {"travel_ration": 10, "dried_croaker_hq": 6, "tonic_hq": 10, "spirit_qi_pill_hq": 5, "ward_talisman_hq": 5, "revival_charm": 2, "repair_kit_hq": 3, "rejuv_pill_hq": 2, "tk_bundle": 3}, "gil": 3000, "merit": 20},
    {"key": "feast", "name": "잔칫상 꾸러미", "price": 50000, "feast": True, "n": 5, "each": "hearty", "gil": 3000, "merit": 40},
]
for p in PACKS:
    if p.get("feast"):
        base = next(x for x in PACKS if x["key"] == p["each"])
        p["items"] = dict(base["items"])

GIFT = {
    "packs": PACKS,
    "buy_day": 3, "feast_day": 1,
    "recv_day": 2, "recv_week": 10, "recv_feast_day": 1,
    "max_lv": 40, "active_days": 2, "poor_n": 3, "wait_days": 3, "recent": 5,
    "chat": "익명의 선배가 잔칫상을 차려 새내기 {n}에게 꾸러미가 닿았습니다.",
    "titles": [
        {"key": "mt_feast1", "n": 1}, {"key": "mt_feast5", "n": 5}, {"key": "mt_feast20", "n": 20},
    ],
}

def J(x): return "$j$" + json.dumps(x, ensure_ascii=False) + "$j$::jsonb"

parts = [open(os.path.join(HERE, f)).read() for f in ('a_head.sql',)]
parts.append(
    "do $$\nbegin\n  execute format('create or replace function public.world_mentor_rules() returns jsonb language plpgsql immutable set search_path = '''' as $f$ begin return %L::jsonb; end $f$',\n"
    f"    (public.world_mentor_rules() - 'gift') || jsonb_build_object('gift', {J(GIFT)}));\nend $$;\n")
for f in ('b_tables.sql', 'c_funcs.sql', 'd_hooks.sql', 'e_titles.sql', 'f_grants.sql'):
    parts.append(open(os.path.join(HERE, f)).read())
need = set()
for p in PACKS: need |= set(p["items"])
parts.append("do $$\ndeclare x text;\nbegin\n  foreach x in array array[" + ", ".join("'" + i + "'" for i in sorted(need)) + "] loop\n"
             "    if not exists (select 1 from public.world_item_catalog where item_id = x) then raise exception '꾸러미 물품 %이 물품 목록에 없습니다', x; end if;\n  end loop;\nend $$;\n")
os.makedirs(os.path.dirname(OUT), exist_ok=True)
open(OUT, 'w').write("\n".join(parts))
print(OUT, sum(len(x) for x in parts))
