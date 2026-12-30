import json, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
JS = ROOT / 'assets/js'

ACCOUNT_TABLES = {
    'world_sanctions', 'world_beast_feeds', 'world_active_sessions', 'world_blocks', 'world_bug_reports', 'world_circle_members', 'world_economy_ledger',
    'world_expedition_hits', 'world_faction_base_activity_log', 'world_faction_donations', 'world_faction_request_claims',
    'world_faction_supply_claims', 'world_friend_notes', 'world_friends', 'world_gw_members', 'world_gw_records',
    'world_gwiryeong_log', 'world_legacy_marks', 'world_letter_sends', 'world_notify_prefs', 'world_party_loot_allocations',
    'world_pfight_members', 'world_raid_members', 'world_report_rewards', 'world_shop_buy_caps', 'world_staff',
    'world_tourney_entrants', 'world_travel_history', 'world_ui_prefs', 'world_wedding_guests', 'world_feast_members', 'world_whisper_reads',
    'world_events', 'world_chat_messages', 'world_party_messages', 'world_circles', 'world_circle_invites',
    'world_gwiryeong_plants', 'world_case_state', 'world_party_loot_pool',
}
UNUSED_OK = {'pet_token', 'channel_timber', 'forge_tool_set', 'wood_bird_toy', 'wood_toy_pair', 'field_sickle', 'ah_wheel_spoke'}
HQ_SKIP = {'travel_ration'}
GEAR_LV = [1, 5, 10, 15, 20, 32, 42, 47, 53, 55, 60]
GEAR_LV_OK = {'raid_norigae', 'raid_amulet', 'raid_mask', 'n5_lighthouse'}
NOSRC_OK = {'pet_token', 'seal_shard', 'neol_drop', 'pasu_shard'}
HQ_OK_JS = {'QS_DEFAULT'}
HQ_OK_FN = {'world_case_combine_regional'}
BASE_KEYED = re.compile(r"\.output\s*===\s*([\w$.]+)|ingredients\??\.?\[([\w$.]+)\]|lore\.items\??\.?\[([\w$.]+)\]|l\.items\??\.?\[([\w$.]+)\]")
HQ_HELPERS = re.compile(r'\b(withHq|haveOf|hqCount|bothOf|hqOf|baseOf|pairOf)\(')
UNMUTABLE_NOTES = {'sanction', 'bug_reply', 'bug_report', 'rescued', 'yohwa', 'death', 'system', 'drawing_removed', 'outfit_removed', 'ucomm_note_removed', 'lantern_removed', 'guide'}
ANON_OK = {'world_app_version'}
NOT_PRELOADED = {'assets/js/boot.js', 'assets/js/maintenance.js', 'assets/js/ship_art.js'}
SERVER_TEXT = ['쏠 것이 떨어져', '기력이 바닥나', '영력이 바닥나', '초 남음', '의 피해']

SQL = {
    'purge': """with t as (select distinct c.table_name from information_schema.columns c join information_schema.tables tb on tb.table_name = c.table_name and tb.table_schema = 'public' and tb.table_type = 'BASE TABLE'
  where c.table_schema = 'public' and c.column_name in ('owner_id', 'character_id', 'user_id') and c.table_name like 'world\\_%'
  union select distinct r.relname from pg_constraint k join pg_class r on r.oid = k.conrelid join pg_namespace n on n.oid = r.relnamespace
  where k.contype = 'f' and n.nspname = 'public' and r.relkind = 'r' and r.relname like 'world\\_%' and k.confrelid = 'auth.users'::regclass),
 s as (select string_agg(prosrc, ' ') src from pg_proc where proname in ('world_character_purge', 'world_character_delete'))
select coalesce(json_agg(t.table_name order by t.table_name), '[]') from t, s where position(t.table_name in s.src) = 0""",
    'notes': """select coalesce(json_agg(distinct k), '[]') from (select (regexp_matches(prosrc, 'world_notifications[^;]*?values\\s*\\([^,]*,\\s*''([a-z_0-9]+)''', 'gi'))[1] k from pg_proc
  union all select (regexp_matches(prosrc, 'world_notifications\\s*\\([^)]*\\)\\s*select\\s+[^,]+?,\\s*''([a-z_0-9]+)''', 'gi'))[1] from pg_proc) x
where public.world_notify_group(k) is null""",
    'anon': """select coalesce(json_agg(proname order by proname), '[]') from pg_proc p join pg_namespace n on n.oid = p.pronamespace and nspname = 'public'
where prosecdef and has_function_privilege('anon', p.oid, 'execute')""",
    'callable': """select coalesce(json_agg(proname), '[]') from pg_proc p join pg_namespace n on n.oid = p.pronamespace and nspname = 'public'
where proname like 'world\\_%' and has_function_privilege('authenticated', p.oid, 'execute')""",
    'unused': """select coalesce(json_agg(i.item_id order by i.item_id), '[]') from public.world_item_catalog i
where (i.category = 'material' or exists (select 1 from public.world_fish_species f where f.fish_id = i.item_id)) and i.base_item_id is null
  and not exists (select 1 from public.world_crafting_recipes r where r.ingredients ? i.item_id)
  and i.item_id not in (select b ->> 'token' from jsonb_each(public.world_ultimate_rules() -> 'boards') e(k, b) where exists (select 1 from jsonb_array_elements(public.world_ultimate_rules() -> 'shop') x where x ->> 'board' = e.k))""",
    'hq_missing': """select coalesce(json_agg(i.item_id order by i.item_id), '[]') from public.world_item_catalog i
where i.base_item_id is null and exists (select 1 from public.world_crafting_recipes r where r.output_item = i.item_id)
  and not exists (select 1 from public.world_item_catalog h where h.base_item_id = i.item_id)
  and (i.category in ('weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask', 'tool') or (i.category = 'consumable' and i.use_fx is not null and i.use_fx <> '{}'::jsonb))""",
    'no_source': """select coalesce(json_agg(i.item_id order by i.item_id), '[]') from public.world_item_catalog i, lateral (select public.world_item_sources(i.item_id) s) x
where i.base_item_id is null and i.category = 'material'
  and coalesce((s->>'gather_n')::int, 0) + coalesce((s->>'meisho_n')::int, 0) + coalesce((s->>'sites_n')::int, 0) + coalesce((s->>'monsters_n')::int, 0) + coalesce((s->>'fish_n')::int, 0) = 0
  and not coalesce((s->>'craft')::boolean, false) and not coalesce((s->>'shop')::boolean, false) and not coalesce((s->>'smithy')::boolean, false) and not coalesce((s->>'vault')::boolean, false)
  and i.item_id not in (select b ->> 'token' from jsonb_each(public.world_ultimate_rules() -> 'boards') e(k, b) where exists (select 1 from jsonb_array_elements(public.world_ultimate_rules() -> 'shop') x where x ->> 'board' = e.k))""",
    'cosmetics': "select coalesce(json_agg(cosmetic_key), '[]') from public.world_cosmetic_catalog where kind in ('frame','pattern','seal')",
    'tool_gaps': """select coalesce(json_agg(line order by line), '[]') from (select l.line, min(c.tier) lo, max(c.tier) hi, count(distinct c.tier) n
  from public.world_tool_lines l join public.world_item_catalog c on c.item_id = l.item_id group by l.line) x where n < hi - lo + 1""",
    'my_fight': """select coalesce(to_json(pg_get_functiondef('public.world_my_fight(uuid)'::regprocedure)), '\"\"')""",
    'task_kinds': """select coalesce(json_agg(distinct k), '[]') from (select jsonb_array_elements(need->'tasks')->>'t' k from public.world_quest_steps union all select jsonb_array_elements(need->'tasks')->>'t' from public.world_faction_scenes) x where k is not null""",
    'gear_lv': """select coalesce(json_agg(json_build_array(coalesce(base_item_id, item_id), item_name, tier, minimum_level) order by item_id), '[]') from public.world_item_catalog where category in ('weapon','armor','hat','shoes','norigae','amulet','mask') and item_id not like 'exg\\_%'""",
    'recipe_lv': """select coalesce(json_agg(json_build_array(r.recipe_id, r.minimum_level, i.minimum_level) order by r.recipe_id), '[]') from public.world_crafting_recipes r join public.world_item_catalog i on i.item_id = r.output_item where i.category in ('weapon','armor','hat','shoes','norigae','amulet','mask') and r.minimum_level <> i.minimum_level""",
    'bait': """select coalesce(json_agg(t order by t), '[]') from (select t from public.world_fish_species s, unnest(s.bait_for) t group by t having count(*) < 3) x""",
    'story_storage': """select coalesce(json_agg(pre order by pre), '[]') from (select distinct substring(q.quest_id from '^([a-z]+q)_[0-9]+$') pre from public.world_quests q
 where q.quest_id ~ '^[a-z]+q_[0-9]+$' and q.cat like '외전·%') s
 where not exists (select 1 from jsonb_object_keys(public.world_storage_rules() -> 'arcs') k where k like s.pre || '\\_%')""",
    'hq_ids': """select coalesce(json_agg(distinct base_item_id), '[]') from public.world_item_catalog where base_item_id is not null""",
    'hq_read': """with hq as (select distinct base_item_id b from public.world_item_catalog where base_item_id is not null)
select coalesce(json_agg(json_build_array(proname, ids) order by proname), '[]') from (select p.proname, string_agg(distinct hq.b, ',') ids from pg_proc p join pg_namespace n on n.oid = p.pronamespace and nspname = 'public'
  join hq on p.prosrc ~ ('(->>|->|\\?)\\s*''' || hq.b || '''')
  where p.proname like 'world\\_%' and p.prosrc not like '%world_item_base%' and p.prosrc not like '%\\_hq%' group by p.proname) x""",
    'search_path': """select coalesce(json_agg(proname order by proname), '[]') from pg_proc p join pg_namespace n on n.oid = p.pronamespace and nspname = 'public'
where prosecdef and proname like 'world\\_%' and not exists (select 1 from unnest(coalesce(proconfig, '{}')) c where c like 'search_path=%')""",
}

ECON_FROM = '20261128070000'
ECON_TIER_X = 5

def js_files():
    return sorted(p for p in JS.rglob('*.js') if 'gamedata' not in p.name)

def fight_kinds():
    src = (JS / 'rules.js').read_text()
    body = re.search(r"FIGHT_KINDS = \{(.*?)\n\};", src, re.S)
    return dict(re.findall(r"(\w+): \{ route: '([\w-]+)'", body.group(1))) if body else {}

def client_checks():
    out = []
    routes = set(fight_kinds().values())
    for p in sorted((JS / 'views').glob('*.js')):
        if p.name != 'fightui.js' and re.search(r'\bsettleFight\b', p.read_text()) and p.stem not in routes:
            out.append(('싸움 돌아가기', p.relative_to(ROOT).as_posix(), '싸움 화면인데 rules.js FIGHT_KINDS·world_my_fight에 없음 → 화면을 벗어나면 돌아올 길이 없음'))
        src = p.read_text()
        if p.name != 'fightui.js' and 'raid-wrap' in src and re.search(r'\bsettleFight\b', src) and not (re.search(r'\bfightCol\(', src) and re.search(r'\bfitFight\(', src)):
            out.append(('싸움 화면 틀', p.relative_to(ROOT).as_posix(), '싸움 화면인데 공용 틀(fightui.js fightCol·fitFight)을 안 씀 → PC에서 단추가 화면 밖으로 밀릴 수 있음'))
    for p in js_files():
        rel = p.relative_to(ROOT).as_posix()
        src = p.read_text()
        if p.name != 'hq.js':
            for i, line in enumerate(src.split('\n'), 1):
                if re.search(r"_hq\b|'_hq'|endsWith\('_hq'\)", line):
                    out.append(('우수품', f'{rel}:{i}', '_hq를 직접 다룸 → assets/js/hq.js'))
        for i, line in enumerate(src.split('\n'), 1):
            for m in BASE_KEYED.finditer(line):
                v = next(g for g in m.groups() if g)
                if v != 'bid' and 'baseOf(' not in line:
                    out.append(('우수품', f'{rel}:{i}', f'제작법·내력은 보통 물품 id로 적혀 있음 → {v}를 baseOf로'))
        if p.name != 'changes.js':
            for i, line in enumerate(src.split('\n'), 1):
                if re.search(r"/[a-z_|^$]{3,}/\.test\((ev\.|e\.)?name\b", line):
                    out.append(('다시 읽기', f'{rel}:{i}', '행동 이름 정규식 → assets/js/changes.js'))
        for i, line in enumerate(src.split('\n'), 1):
            for m in re.finditer(r"(?:\$\$?|querySelector(?:All)?|closest|matches)\(`[^`]*#[\w-]*\$\{([^}]*)\}", line):
                if not m.group(1).startswith('CSS.escape('):
                    out.append(('선택자', f'{rel}:{i}', '# 선택자에 값을 그대로 넣음 → CSS.escape(값)'))
        for t in SERVER_TEXT:
            for i, line in enumerate(src.split('\n'), 1):
                if t in line and re.search(r"/[^/\n<>]*" + re.escape(t) + r"[^/\n<>]*/[gimsuy]*\s*(\.test|\.exec|,)|\.(includes|startsWith|indexOf)\(['`][^'`]*" + re.escape(t), line):
                    out.append(('서버 문구', f'{rel}:{i}', f'서버 문구 「{t}」를 읽음 → 응답 표시값으로'))
    for f in sorted((ROOT / 'supabase' / 'migrations').glob('*.sql')):
        if f.name[:14] <= ECON_FROM:
            continue
        for i, line in enumerate(f.read_text().split('\n'), 1):
            if 'reference_price' in line and re.search(r"\bv_gil\b|'gil'|\bgil\s*:=|gil\s*=\s*gil\s*\+|gil_rate|'rate'", line):
                out.append(('보상 전', f'supabase/migrations/{f.name}:{i}', '보상 전을 물품 시세(reference_price)로 셈 → 등급마다 정해진 값으로(CLAUDE.md §12)'))
        for m in re.finditer(r'"tiers":\s*\[([0-9.,\s]+)\]', f.read_text()):
            v = [float(x) for x in m.group(1).split(',') if x.strip()]
            if v and min(v) > 0 and max(v) / min(v) > ECON_TIER_X:
                out.append(('보상 전', f'supabase/migrations/{f.name}', f'보상 표 최저 대비 최고가 {max(v) / min(v):.1f}배 (기준 {ECON_TIER_X}배) → 값 확인·승인'))
    vj = json.loads((ROOT / 'version.json').read_text()).get('db_version', '')
    last = max(((m.group(1), f.name) for f in (ROOT / 'supabase' / 'migrations').glob('*.sql')
                for m in re.finditer(r"'db_version',\s*'(\d{14})'", f.read_text())), default=('', ''))
    if last[0] and vj != last[0]:
        out.append(('버전', 'version.json', f'db_version {vj}인데 마지막 마이그레이션({last[1]})은 {last[0]} → 배포할 때 version.json db_version을 맞춤'))
    html = (ROOT / 'index.html').read_text()
    for p in js_files():
        rel = p.relative_to(ROOT).as_posix()
        if rel not in NOT_PRELOADED and not rel.startswith('assets/js/mount/') and f'href="{rel}"' not in html:
            out.append(('미리 불러오기', rel, 'index.html modulepreload에 없음'))
    return out

def rpc_names():
    names = set()
    for p in js_files():
        names |= set(re.findall(r"(?:rpc|act|load|snap)\('(world_[a-z0-9_]+)'", p.read_text()))
    return names

def db_checks(run):
    out = []
    my = json.loads(run(SQL['my_fight']))
    for k in fight_kinds():
        if f"'kind', '{k}'" not in my:
            out.append(('싸움 돌아가기', k, 'rules.js FIGHT_KINDS에 있는데 world_my_fight가 이 싸움을 돌려주지 않음'))
    for t in json.loads(run(SQL['purge'])):
        if t not in ACCOUNT_TABLES:
            out.append(('캐릭터 정리', t, 'world_character_purge에 없고 계정 몫 목록(ACCOUNT_TABLES)에도 없음'))
    for k in json.loads(run(SQL['notes'])):
        if k not in UNMUTABLE_NOTES:
            out.append(('알림 갈래', k, 'world_notify_group 갈래 없음(끌 수 없게 둘 것이면 UNMUTABLE_NOTES에)'))
    for f in json.loads(run(SQL['anon'])):
        if f not in ANON_OK:
            out.append(('권한', f, '로그인 없이 부를 수 있는 security definer'))
    callable_ = set(json.loads(run(SQL['callable'])))
    for f in sorted(rpc_names() - callable_):
        out.append(('권한', f, '화면이 부르는데 authenticated 실행 권한 없음(또는 함수 없음)'))
    for i in json.loads(run(SQL['unused'])):
        if i not in UNUSED_OK:
            out.append(('제작 소모처', i, '재료·어종인데 어느 제작법에도 안 쓰임'))
    for i in json.loads(run(SQL['hq_missing'])):
        if i not in HQ_SKIP:
            out.append(('우수품', i, '제작법 있는 장비·효과 소모품인데 우수품(_hq)이 없음'))
    for i in json.loads(run(SQL['no_source'])):
        if i not in NOSRC_OK:
            out.append(('얻는 곳', i, '재료인데 world_item_sources에 얻는 곳이 하나도 없음'))
    cos = (JS / 'cosmetics.js').read_text()
    cos += ''.join((JS / m).read_text() for m in re.findall(r"from '\./([\w/]+\.js)'", cos))
    for k in json.loads(run(SQL['cosmetics'])):
        if not re.search(rf"\b{k}\s*:", cos):
            out.append(('꾸미기 그림', k, 'world_cosmetic_catalog에 있는데 cosmetics.js에 그림(FRAMES·P·SCENE·SEALS)이 없음 → 화면에 아무것도 안 보임'))
    for l in json.loads(run(SQL['tool_gaps'])):
        out.append(('도구 사슬', l, 'world_tool_lines 단계가 중간에 빠짐'))
    acts = re.search(r"TASK_ACTS = \{(.*?)\};", (JS / 'changes.js').read_text(), re.S)
    known = set(re.findall(r"(\w+): /", acts.group(1))) if acts else set()
    for k in json.loads(run(SQL['task_kinds'])):
        if k not in known:
            out.append(('퀘스트 판', k, '할 일 갈래가 changes.js TASK_ACTS에 없음 → 현장 행동마다 퀘스트 판을 버림'))
    for i, n, t, lv in json.loads(run(SQL['gear_lv'])):
        if i not in GEAR_LV_OK and 1 <= t <= len(GEAR_LV) and lv != GEAR_LV[t - 1]:
            out.append(('장비 레벨', f'{i} {n}', f'{t}단계인데 장착 Lv{lv}(단계 표는 Lv{GEAR_LV[t - 1]}, 예외는 GEAR_LV_OK)'))
    for r, rl, il in json.loads(run(SQL['recipe_lv'])):
        out.append(('장비 레벨', r, f'제작법 Lv{rl}인데 완성품 장착 Lv{il}'))
    for t in json.loads(run(SQL['story_storage'])):
        out.append(('창고 넓히기', t, '본편 이야기 장인데 world_storage_rules().arcs에 창고 넓히기가 없음(확장팩마다 넣기로 함)'))
    for t in json.loads(run(SQL['bait'])):
        out.append(('명어 미끼', t, '미끼가 되는 물고기가 셋보다 적음'))
    for f, ids in json.loads(run(SQL['hq_read'])):
        if f not in HQ_OK_FN:
            out.append(('우수품', f, f'가방에서 {ids}을(를) 이름으로 읽는데 우수품 처리(world_item_base·_hq)가 없음'))
    hq = set(json.loads(run(SQL['hq_ids'])))
    for p in js_files():
        rel = p.relative_to(ROOT).as_posix()
        text = p.read_text()
        for i, line in enumerate(text.splitlines(), 1):
            for m in re.finditer(r"\[([^\[\]]*)\]", line):
                ids = re.findall(r"'([a-z][a-z0-9_]*)'", m.group(1))
                if sum(1 for x in ids if x in hq) < 2:
                    continue
                name = re.search(r'(?:const|let|var)\s+([A-Za-z_$][\w$]*)\s*=\s*$', line[:m.start()])
                if name and name.group(1) in HQ_OK_JS:
                    continue
                used = re.search(rf'\b{re.escape(name.group(1))}\b', '\n'.join(l for l in text.splitlines() if HQ_HELPERS.search(l))) if name else HQ_HELPERS.search(line)
                if not used:
                    out.append(('우수품', f'{rel}:{i}', '우수품이 있는 물품 목록인데 hq.js(withHq·haveOf·hqCount·baseOf …)를 거치지 않음'))
    for f in json.loads(run(SQL['search_path'])):
        out.append(('권한', f, 'security definer인데 search_path 고정 없음'))
    return out

ESLINT = 'eslint@8.57.0'

def undefined_names():
    files = [p.relative_to(ROOT).as_posix() for p in js_files()]
    cmd = ['npx', '--yes', ESLINT, '--no-eslintrc', '--env', 'browser,es2022', '--parser-options=sourceType:module',
           '--parser-options=ecmaVersion:2022', '--rule', '{"no-undef":"error","no-dupe-keys":"error","no-const-assign":"error"}', '-f', 'json', *files]
    try:
        r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=600)
        res = json.loads(r.stdout or '[]')
    except Exception as e:
        return [('이름 검사', 'eslint', f'돌리지 못함({e.__class__.__name__}) — 배포 전에 반드시 돌릴 것')]
    out = []
    for f in res:
        rel = pathlib.Path(f['filePath']).resolve().relative_to(ROOT).as_posix()
        for m in f['messages']:
            out.append(('이름 검사', f"{rel}:{m.get('line')}", m.get('message', '')))
    return out

def import_names():
    out = []
    exp_re = re.compile(r'export\s+(?:async\s+)?(?:function\*?|const|let|var|class)\s+([A-Za-z_$][\w$]*)')
    cache = {}
    def exports(path):
        if path not in cache:
            src = path.read_text() if path.exists() else ''
            names = set(exp_re.findall(src))
            for line in re.findall(r'^export\s+(?:const|let|var)\s+[^\n]*', src, re.M):
                names.update(re.findall(r'(?:^export\s+(?:const|let|var)\s+|,\s*)([A-Za-z_$][\w$]*)\s*=(?!=)', line))
            for grp in re.findall(r'export\s*\{([^}]*)\}', src):
                for part in grp.split(','):
                    part = part.strip()
                    if part:
                        names.add(part.split(' as ')[-1].strip())
            if re.search(r'export\s+default', src):
                names.add('default')
            cache[path] = names
        return cache[path]
    for p in js_files():
        src = p.read_text()
        for m in re.finditer(r"import\s*\{([^}]*)\}\s*from\s*'(\.[^']+)'", src):
            target = (p.parent / m.group(2)).resolve()
            have = exports(target)
            for part in m.group(1).split(','):
                name = part.strip().split(' as ')[0].strip()
                if name and name not in have:
                    line = src[:m.start()].count('\n') + 1
                    out.append(('가져오기', f'{p.relative_to(ROOT).as_posix()}:{line}', f'{name}은(는) {m.group(2)}에 없음'))
    return out

def main():
    args = sys.argv[1:]
    if args and args[0] == '--sql':
        for k, v in SQL.items():
            if k != 'callable':
                print(f'-- {k}\n{v};\n')
        names = ','.join(f"'{n}'" for n in sorted(rpc_names()))
        print(f"-- rpc\nselect coalesce(json_agg(x order by x), '[]') from unnest(array[{names}]) x where not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace and nspname = 'public' where p.proname = x and has_function_privilege('authenticated', p.oid, 'execute'));")
        return
    dsn = next((a.split('=', 1)[1] for a in args if a.startswith('--dsn=')), None)
    found = client_checks() + import_names() + undefined_names()
    if dsn:
        run = lambda q: subprocess.run(['psql', *dsn.split(), '-At', '-c', q], check=True, capture_output=True, text=True).stdout.strip() or '[]'
        found += db_checks(run)
    for kind, where, why in found:
        print(f'[{kind}] {where} — {why}')
    print(f'{len(found)}건' + ('' if dsn else ' (DB 점검은 --dsn=… 를 주면 함께 봄)'))
    sys.exit(1 if found else 0)

if __name__ == '__main__':
    main()
