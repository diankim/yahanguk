import json, os, re, sys

def strip(q):
    q = re.sub(r"--[^\n]*", " ", q)
    q = re.sub(r"/\*.*?\*/", " ", q, flags=re.S)
    q = re.sub(r"(\$[A-Za-z0-9_]*\$).*?\1", " ''", q, flags=re.S)
    q = re.sub(r"'(?:[^']|'')*'", "''", q)
    q = re.sub(r'"(?:[^"]|"")*"', "x", q)
    return q.lower()

BAD_WORDS = r"\b(insert|update|delete|merge|drop|alter|create|grant|revoke|truncate|do|call|execute|copy|vacuum|analyze|reindex|cluster|lock|refresh|comment|security|set|reset|begin|commit|rollback|savepoint|prepare|deallocate|listen|notify|unlisten|discard|import|into|load|checkpoint|nextval|setval)\b"
BAD_CALLS = r"(\bworld_\w*|\bfn_\w*|\bhandle_\w*|\bset_config|\bdblink\w*|\blo_\w*|\bpg_(terminate|cancel|reload|read|ls|stat_file|notify|switch|rotate|advisory|promote|create|drop|replication|logical|sleep|file)\w*|\bcurrval|\bhttp\w*)\s*\("
BAD_SCHEMAS = r"\b(net|cron|realtime|vault|supabase_functions|pgsodium|extensions|graphql|storage|auth)\s*\.\s*\w+\s*\("

def safe_fns():
    try:
        p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sql_readonly_fns.txt")
        return {l.strip() for l in open(p, encoding="utf-8") if l.strip()}
    except Exception:
        return set()

SAFE = safe_fns()

def mask_safe(s):
    s = re.sub(r"\b(?:public\s*\.\s*)?world_\w+_rules\s*\(\s*\)", "0", s)
    return re.sub(r"\b(?:public\s*\.\s*)?((?:world|fn)_\w+)\s*\(", lambda m: "safe_fn(" if m.group(1) in SAFE else m.group(0), s)

def one(s):
    s = s.strip()
    if not re.match(r"^\(*\s*(select|with|show|table|values|explain)\b", s):
        return False
    if re.search(BAD_WORDS, s) or re.search(BAD_CALLS, s) or re.search(BAD_SCHEMAS, s):
        return False
    return True

def readonly(q):
    parts = [p for p in mask_safe(strip(q)).split(";") if p.strip()]
    return bool(parts) and all(one(p) for p in parts)

try:
    d = json.load(sys.stdin)
    q = (d.get("tool_input") or {}).get("query") or ""
except Exception:
    sys.exit(0)
HEAVY = r"\b(world_duel_run|world_tourney_duel|world_gw_(resolve|act|start|begin|settle)|world_raid_(action|begin_fight|settle|tick)|world_pfight_(resolve|act)|world_expedition_(settle|start|complete)|world_mk_\w+|world_ug_\w+|world_dh_\w+|world_du_\w+|world_by_\w+|world_gg_\w+|yh_sim\w*)\s*\("
def heavy(q):
    s = strip(q)
    return bool(re.search(HEAVY, s)) or (bool(re.search(r"\bgenerate_series\s*\(", s)) and bool(re.search(r"\b(world|fn)_\w+\s*\(", s)))
if heavy(q):
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny", "permissionDecisionReason": "운영 DB에서 겨루기·보스·원정 계산이나 반복(generate_series) 시뮬레이션을 돌리지 않습니다 — 11/28 21:10 운영에서 겨루기 1,080판을 돌린 뒤 DB가 다시 켜져 게임이 끊김. 로컬 복제 DB에서 돌리세요(CLAUDE.md §17 테스트 기준)."}}))
    sys.exit(0)
if readonly(q):
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "allow", "permissionDecisionReason": "읽기만 하는 SELECT"}}))
