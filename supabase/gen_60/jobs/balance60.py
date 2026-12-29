import json

ANALOG = {'banyo': 'bloodknight', 'monk': 'spearman', 'diviner': 'medic', 'gunner': 'scout', 'painter': 'exorcist'}

SOLO = {
    'banyo': {'solo_dmg': -50, 'solo_guard': -26, 'final_dmg': -2},
    'monk': {'solo_dmg': -30, 'solo_guard': -36, 'final_dmg': 28},
    'diviner': {'solo_dmg': -30, 'solo_guard': -52, 'final_dmg': 18},
    'gunner': {'solo_dmg': -30, 'solo_guard': -46, 'final_dmg': -50},
    'painter': {'solo_dmg': -45, 'solo_guard': -16, 'final_dmg': 8},
}
MK_SOLO = {
    'banyo': {'solo_dmg': -40, 'solo_guard': 0},
    'monk': {'solo_dmg': -42, 'solo_guard': 0},
    'diviner': {'solo_dmg': -12, 'solo_guard': 8},
    'gunner': {'solo_dmg': -28, 'solo_guard': 18},
    'painter': {'solo_dmg': -44, 'solo_guard': 4},
}
JOB_MUL = {'banyo': 1.1, 'monk': 0.92, 'diviner': 1.0, 'gunner': 0.95, 'painter': 1.05}
DUEL = {
    'banyo': {'dealt': 1.05, 'taken': 1},
    'monk': {'dealt': 0.96, 'taken': 1},
    'diviner': {'dealt': 1.12, 'taken': 1},
    'gunner': {'dealt': 1.05, 'taken': 1},
    'painter': {'dealt': 1.0, 'taken': 1},
}
COOP_RATE = {'banyo': 0.18, 'monk': 0.12, 'diviner': 0.1, 'gunner': 0.22, 'painter': 0.18}
BOT_COOPS = {
    'banyo': ['byo_scale', 'byo_share', 'byo_pull', 'byo_form'],
    'monk': ['mo_fist', 'mo_point', 'mo_eight', 'mo_parry'],
    'diviner': ['dv_good', 'dv_clear', 'dv_draw', 'dv_great'],
    'gunner': ['gn_load', 'gn_cover', 'gn_wick', 'gn_volley'],
    'painter': ['pn_flick', 'pn_bleed', 'pn_stroke', 'pn_cage'],
}

TABLE = [
    ('banyo', '혈기사', '방패. 공격력 ×0.72(혈기 ×0.9)라 혼자 피해는 더 낮지만 요기 실은 한 방 +20%가 공격의 약 70%에 걸려 ×1.14 → 혈기 대비 0.72×1.14/0.9 ≈ 0.91 — 피해 보정을 혈기 −52보다 조금 덜 깎은 −50, 받는 피해는 삼킴·실은 한 방 감소로 혈기 −27보다 1 덜 깎은 −26'),
    ('monk', '여명 창객', '근접. 공격력 ×1.05·질풍 같은 시간 ×1.2(라운드제 덤 행동) → 창객(×1.06, 창끝 기세 평균 ×1.12) 대비 1.05×1.2/(1.06×1.12) ≈ 1.06 — 피해 보정 창객 −25에서 5 더 깎은 −30, 결전 final 34 → 28'),
    ('diviner', '의무관', '치유. 공격력 ×0.85 같음 · 지속 회복(체력 6×4턴)이 응급 처방보다 고르게 들어 받는 피해를 의무 −55보다 3 덜 깎은 −52'),
    ('gunner', '월궁 사수', '원거리. 공격력 ×0.94·장전 ×1.15 → 1.08, 월궁(원거리 피해 +8%·치명 +4) ≈ 1.12 대비 비슷 — 피해 −25 → −30(장전으로 몰아치는 순간 피해가 큼), 결전 final −47 → −50'),
    ('painter', '퇴마관', '술법. 공격력 ×0.95·번짐 ×1.2 → 1.14, 퇴마(술법 +8%·퇴마진 확정 치명) ≈ 1.12 대비 조금 높음 — 피해 −41 → −45, 결전 final 13 → 8'),
]


def sql():
    out = []
    cases = ''.join(f"\n    when '{k}' then '{json.dumps(v)}'" for k, v in SOLO.items())
    out.append(f"select pg_temp.yh_fix('world_solo_aid(text)', array[$q$\n    else '{{}}' end::jsonb$q$, $q${cases}\n    else '{{}}' end::jsonb$q$]);")
    out.append(f"select pg_temp.yh_rules('public.world_contrib_rules()'::regprocedure, jsonb_set(public.world_contrib_rules(), '{{job_mul}}', (public.world_contrib_rules() -> 'job_mul') || '{json.dumps(JOB_MUL)}'::jsonb));")
    out.append(f"select pg_temp.yh_rules('public.world_tourney_rules()'::regprocedure, jsonb_set(public.world_tourney_rules(), '{{job}}', (public.world_tourney_rules() -> 'job') || '{json.dumps(DUEL)}'::jsonb));")
    out.append(f"select pg_temp.yh_rules('public.world_boss_rules()'::regprocedure, jsonb_set(public.world_boss_rules(), '{{mukjeok,solo}}', (public.world_boss_rules() -> 'mukjeok' -> 'solo') || '{json.dumps(MK_SOLO, ensure_ascii=False)}'::jsonb));")
    return '\n'.join(out) + '\n'


def bot_sql():
    rate = ', '.join(f'"{k}": {v}' for k, v in COOP_RATE.items())
    whens = '\n'.join(f"    when '{k}' then array[{', '.join(repr(x) for x in v)}]" for k, v in BOT_COOPS.items())
    return (f"select pg_temp.yh_fix('yh_bot_coop_rate', array[$q$\"tamer\": 0.2}}$q$, $q$\"tamer\": 0.2, {rate}}}$q$]);\n"
            f"select pg_temp.yh_fix('yh_bot_coops', array[$q$\n    else '{{}}'::text[] end$q$, $q$\n{whens}\n    else '{{}}'::text[] end$q$]);\n")


def report_md():
    rows = ['| 직업 | 견준 직업 | 귀허 혼자 피해/받는 | 결전 final | 먹그림자 혼자 | 기여 job_mul | 비무 dealt | 손계산 |', '|---|---|---|---|---|---|---|---|']
    for k, a, why in TABLE:
        s, m = SOLO[k], MK_SOLO[k]
        rows.append(f"| {k} | {a} | {s['solo_dmg']} / {s['solo_guard']} | {s['final_dmg']} | {m['solo_dmg']} / {m['solo_guard']} | {JOB_MUL[k]} | {DUEL[k]['dealt']} | {why} |")
    return '\n'.join(rows) + '\n'
