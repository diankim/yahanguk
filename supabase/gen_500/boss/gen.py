import json, os, copy

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'out', 'b_boss.sql')
HEAD = open(os.path.join(HERE, '..', '..', 'gen_400', 'dohaesu', 'head.sql')).read()

DPS = {"analyst": 625, "spearman": 562, "exorcist": 530, "formation": 530, "medic": 529, "sealmaster": 529, "scout": 514, "tamer": 514, "bloodknight": 478, "artificer": 452}

COMMON = {
    "engine": "mb", "lv": 55, "min": 18, "hp_min": 9600, "hp_n": [1, 1.3, 1, 1], "raw_n": [0.6, 0.7, 0.8, 0.85], "raw": [34, 3], "enrage": 0.25,
    "first": {"gil": 3000, "xp": 0.5}, "again": {"gil": 180, "xp": 0.05}, "fail": {"dur": 10, "er": 10}, "falls": 10, "xp_cap_lv": 55,
    "hard_min": 2,
    "dps": {"ref": DPS, "hp_k": 155, "cuts": [25, 48, 73], "cut_enrage": 1, "spec": "Lv55 · 10단계 무기 +10 · 10단계 방어구 한 벌 · 기술 55"},
}

CX_RING = [2, 3, 4, 6, 10, 11, 15, 16, 20, 22, 23, 24]
CX_BOARD = {
    "w": 5, "h": 5, "block": [1, 5, 21, 25], "start": [7, 9, 17, 19], "side": [8, 18], "ring": CX_RING, "around": [7, 8, 9, 11, 15, 17, 18, 19],
    "tags": {"side": [8, 18], "body": [12, 13, 14], "ring": CX_RING},
    "gone_fall": "inside", "grip": ["press", "call"], "mech_mul": 0.45, "aoe_every": 4, "mark_hurt": 20,
    "fall": {
        "inside": {"cells": [12, 13, 14], "to": "inside", "rounds": 3, "story_rounds": 2, "drain": 6, "back": [18, 8, 17, 19, 7, 9],
                   "free": {"act": "call", "at": "side", "where": "옆구리 칸(빛나는 칸)에 서야 부르는 이름이 몸 안까지 닿습니다."},
                   "say": "천형수의 몸에 엉겨 붙었습니다! 옆구리 칸에서 누군가 이름을 불러 주어야 빠져나옵니다.",
                   "freed": "부르는 소리에 엉긴 살 밖으로 빠져나왔습니다.",
                   "late": "끝내 아무도 이름을 부르지 못해", "lost": {"regain": 3},
                   "spit": {"hurt": 40, "rounds": 2, "deal": 0.7, "regain": 3, "say": "모두가 천형수의 몸에 엉겨 붙자, 천형수가 숨이 막혀 켁켁거리며 엉긴 이들을 한꺼번에 뱉어 냅니다! 숨이 막힌 채 바닥에 나뒹굽니다(2라운드 동안 주는 피해 −30%)."}},
        "out:inside": {"lost": "천형수의 몸에 완전히 엉겨 붙었습니다."},
    },
    "sides": {"a": [2, 3, 4, 6, 7, 8, 9, 10], "b": [16, 17, 18, 19, 20, 22, 23, 24], "mul": 0.5},
    "stack": {"hurt": 15, "max": 3, "pin_at": 3, "decay": 4, "full_say": "엉김이 세 겹으로 굳었습니다. 다음 라운드에는 옮겨 서지 못합니다.", "pin_say": "엉긴 살이 굳어 옮겨 서지 못했습니다."},
    "mimic": {"guard": 15, "heal": 1, "atk": 15, "say": {
        "guard": "엉겨 든 몸 하나가 천형수의 살갗을 방패처럼 단단하게 만든다. 주는 피해가 줄어든다.",
        "heal": "엉겨 든 몸 하나가 천형수 안에서 상처를 아물린다. 라운드마다 기세를 조금씩 되찾는다.",
        "atk": "엉겨 든 몸 하나가 천형수의 발에 힘을 보탠다. 받는 피해가 늘어난다."}},
    "mechs": {},
    "seq": [],
}

def cx_mechs(story=False):
    br = lambda every: {"type": "sweep", "dir": "T13", "n": 1, "every": every, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale",
                        "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다." + ("" if story else " (바깥 고리가 먹힐 수 있다)"),
                        "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려",
                        "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}
    m = {
        "breath4": br(4), "breath3": br(3), "breath2": br(2),
        "exhale": {"type": "sweep", "dir": "A13", "n": 1, "every": 999, "off": 0, "left": 1, "raw": 8, "ungone": True,
                   "hit": "천형수가 숨을 내뱉는다! 먼지가 방 안을 훑고 모두 바깥으로 밀려난다.", "why": "날숨에 밀려"},
        "feet": {"type": "zone", "from": "around", "cells": 2 if story else 3, "raw": 14 if story else 40, "mark": not story, "every": 4, "off": 2, "left": 3,
                 "tell": "엉킨 발들이 들린다. 숫자가 찬 칸을 짚을 것이다.", "hit": "엉킨 발이 {c}번 칸을 짚습니다!", "why": "짚는 발에"},
        "breathe": {"type": "point", "groups": [[8], [18]], "n": 2, "need": "any", "hit_mul": 18 if story else 24, "every": 5, "off": 3, "left": 3, "clear": ["breath4", "breath3", "breath2"],
                    "tell": "옆구리가 굳는다. 옆구리 칸에서 숨을 틔워 줄 때다.", "ok": "옆구리를 짚어 숨을 틔워 주었습니다. 천형수가 크게 숨을 몰아쉬며 휘청입니다.",
                    "fail": "아무도 숨을 틔워 주지 않았습니다. 굳은 숨이 그대로 몸 안에 갇힙니다.", "regain": 0, "raw": 0},
    }
    if not story:
        m["mark"] = {"type": "pair", "mode": "split", "raw": 15, "every": 6, "off": 3, "left": 3,
                     "tell": "두 사람의 이름 위에 같은 표식이 번진다. 한 사람은 몸 위쪽, 한 사람은 몸 아래쪽으로 갈라 서야 한다.",
                     "bad": "표식이 겹쳐 두 사람의 몸이 한데 엉기려 듭니다.", "good": "몸 위아래로 갈라 선 두 사람 사이에서 표식이 흐려졌습니다.", "why": "엉기는 표식에"}
    m["stifle"] = {"type": "point", "groups": [[8], [18]], "n": 2, "need": "any" if story else "all", "hit_mul": 18 if story else 24, "every": 8, "off": 1, "left": 3, "clear": ["hold_pull"],
                   "tell": "숨이 멎는다! 들숨이 끝나지 않는다. " + ("옆구리 칸에서 숨을 틔워야 한다." if story else "옆구리 두 칸 모두에서 숨을 틔워야 한다."),
                   "ok": "멎었던 숨이 컥 하고 돌아왔습니다. 천형수의 몸이 크게 출렁입니다.", "fail": "숨을 틔우지 못했습니다. 컥 — 막힌 숨이 한꺼번에 터지며 방 안을 때립니다.",
                   "regain": 0 if story else 5, "raw": 30 if story else 60, "why": "터진 숨에"}
    m["hold_pull"] = {"type": "sweep", "dir": "T13", "n": 1, "every": 8, "off": 1, "left": 1, "rep": 3, "hit": "들숨이 멈추지 않는다! 몸 쪽으로 한 칸 더 끌려간다.", "why": "멎은 숨에 끌려",
                      "skipped": "숨이 돌아와 끌어당기던 힘이 풀렸다."}
    return m

CX_SEQ = [
    {"at": 100, "m": ["breath4", "feet", "aoe", "breathe"]},
    {"at": 87.5, "m": ["breath4", "feet", "aoe", "breathe", "mark"], "say": "천형수의 몸에서 지워진 이름들이 표식처럼 번진다."},
    {"at": 75, "m": ["breath3", "feet", "aoe", "breathe", "mark"], "say": "숨이 빨라진다. 들숨마다 바깥 고리가 엉긴 살 속으로 잠긴다."},
    {"at": 50, "m": ["breath3", "feet", "aoe", "breathe", "mark"]},
    {"at": 37.5, "m": ["breath2", "feet", "aoe", "breathe", "mark"], "say": "숨이 더 가빠진다."},
    {"at": 25, "m": ["feet", "mark", "stifle", "hold_pull", "aoe"], "say": "옆구리가 올라오다 중간에서 굳는다. 숨이 멎으려 한다!"},
]
CX_STORY_SEQ = [
    {"at": 100, "m": ["breath4", "feet"]},
    {"at": 66, "m": ["breath4", "feet", "breathe"], "say": "옆구리가 굳는다. 숨을 틔워 줄 자리가 보인다."},
    {"at": 33, "m": ["breath4", "feet", "stifle", "hold_pull"], "say": "숨이 멎으려 한다!"},
]

SG_DRY = [1, 7, 13, 19]
SG_BOARD = {
    "w": 6, "h": 4, "block": [11, 17], "start": [2, 8, 14, 20], "dry": SG_DRY, "front": [3, 4, 5, 9, 10, 15, 16, 21, 22, 23], "back": [102, 103, 106, 107],
    "sub": {"w": 4, "h": 2, "base": 100, "start": 101, "gates": [104, 108], "open": True},
    "tags": {"dry": SG_DRY, "wall": [6, 12, 18, 24], "boss": [11, 17]},
    "gone_fall": "beyond", "grip": ["press"], "mech_mul": 0.45, "aoe_every": 4,
    "far": {"cells": SG_DRY, "mul": 0.5},
    "fall": {
        "beyond": {"cells": [6, 12, 18, 24], "to": "beyond", "enter": True, "enter_why": "제 발로 벽에 몸을 던져", "rounds": 6, "story_rounds": 2, "back": SG_DRY,
                   "say": "벽에 끌려 방벽 너머로 넘어갔습니다! 6라운드 안에 돌아오는 틈에 서야 합니다.",
                   "freed": "돌아오는 틈을 지나 마른 턱으로 굴러 나왔습니다.", "late": "끝내 돌아오는 틈을 찾지 못해"},
        "out:beyond": {"lost": "방벽 너머 깊이 끌려 들어갔습니다."},
    },
    "hold": {"cells": SG_DRY, "reach": [4, 10, 16, 22, 5, 23], "by": "사슬을 붙잡고 "},
    "heave": {"raw": 20, "why": "들썩이는 돌에", "say": "들썩이는 돌을 밟아 넘어졌습니다. 다음 라운드에는 옮겨 서지 못합니다."},
    "mechs": {}, "seq": [],
}

def sg_mechs(story=False):
    pick = ["front"] if story else ["front", "back"]
    m = {
        "slide": {"type": "sweep", "dir": "E", "n": 1, "every": 3, "off": 1, "left": 2, "safe": "dry",
                  "tell": "바닥의 모래가 벽 쪽으로 쓸리기 시작한다. 마른 턱에 서거나, 손을 잡거나, 버텨야 한다.",
                  "hit": "바닥이 벽 쪽으로 기웁니다! 마른 턱 밖의 모두가 벽 쪽으로 쓸려 갑니다.", "why": "쓸리는 바닥에"},
        "anchor": {"type": "point", "pick": pick, "n": 1, "need": "all", "hit_mul": 18 if story else 30, "every": 6, "off": 3, "left": 3 if story else 5,
                   "tell": "바위손의 등에서 빛줄기가 팽팽해진다. 닻 칸에서 「당김 끊기」를 해야 한다." + ("" if story else " (앞면과 벽 너머의 뒷면을 같은 라운드에)"),
                   "ok": "빛줄기를 끊었습니다! 당김이 크게 흔들립니다.", "fail": "빛줄기를 다 끊지 못했습니다. 당김이 되살아나고 다음 쓸림이 거세집니다.",
                   "regain": 0 if story else 2, "raw": 0, "boost": True,
                   **({} if story else {"duo": {"pick": ["front"], "tell": "바위손의 등에서 빛줄기가 팽팽해진다. 닻 칸에서 「당김 끊기」를 해야 한다. (둘이 싸울 때는 앞면만)"}})},
        "hand": {"type": "tank", "raw": 30 if story else 55, "push": "E", "every": 6, "off": 4, "left": 2,
                 "tell": "바위손이 손을 바꿔 댄다. 가장 앞에 선 이를 벽 쪽으로 쓸어 낸다.", "hit": "바위손의 손이 {n}을(를) 벽 쪽으로 쓸어 냅니다!", "why": "바꿔 대는 손에"},
    }
    if not story:
        m["debris"] = {"type": "line", "raw": 35, "push": "W", "brace_stop": True, "every": 5, "off": 2, "left": 2,
                       "tell": "벽 쪽에서 끌려온 문짝과 널판이 한 줄로 날아온다.", "hit": "끌려온 널판이 한 줄을 쓸고 지나갑니다!", "why": "날아온 널판에",
                       "unhold": "날아온 널판에 잡은 손이 풀렸습니다.", "stop_say": "버티며 받아 낸 널판이 그 자리에 걸렸습니다. 다음 쓸림 한 번을 막아 줍니다."}
        m["collapse"] = {"type": "point", "picks": [["back"], ["back"], ["front"], ["front"]], "n": 4, "seq": True, "adj": True, "need": "all", "hit_mul": 24, "every": 12, "off": 1, "left": 3,
                         "tell": "벽이 무너진다! 빛줄기 넷이 번호 순으로 당겨진다 — 먼저 벽 너머 뒷면 둘(붙은 칸), 그다음 앞면 둘, 한 라운드에 하나씩.",
                         "ok": "번호 맞춰 빛줄기 하나를 끊었습니다.", "fail": "빛줄기를 놓쳤습니다. 무너지는 벽이 더 세게 당깁니다.", "regain": 2, "raw": 30, "boost": True, "why": "당기는 벽에"}
        m["slide_fast"] = {"type": "sweep", "dir": "E", "n": 1, "every": 1, "off": 0, "left": 1, "safe": "dry",
                           "hit": "무너지는 벽이 라운드마다 바닥을 끌어당깁니다!", "why": "무너지는 벽에"}
    return m

SG_SEQ = [
    {"at": 100, "m": ["slide", "anchor", "aoe"]},
    {"at": 87.5, "m": ["slide", "anchor", "aoe"], "say": "디뎠다가 떠난 돌이 들썩이기 시작한다."},
    {"at": 75, "m": ["slide", "anchor", "debris", "aoe"], "say": "벽 쪽에서 끌려온 것들이 날아오기 시작한다."},
    {"at": 50, "m": ["slide", "anchor", "debris", "hand", "aoe"], "say": "바위손이 손을 바꿔 대기 시작한다."},
    {"at": 37.5, "m": ["slide", "anchor", "debris", "hand", "aoe"]},
    {"at": 25, "m": ["slide_fast", "collapse", "hand", "aoe"], "on": {"gone": [5, 23], "push": "W", "push_say": "발밑의 벽 앞 줄이 무너져 한 칸 물러났습니다."}, "why": "무너지는 벽 앞 줄에", "say": "벽 앞 줄이 무너진다! 판이 한 줄 좁아지고, 당김이 멈추지 않는다."},
]
SG_STORY_SEQ = [
    {"at": 100, "m": ["slide", "anchor"]},
    {"at": 66, "m": ["slide", "anchor", "hand"], "say": "바위손이 손을 바꿔 대기 시작한다."},
    {"at": 33, "m": ["slide", "anchor", "hand"], "say": "벽이 더 세게 당긴다."},
]

def boss(key, extra):
    r = copy.deepcopy(COMMON)
    r.update(extra)
    return r

CX = boss('cheonhyeong', {
    "raw_n": [0.6, 0.85, 0.8, 0.85], "hp_n": [1, 1.5, 1, 1],
    "name": "천형수", "who": "천형수", "fight": "갈무리 터", "place": "갈무리 터", "arc": "수결전", "region": "rb_vault", "ev": "cx_win",
    "quest": "nrq_5", "quest_name": "본편 「수결전」 5장", "story_gate": "nrq_6:2", "hard_quest": "nrq_6", "hard_quest_name": "본편 「수결전」 6장",
    "modes": {"story": "이야기판", "hard": "깊은 보관실"},
    "phases": ["들숨", "지운 이름", "삼키는 숨", "엉긴 몸", "가쁜 숨", "숨 멎음"],
    "mech_names": {"breath4": "들숨·날숨", "breath3": "들숨·날숨", "breath2": "들숨·날숨", "exhale": "날숨", "feet": "엉킨 발", "breathe": "숨 틔우기", "mark": "이름 지운 표식",
                   "stifle": "숨 멎음", "hold_pull": "멎은 숨", "aoe": "온몸 들썩임"},
    "btn": {"press": "숨 틔우기", "call": "이름 부르기"},
    "say": {"begin": ["보관실 가운데에서 한 몸에 붙은 여러 발이 돌을 짚는다. 숨을 들이쉴 때마다 어깨와 옆구리가 함께 들린다.",
                      "천형수는 아파서 몸부림치는 것뿐이다. 숨을 막지 않게, 옆구리를 짚어 숨을 틔우며 가라앉히자. 몸 쪽으로 끌려 들어가면 엉겨 붙는다."],
            "idle": "천형수의 옆구리가 낮게 오르내린다. 눅눅한 온기가 바닥에 고인다.",
            "aoe": "천형수가 온몸을 들썩입니다! 엉킨 발이 한꺼번에 바닥을 구릅니다.", "aoe_why": "들썩이는 몸에",
            "all_lost": "모두 천형수의 몸에 엉겨 붙었습니다. 보관실에 거친 숨소리만 남습니다.",
            "all_out": "모두가 물러났습니다. 천형수의 숨이 다시 거칠어집니다.", "timeout": "시간이 다 되었습니다. 천형수가 보관실 깊은 곳으로 몸을 웅크립니다.",
            "cut_bad": "제때 숨을 고르게 해 주지 못했습니다. 천형수의 몸부림이 거세집니다(받는 피해가 늘어납니다).",
            "cut_good": "제때 숨을 고르게 해 주었습니다. 몸부림이 잦아듭니다.", "low": "천형수의 숨이 느려진다. 엉긴 발들이 하나씩 바닥에 내려앉는다.",
            "press_miss": "지금은 그 칸에서 숨을 틔울 때가 아닙니다.",
            "win_title": "천형수의 숨을 돌려주었습니다", "fail_title": "천형수 앞에서 밀려났습니다", "fail": "엉킨 발에 밀려 보관실 밖으로 물러났습니다.",
            "story_first": "갈무리 터에서 천형수의 숨을 고르게 돌려주었습니다.", "story_again": "갈무리 터에서 다시 한 번 천형수의 숨을 고르게 돌려주었습니다.",
            "first": "천형수의 숨을 처음으로 돌려주었습니다.", "again": "천형수의 숨을 돌려주었습니다", "ev": "이(가) 갈무리 터에서 천형수의 숨을 돌려주었습니다.",
            "end_win": "천형수의 옆구리가 길게 오르내린다. 거칠던 숨이 고르게 돌아오고, 엉킨 발들이 차례로 바닥에 내려앉는다.",
            "invite_title": "천형수 · 함께 싸우기", "invite": "이(가) 갈무리 터에서 천형수 앞에 섰습니다. 60초 안에 합류하세요."},
    "tips": ["판: 보관실 5×5칸. 가운데 세 칸이 천형수의 몸, 그 위아래 빛나는 칸이 옆구리다. 한 라운드에 가로·세로 바로 옆 칸으로 한 칸 옮겨 선다.",
             "들숨·날숨: 숫자가 0이면 모두 몸 쪽으로 한 칸 끌리고, 다음 라운드 날숨에 바깥으로 한 칸 밀린다. 「버티기」면 한 칸 덜. 몸 칸으로 끌려 들어가면 엉겨 붙는다.",
             "바깥 고리: 셋째 구간부터 들숨에 벽가 칸이 엉긴 살 속으로 잠긴다. 그 칸에 서 있으면 엉겨 붙는다.",
             "엉겨 붙음: 몸 안에 갇혀 행동할 수 없고 체력이 깎인다. 동료가 옆구리 칸에서 「이름 부르기」로 불러 주면 빠져나온다. 3라운드 안에 못 부르면 그 싸움에서 빠지고, 천형수가 그 사람의 재주를 흉내 낸다.",
             "숨 틔우기: 옆구리가 굳는 ! 라운드에 옆구리 칸에서 하면 크게 휘청이고 다음 들숨 하나를 건너뛴다.",
             "한 몸: 몸 위쪽과 아래쪽 양쪽에서 함께 쳐야 제 피해가 들어간다(한쪽뿐이면 절반).",
             "이름 지운 표식: 표식이 붙은 두 사람은 한 사람은 몸 위쪽, 한 사람은 몸 아래쪽으로 갈라 서야 한다. 못 하면 엉김이 쌓이고, 세 겹이면 한 라운드 옮겨 서지 못한다.",
             "숨 멎음(마지막 구간): 들숨이 세 라운드 이어진다. 옆구리 두 칸 모두에서 숨을 틔워야 돌아온다."],
    "board": dict(CX_BOARD, mechs=cx_mechs(), seq=CX_SEQ),
    "story": {"phases": ["들숨", "굳은 옆구리", "숨 멎음"], "min": 30, "round_s": 60, "hp_min": 13000, "hp_k": 40, "raw": [12, 2], "first": {"gil": 1300},
              "board": {"mech_mul": 1, "fall_hp": 40, "sides": {"a": [], "b": [], "mul": 1}, "stack": False, "mechs": cx_mechs(True), "seq": CX_STORY_SEQ, "aoe_every": 0}},
    "first": {"gil": 3000, "xp": 0.5, "furniture_name": "갈무리 보관함"},
    "both": {"with": "sugyeja", "name_style": "ns:1050", "name_style_name": "숨결"},
})

SG = boss('sugyeja', {
    "name": "수계자", "who": "수계자", "fight": "방벽 안", "place": "방벽 안", "arc": "수결전", "region": "nk_wall", "ev": "sg_win",
    "quest": "nrq_13", "quest_name": "본편 「수결전」 13장", "story_gate": "nrq_14:3", "hard_quest": "nrq_14", "hard_quest_name": "본편 「수결전」 14장",
    "modes": {"story": "이야기판", "hard": "깊은 방벽"},
    "gauge": "당김", "hp_n": [1, 1.5, 1, 1],
    "phases": ["당김", "들썩이는 돌", "끌려온 것", "손 바꿔 대기", "팽팽한 빛줄기", "무너지는 벽"],
    "mech_names": {"slide": "쓸림", "anchor": "빛줄기 닻", "hand": "손 바꿔 대기", "debris": "끌려온 것", "collapse": "무너지는 벽", "slide_fast": "무너지는 벽", "aoe": "벽 울림"},
    "btn": {"press": "당김 끊기", "hold": "손 잡기"},
    "say": {"begin": ["바위손이 두 손으로 벽을 받친 채 이를 악문다. 그 등에서 벽으로 빛줄기가 팽팽하게 당겨지고, 바닥의 물과 모래가 벽 쪽으로 쓸린다.",
                      "바위손은 치지 않는다. 벽이 수계자의 몸을 빌려 당기는 빛줄기를 끊어 당김을 꺾자. 벽에 끌려 들어가면 방벽 너머로 넘어간다."],
            "idle": "벽 틈에서 찬 바람이 새어 나온다. 바위손이 숨을 고르며 손등을 벽에 붙인다.",
            "aoe": "벽 전체가 웅 울립니다! 바닥의 돌이 한꺼번에 들썩입니다.", "aoe_why": "벽 울림에",
            "all_lost": "모두 방벽 너머로 끌려 들어갔습니다. 빛줄기가 더 팽팽하게 당겨집니다.",
            "all_out": "모두가 물러났습니다. 바닥이 다시 벽 쪽으로 쓸립니다.", "timeout": "시간이 다 되었습니다. 벽이 바위손을 더 깊이 끌어안습니다.",
            "cut_bad": "제때 당김을 꺾지 못했습니다. 벽이 더 세게 당깁니다(받는 피해가 늘어납니다).",
            "cut_good": "제때 당김을 꺾었습니다. 빛줄기가 느슨해집니다.", "low": "빛줄기가 하나씩 끊어져 바들바들 떤다. 당김이 거의 멎어 간다.",
            "press_miss": "지금은 그 칸에서 끊을 빛줄기가 없습니다.",
            "win_title": "수계자의 당김을 끊었습니다", "fail_title": "방벽 앞에서 밀려났습니다", "fail": "당김에 밀려 방벽 앞에서 물러났습니다.",
            "story_first": "방벽 안에서 수계자의 당김을 끊었습니다. 바위손은 다치지 않았습니다.", "story_again": "방벽 안에서 다시 한 번 수계자의 당김을 끊었습니다.",
            "first": "수계자의 당김을 처음으로 끊었습니다.", "again": "수계자의 당김을 끊었습니다", "ev": "이(가) 방벽 안에서 수계자의 당김을 끊었습니다.",
            "end_win": "마지막 울림이 쿠웅 하고 벽을 타고 빠져나간다. 발목을 끌던 물이 털썩 주저앉듯 멎고, 끊어진 빛줄기가 하나씩 돌 안으로 감겨 들어간다.",
            "invite_title": "수계자 · 함께 싸우기", "invite": "이(가) 방벽 안에서 수계자 앞에 섰습니다. 60초 안에 합류하세요."},
    "tips": ["판: 방벽 앞 6×4칸과 벽 너머 4×2칸. 오른쪽 끝이 벽, 왼쪽 끝이 마른 턱이다. 바위손은 치지 않는다 — 게이지는 「당김」이다.",
             "쓸림: 숫자가 0이면 마른 턱 밖의 모두가 벽 쪽으로 한 칸 쓸린다. 「버티기」·손 잡기 사슬이면 제자리. 마른 턱에서는 공격이 절반만 닿는다.",
             "벽 너머: 벽으로 끌려 들어가면 벽 너머 판으로 넘어간다. 6라운드 안에 「돌아오는 틈」(벽 너머 오른쪽 끝 두 칸, 늘 열려 있다)에 서야 마른 턱으로 돌아온다. 못 가면 그 싸움에서 빠진다. 벽 너머에서는 수계자에게 공격이 닿지 않는다.",
             "손 잡기: 이웃 칸끼리 손을 잡아 사슬을 이으면, 사슬 한쪽 끝이 마른 턱에 닿아 있는 동안 쓸리지 않는다. 사슬이 벽 앞까지 닿으면 벽 너머에서 손 잡기를 한 동료가 사슬로 돌아온다.",
             "빛줄기 닻: ! 라운드에 닻 칸에서 「당김 끊기」. 깊은 판은 앞면과 벽 너머 뒷면을 같은 라운드에 함께 끊어야 끊어진다 — 한 사람은 일부러 벽 너머로 가야 한다.",
             "들썩이는 돌: 지난 라운드에 떠난 칸을 다시 밟으면 넘어져 다음 라운드에 못 움직인다.",
             "끌려온 것: 한 줄을 쓸고 지나가며 잡은 손을 풀고 한 칸 민다. 「버티기」로 받으면 그 자리에 걸려 다음 쓸림 한 번을 막아 준다.",
             "무너지는 벽(마지막 구간): 벽 앞 줄이 무너지고 라운드마다 쓸린다. 빛줄기 넷(먼저 벽 너머 뒷면 둘이 붙은 칸에, 그다음 앞면 둘)을 번호 순으로 한 라운드에 하나씩 끊어야 멈춘다."],
    "board": dict(SG_BOARD, mechs=sg_mechs(), seq=SG_SEQ),
    "story": {"phases": ["당김", "손 바꿔 대기", "팽팽한 빛줄기"], "min": 30, "round_s": 60, "hp_min": 14000, "hp_k": 40, "raw": [12, 2], "first": {"gil": 1500},
              "board": {"mech_mul": 1, "fall_hp": 40, "heave": False, "mechs": sg_mechs(True), "seq": SG_STORY_SEQ, "aoe_every": 0}},
    "first": {"gil": 3000, "xp": 0.5, "furniture_name": "바위손 받침돌"},
    "both": {"with": "cheonhyeong", "name_style": "ns:1050", "name_style_name": "숨결"},
})


CX["say"].update({
    "wipe": "이야기꾼의 말로는 천형수가 방 안의 모두를 한 몸으로 부르려 했다고 한다 — 「하나로 불린 날」. 한 사람이 몸 안으로 끌려 들어간다! 옆구리 두 칸을 번호 순으로 한 라운드에 하나씩 틔워야 한다.",
    "wipe_lost": "이야기꾼의 말로는 끝내 그 이름을 불러 주지 못해, 모두가 한 몸으로 엉겨 버렸다고 한다.",
    "wipe_fail": "이야기꾼의 말로는 번호 맞춰 숨을 틔우지 못해, 방 안의 숨이 한꺼번에 멎었다고 한다.",
    "wipe_done": "옆구리 두 칸이 번갈아 트이며 천형수가 길게 숨을 내쉰다. 「하나로 불린 날」을 넘겼다.",
    "ug_begin": "이야기꾼의 말로는 보관실 천장까지 엉킨 발이 닿았다고 한다. 천형수가 숨 한 번에 방 안을 통째로 들이마신다."})
SG["say"].update({
    "wipe": "이야기꾼의 말로는 벽이 바위손을 통째로 끌어안으려 했다고 한다 — 「손을 떼는 날」. 빛줄기 넷을 번호 순으로(벽 너머 뒷면 둘, 그다음 앞면 둘) 끊어야 한다. 그다음 앞줄이 또 한 줄 무너지고, 벽이 마지막으로 당길 때 모두 마른 턱이나 마른 턱에 닿은 사슬 위에 있어야 한다.",
    "wipe_lost": "이야기꾼의 말로는 벽 너머로 넘어간 이를 끝내 데려오지 못해, 벽이 그 이름까지 끌어갔다고 한다.",
    "wipe_fail": "이야기꾼의 말로는 손을 떼지 못한 이가 있어, 벽이 모두를 한꺼번에 끌어갔다고 한다.",
    "wipe_done": "마지막 빛줄기가 끊어지고 모두가 마른 턱에 발을 디뎠다. 「손을 떼는 날」을 넘겼다.",
    "ug_begin": "이야기꾼의 말로는 방벽이 하늘 끝까지 솟아 있었다고 한다. 바위손이 그 벽을 혼자 받치고 서 있다."})

CX_WIPE = {
    "wipe_engulf": {"type": "engulf", "fall": "inside", "why": "하나로 불리는 숨에"},
    "wipe_breathe": {"type": "point", "groups": [[8], [18], [8], [18]], "n": 4, "seq": True, "need": "all", "hit_mul": 24, "left": 3, "every": 999, "off": 0,
                     "tell": "옆구리가 번갈아 굳는다! 번호 순으로 한 라운드에 하나씩 숨을 틔워야 한다.",
                     "ok": "번호 맞춰 옆구리 하나를 틔웠습니다.", "fail": "번호 맞춰 숨을 틔우지 못했습니다.", "regain": 0, "raw": 0,
                     "soft": {"why": "휩쓴 숨", "hurt": 50, "regain": 5, "say": "그 옆구리에 닿을 수 있는 이가 없었습니다. 막힌 숨이 방 안을 크게 휩쓸지만, 숨이 멎지는 않았습니다."}},
}
SG_WIPE = {
    "wipe_gone": {"type": "gone", "cells": [4, 10, 16, 22], "left": 10, "every": 999, "off": 0, "tell": "벽 앞 줄이 또 한 줄 흔들린다. 숫자가 다 되면 그 줄이 무너진다.", "hit": "벽 앞 줄이 또 한 줄 무너진다! 무너진 칸에 선 이는 벽 너머로 떨어진다.", "why": "무너지는 줄에"},
    "wipe_anchor": {"type": "point", "picks": [["back"], ["back"], ["front_w"], ["front_w"]], "n": 4, "seq": True, "adj": True, "need": "all", "hit_mul": 24, "left": 5, "every": 999, "off": 0,
                    "tell": "빛줄기 넷이 번호 순으로 당겨진다 — 벽 너머 뒷면 둘, 그다음 앞면 둘, 한 라운드에 하나씩.",
                    "ok": "번호 맞춰 빛줄기 하나를 끊었습니다.", "fail": "번호 맞춰 빛줄기를 끊지 못했습니다.", "regain": 0, "raw": 0,
                    "soft": {"why": "당기는 벽", "hurt": 50, "regain": 5, "say": "그 빛줄기에 닿을 수 있는 이가 없었습니다. 벽이 크게 당기지만, 모두를 끌어가지는 못했습니다."}},
    "wipe_check": {"type": "check", "cells": "dry", "left": 12, "every": 999, "off": 0,
                   "tell": "벽이 마지막으로 당긴다! 그때 모두 마른 턱이나 마른 턱에 닿은 사슬 위에 있어야 한다.",
                   "ok": "모두 손을 떼고 마른 턱에 섰습니다.", "fail": "아직 마른 턱 밖에 남아 있습니다."},
}
UG_DPS = {"ref": DPS, "hp_k": 155, "spec": COMMON["dps"]["spec"]}
UG_COMMON = {"min": 35, "raw": [34, 3], "raw_n": [0.6, 0.7, 0.8, 0.85], "hp_min": 9600, "items": 3, "rest_hp": 30, "rest_rounds": 2,
             "tip": "역할을 나눠 둘 이상이 함께 가야 깰 수 있습니다 — 몰아칠 사람(공격)에 더해, 노림을 받아 버티거나 돕는 사람(방패·보조) 또는 돌볼 사람(치유)을 함께 꾸리세요.",
             "dps": UG_DPS}
CX["ultimate"] = dict(UG_COMMON, hp_n=[1, 1.3, 1, 1],
    acts=[{"boss": "cheonhyeong", "cuts": [25, 48, 73], "name": "천형수", "rounds": 95}, {"boss": "sugyeja", "cuts": [40, 75, 105], "name": "수계자", "rounds": 130}],
    board={"hide": True, "hand_mul": 0.6, "mechs": dict(cx_mechs(), **CX_WIPE), "wipe": ["wipe_engulf", "wipe_breathe"], "wipe_easy": []})
SG_UG_MECHS = sg_mechs()
SG_UG_MECHS["anchor"] = dict(SG_UG_MECHS["anchor"], pick=["front"], tell="바위손의 등에서 빛줄기가 팽팽해진다. 닻 칸에서 「당김 끊기」를 해야 한다.")
SG_UG_MECHS["collapse"] = dict(SG_UG_MECHS["collapse"], picks=[["front"], ["front"], ["front"], ["front"]], tell="벽이 무너진다! 앞면 빛줄기 넷이 번호 순으로 당겨진다 — 한 라운드에 하나씩.")
SG["ultimate"] = dict(UG_COMMON, hp_n=[1, 0.7, 1, 1], raw=[26, 3],
    dps=dict(UG_DPS, hp_k=80),
    board={"hide": True, "hand_mul": 0.6, "front_w": [3, 9, 15, 21], "mech_mul": 0.35, "mechs": dict(SG_UG_MECHS, **SG_WIPE), "wipe": ["wipe_gone", "wipe_anchor", "wipe_check"], "wipe_easy": []})
CX["modes"]["ultimate"] = "무용담"
SG["modes"]["ultimate"] = "무용담"
UG_BOARD = {"boss": "cheonhyeong", "name": "무용담 · 천형수", "token": "ug_tok_cheonhyeong", "token_name": "숨결 패", "region": "rb_vault", "open_quest": "nrq_15", "level": 55,
            "token_desc": "무용담 「천형수」를 깨고 얻은 숨결 패 하나다. 보관실의 숨소리와 방벽의 당김이 한 장에 새겨져 있다. 무용담 교환에서 수결전의 물건으로 바꾼다."}

for b in (CX, SG):
    b['board']['fall'] = {k: v for k, v in b['board']['fall'].items()}

def J(x): return "$j$" + json.dumps(x, ensure_ascii=False) + "$j$::jsonb"

def P(fn, old, new, n=1):
    return f"select pg_temp.yh_patch('{fn}',\n  $o${old}$o$,\n  $n${new}$n$, {n});\n"

MB = "public.world_mb_on(f.boss_id)"
R = "public.world_boss_rules() -> f.boss_id"
patches = []
UGP = []
UGP += [
    P('public.world_ug_begin_act(uuid,integer)', "  elsif act ->> 'boss' = 'dohaesu' then\n    perform public.world_dh_begin(p_fight, n);",
      "  elsif public.world_mb_on(act ->> 'boss') then\n    perform public.world_mb_begin(p_fight, n);\n"
      "    perform public.world_gw_say(p_fight, f.round, 'phase', public.world_boss_rules() -> (act ->> 'boss') -> 'say' ->> 'ug_begin');\n"
      "  elsif act ->> 'boss' = 'dohaesu' then\n    perform public.world_dh_begin(p_fight, n);"),
    P('public.world_ug_begin_act(uuid,integer)', "case when act ->> 'boss' in ('dohaesu', 'ttangul') and", "case when (act ->> 'boss' in ('dohaesu', 'ttangul') or public.world_mb_on(act ->> 'boss')) and"),
    P('public.world_ug_round(uuid)', "  elsif f.boss_id = 'dohaesu' then perform public.world_dh_round(p_fight);",
      "  elsif public.world_mb_on(f.boss_id) then perform public.world_mb_round(p_fight);\n  elsif f.boss_id = 'dohaesu' then perform public.world_dh_round(p_fight);"),
    P('public.world_ug_view(uuid,uuid)', "  elsif f.boss_id = 'dohaesu' then\n    v := public.world_dh_view(p_fight, p_uid) - 'cut';",
      "  elsif public.world_mb_on(f.boss_id) then\n    v := public.world_mb_view(p_fight, p_uid) - 'cut';\n  elsif f.boss_id = 'dohaesu' then\n    v := public.world_dh_view(p_fight, p_uid) - 'cut';"),
    P('public.world_gw_ready_check(uuid,text,text)', "    if p_boss = 'dohaesu' and not exists",
      "    if p_boss = 'cheonhyeong' and not exists (select 1 from public.world_gw_records r where r.owner_id = p_uid and r.boss_id = 'sugyeja' and r.kills > 0) then\n"
      "      raise exception '수계자 「%」도 한 번 이상 깨야 %에 들어갈 수 있습니다.', public.world_boss_rules() -> 'sugyeja' -> 'modes' ->> 'hard', public.world_ultimate_rules() -> 'boards' -> 'cheonhyeong' ->> 'name'; end if;\n"
      "    if p_boss = 'dohaesu' and not exists"),
]
GR = 'public.world_gw_resolve(uuid)'
patches += [
    P(GR, "  if f.boss_id = 'ttangul' then v_who := '땅울이'; end if;",
          f"  if f.boss_id = 'ttangul' then v_who := '땅울이'; end if;\n  if {MB} then v_who := {R} ->> 'who'; end if;"),
    P(GR, "  if f.boss_id = 'ttangul' then perform public.world_du_steps(p_fight, r); end if;",
          f"  if f.boss_id = 'ttangul' then perform public.world_du_steps(p_fight, r); end if;\n  if {MB} then perform public.world_mb_steps(p_fight, r); end if;"),
    P(GR, "      if f.boss_id = 'dohaesu' then d := public.world_dh_on_attack(p_fight, m.owner_id, r, d); end if;",
          f"      if f.boss_id = 'dohaesu' then d := public.world_dh_on_attack(p_fight, m.owner_id, r, d); end if;\n      if {MB} then d := public.world_mb_on_attack(p_fight, m.owner_id, r, d); end if;"),
    P(GR, "    elsif av in ('move', 'stop') and f.boss_id = 'ttangul' then",
          f"    elsif av in ('move', 'press', 'call', 'hold') and {MB} then\n      null;\n    elsif av in ('move', 'stop') and f.boss_id = 'ttangul' then"),
    P(GR, "  if f.boss_id in ('baekya', 'dohaesu', 'ttangul') then null;",
          f"  if {MB} then boss_dmg := boss_dmg + public.world_mb_mech(p_fight, r, broke, delayed, freed); end if;\n  if f.boss_id in ('baekya', 'dohaesu', 'ttangul') or {MB} then null;"),
    P(GR, "  if f.boss_id = 'ttangul' then\n    update public.world_gw_fights set bfx = vbfx where fight_id = p_fight;\n    if public.world_du_after(p_fight, r) then return; end if;",
          f"  if {MB} then\n    update public.world_gw_fights set bfx = vbfx where fight_id = p_fight;\n    if public.world_mb_after(p_fight, r) then return; end if;\n    select * into f from public.world_gw_fights where fight_id = p_fight;\n  end if;\n"
          "  if f.boss_id = 'ttangul' then\n    update public.world_gw_fights set bfx = vbfx where fight_id = p_fight;\n    if public.world_du_after(p_fight, r) then return; end if;"),
    P(GR, "    if f.boss_id in ('baekya', 'dohaesu', 'ttangul') then raw := public.world_mk_raw(p_fight); end if;",
          f"    if f.boss_id in ('baekya', 'dohaesu', 'ttangul') or {MB} then raw := public.world_mk_raw(p_fight); end if;"),
    P(GR, "        when f.boss_id = 'ttangul' then '땅울이가 땅을 울립니다!",
          f"        when {MB} then ({R} -> 'say' ->> 'aoe') || case when broke then ' (퇴마 결계가 절반으로 꺾었습니다)' else '' end\n        when f.boss_id = 'ttangul' then '땅울이가 땅을 울립니다!"),
    P(GR, "when f.boss_id = 'ttangul' then '땅울음에'", f"when {MB} then {R} -> 'say' ->> 'aoe_why' when f.boss_id = 'ttangul' then '땅울음에'"),
    P(GR, "when f.boss_id = 'ttangul' then '모두가 물러났습니다. 고임터에", f"when {MB} then {R} -> 'say' ->> 'all_out' when f.boss_id = 'ttangul' then '모두가 물러났습니다. 고임터에"),
    P(GR, "when f.boss_id = 'ttangul' then '시간이 다 되었습니다. 땅울이가", f"when {MB} then {R} -> 'say' ->> 'timeout' when f.boss_id = 'ttangul' then '시간이 다 되었습니다. 땅울이가"),
]
patches += [
    P('public.world_gw_next_round(uuid)', "  if f.boss_id = 'ttangul' then perform public.world_du_round(p_fight); return; end if;",
      f"  if {MB} then perform public.world_mb_round(p_fight); return; end if;\n  if f.boss_id = 'ttangul' then perform public.world_du_round(p_fight); return; end if;"),
    P('public.world_gw_start(uuid)', "  if f.boss_id = 'ttangul' then v_item := public.world_boss_rules() -> 'ttangul' ->> 'item'; end if;",
      f"  if f.boss_id = 'ttangul' then v_item := public.world_boss_rules() -> 'ttangul' ->> 'item'; end if;\n  if {MB} then v_item := {R} ->> 'item'; end if;"),
    P('public.world_gw_start(uuid)', "  if f.boss_id = 'ttangul' then\n    br := public.world_boss_fight_rules(p_fight);",
      f"  if {MB} then\n    br := public.world_boss_fight_rules(p_fight);\n"
      "    update public.world_gw_fights set status = 'fight', max_hp = public.world_dh_hp(p_fight, n), hp = public.world_dh_hp(p_fight, n), phase = 1, round = 0, cycle = 0,\n"
      "           ends_at = now() + make_interval(mins => (br ->> 'min')::int), updated_at = now() where fight_id = p_fight;\n"
      "    perform public.world_hold_apply(p_fight);\n    perform public.world_mb_begin(p_fight, n);\n    perform public.world_gw_next_round(p_fight);\n    return;\n  end if;\n"
      "  if f.boss_id = 'ttangul' then\n    br := public.world_boss_fight_rules(p_fight);"),
    P('public.world_gw_settle(uuid,boolean)', "  if f.boss_id = 'ttangul' then perform public.world_du_settle(p_fight, p_won); return; end if;",
      f"  if {MB} then perform public.world_mb_settle(p_fight, p_won); return; end if;\n  if f.boss_id = 'ttangul' then perform public.world_du_settle(p_fight, p_won); return; end if;"),
    P('public.world_gw_snapshot(uuid,text)', "when f.boss_id = 'ttangul' then public.world_du_view(fid, uid)",
      f"when {MB} then public.world_mb_view(fid, uid) when f.boss_id = 'ttangul' then public.world_du_view(fid, uid)"),
    P('public.world_gw_snapshot(uuid,text)', "'pushed', coalesce(f.boss_id in ('dohaesu', 'ttangul') and", f"'pushed', coalesce((f.boss_id in ('dohaesu', 'ttangul') or {MB}) and"),
    P('public.world_gw_snapshot(uuid,text)', "'fell', f.boss_id in ('dohaesu', 'ttangul') and", f"'fell', (f.boss_id in ('dohaesu', 'ttangul') or {MB}) and"),
    P('public.world_gw_hit(uuid,uuid,numeric,integer,text,boolean)',
      "  if exists (select 1 from public.world_gw_fights x where x.fight_id = p_fight and x.boss_id = 'dohaesu') then p_raw := p_raw * public.world_dh_hurt_mul(p_fight, p_uid); end if;",
      "  if exists (select 1 from public.world_gw_fights x where x.fight_id = p_fight and x.boss_id = 'dohaesu') then p_raw := p_raw * public.world_dh_hurt_mul(p_fight, p_uid); end if;\n"
      "  if exists (select 1 from public.world_gw_fights x where x.fight_id = p_fight and public.world_mb_on(x.boss_id)) then p_raw := p_raw * public.world_mb_hurt_mul(p_fight, p_uid); end if;"),
]
GA = 'public.world_gw_act(uuid,text,uuid,text,smallint)'
patches += [
    P(GA, "  if me.out_rounds > 0 then raise exception '물러나 있습니다. %라운드 뒤 돌아옵니다.', me.out_rounds; end if;",
      "  if me.out_rounds >= 9999 then raise exception '이 싸움에서 빠졌습니다.'; end if;\n"
      "  if me.out_rounds >= 9000 then raise exception '몸 안에 갇혀 있습니다. 동료가 이름을 불러 주어야 빠져나옵니다.'; end if;\n"
      "  if me.out_rounds > 0 then raise exception '물러나 있습니다. %라운드 뒤 돌아옵니다.', me.out_rounds; end if;"),
    P(GA, "'recall', 'deal', 'move', 'light', 'sweep', 'guide', 'stop') then raise exception", "'recall', 'deal', 'move', 'light', 'sweep', 'guide', 'stop', 'press', 'hold') then raise exception"),
    P(GA, "  if (f.boss_id <> 'baekya' and p_action in ('light', 'sweep')) or (f.boss_id not in ('baekya', 'gapgwi', 'dohaesu', 'ttangul') and not public.world_ux_on(p_fight) and p_action = 'move')",
      f"  if {MB} then\n"
      "    if p_action not in ('attack', 'guard', 'brace', 'coop', 'item', 'move') and not (" + R + " -> 'btn' ? p_action) then raise exception '알 수 없는 행동입니다.'; end if;\n"
      "    if me.pos is null then raise exception '몸 안에 갇혀 있습니다. 동료가 이름을 불러 주어야 빠져나옵니다.'; end if;\n"
      "    if p_move is not null and p_move = me.pos then p_move := null; end if;\n"
      "    if p_move is not null and not (p_move::int = any (public.world_mb_nb(public.world_boss_fight_rules(p_fight) -> 'board', f.board, me.pos))) then raise exception '바로 옆(가로·세로) 칸으로만 옮겨 설 수 있습니다.'; end if;\n"
      "    if p_action = 'move' and p_move is null then raise exception '옮겨 설 칸을 고르세요.'; end if;\n"
      "  elsif (f.boss_id <> 'baekya' and p_action in ('light', 'sweep')) or (f.boss_id not in ('baekya', 'gapgwi', 'dohaesu', 'ttangul') and not public.world_ux_on(p_fight) and p_action = 'move')"),
    P(GA, "  if not mk and f.boss_id not in ('baekya', 'gapgwi', 'dohaesu', 'ttangul') and not public.world_ux_on(p_fight) and (p_action = 'recall' or p_move is not null) then",
      f"  if not mk and f.boss_id not in ('baekya', 'gapgwi', 'dohaesu', 'ttangul') and not {MB} and not public.world_ux_on(p_fight) and (p_action = 'recall' or p_move is not null) then"),
]
GR2 = 'public.world_gw_ready_check(uuid,text,text)'
patches += [
    P(GR2, "  if p_boss in ('mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul') then", "  if p_boss in ('mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul') or public.world_mb_on(p_boss) then"),
    P(GR2, "case when p_boss in ('gapgwi', 'baekya', 'dohaesu', 'ttangul') then br ->> 'hard_quest_name'", "case when p_boss in ('gapgwi', 'baekya', 'dohaesu', 'ttangul') or public.world_mb_on(p_boss) then br ->> 'hard_quest_name'"),
    P('public.world_gw_open(text,text)', "    elsif boss = 'ttangul' then",
      "    elsif public.world_mb_on(boss) then\n      insert into public.world_notifications(user_id, kind, title, content, payload)\n"
      "      values (x.owner_id, 'gw_invite', br -> 'say' ->> 'invite_title', c.character_name || (br -> 'say' ->> 'invite'), jsonb_build_object('fight_id', fid, 'boss', boss, 'mode', md));\n"
      "    elsif boss = 'ttangul' then"),
    P('public.world_gw_tips(text)', "  select case when p_boss = 'ttangul' then jsonb_build_array(",
      "  select case when public.world_mb_on(p_boss) then public.world_boss_rules() -> p_boss -> 'tips' when p_boss = 'ttangul' then jsonb_build_array("),
]
QC = 'public.world_quest_task_count(uuid,jsonb,timestamp with time zone)'
patches += [
    P(QC, "tt not in ('gw', 'mj', 'gg', 'by', 'dh', 'du', 'raid',", "tt not in ('gw', 'mj', 'gg', 'by', 'dh', 'du', 'cx', 'sg', 'raid',"),
    P(QC, "  if tt in ('gw', 'mj', 'gg', 'by', 'dh', 'du') then", "  if tt in ('gw', 'mj', 'gg', 'by', 'dh', 'du', 'cx', 'sg') then"),
    P(QC, "when tt = 'du' then 'ttangul' else", "when tt = 'du' then 'ttangul' when tt = 'cx' then 'cheonhyeong' when tt = 'sg' then 'sugyeja' else"),
    P('public.world_quest_task_label(jsonb)', "    when p_task ->> 't' = 'du' then",
      "    when p_task ->> 't' = 'cx' then case when p_task ->> 'mode' = 'story' then '갈무리 터에서 천형수와 싸우기(이야기판)' else '깊은 보관실에서 천형수의 숨 돌려주기' end\n"
      "    when p_task ->> 't' = 'sg' then case when p_task ->> 'mode' = 'story' then '방벽 안에서 수계자 쓰러뜨리기(이야기판)' else '깊은 방벽에서 수계자의 당김 끊기' end\n"
      "    when p_task ->> 't' = 'du' then"),
]

FNS = ["world_mb_on(text)", "world_mb_step(jsonb,integer,text)", "world_mb_kind(jsonb,jsonb,integer)", "world_mb_nb(jsonb,jsonb,integer)", "world_mb_dist(jsonb,integer,integer)",
       "world_mb_hurt_mul(uuid,uuid)", "world_mb_dmg(uuid,uuid,numeric,integer,text,boolean)", "world_mb_fall(uuid,uuid,text,integer,text)", "world_mb_free(uuid,uuid,integer,text)",
       "world_mb_begin(uuid,integer)", "world_mb_round(uuid)", "world_mb_push(uuid,uuid,text,integer,integer,text)", "world_mb_steps(uuid,integer)",
       "world_mb_on_attack(uuid,uuid,integer,numeric)", "world_mb_mech(uuid,integer,boolean,boolean,uuid[])", "world_mb_after(uuid,integer)", "world_mb_view(uuid,uuid)", "world_mb_settle(uuid,boolean)"]

RA = 'public.world_raid_action(uuid,text,text,uuid,text)'
HEAL_ONE = ("    if k = 'shield' and v ? 'heal' then\n"
    "      select health into h1 from public.world_characters where owner_id = tgt;\n"
    "      update public.world_characters set health = least(100, health + (v ->> 'heal')::int), updated_at = now() where owner_id = tgt and health > 0;\n"
    "      amt := case when coalesce(h1, 0) > 0 then greatest(0, least(100, h1 + (v ->> 'heal')::int) - h1) else 0 end;\n"
    "      if amt > 0 then mb.heal := mb.heal + amt; perform public.world_raid_credit(p_raid, uid, amt, case when tgt = uid then 'heal_self' else 'heal' end); end if;\n"
    "    end if;\n")
HEAL_ALL = ("      if v ? 'heal' then\n"
    "        select sum(greatest(0, least(100, ch.health + (v ->> 'heal')::int) - ch.health)) into acc from public.world_characters ch join public.world_raid_members x on x.owner_id = ch.owner_id\n"
    "         where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and ch.health > 0;\n"
    "        update public.world_characters ch set health = least(100, ch.health + (v ->> 'heal')::int), updated_at = now()\n"
    "          from public.world_raid_members x where x.raid_id = p_raid and x.owner_id = ch.owner_id and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and ch.health > 0;\n"
    "        mb.heal := mb.heal + coalesce(acc, 0)::int; perform public.world_raid_credit(p_raid, uid, coalesce(acc, 0), 'heal');\n"
    "      end if;\n")
patches += [
    P(RA, "      if k in ('heal', 'cleanse_heal') then\n        select coalesce((x.fx -> 'ink' ->> 'n')::int, 0) into gx",
          "      if k in ('heal', 'cleanse_heal') or (k = 'shield' and v ? 'heal') then\n        select coalesce((x.fx -> 'ink' ->> 'n')::int, 0) into gx"),
    P(RA, "      elsif k = 'heal_all' then\n        select coalesce(sum((x.fx -> 'ink' ->> 'n')::int), 0) into gx",
          "      elsif k = 'heal_all' or (k = 'shield_all' and v ? 'heal') then\n        select coalesce(sum((x.fx -> 'ink' ->> 'n')::int), 0) into gx"),
    P(RA, "      f := f || jsonb_build_object('shield', coalesce((f ->> 'shield')::int, 0) + (v ->> 'amt')::int, 'shield_by', uid);\n    elsif k = 'taunt' then",
          "      f := f || jsonb_build_object('shield', coalesce((f ->> 'shield')::int, 0) + (v ->> 'amt')::int, 'shield_by', uid);\n" + HEAL_ALL + "    elsif k = 'taunt' then"),
    P(RA, "    if k in ('heal', 'cleanse_heal', 'revive', 'sp', 'gward') then\n", HEAL_ONE + "    if k in ('heal', 'cleanse_heal', 'revive', 'sp', 'gward') then\n"),
    P(GR, "where fight_id = p_fight and owner_id = tgt and out_rounds = 0;\n      when 'shield_all' then",
          "where fight_id = p_fight and owner_id = tgt and out_rounds = 0;\n"
          "        if e ? 'heal' then\n"
          "          select least((e ->> 'heal')::int, 100 - x.hp) into d from public.world_gw_members x where x.fight_id = p_fight and x.owner_id = tgt and x.out_rounds = 0;\n"
          "          perform public.world_gw_credit(p_fight, m.owner_id, d, case when tgt = m.owner_id then 'heal_self' else 'heal' end);\n"
          "          update public.world_gw_members set heal = heal + greatest(0, coalesce(d, 0))::int where fight_id = p_fight and owner_id = m.owner_id;\n"
          "          update public.world_gw_members set hp = least(100, hp + (e ->> 'heal')::int) where fight_id = p_fight and owner_id = tgt and out_rounds = 0;\n"
          "        end if;\n      when 'shield_all' then"),
    P(GR, "where fight_id = p_fight and out_rounds = 0 and not rest;\n      when 'cover' then",
          "where fight_id = p_fight and out_rounds = 0 and not rest;\n"
          "        if e ? 'heal' then\n"
          "          select sum(least((e ->> 'heal')::int, 100 - x.hp)) into d from public.world_gw_members x where x.fight_id = p_fight and x.out_rounds = 0 and not rest;\n"
          "          perform public.world_gw_credit(p_fight, m.owner_id, d, 'heal');\n"
          "          update public.world_gw_members set heal = heal + greatest(0, coalesce(d, 0))::int where fight_id = p_fight and owner_id = m.owner_id;\n"
          "          update public.world_gw_members set hp = least(100, hp + (e ->> 'heal')::int) where fight_id = p_fight and out_rounds = 0 and not rest;\n"
          "        end if;\n      when 'cover' then"),
]
FM_HEAL = ("update public.world_coop_skills set effect = effect || '{\"heal\": 5}'::jsonb, description = '동료 하나에게 보호막 25를 둘러 주고 체력 5를 채웁니다. 묵흔처럼 회복하면 지워지는 수법도 지웁니다.' where skill_id = 'fm_point';\n"
           "update public.world_coop_skills set effect = effect || '{\"heal\": 5}'::jsonb, description = '모두에게 보호막 20을 둘러 주고 체력 5를 채웁니다. 묵흔처럼 회복하면 지워지는 수법도 지웁니다.' where skill_id = 'fm_nine';\n")
import sys
sys.path.insert(0, HERE)
import d_reward
WARN = []
REWARD = d_reward.emit(J, CX, SG, WARN)

out = [HEAD, "lock table public.world_characters in access exclusive mode;\n",
       "do $$\nbegin\n  execute format('create or replace function public.world_boss_rules() returns jsonb language plpgsql immutable set search_path = '''' as $f$ begin return %L::jsonb; end $f$',\n"
       f"    public.world_boss_rules() || jsonb_build_object('cheonhyeong', {J(CX)}, 'sugyeja', {J(SG)}));\nend $$;\n",
       open(os.path.join(HERE, 'a_engine.sql')).read()]
out += patches
out.append(FM_HEAL)
out.append("do $$\nbegin\n  execute format('create or replace function public.world_ultimate_rules() returns jsonb language plpgsql immutable set search_path = '''' as $f$ begin return %L::jsonb; end $f$',\n"
           f"    jsonb_set(public.world_ultimate_rules(), '{{boards,cheonhyeong}}', {J(UG_BOARD)}));\nend $$;\n")
out.append("insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)\n"
           "select 'ug_tok_cheonhyeong', '숨결 패', 'material', 5, public.world_ultimate_rules() -> 'boards' -> 'cheonhyeong' ->> 'token_desc', true, '{}'::jsonb, 1, '{}'::jsonb, false, 0, 50, 0, false\n"
           "on conflict (item_id) do update set item_name = excluded.item_name, description = excluded.description, tradeable = excluded.tradeable;\n")
out += UGP
out.append("create or replace function public.world_ug_wm_hold(p_fight uuid)\n returns boolean language sql stable security definer set search_path = pg_catalog, public\n"
           "as $f$ select coalesce((select f.mode = 'ultimate' and ((coalesce(f.board -> 'wm' ->> 'status', '') <> 'done' and public.world_ug_wm_cfg(p_fight) is not null)\n"
           "  or (public.world_mb_on(f.boss_id) and coalesce(f.board ->> 'wipe', '') <> 'done'))\n  from public.world_gw_fights f where f.fight_id = p_fight), false) $f$;\n")
fl = ", ".join("public." + f for f in FNS)
out.append(f"revoke all on function {fl} from public, anon, authenticated;\ngrant execute on function {fl} to service_role, fn_owner_field;\n")
out.append(open(os.path.join(HERE, 'c_bot.sql')).read())
out.append(REWARD)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
open(OUT, 'w').write("\n".join(out))
print(OUT, sum(len(x) for x in out))
for w in WARN + ['그림 대기(새로 그려야 함): ' + p for p in d_reward.PENDING]:
    print('  -', w)
