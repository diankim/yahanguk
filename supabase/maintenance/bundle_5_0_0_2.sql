lock table public.world_characters in access exclusive mode;
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select set_config('yh.unit', 'boss', true);
create or replace function pg_temp.yh_patch(p_fn text, p_old text, p_new text, p_n int default 1) returns void
language plpgsql as $$
declare d text; o text; k int;
begin
  d := pg_get_functiondef(p_fn::regprocedure);
  if position(p_new in d) > 0 then return; end if;
  k := (length(d) - length(replace(d, p_old, ''))) / greatest(1, length(p_old));
  if k <> p_n then raise exception '고칠 자리 수가 다름: % (%번 기대, %번)', p_fn, p_n, k; end if;
  o := pg_get_userbyid((select proowner from pg_proc where oid = p_fn::regprocedure));
  if o like 'fn_owner%' and not pg_has_role('postgres', o, 'usage') then execute format('grant %I to postgres with inherit true, set true', o); end if;
  execute replace(d, p_old, p_new);
end $$;

lock table public.world_characters in access exclusive mode;

do $$
begin
  execute format('create or replace function public.world_boss_rules() returns jsonb language plpgsql immutable set search_path = '''' as $f$ begin return %L::jsonb; end $f$',
    public.world_boss_rules() || jsonb_build_object('cheonhyeong', $j${"engine": "mb", "lv": 55, "min": 18, "hp_min": 9600, "hp_n": [1, 1.5, 1, 1], "raw_n": [0.6, 0.85, 0.8, 0.85], "raw": [34, 3], "enrage": 0.25, "first": {"gil": 3000, "xp": 0.5, "furniture_name": "갈무리 보관함"}, "again": {"gil": 180, "xp": 0.05}, "fail": {"dur": 10, "er": 10}, "falls": 10, "xp_cap_lv": 55, "hard_min": 2, "dps": {"ref": {"analyst": 625, "spearman": 562, "exorcist": 530, "formation": 530, "medic": 529, "sealmaster": 529, "scout": 514, "tamer": 514, "bloodknight": 478, "artificer": 452}, "hp_k": 155, "cuts": [25, 48, 73], "cut_enrage": 1, "spec": "Lv55 · 10단계 무기 +10 · 10단계 방어구 한 벌 · 기술 55"}, "name": "천형수", "who": "천형수", "fight": "갈무리 터", "place": "갈무리 터", "arc": "수결전", "region": "rb_vault", "ev": "cx_win", "quest": "nrq_5", "quest_name": "본편 「수결전」 5장", "story_gate": "nrq_6:2", "hard_quest": "nrq_6", "hard_quest_name": "본편 「수결전」 6장", "modes": {"story": "이야기판", "hard": "깊은 보관실", "ultimate": "무용담"}, "phases": ["들숨", "지운 이름", "삼키는 숨", "엉긴 몸", "가쁜 숨", "숨 멎음"], "mech_names": {"breath4": "들숨·날숨", "breath3": "들숨·날숨", "breath2": "들숨·날숨", "exhale": "날숨", "feet": "엉킨 발", "breathe": "숨 틔우기", "mark": "이름 지운 표식", "stifle": "숨 멎음", "hold_pull": "멎은 숨", "aoe": "온몸 들썩임"}, "btn": {"press": "숨 틔우기", "call": "이름 부르기"}, "say": {"begin": ["보관실 가운데에서 한 몸에 붙은 여러 발이 돌을 짚는다. 숨을 들이쉴 때마다 어깨와 옆구리가 함께 들린다.", "천형수는 아파서 몸부림치는 것뿐이다. 숨을 막지 않게, 옆구리를 짚어 숨을 틔우며 가라앉히자. 몸 쪽으로 끌려 들어가면 엉겨 붙는다."], "idle": "천형수의 옆구리가 낮게 오르내린다. 눅눅한 온기가 바닥에 고인다.", "aoe": "천형수가 온몸을 들썩입니다! 엉킨 발이 한꺼번에 바닥을 구릅니다.", "aoe_why": "들썩이는 몸에", "all_lost": "모두 천형수의 몸에 엉겨 붙었습니다. 보관실에 거친 숨소리만 남습니다.", "all_out": "모두가 물러났습니다. 천형수의 숨이 다시 거칠어집니다.", "timeout": "시간이 다 되었습니다. 천형수가 보관실 깊은 곳으로 몸을 웅크립니다.", "cut_bad": "제때 숨을 고르게 해 주지 못했습니다. 천형수의 몸부림이 거세집니다(받는 피해가 늘어납니다).", "cut_good": "제때 숨을 고르게 해 주었습니다. 몸부림이 잦아듭니다.", "low": "천형수의 숨이 느려진다. 엉긴 발들이 하나씩 바닥에 내려앉는다.", "press_miss": "지금은 그 칸에서 숨을 틔울 때가 아닙니다.", "win_title": "천형수의 숨을 돌려주었습니다", "fail_title": "천형수 앞에서 밀려났습니다", "fail": "엉킨 발에 밀려 보관실 밖으로 물러났습니다.", "story_first": "갈무리 터에서 천형수의 숨을 고르게 돌려주었습니다.", "story_again": "갈무리 터에서 다시 한 번 천형수의 숨을 고르게 돌려주었습니다.", "first": "천형수의 숨을 처음으로 돌려주었습니다.", "again": "천형수의 숨을 돌려주었습니다", "ev": "이(가) 갈무리 터에서 천형수의 숨을 돌려주었습니다.", "end_win": "천형수의 옆구리가 길게 오르내린다. 거칠던 숨이 고르게 돌아오고, 엉킨 발들이 차례로 바닥에 내려앉는다.", "invite_title": "천형수 · 함께 싸우기", "invite": "이(가) 갈무리 터에서 천형수 앞에 섰습니다. 60초 안에 합류하세요.", "wipe": "이야기꾼의 말로는 천형수가 방 안의 모두를 한 몸으로 부르려 했다고 한다 — 「하나로 불린 날」. 한 사람이 몸 안으로 끌려 들어간다! 옆구리 두 칸을 번호 순으로 한 라운드에 하나씩 틔워야 한다.", "wipe_lost": "이야기꾼의 말로는 끝내 그 이름을 불러 주지 못해, 모두가 한 몸으로 엉겨 버렸다고 한다.", "wipe_fail": "이야기꾼의 말로는 번호 맞춰 숨을 틔우지 못해, 방 안의 숨이 한꺼번에 멎었다고 한다.", "wipe_done": "옆구리 두 칸이 번갈아 트이며 천형수가 길게 숨을 내쉰다. 「하나로 불린 날」을 넘겼다.", "ug_begin": "이야기꾼의 말로는 보관실 천장까지 엉킨 발이 닿았다고 한다. 천형수가 숨 한 번에 방 안을 통째로 들이마신다."}, "tips": ["판: 보관실 5×5칸. 가운데 세 칸이 천형수의 몸, 그 위아래 빛나는 칸이 옆구리다. 한 라운드에 가로·세로 바로 옆 칸으로 한 칸 옮겨 선다.", "들숨·날숨: 숫자가 0이면 모두 몸 쪽으로 한 칸 끌리고, 다음 라운드 날숨에 바깥으로 한 칸 밀린다. 「버티기」면 한 칸 덜. 몸 칸으로 끌려 들어가면 엉겨 붙는다.", "바깥 고리: 셋째 구간부터 들숨에 벽가 칸이 엉긴 살 속으로 잠긴다. 그 칸에 서 있으면 엉겨 붙는다.", "엉겨 붙음: 몸 안에 갇혀 행동할 수 없고 체력이 깎인다. 동료가 옆구리 칸에서 「이름 부르기」로 불러 주면 빠져나온다. 3라운드 안에 못 부르면 그 싸움에서 빠지고, 천형수가 그 사람의 재주를 흉내 낸다.", "숨 틔우기: 옆구리가 굳는 ! 라운드에 옆구리 칸에서 하면 크게 휘청이고 다음 들숨 하나를 건너뛴다.", "한 몸: 몸 위쪽과 아래쪽 양쪽에서 함께 쳐야 제 피해가 들어간다(한쪽뿐이면 절반).", "이름 지운 표식: 표식이 붙은 두 사람은 한 사람은 몸 위쪽, 한 사람은 몸 아래쪽으로 갈라 서야 한다. 못 하면 엉김이 쌓이고, 세 겹이면 한 라운드 옮겨 서지 못한다.", "숨 멎음(마지막 구간): 들숨이 세 라운드 이어진다. 옆구리 두 칸 모두에서 숨을 틔워야 돌아온다."], "board": {"w": 5, "h": 5, "block": [1, 5, 21, 25], "start": [7, 9, 17, 19], "side": [8, 18], "ring": [2, 3, 4, 6, 10, 11, 15, 16, 20, 22, 23, 24], "around": [7, 8, 9, 11, 15, 17, 18, 19], "tags": {"side": [8, 18], "body": [12, 13, 14], "ring": [2, 3, 4, 6, 10, 11, 15, 16, 20, 22, 23, 24]}, "gone_fall": "inside", "grip": ["press", "call"], "mech_mul": 0.45, "aoe_every": 4, "mark_hurt": 20, "fall": {"inside": {"cells": [12, 13, 14], "to": "inside", "rounds": 3, "story_rounds": 2, "drain": 6, "back": [18, 8, 17, 19, 7, 9], "free": {"act": "call", "at": "side", "where": "옆구리 칸(빛나는 칸)에 서야 부르는 이름이 몸 안까지 닿습니다."}, "say": "천형수의 몸에 엉겨 붙었습니다! 옆구리 칸에서 누군가 이름을 불러 주어야 빠져나옵니다.", "freed": "부르는 소리에 엉긴 살 밖으로 빠져나왔습니다.", "late": "끝내 아무도 이름을 부르지 못해", "lost": {"regain": 3}, "spit": {"hurt": 40, "rounds": 2, "deal": 0.7, "regain": 3, "say": "모두가 천형수의 몸에 엉겨 붙자, 천형수가 숨이 막혀 켁켁거리며 엉긴 이들을 한꺼번에 뱉어 냅니다! 숨이 막힌 채 바닥에 나뒹굽니다(2라운드 동안 주는 피해 −30%)."}}, "out:inside": {"lost": "천형수의 몸에 완전히 엉겨 붙었습니다."}}, "sides": {"a": [2, 3, 4, 6, 7, 8, 9, 10], "b": [16, 17, 18, 19, 20, 22, 23, 24], "mul": 0.5}, "stack": {"hurt": 15, "max": 3, "pin_at": 3, "decay": 4, "full_say": "엉김이 세 겹으로 굳었습니다. 다음 라운드에는 옮겨 서지 못합니다.", "pin_say": "엉긴 살이 굳어 옮겨 서지 못했습니다."}, "mimic": {"guard": 15, "heal": 1, "atk": 15, "say": {"guard": "엉겨 든 몸 하나가 천형수의 살갗을 방패처럼 단단하게 만든다. 주는 피해가 줄어든다.", "heal": "엉겨 든 몸 하나가 천형수 안에서 상처를 아물린다. 라운드마다 기세를 조금씩 되찾는다.", "atk": "엉겨 든 몸 하나가 천형수의 발에 힘을 보탠다. 받는 피해가 늘어난다."}}, "mechs": {"breath4": {"type": "sweep", "dir": "T13", "n": 1, "every": 4, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale", "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다. (바깥 고리가 먹힐 수 있다)", "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려", "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}, "breath3": {"type": "sweep", "dir": "T13", "n": 1, "every": 3, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale", "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다. (바깥 고리가 먹힐 수 있다)", "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려", "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}, "breath2": {"type": "sweep", "dir": "T13", "n": 1, "every": 2, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale", "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다. (바깥 고리가 먹힐 수 있다)", "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려", "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}, "exhale": {"type": "sweep", "dir": "A13", "n": 1, "every": 999, "off": 0, "left": 1, "raw": 8, "ungone": true, "hit": "천형수가 숨을 내뱉는다! 먼지가 방 안을 훑고 모두 바깥으로 밀려난다.", "why": "날숨에 밀려"}, "feet": {"type": "zone", "from": "around", "cells": 3, "raw": 40, "mark": true, "every": 4, "off": 2, "left": 3, "tell": "엉킨 발들이 들린다. 숫자가 찬 칸을 짚을 것이다.", "hit": "엉킨 발이 {c}번 칸을 짚습니다!", "why": "짚는 발에"}, "breathe": {"type": "point", "groups": [[8], [18]], "n": 2, "need": "any", "hit_mul": 24, "every": 5, "off": 3, "left": 3, "clear": ["breath4", "breath3", "breath2"], "tell": "옆구리가 굳는다. 옆구리 칸에서 숨을 틔워 줄 때다.", "ok": "옆구리를 짚어 숨을 틔워 주었습니다. 천형수가 크게 숨을 몰아쉬며 휘청입니다.", "fail": "아무도 숨을 틔워 주지 않았습니다. 굳은 숨이 그대로 몸 안에 갇힙니다.", "regain": 0, "raw": 0}, "mark": {"type": "pair", "mode": "split", "raw": 15, "every": 6, "off": 3, "left": 3, "tell": "두 사람의 이름 위에 같은 표식이 번진다. 한 사람은 몸 위쪽, 한 사람은 몸 아래쪽으로 갈라 서야 한다.", "bad": "표식이 겹쳐 두 사람의 몸이 한데 엉기려 듭니다.", "good": "몸 위아래로 갈라 선 두 사람 사이에서 표식이 흐려졌습니다.", "why": "엉기는 표식에"}, "stifle": {"type": "point", "groups": [[8], [18]], "n": 2, "need": "all", "hit_mul": 24, "every": 8, "off": 1, "left": 3, "clear": ["hold_pull"], "tell": "숨이 멎는다! 들숨이 끝나지 않는다. 옆구리 두 칸 모두에서 숨을 틔워야 한다.", "ok": "멎었던 숨이 컥 하고 돌아왔습니다. 천형수의 몸이 크게 출렁입니다.", "fail": "숨을 틔우지 못했습니다. 컥 — 막힌 숨이 한꺼번에 터지며 방 안을 때립니다.", "regain": 5, "raw": 60, "why": "터진 숨에"}, "hold_pull": {"type": "sweep", "dir": "T13", "n": 1, "every": 8, "off": 1, "left": 1, "rep": 3, "hit": "들숨이 멈추지 않는다! 몸 쪽으로 한 칸 더 끌려간다.", "why": "멎은 숨에 끌려", "skipped": "숨이 돌아와 끌어당기던 힘이 풀렸다."}}, "seq": [{"at": 100, "m": ["breath4", "feet", "aoe", "breathe"]}, {"at": 87.5, "m": ["breath4", "feet", "aoe", "breathe", "mark"], "say": "천형수의 몸에서 지워진 이름들이 표식처럼 번진다."}, {"at": 75, "m": ["breath3", "feet", "aoe", "breathe", "mark"], "say": "숨이 빨라진다. 들숨마다 바깥 고리가 엉긴 살 속으로 잠긴다."}, {"at": 50, "m": ["breath3", "feet", "aoe", "breathe", "mark"]}, {"at": 37.5, "m": ["breath2", "feet", "aoe", "breathe", "mark"], "say": "숨이 더 가빠진다."}, {"at": 25, "m": ["feet", "mark", "stifle", "hold_pull", "aoe"], "say": "옆구리가 올라오다 중간에서 굳는다. 숨이 멎으려 한다!"}]}, "story": {"phases": ["들숨", "굳은 옆구리", "숨 멎음"], "min": 30, "round_s": 60, "hp_min": 13000, "hp_k": 40, "raw": [12, 2], "first": {"gil": 1300}, "board": {"mech_mul": 1, "fall_hp": 40, "sides": {"a": [], "b": [], "mul": 1}, "stack": false, "mechs": {"breath4": {"type": "sweep", "dir": "T13", "n": 1, "every": 4, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale", "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다.", "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려", "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}, "breath3": {"type": "sweep", "dir": "T13", "n": 1, "every": 3, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale", "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다.", "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려", "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}, "breath2": {"type": "sweep", "dir": "T13", "n": 1, "every": 2, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale", "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다.", "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려", "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}, "exhale": {"type": "sweep", "dir": "A13", "n": 1, "every": 999, "off": 0, "left": 1, "raw": 8, "ungone": true, "hit": "천형수가 숨을 내뱉는다! 먼지가 방 안을 훑고 모두 바깥으로 밀려난다.", "why": "날숨에 밀려"}, "feet": {"type": "zone", "from": "around", "cells": 2, "raw": 14, "mark": false, "every": 4, "off": 2, "left": 3, "tell": "엉킨 발들이 들린다. 숫자가 찬 칸을 짚을 것이다.", "hit": "엉킨 발이 {c}번 칸을 짚습니다!", "why": "짚는 발에"}, "breathe": {"type": "point", "groups": [[8], [18]], "n": 2, "need": "any", "hit_mul": 18, "every": 5, "off": 3, "left": 3, "clear": ["breath4", "breath3", "breath2"], "tell": "옆구리가 굳는다. 옆구리 칸에서 숨을 틔워 줄 때다.", "ok": "옆구리를 짚어 숨을 틔워 주었습니다. 천형수가 크게 숨을 몰아쉬며 휘청입니다.", "fail": "아무도 숨을 틔워 주지 않았습니다. 굳은 숨이 그대로 몸 안에 갇힙니다.", "regain": 0, "raw": 0}, "stifle": {"type": "point", "groups": [[8], [18]], "n": 2, "need": "any", "hit_mul": 18, "every": 8, "off": 1, "left": 3, "clear": ["hold_pull"], "tell": "숨이 멎는다! 들숨이 끝나지 않는다. 옆구리 칸에서 숨을 틔워야 한다.", "ok": "멎었던 숨이 컥 하고 돌아왔습니다. 천형수의 몸이 크게 출렁입니다.", "fail": "숨을 틔우지 못했습니다. 컥 — 막힌 숨이 한꺼번에 터지며 방 안을 때립니다.", "regain": 0, "raw": 30, "why": "터진 숨에"}, "hold_pull": {"type": "sweep", "dir": "T13", "n": 1, "every": 8, "off": 1, "left": 1, "rep": 3, "hit": "들숨이 멈추지 않는다! 몸 쪽으로 한 칸 더 끌려간다.", "why": "멎은 숨에 끌려", "skipped": "숨이 돌아와 끌어당기던 힘이 풀렸다."}}, "seq": [{"at": 100, "m": ["breath4", "feet"]}, {"at": 66, "m": ["breath4", "feet", "breathe"], "say": "옆구리가 굳는다. 숨을 틔워 줄 자리가 보인다."}, {"at": 33, "m": ["breath4", "feet", "stifle", "hold_pull"], "say": "숨이 멎으려 한다!"}], "aoe_every": 0}}, "both": {"with": "sugyeja", "name_style": "ns:1050", "name_style_name": "숨결"}, "ultimate": {"min": 35, "raw": [34, 3], "raw_n": [0.6, 0.7, 0.8, 0.85], "hp_min": 9600, "items": 3, "rest_hp": 30, "rest_rounds": 2, "tip": "역할을 나눠 둘 이상이 함께 가야 깰 수 있습니다 — 몰아칠 사람(공격)에 더해, 노림을 받아 버티거나 돕는 사람(방패·보조) 또는 돌볼 사람(치유)을 함께 꾸리세요.", "dps": {"ref": {"analyst": 625, "spearman": 562, "exorcist": 530, "formation": 530, "medic": 529, "sealmaster": 529, "scout": 514, "tamer": 514, "bloodknight": 478, "artificer": 452}, "hp_k": 155, "spec": "Lv55 · 10단계 무기 +10 · 10단계 방어구 한 벌 · 기술 55"}, "hp_n": [1, 1.3, 1, 1], "acts": [{"boss": "cheonhyeong", "cuts": [25, 48, 73], "name": "천형수", "rounds": 95}, {"boss": "sugyeja", "cuts": [40, 75, 105], "name": "수계자", "rounds": 130}], "board": {"hide": true, "hand_mul": 0.6, "mechs": {"breath4": {"type": "sweep", "dir": "T13", "n": 1, "every": 4, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale", "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다. (바깥 고리가 먹힐 수 있다)", "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려", "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}, "breath3": {"type": "sweep", "dir": "T13", "n": 1, "every": 3, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale", "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다. (바깥 고리가 먹힐 수 있다)", "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려", "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}, "breath2": {"type": "sweep", "dir": "T13", "n": 1, "every": 2, "off": 1, "left": 2, "eat": "ring", "eat_from": 2, "then": "exhale", "tell": "천형수의 옆구리가 크게 부푼다. 곧 숨을 들이쉰다 — 몸 쪽으로 끌려간다. (바깥 고리가 먹힐 수 있다)", "hit": "천형수가 숨을 들이쉰다! 방 안의 것이 몸 쪽으로 끌려간다.", "why": "들숨에 끌려", "eat_say": "들숨이 바깥 고리를 삼킨다. 벽가의 칸이 엉긴 살 속으로 잠긴다.", "skipped": "숨이 트여 들숨 하나를 건너뛰었다."}, "exhale": {"type": "sweep", "dir": "A13", "n": 1, "every": 999, "off": 0, "left": 1, "raw": 8, "ungone": true, "hit": "천형수가 숨을 내뱉는다! 먼지가 방 안을 훑고 모두 바깥으로 밀려난다.", "why": "날숨에 밀려"}, "feet": {"type": "zone", "from": "around", "cells": 3, "raw": 40, "mark": true, "every": 4, "off": 2, "left": 3, "tell": "엉킨 발들이 들린다. 숫자가 찬 칸을 짚을 것이다.", "hit": "엉킨 발이 {c}번 칸을 짚습니다!", "why": "짚는 발에"}, "breathe": {"type": "point", "groups": [[8], [18]], "n": 2, "need": "any", "hit_mul": 24, "every": 5, "off": 3, "left": 3, "clear": ["breath4", "breath3", "breath2"], "tell": "옆구리가 굳는다. 옆구리 칸에서 숨을 틔워 줄 때다.", "ok": "옆구리를 짚어 숨을 틔워 주었습니다. 천형수가 크게 숨을 몰아쉬며 휘청입니다.", "fail": "아무도 숨을 틔워 주지 않았습니다. 굳은 숨이 그대로 몸 안에 갇힙니다.", "regain": 0, "raw": 0}, "mark": {"type": "pair", "mode": "split", "raw": 15, "every": 6, "off": 3, "left": 3, "tell": "두 사람의 이름 위에 같은 표식이 번진다. 한 사람은 몸 위쪽, 한 사람은 몸 아래쪽으로 갈라 서야 한다.", "bad": "표식이 겹쳐 두 사람의 몸이 한데 엉기려 듭니다.", "good": "몸 위아래로 갈라 선 두 사람 사이에서 표식이 흐려졌습니다.", "why": "엉기는 표식에"}, "stifle": {"type": "point", "groups": [[8], [18]], "n": 2, "need": "all", "hit_mul": 24, "every": 8, "off": 1, "left": 3, "clear": ["hold_pull"], "tell": "숨이 멎는다! 들숨이 끝나지 않는다. 옆구리 두 칸 모두에서 숨을 틔워야 한다.", "ok": "멎었던 숨이 컥 하고 돌아왔습니다. 천형수의 몸이 크게 출렁입니다.", "fail": "숨을 틔우지 못했습니다. 컥 — 막힌 숨이 한꺼번에 터지며 방 안을 때립니다.", "regain": 5, "raw": 60, "why": "터진 숨에"}, "hold_pull": {"type": "sweep", "dir": "T13", "n": 1, "every": 8, "off": 1, "left": 1, "rep": 3, "hit": "들숨이 멈추지 않는다! 몸 쪽으로 한 칸 더 끌려간다.", "why": "멎은 숨에 끌려", "skipped": "숨이 돌아와 끌어당기던 힘이 풀렸다."}, "wipe_engulf": {"type": "engulf", "fall": "inside", "why": "하나로 불리는 숨에"}, "wipe_breathe": {"type": "point", "groups": [[8], [18], [8], [18]], "n": 4, "seq": true, "need": "all", "hit_mul": 24, "left": 3, "every": 999, "off": 0, "tell": "옆구리가 번갈아 굳는다! 번호 순으로 한 라운드에 하나씩 숨을 틔워야 한다.", "ok": "번호 맞춰 옆구리 하나를 틔웠습니다.", "fail": "번호 맞춰 숨을 틔우지 못했습니다.", "regain": 0, "raw": 0, "soft": {"why": "휩쓴 숨", "hurt": 50, "regain": 5, "say": "그 옆구리에 닿을 수 있는 이가 없었습니다. 막힌 숨이 방 안을 크게 휩쓸지만, 숨이 멎지는 않았습니다."}}}, "wipe": ["wipe_engulf", "wipe_breathe"], "wipe_easy": []}}}$j$::jsonb, 'sugyeja', $j${"engine": "mb", "lv": 55, "min": 18, "hp_min": 9600, "hp_n": [1, 1.5, 1, 1], "raw_n": [0.6, 0.7, 0.8, 0.85], "raw": [34, 3], "enrage": 0.25, "first": {"gil": 3000, "xp": 0.5, "furniture_name": "바위손 받침돌", "mount": "sg_coral_crab", "mount_name": "산호석 소라게"}, "again": {"gil": 180, "xp": 0.05}, "fail": {"dur": 10, "er": 10}, "falls": 10, "xp_cap_lv": 55, "hard_min": 2, "dps": {"ref": {"analyst": 625, "spearman": 562, "exorcist": 530, "formation": 530, "medic": 529, "sealmaster": 529, "scout": 514, "tamer": 514, "bloodknight": 478, "artificer": 452}, "hp_k": 155, "cuts": [25, 48, 73], "cut_enrage": 1, "spec": "Lv55 · 10단계 무기 +10 · 10단계 방어구 한 벌 · 기술 55"}, "name": "수계자", "who": "수계자", "fight": "방벽 안", "place": "방벽 안", "arc": "수결전", "region": "nk_wall", "ev": "sg_win", "quest": "nrq_13", "quest_name": "본편 「수결전」 13장", "story_gate": "nrq_14:3", "hard_quest": "nrq_14", "hard_quest_name": "본편 「수결전」 14장", "modes": {"story": "이야기판", "hard": "깊은 방벽", "ultimate": "무용담"}, "gauge": "당김", "phases": ["당김", "들썩이는 돌", "끌려온 것", "손 바꿔 대기", "팽팽한 빛줄기", "무너지는 벽"], "mech_names": {"slide": "쓸림", "anchor": "빛줄기 닻", "hand": "손 바꿔 대기", "debris": "끌려온 것", "collapse": "무너지는 벽", "slide_fast": "무너지는 벽", "aoe": "벽 울림"}, "btn": {"press": "당김 끊기", "hold": "손 잡기"}, "say": {"begin": ["바위손이 두 손으로 벽을 받친 채 이를 악문다. 그 등에서 벽으로 빛줄기가 팽팽하게 당겨지고, 바닥의 물과 모래가 벽 쪽으로 쓸린다.", "바위손은 치지 않는다. 벽이 수계자의 몸을 빌려 당기는 빛줄기를 끊어 당김을 꺾자. 벽에 끌려 들어가면 방벽 너머로 넘어간다."], "idle": "벽 틈에서 찬 바람이 새어 나온다. 바위손이 숨을 고르며 손등을 벽에 붙인다.", "aoe": "벽 전체가 웅 울립니다! 바닥의 돌이 한꺼번에 들썩입니다.", "aoe_why": "벽 울림에", "all_lost": "모두 방벽 너머로 끌려 들어갔습니다. 빛줄기가 더 팽팽하게 당겨집니다.", "all_out": "모두가 물러났습니다. 바닥이 다시 벽 쪽으로 쓸립니다.", "timeout": "시간이 다 되었습니다. 벽이 바위손을 더 깊이 끌어안습니다.", "cut_bad": "제때 당김을 꺾지 못했습니다. 벽이 더 세게 당깁니다(받는 피해가 늘어납니다).", "cut_good": "제때 당김을 꺾었습니다. 빛줄기가 느슨해집니다.", "low": "빛줄기가 하나씩 끊어져 바들바들 떤다. 당김이 거의 멎어 간다.", "press_miss": "지금은 그 칸에서 끊을 빛줄기가 없습니다.", "win_title": "수계자의 당김을 끊었습니다", "fail_title": "방벽 앞에서 밀려났습니다", "fail": "당김에 밀려 방벽 앞에서 물러났습니다.", "story_first": "방벽 안에서 수계자의 당김을 끊었습니다. 바위손은 다치지 않았습니다.", "story_again": "방벽 안에서 다시 한 번 수계자의 당김을 끊었습니다.", "first": "수계자의 당김을 처음으로 끊었습니다.", "again": "수계자의 당김을 끊었습니다", "ev": "이(가) 방벽 안에서 수계자의 당김을 끊었습니다.", "end_win": "마지막 울림이 쿠웅 하고 벽을 타고 빠져나간다. 발목을 끌던 물이 털썩 주저앉듯 멎고, 끊어진 빛줄기가 하나씩 돌 안으로 감겨 들어간다.", "invite_title": "수계자 · 함께 싸우기", "invite": "이(가) 방벽 안에서 수계자 앞에 섰습니다. 60초 안에 합류하세요.", "wipe": "이야기꾼의 말로는 벽이 바위손을 통째로 끌어안으려 했다고 한다 — 「손을 떼는 날」. 빛줄기 넷을 번호 순으로(벽 너머 뒷면 둘, 그다음 앞면 둘) 끊어야 한다. 그다음 앞줄이 또 한 줄 무너지고, 벽이 마지막으로 당길 때 모두 마른 턱이나 마른 턱에 닿은 사슬 위에 있어야 한다.", "wipe_lost": "이야기꾼의 말로는 벽 너머로 넘어간 이를 끝내 데려오지 못해, 벽이 그 이름까지 끌어갔다고 한다.", "wipe_fail": "이야기꾼의 말로는 손을 떼지 못한 이가 있어, 벽이 모두를 한꺼번에 끌어갔다고 한다.", "wipe_done": "마지막 빛줄기가 끊어지고 모두가 마른 턱에 발을 디뎠다. 「손을 떼는 날」을 넘겼다.", "ug_begin": "이야기꾼의 말로는 방벽이 하늘 끝까지 솟아 있었다고 한다. 바위손이 그 벽을 혼자 받치고 서 있다."}, "tips": ["판: 방벽 앞 6×4칸과 벽 너머 4×2칸. 오른쪽 끝이 벽, 왼쪽 끝이 마른 턱이다. 바위손은 치지 않는다 — 게이지는 「당김」이다.", "쓸림: 숫자가 0이면 마른 턱 밖의 모두가 벽 쪽으로 한 칸 쓸린다. 「버티기」·손 잡기 사슬이면 제자리. 마른 턱에서는 공격이 절반만 닿는다.", "벽 너머: 벽으로 끌려 들어가면 벽 너머 판으로 넘어간다. 6라운드 안에 「돌아오는 틈」(벽 너머 오른쪽 끝 두 칸, 늘 열려 있다)에 서야 마른 턱으로 돌아온다. 못 가면 그 싸움에서 빠진다. 벽 너머에서는 수계자에게 공격이 닿지 않는다.", "손 잡기: 이웃 칸끼리 손을 잡아 사슬을 이으면, 사슬 한쪽 끝이 마른 턱에 닿아 있는 동안 쓸리지 않는다. 사슬이 벽 앞까지 닿으면 벽 너머에서 손 잡기를 한 동료가 사슬로 돌아온다.", "빛줄기 닻: ! 라운드에 닻 칸에서 「당김 끊기」. 깊은 판은 앞면과 벽 너머 뒷면을 같은 라운드에 함께 끊어야 끊어진다 — 한 사람은 일부러 벽 너머로 가야 한다.", "들썩이는 돌: 지난 라운드에 떠난 칸을 다시 밟으면 넘어져 다음 라운드에 못 움직인다.", "끌려온 것: 한 줄을 쓸고 지나가며 잡은 손을 풀고 한 칸 민다. 「버티기」로 받으면 그 자리에 걸려 다음 쓸림 한 번을 막아 준다.", "무너지는 벽(마지막 구간): 벽 앞 줄이 무너지고 라운드마다 쓸린다. 빛줄기 넷(먼저 벽 너머 뒷면 둘이 붙은 칸에, 그다음 앞면 둘)을 번호 순으로 한 라운드에 하나씩 끊어야 멈춘다."], "board": {"w": 6, "h": 4, "block": [11, 17], "start": [2, 8, 14, 20], "dry": [1, 7, 13, 19], "front": [3, 4, 5, 9, 10, 15, 16, 21, 22, 23], "back": [102, 103, 106, 107], "sub": {"w": 4, "h": 2, "base": 100, "start": 101, "gates": [104, 108], "open": true}, "tags": {"dry": [1, 7, 13, 19], "wall": [6, 12, 18, 24], "boss": [11, 17]}, "gone_fall": "beyond", "grip": ["press"], "mech_mul": 0.45, "aoe_every": 4, "far": {"cells": [1, 7, 13, 19], "mul": 0.5}, "fall": {"beyond": {"cells": [6, 12, 18, 24], "to": "beyond", "enter": true, "enter_why": "제 발로 벽에 몸을 던져", "rounds": 6, "story_rounds": 2, "back": [1, 7, 13, 19], "say": "벽에 끌려 방벽 너머로 넘어갔습니다! 6라운드 안에 돌아오는 틈에 서야 합니다.", "freed": "돌아오는 틈을 지나 마른 턱으로 굴러 나왔습니다.", "late": "끝내 돌아오는 틈을 찾지 못해"}, "out:beyond": {"lost": "방벽 너머 깊이 끌려 들어갔습니다."}}, "hold": {"cells": [1, 7, 13, 19], "reach": [4, 10, 16, 22, 5, 23], "by": "사슬을 붙잡고 "}, "heave": {"raw": 20, "why": "들썩이는 돌에", "say": "들썩이는 돌을 밟아 넘어졌습니다. 다음 라운드에는 옮겨 서지 못합니다."}, "mechs": {"slide": {"type": "sweep", "dir": "E", "n": 1, "every": 3, "off": 1, "left": 2, "safe": "dry", "tell": "바닥의 모래가 벽 쪽으로 쓸리기 시작한다. 마른 턱에 서거나, 손을 잡거나, 버텨야 한다.", "hit": "바닥이 벽 쪽으로 기웁니다! 마른 턱 밖의 모두가 벽 쪽으로 쓸려 갑니다.", "why": "쓸리는 바닥에"}, "anchor": {"type": "point", "pick": ["front", "back"], "n": 1, "need": "all", "hit_mul": 30, "every": 6, "off": 3, "left": 5, "tell": "바위손의 등에서 빛줄기가 팽팽해진다. 닻 칸에서 「당김 끊기」를 해야 한다. (앞면과 벽 너머의 뒷면을 같은 라운드에)", "ok": "빛줄기를 끊었습니다! 당김이 크게 흔들립니다.", "fail": "빛줄기를 다 끊지 못했습니다. 당김이 되살아나고 다음 쓸림이 거세집니다.", "regain": 2, "raw": 0, "boost": true, "duo": {"pick": ["front"], "tell": "바위손의 등에서 빛줄기가 팽팽해진다. 닻 칸에서 「당김 끊기」를 해야 한다. (둘이 싸울 때는 앞면만)"}}, "hand": {"type": "tank", "raw": 55, "push": "E", "every": 6, "off": 4, "left": 2, "tell": "바위손이 손을 바꿔 댄다. 가장 앞에 선 이를 벽 쪽으로 쓸어 낸다.", "hit": "바위손의 손이 {n}을(를) 벽 쪽으로 쓸어 냅니다!", "why": "바꿔 대는 손에"}, "debris": {"type": "line", "raw": 35, "push": "W", "brace_stop": true, "every": 5, "off": 2, "left": 2, "tell": "벽 쪽에서 끌려온 문짝과 널판이 한 줄로 날아온다.", "hit": "끌려온 널판이 한 줄을 쓸고 지나갑니다!", "why": "날아온 널판에", "unhold": "날아온 널판에 잡은 손이 풀렸습니다.", "stop_say": "버티며 받아 낸 널판이 그 자리에 걸렸습니다. 다음 쓸림 한 번을 막아 줍니다."}, "collapse": {"type": "point", "picks": [["back"], ["back"], ["front"], ["front"]], "n": 4, "seq": true, "adj": true, "need": "all", "hit_mul": 24, "every": 12, "off": 1, "left": 3, "tell": "벽이 무너진다! 빛줄기 넷이 번호 순으로 당겨진다 — 먼저 벽 너머 뒷면 둘(붙은 칸), 그다음 앞면 둘, 한 라운드에 하나씩.", "ok": "번호 맞춰 빛줄기 하나를 끊었습니다.", "fail": "빛줄기를 놓쳤습니다. 무너지는 벽이 더 세게 당깁니다.", "regain": 2, "raw": 30, "boost": true, "why": "당기는 벽에"}, "slide_fast": {"type": "sweep", "dir": "E", "n": 1, "every": 1, "off": 0, "left": 1, "safe": "dry", "hit": "무너지는 벽이 라운드마다 바닥을 끌어당깁니다!", "why": "무너지는 벽에"}}, "seq": [{"at": 100, "m": ["slide", "anchor", "aoe"]}, {"at": 87.5, "m": ["slide", "anchor", "aoe"], "say": "디뎠다가 떠난 돌이 들썩이기 시작한다."}, {"at": 75, "m": ["slide", "anchor", "debris", "aoe"], "say": "벽 쪽에서 끌려온 것들이 날아오기 시작한다."}, {"at": 50, "m": ["slide", "anchor", "debris", "hand", "aoe"], "say": "바위손이 손을 바꿔 대기 시작한다."}, {"at": 37.5, "m": ["slide", "anchor", "debris", "hand", "aoe"]}, {"at": 25, "m": ["slide_fast", "collapse", "hand", "aoe"], "on": {"gone": [5, 23], "push": "W", "push_say": "발밑의 벽 앞 줄이 무너져 한 칸 물러났습니다."}, "why": "무너지는 벽 앞 줄에", "say": "벽 앞 줄이 무너진다! 판이 한 줄 좁아지고, 당김이 멈추지 않는다."}]}, "story": {"phases": ["당김", "손 바꿔 대기", "팽팽한 빛줄기"], "min": 30, "round_s": 60, "hp_min": 14000, "hp_k": 40, "raw": [12, 2], "first": {"gil": 1500}, "board": {"mech_mul": 1, "fall_hp": 40, "heave": false, "mechs": {"slide": {"type": "sweep", "dir": "E", "n": 1, "every": 3, "off": 1, "left": 2, "safe": "dry", "tell": "바닥의 모래가 벽 쪽으로 쓸리기 시작한다. 마른 턱에 서거나, 손을 잡거나, 버텨야 한다.", "hit": "바닥이 벽 쪽으로 기웁니다! 마른 턱 밖의 모두가 벽 쪽으로 쓸려 갑니다.", "why": "쓸리는 바닥에"}, "anchor": {"type": "point", "pick": ["front"], "n": 1, "need": "all", "hit_mul": 18, "every": 6, "off": 3, "left": 3, "tell": "바위손의 등에서 빛줄기가 팽팽해진다. 닻 칸에서 「당김 끊기」를 해야 한다.", "ok": "빛줄기를 끊었습니다! 당김이 크게 흔들립니다.", "fail": "빛줄기를 다 끊지 못했습니다. 당김이 되살아나고 다음 쓸림이 거세집니다.", "regain": 0, "raw": 0, "boost": true}, "hand": {"type": "tank", "raw": 30, "push": "E", "every": 6, "off": 4, "left": 2, "tell": "바위손이 손을 바꿔 댄다. 가장 앞에 선 이를 벽 쪽으로 쓸어 낸다.", "hit": "바위손의 손이 {n}을(를) 벽 쪽으로 쓸어 냅니다!", "why": "바꿔 대는 손에"}}, "seq": [{"at": 100, "m": ["slide", "anchor"]}, {"at": 66, "m": ["slide", "anchor", "hand"], "say": "바위손이 손을 바꿔 대기 시작한다."}, {"at": 33, "m": ["slide", "anchor", "hand"], "say": "벽이 더 세게 당긴다."}], "aoe_every": 0}}, "both": {"with": "cheonhyeong", "name_style": "ns:1050", "name_style_name": "숨결"}, "ultimate": {"min": 35, "raw": [26, 3], "raw_n": [0.6, 0.7, 0.8, 0.85], "hp_min": 9600, "items": 3, "rest_hp": 30, "rest_rounds": 2, "tip": "역할을 나눠 둘 이상이 함께 가야 깰 수 있습니다 — 몰아칠 사람(공격)에 더해, 노림을 받아 버티거나 돕는 사람(방패·보조) 또는 돌볼 사람(치유)을 함께 꾸리세요.", "dps": {"ref": {"analyst": 625, "spearman": 562, "exorcist": 530, "formation": 530, "medic": 529, "sealmaster": 529, "scout": 514, "tamer": 514, "bloodknight": 478, "artificer": 452}, "hp_k": 80, "spec": "Lv55 · 10단계 무기 +10 · 10단계 방어구 한 벌 · 기술 55"}, "hp_n": [1, 0.7, 1, 1], "board": {"hide": true, "hand_mul": 0.6, "front_w": [3, 9, 15, 21], "mech_mul": 0.35, "mechs": {"slide": {"type": "sweep", "dir": "E", "n": 1, "every": 3, "off": 1, "left": 2, "safe": "dry", "tell": "바닥의 모래가 벽 쪽으로 쓸리기 시작한다. 마른 턱에 서거나, 손을 잡거나, 버텨야 한다.", "hit": "바닥이 벽 쪽으로 기웁니다! 마른 턱 밖의 모두가 벽 쪽으로 쓸려 갑니다.", "why": "쓸리는 바닥에"}, "anchor": {"type": "point", "pick": ["front"], "n": 1, "need": "all", "hit_mul": 30, "every": 6, "off": 3, "left": 5, "tell": "바위손의 등에서 빛줄기가 팽팽해진다. 닻 칸에서 「당김 끊기」를 해야 한다.", "ok": "빛줄기를 끊었습니다! 당김이 크게 흔들립니다.", "fail": "빛줄기를 다 끊지 못했습니다. 당김이 되살아나고 다음 쓸림이 거세집니다.", "regain": 2, "raw": 0, "boost": true, "duo": {"pick": ["front"], "tell": "바위손의 등에서 빛줄기가 팽팽해진다. 닻 칸에서 「당김 끊기」를 해야 한다. (둘이 싸울 때는 앞면만)"}}, "hand": {"type": "tank", "raw": 55, "push": "E", "every": 6, "off": 4, "left": 2, "tell": "바위손이 손을 바꿔 댄다. 가장 앞에 선 이를 벽 쪽으로 쓸어 낸다.", "hit": "바위손의 손이 {n}을(를) 벽 쪽으로 쓸어 냅니다!", "why": "바꿔 대는 손에"}, "debris": {"type": "line", "raw": 35, "push": "W", "brace_stop": true, "every": 5, "off": 2, "left": 2, "tell": "벽 쪽에서 끌려온 문짝과 널판이 한 줄로 날아온다.", "hit": "끌려온 널판이 한 줄을 쓸고 지나갑니다!", "why": "날아온 널판에", "unhold": "날아온 널판에 잡은 손이 풀렸습니다.", "stop_say": "버티며 받아 낸 널판이 그 자리에 걸렸습니다. 다음 쓸림 한 번을 막아 줍니다."}, "collapse": {"type": "point", "picks": [["front"], ["front"], ["front"], ["front"]], "n": 4, "seq": true, "adj": true, "need": "all", "hit_mul": 24, "every": 12, "off": 1, "left": 3, "tell": "벽이 무너진다! 앞면 빛줄기 넷이 번호 순으로 당겨진다 — 한 라운드에 하나씩.", "ok": "번호 맞춰 빛줄기 하나를 끊었습니다.", "fail": "빛줄기를 놓쳤습니다. 무너지는 벽이 더 세게 당깁니다.", "regain": 2, "raw": 30, "boost": true, "why": "당기는 벽에"}, "slide_fast": {"type": "sweep", "dir": "E", "n": 1, "every": 1, "off": 0, "left": 1, "safe": "dry", "hit": "무너지는 벽이 라운드마다 바닥을 끌어당깁니다!", "why": "무너지는 벽에"}, "wipe_gone": {"type": "gone", "cells": [4, 10, 16, 22], "left": 10, "every": 999, "off": 0, "tell": "벽 앞 줄이 또 한 줄 흔들린다. 숫자가 다 되면 그 줄이 무너진다.", "hit": "벽 앞 줄이 또 한 줄 무너진다! 무너진 칸에 선 이는 벽 너머로 떨어진다.", "why": "무너지는 줄에"}, "wipe_anchor": {"type": "point", "picks": [["back"], ["back"], ["front_w"], ["front_w"]], "n": 4, "seq": true, "adj": true, "need": "all", "hit_mul": 24, "left": 5, "every": 999, "off": 0, "tell": "빛줄기 넷이 번호 순으로 당겨진다 — 벽 너머 뒷면 둘, 그다음 앞면 둘, 한 라운드에 하나씩.", "ok": "번호 맞춰 빛줄기 하나를 끊었습니다.", "fail": "번호 맞춰 빛줄기를 끊지 못했습니다.", "regain": 0, "raw": 0, "soft": {"why": "당기는 벽", "hurt": 50, "regain": 5, "say": "그 빛줄기에 닿을 수 있는 이가 없었습니다. 벽이 크게 당기지만, 모두를 끌어가지는 못했습니다."}}, "wipe_check": {"type": "check", "cells": "dry", "left": 12, "every": 999, "off": 0, "tell": "벽이 마지막으로 당긴다! 그때 모두 마른 턱이나 마른 턱에 닿은 사슬 위에 있어야 한다.", "ok": "모두 손을 떼고 마른 턱에 섰습니다.", "fail": "아직 마른 턱 밖에 남아 있습니다."}}, "wipe": ["wipe_gone", "wipe_anchor", "wipe_check"], "wipe_easy": []}}}$j$::jsonb));
end $$;

create or replace function public.world_mb_on(p_boss text)
 returns boolean language sql immutable set search_path = ''
as $f$ select coalesce(public.world_boss_rules() -> p_boss ->> 'engine', '') = 'mb' $f$;

create or replace function public.world_mb_step(p_rb jsonb, p_cell integer, p_dir text)
 returns integer language plpgsql immutable set search_path = ''
as $f$
declare base int := coalesce((p_rb -> 'sub' ->> 'base')::int, 100); s boolean := p_cell > base; w int; h int; i int; x int; y int; t int; tx int; ty int; dx int; dy int;
begin
  if p_cell is null then return null; end if;
  if s then w := (p_rb -> 'sub' ->> 'w')::int; h := (p_rb -> 'sub' ->> 'h')::int; i := p_cell - base - 1;
  else w := (p_rb ->> 'w')::int; h := (p_rb ->> 'h')::int; i := p_cell - 1; end if;
  x := i % w; y := i / w;
  if p_dir in ('N', 'S', 'E', 'W') then dx := case p_dir when 'E' then 1 when 'W' then -1 else 0 end; dy := case p_dir when 'S' then 1 when 'N' then -1 else 0 end;
  else
    t := substr(p_dir, 2)::int - 1; tx := t % (p_rb ->> 'w')::int; ty := t / (p_rb ->> 'w')::int;
    if s then return null; end if;
    dx := sign(tx - x); dy := sign(ty - y);
    if abs(tx - x) >= abs(ty - y) then dy := 0; else dx := 0; end if;
    if left(p_dir, 1) = 'A' then dx := -dx; dy := -dy; if dx = 0 and dy = 0 then return null; end if; end if;
    if dx = 0 and dy = 0 then return null; end if;
  end if;
  x := x + dx; y := y + dy;
  if x < 0 or y < 0 or x >= w or y >= h then return null; end if;
  return case when s then base else 0 end + y * w + x + 1;
end $f$;

create or replace function public.world_mb_kind(p_rb jsonb, p_b jsonb, p_cell integer)
 returns text language plpgsql immutable set search_path = ''
as $f$
declare k text;
begin
  if p_cell is null then return 'off'; end if;
  if coalesce(p_rb -> 'block', '[]'::jsonb) @> to_jsonb(p_cell) then return 'block'; end if;
  for k in select jsonb_object_keys(coalesce(p_rb -> 'fall', '{}'::jsonb)) loop
    if p_rb -> 'fall' -> k -> 'cells' @> to_jsonb(p_cell) then return 'fall:' || k; end if;
  end loop;
  if coalesce(p_b -> 'gone', '[]'::jsonb) @> to_jsonb(p_cell) then return 'fall:' || coalesce(p_rb ->> 'gone_fall', 'out'); end if;
  return 'floor';
end $f$;

create or replace function public.world_mb_nb(p_rb jsonb, p_b jsonb, p_cell integer)
 returns integer[] language sql immutable set search_path = ''
as $f$ select coalesce(array_agg(z order by z), '{}') from (select public.world_mb_step(p_rb, p_cell, d) z from unnest(array['N', 'S', 'E', 'W']) d) v
  where z is not null and (public.world_mb_kind(p_rb, p_b, z) = 'floor'
    or (public.world_mb_kind(p_rb, p_b, z) like 'fall:%' and coalesce((p_rb -> 'fall' -> substr(public.world_mb_kind(p_rb, p_b, z), 6) ->> 'enter')::boolean, false))) $f$;

create or replace function public.world_mb_dist(p_rb jsonb, p_a integer, p_b integer)
 returns integer language sql immutable set search_path = ''
as $f$ select case when p_a is null or p_b is null or (p_a > coalesce((p_rb -> 'sub' ->> 'base')::int, 100)) <> (p_b > coalesce((p_rb -> 'sub' ->> 'base')::int, 100)) then 99
  when p_a > coalesce((p_rb -> 'sub' ->> 'base')::int, 100) then abs((p_a - (p_rb -> 'sub' ->> 'base')::int - 1) / (p_rb -> 'sub' ->> 'w')::int - (p_b - (p_rb -> 'sub' ->> 'base')::int - 1) / (p_rb -> 'sub' ->> 'w')::int)
    + abs((p_a - (p_rb -> 'sub' ->> 'base')::int - 1) % (p_rb -> 'sub' ->> 'w')::int - (p_b - (p_rb -> 'sub' ->> 'base')::int - 1) % (p_rb -> 'sub' ->> 'w')::int)
  else abs((p_a - 1) / (p_rb ->> 'w')::int - (p_b - 1) / (p_rb ->> 'w')::int) + abs((p_a - 1) % (p_rb ->> 'w')::int - (p_b - 1) % (p_rb ->> 'w')::int) end $f$;

create or replace function public.world_mb_hurt_mul(p_fight uuid, p_uid uuid)
 returns numeric language plpgsql stable security definer set search_path = pg_catalog, public
as $f$
declare rb jsonb := public.world_boss_fight_rules(p_fight) -> 'board'; f public.world_gw_fights%rowtype; m public.world_gw_members%rowtype; v numeric := 1;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found then return 1; end if;
  if m.pos is not null and coalesce((f.board -> 'mark' ->> m.pos::text)::int, -1) >= f.round then v := v * (1 + coalesce((rb ->> 'mark_hurt')::numeric, 20) / 100.0); end if;
  v := v * (1 + coalesce(m.gval, 0) * coalesce((rb -> 'stack' ->> 'hurt')::numeric, 0) / 100.0);
  v := v * (1 + jsonb_array_length(coalesce(f.board -> 'mimic' -> 'atk', '[]'::jsonb)) * coalesce((rb -> 'mimic' ->> 'atk')::numeric, 0) / 100.0);
  return v;
end $f$;

create or replace function public.world_mb_dmg(p_fight uuid, p_uid uuid, p_raw numeric, p_round integer, p_why text, p_guardable boolean)
 returns integer language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare m public.world_gw_members%rowtype; f public.world_gw_fights%rowtype; br jsonb := public.world_boss_fight_rules(p_fight);
begin
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found or m.out_rounds > 0 or m.rest then return 0; end if;
  select * into f from public.world_gw_fights where fight_id = p_fight;
  return public.world_gw_hurt(p_fight, p_uid, round(p_raw * coalesce((br -> 'board' ->> 'mech_mul')::numeric, 1) * (1 + coalesce((br ->> 'enrage')::numeric, 0) * f.enrage)
    * public.world_mb_hurt_mul(p_fight, p_uid) * (1 - coalesce((m.stats ->> 'solo_guard')::numeric, 0) / 100.0)
    * case when p_guardable and coalesce(m.act ->> 'a', 'guard') in ('guard', 'brace') then 0.5 else 1 end)::int, p_round, p_why);
end $f$;

create or replace function public.world_mb_fall(p_fight uuid, p_uid uuid, p_kind text, p_round integer, p_why text)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; fk jsonb := rb -> 'fall' -> p_kind; m public.world_gw_members%rowtype;
  f public.world_gw_fights%rowtype; story boolean; to_c int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid for update;
  if not found or m.out_rounds > 0 then return; end if;
  story := f.mode = 'story';
  if fk is null or coalesce(fk ->> 'to', 'out') = 'out' then
    if story or (fk ->> 'hp') is not null then
      perform public.world_gw_say(p_fight, p_round, 'bad', m.name || ' — ' || p_why || ' ' || coalesce(fk ->> 'near', '떨어질 뻔했다가 간신히 버텼습니다.'));
      perform public.world_gw_hurt(p_fight, p_uid, coalesce((fk ->> 'hp')::int, (rb ->> 'fall_hp')::int, 40), p_round, p_why);
      to_c := (select c from jsonb_array_elements_text(rb -> 'start') s(c0), lateral (select c0::int c) z order by public.world_mb_dist(rb, c, m.pos), c limit 1);
      update public.world_gw_members set prev = pos::text, pos = to_c where fight_id = p_fight and owner_id = p_uid;
      perform public.world_gw_pushed(p_fight, p_uid, p_round);
      return;
    end if;
    update public.world_gw_members set out_rounds = 9999, rest = false, falls = falls + 1 where fight_id = p_fight and owner_id = p_uid;
    update public.world_gw_fights set board = jsonb_set(coalesce(board, '{}'::jsonb), '{fell}', coalesce(board -> 'fell', '[]'::jsonb) || to_jsonb(p_uid::text)) where fight_id = p_fight;
    perform public.world_gw_pushed(p_fight, p_uid, p_round);
    perform public.world_gw_say(p_fight, p_round, 'bad', m.name || ' — ' || p_why || ' ' || coalesce(fk ->> 'lost', '떨어졌습니다.') || ' 이 싸움에는 다시 돌아올 수 없습니다.');
    return;
  end if;
  if story then perform public.world_gw_hurt(p_fight, p_uid, coalesce((rb ->> 'fall_hp')::int, 40), p_round, p_why); select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid; end if;
  if fk ->> 'to' = 'inside' then
    update public.world_gw_members set prev = pos::text, pos = null, out_rounds = 9000, rest = false, act = null where fight_id = p_fight and owner_id = p_uid;
  else
    to_c := (rb -> 'sub' ->> 'start')::int;
    update public.world_gw_members set prev = pos::text, pos = to_c, rest = false where fight_id = p_fight and owner_id = p_uid;
  end if;
  update public.world_gw_fights set board = jsonb_set(coalesce(board, '{}'::jsonb), '{inside}', coalesce(board -> 'inside', '{}'::jsonb)
    || jsonb_build_object(p_uid::text, jsonb_build_object('k', p_kind, 'left', case when story then coalesce((fk ->> 'story_rounds')::int, 2) else (fk ->> 'rounds')::int end,
      'w', f.mode = 'ultimate' and coalesce(f.board ->> 'wipe', '') = 'on'))) where fight_id = p_fight;
  perform public.world_gw_pushed(p_fight, p_uid, p_round);
  perform public.world_gw_say(p_fight, p_round, 'bad', m.name || ' — ' || p_why || ' ' || (fk ->> 'say'));
end $f$;

create or replace function public.world_mb_free(p_fight uuid, p_uid uuid, p_round integer, p_by text)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare rb jsonb := public.world_boss_fight_rules(p_fight) -> 'board'; f public.world_gw_fights%rowtype; m public.world_gw_members%rowtype; k text; fk jsonb; c int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  k := f.board -> 'inside' -> p_uid::text ->> 'k';
  if k is null then return; end if;
  fk := rb -> 'fall' -> k;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  select z into c from jsonb_array_elements_text(fk -> 'back') with ordinality v(z0, o), lateral (select z0::int z) zz
   where public.world_mb_kind(rb, f.board, z) = 'floor' order by (select count(*) from public.world_gw_members y where y.fight_id = p_fight and y.pos = z), o limit 1;
  update public.world_gw_members set pos = coalesce(c, (rb -> 'start' ->> 0)::int), prev = null, out_rounds = 0, rest = false where fight_id = p_fight and owner_id = p_uid;
  update public.world_gw_fights set board = jsonb_set(board, '{inside}', (board -> 'inside') - p_uid::text) where fight_id = p_fight;
  perform public.world_gw_say(p_fight, p_round, 'good', m.name || ' — ' || coalesce(p_by, '') || (fk ->> 'freed'));
end $f$;

create or replace function public.world_mb_begin(p_fight uuid, p_n integer)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; x record; k int := 0; s text;
begin
  for x in select owner_id from public.world_gw_members where fight_id = p_fight order by joined_at, owner_id loop
    update public.world_gw_members set gval = 0, pos = (rb -> 'start' ->> (k % jsonb_array_length(rb -> 'start')))::int, prev = null where fight_id = p_fight and owner_id = x.owner_id;
    k := k + 1;
  end loop;
  update public.world_gw_fights set board = coalesce(board, '{}'::jsonb) || jsonb_build_object('hz', '[]'::jsonb, 'hid', 0, 'seq', 0, 'fell', '[]'::jsonb, 'cut', 0,
    'gone', '[]'::jsonb, 'mark', '{}'::jsonb, 'inside', '{}'::jsonb, 'heave', '[]'::jsonb, 'pin', '[]'::jsonb, 'anch', '[]'::jsonb, 'mimic', '{}'::jsonb, 'stop', '[]'::jsonb) where fight_id = p_fight;
  for s in select jsonb_array_elements_text(br -> 'say' -> 'begin') loop perform public.world_gw_say(p_fight, 0, 'phase', s); end loop;
end $f$;

create or replace function public.world_mb_round(p_fight uuid)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare f public.world_gw_fights%rowtype; br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb; b jsonb; nr int; ph int; tell text := ''; n int; na int; alive uuid[];
  hz jsonb := '[]'; h jsonb; cur jsonb; mechs text[]; story boolean; len int := 5; hid int; c int; cells int[]; i int; due boolean := false; aoe boolean := false;
  cuts jsonb; cut int; mk text; sp jsonb; e jsonb; g jsonb; groups jsonb; pool int[]; who uuid; uk text; ins jsonb; lost uuid[] := '{}'; sub boolean; w int; wgo boolean := false;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  rb := br -> 'board'; b := coalesce(f.board, '{}'::jsonb); nr := f.round + 1; story := f.mode = 'story';
  ph := case when f.hp * 4 > f.max_hp * 3 then 1 when f.hp * 2 > f.max_hp then 2 when f.hp * 4 > f.max_hp then 3 else 4 end;
  update public.world_gw_members set out_rounds = 9999, rest = false where fight_id = p_fight and owner_id::text in (select jsonb_array_elements_text(coalesce(b -> 'fell', '[]'::jsonb)));
  ins := coalesce(b -> 'inside', '{}'::jsonb);
  for uk in select jsonb_object_keys(ins) loop
    if (ins -> uk ->> 'left')::int <= 0 then lost := lost || uk::uuid;
    else ins := jsonb_set(ins, array[uk, 'left'], to_jsonb((ins -> uk ->> 'left')::int - 1)); end if;
  end loop;
  b := b || jsonb_build_object('inside', ins);
  update public.world_gw_fights set board = b where fight_id = p_fight;
  foreach who in array lost loop
    uk := ins -> who::text ->> 'k';
    if story then perform public.world_mb_free(p_fight, who, nr, '');
    elsif f.mode = 'ultimate' and coalesce((ins -> who::text ->> 'w')::boolean, false) then
      perform public.world_ug_wipe(p_fight, nr, br -> 'say' ->> 'wipe_lost');
      return;
    else
      update public.world_gw_fights set board = jsonb_set(board, '{inside}', (board -> 'inside') - who::text) where fight_id = p_fight;
      update public.world_gw_members set out_rounds = 0 where fight_id = p_fight and owner_id = who;
      perform public.world_mb_fall(p_fight, who, 'out:' || uk, nr, coalesce(rb -> 'fall' -> uk ->> 'late', ''));
      if rb -> 'fall' -> uk -> 'lost' is not null then
        select job_key into mk from public.world_gw_members where fight_id = p_fight and owner_id = who;
        mk := case when mk in ('artificer', 'bloodknight') then 'guard' when mk in ('medic', 'formation') then 'heal' else 'atk' end;
        update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * coalesce((rb -> 'fall' -> uk -> 'lost' ->> 'regain')::numeric, 0) / 100.0)::int),
          board = jsonb_set(board, array['mimic', mk], coalesce(board -> 'mimic' -> mk, '[]'::jsonb) || to_jsonb(who::text)) where fight_id = p_fight returning * into f;
        perform public.world_gw_say(p_fight, nr, 'boss', rb -> 'mimic' -> 'say' ->> mk);
      end if;
    end if;
  end loop;
  select * into f from public.world_gw_fights where fight_id = p_fight;
  b := f.board;
  select count(*) into n from public.world_gw_members where fight_id = p_fight;
  select coalesce(array_agg(owner_id order by random()), '{}') into alive from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and pos is not null;
  na := coalesce(array_length(alive, 1), 0);
  hid := coalesce((b ->> 'hid')::int, 0);
  cur := public.world_dh_seq(p_fight, f.hp, f.max_hp);
  mechs := array(select jsonb_array_elements_text(cur -> 'm'));
  if (cur ->> 'i')::int <> coalesce((b ->> 'seq')::int, 0) then
    b := b || jsonb_build_object('seq', (cur ->> 'i')::int);
    if cur -> 'on' -> 'gone' is not null then
      b := b || jsonb_build_object('gone_perm', coalesce(b -> 'gone_perm', '[]'::jsonb) || (cur -> 'on' -> 'gone'), 'gone', coalesce(b -> 'gone', '[]'::jsonb) || (cur -> 'on' -> 'gone'));
      update public.world_gw_fights set board = b where fight_id = p_fight;
      for who, c in select owner_id, pos from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and pos::text in (select jsonb_array_elements_text(cur -> 'on' -> 'gone')) loop
        i := public.world_mb_step(rb, c, coalesce(cur -> 'on' ->> 'push', 'W'));
        if i is not null and public.world_mb_kind(rb, b, i) = 'floor' then
          update public.world_gw_members set prev = pos::text, pos = i where fight_id = p_fight and owner_id = who;
          perform public.world_gw_say(p_fight, nr, 'bad', (select name from public.world_gw_members where fight_id = p_fight and owner_id = who) || ' — ' || coalesce(cur -> 'on' ->> 'push_say', '발밑이 무너져 옆 칸으로 물러났습니다.'));
        else
          perform public.world_mb_fall(p_fight, who, coalesce(rb ->> 'gone_fall', 'out'), nr, coalesce(cur ->> 'why', ''));
        end if;
      end loop;
      select board into b from public.world_gw_fights where fight_id = p_fight;
      b := b || jsonb_build_object('seq', (cur ->> 'i')::int);
    end if;
    if cur ->> 'say' is not null then perform public.world_gw_say(p_fight, nr, 'phase', cur ->> 'say'); end if;
  end if;
  if not story and f.mode <> 'ultimate' then
    cuts := br -> 'dps' -> 'cuts'; cut := coalesce((b ->> 'cut')::int, 0);
    if cuts is not null and cut < jsonb_array_length(cuts) and nr > (cuts ->> cut)::int then
      if f.hp * 4 > f.max_hp * (3 - cut) then
        update public.world_gw_fights set enrage = enrage + coalesce((br -> 'dps' ->> 'cut_enrage')::int, 1) where fight_id = p_fight;
        perform public.world_gw_say(p_fight, nr, 'bad', br -> 'say' ->> 'cut_bad');
      else
        perform public.world_gw_say(p_fight, nr, 'good', br -> 'say' ->> 'cut_good');
      end if;
      b := b || jsonb_build_object('cut', cut + 1);
    end if;
  end if;
  for h in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) loop
    hz := hz || jsonb_build_array(h || jsonb_build_object('left', (h ->> 'left')::int - 1));
  end loop;
  wgo := f.mode = 'ultimate' and b ->> 'wipe' = 'go';
  if wgo then
    mechs := array(select jsonb_array_elements_text(rb -> 'wipe'));
    hz := '[]';
    b := b || jsonb_build_object('wipe', 'on', 'gone', coalesce(b -> 'gone_perm', '[]'::jsonb), 'skip', '[]'::jsonb, 'boost', 0);
    perform public.world_gw_say(p_fight, nr, 'wm', br -> 'say' ->> 'wipe');
  elsif f.mode = 'ultimate' and b ->> 'wipe' = 'on' then
    mechs := array(select z from unnest(mechs) z where coalesce(rb -> 'wipe_easy', '[]'::jsonb) ? z);
  end if;
  if na > 0 then
    foreach mk in array mechs loop
      sp := rb -> 'mechs' -> mk;
      if sp ? 'duo' and (select count(*) from public.world_gw_members where fight_id = p_fight) = 2 then sp := sp || (sp -> 'duo'); end if;
      if sp is null or sp ->> 'type' = 'passive' then continue; end if;
      if not wgo and nr % (sp ->> 'every')::int <> (sp ->> 'off')::int then continue; end if;
      if sp ->> 'type' = 'engulf' then
        select owner_id into who from public.world_gw_members where fight_id = p_fight and owner_id = any (alive) and pos <= coalesce((rb -> 'sub' ->> 'base')::int, 100)
          order by (stats ->> 'pres')::numeric desc, random() limit 1;
        if who is not null then
          update public.world_gw_fights set board = b where fight_id = p_fight;
          perform public.world_mb_fall(p_fight, who, sp ->> 'fall', nr, sp ->> 'why');
          select board into b from public.world_gw_fights where fight_id = p_fight;
          alive := array_remove(alive, who); na := na - 1;
        end if;
        continue;
      end if;
      if exists (select 1 from jsonb_array_elements(hz) z where z ->> 'key' = mk) and not coalesce((sp ->> 'stack')::boolean, false) then continue; end if;
      if sp ->> 'type' = 'pair' and na < 2 then continue; end if;
      e := jsonb_build_object('key', mk, 'type', sp ->> 'type', 'left', (sp ->> 'left')::int);
      if sp ->> 'type' = 'zone' then
        pool := array(select jsonb_array_elements_text(coalesce(rb -> (sp ->> 'from'), '[]'::jsonb))::int);
        if cardinality(pool) = 0 then pool := array(select z from generate_series(1, (rb ->> 'w')::int * (rb ->> 'h')::int) z where public.world_mb_kind(rb, b, z) = 'floor'); end if;
        pool := array(select z from unnest(pool) z where not exists (select 1 from jsonb_array_elements(hz) e2, jsonb_array_elements(coalesce(e2 -> 'groups', '[]'::jsonb)) gg
            where e2 ->> 'type' = 'point' and abs((e2 ->> 'left')::int - (sp ->> 'left')::int) <= 1 and gg @> to_jsonb(z))
          and not exists (select 1 from unnest(mechs) m2, jsonb_array_elements(coalesce(rb -> 'mechs' -> m2 -> 'groups', '[]'::jsonb)) gg
            where rb -> 'mechs' -> m2 ->> 'type' = 'point' and gg @> to_jsonb(z)));
        cells := '{}';
        for i in 1 .. least(na, (sp ->> 'cells')::int) loop
          select pos into c from public.world_gw_members where fight_id = p_fight and owner_id = alive[i];
          if c = any (pool) and not (c = any (cells)) then cells := cells || c; end if;
        end loop;
        while cardinality(cells) < (sp ->> 'cells')::int and exists (select 1 from unnest(pool) z where not (z = any (cells))) loop
          select z into c from unnest(pool) z where not (z = any (cells)) order by random() limit 1;
          cells := cells || c;
        end loop;
        e := e || jsonb_build_object('cells', to_jsonb(cells));
      elsif sp ->> 'type' = 'line' then
        w := (rb ->> 'w')::int;
        select pos into c from public.world_gw_members where fight_id = p_fight and owner_id = alive[1];
        if c is null or c > coalesce((rb -> 'sub' ->> 'base')::int, 100) then c := 1 + floor(random() * w * (rb ->> 'h')::int)::int; end if;
        cells := array(select z from generate_series(((c - 1) / w) * w + 1, ((c - 1) / w) * w + w) z where public.world_mb_kind(rb, b, z) = 'floor');
        e := e || jsonb_build_object('cells', to_jsonb(cells), 'row', (c - 1) / w);
      elsif sp ->> 'type' = 'pair' then
        e := e || jsonb_build_object('a', alive[1], 'b', alive[2]);
      elsif sp ->> 'type' = 'tank' then
        select owner_id into who from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and pos is not null
          order by (stats ->> 'pres')::numeric desc, random() limit 1;
        e := e || jsonb_build_object('t', who);
      elsif sp ->> 'type' = 'point' then
        groups := '[]';
        for i in 1 .. coalesce((sp ->> 'n')::int, 1) loop
          if sp -> 'groups' is not null then g := sp -> 'groups' -> (i - 1);
          else
            g := '[]';
            for uk in select jsonb_array_elements_text(coalesce(sp -> 'picks' -> (i - 1), sp -> 'pick')) loop
              select z into c from (select jsonb_array_elements_text(rb -> uk)::int z) v
               where public.world_mb_kind(rb, b, z) = 'floor' and not exists (select 1 from jsonb_array_elements(groups) gg, jsonb_array_elements(gg) q where (q #>> '{}')::int = z)
                 and (not coalesce((sp ->> 'adj')::boolean, false) or i = 1 or (sp -> 'picks' -> (i - 1)) is distinct from (sp -> 'picks' -> (i - 2))
                   or public.world_mb_dist(rb, z, (groups -> (i - 2) ->> 0)::int) = 1)
                 and not (g @> to_jsonb(z))
               order by case when uk = 'back' and coalesce((sp ->> 'adj')::boolean, false) and (sp -> 'picks' -> i) is distinct from (sp -> 'picks' -> (i - 1))
                   and not exists (select 1 from jsonb_array_elements_text(coalesce(rb -> 'sub' -> 'gates', '[]'::jsonb)) gt where public.world_mb_dist(rb, z, gt::int) = 1) then 1 else 0 end, random() limit 1;
              if c is not null then g := g || to_jsonb(c); end if;
            end loop;
          end if;
          groups := groups || jsonb_build_array(g);
        end loop;
        if coalesce((sp ->> 'seq')::boolean, false) then
          for i in 0 .. jsonb_array_length(groups) - 1 loop
            hid := hid + 1;
            hz := hz || jsonb_build_array(jsonb_build_object('id', hid, 'key', mk, 'type', 'point', 'left', (sp ->> 'left')::int + i, 'groups', jsonb_build_array(groups -> i), 'no', i + 1)
              || case when wgo then '{"wipe": true}'::jsonb else '{}'::jsonb end);
          end loop;
          tell := tell || case when tell <> '' then ' ' else '' end || (sp ->> 'tell');
          continue;
        end if;
        e := e || jsonb_build_object('groups', groups);
      elsif sp ->> 'type' = 'sweep' then
        e := e || jsonb_build_object('dir', sp ->> 'dir');
      elsif sp ->> 'type' = 'gone' then
        e := e || jsonb_build_object('cells', sp -> 'cells');
      end if;
      hid := hid + 1;
      hz := hz || jsonb_build_array(e || jsonb_build_object('id', hid) || case when wgo then '{"wipe": true}'::jsonb else '{}'::jsonb end);
      tell := tell || case when tell <> '' then ' ' else '' end || coalesce(sp ->> 'tell', '');
    end loop;
    aoe := coalesce((rb ->> 'aoe_every')::int, 0) > 0 and 'aoe' = any (mechs) and nr % (rb ->> 'aoe_every')::int = 0;
  end if;
  if exists (select 1 from jsonb_array_elements(hz) z where (z ->> 'left')::int <= 0) then due := true; end if;
  if tell = '' then tell := br -> 'say' ->> 'idle'; end if;
  b := b || jsonb_build_object('hz', hz, 'hid', hid);
  if jsonb_typeof(rb -> 'sub' -> 'gates') = 'array' then
    b := b || jsonb_build_object('gate', case when coalesce((rb -> 'sub' ->> 'open')::boolean, false) then rb -> 'sub' -> 'gates'
      else jsonb_build_array(rb -> 'sub' -> 'gates' -> ((nr / coalesce((rb -> 'sub' ->> 'gate_every')::int, 3)) % jsonb_array_length(rb -> 'sub' -> 'gates'))) end);
  end if;
  update public.world_gw_fights set phase = ph, round = nr, cycle = f.cycle + 1, board = b,
    mech = jsonb_build_object('k', 'normal', 'phase_name', br -> 'phases' ->> ((cur ->> 'i')::int), 'aoe', aoe, 'tell', tell, 'mechs', to_jsonb(mechs)),
    round_ends_at = now() + make_interval(secs => case when not story then case when due then 10 else len end when n = 1 then 86400 else (br ->> 'round_s')::int end), updated_at = now()
   where fight_id = p_fight;
  update public.world_gw_members set act = null where fight_id = p_fight;
  perform public.world_gw_say(p_fight, nr, case when due then 'warn' else 'tell' end, tell);
end $f$;

create or replace function public.world_mb_push(p_fight uuid, p_uid uuid, p_dir text, p_n integer, p_round integer, p_why text)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare rb jsonb := public.world_boss_fight_rules(p_fight) -> 'board'; f public.world_gw_fights%rowtype; m public.world_gw_members%rowtype; n int := p_n; c int; nx int; i int; k text; pv text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found or m.out_rounds > 0 or m.rest or m.pos is null then return; end if;
  if coalesce(m.act ->> 'a', 'guard') = 'brace' then n := n - 1; end if;
  pv := case when public.world_gw_pushed_at(p_fight, p_uid) is distinct from p_round then m.pos::text else m.prev end;
  c := m.pos;
  for i in 1 .. greatest(0, n) loop
    nx := public.world_mb_step(rb, c, p_dir);
    k := public.world_mb_kind(rb, f.board, nx);
    if k in ('off', 'block') then exit; end if;
    if k like 'fall:%' then
      update public.world_gw_members set prev = pv, pos = nx where fight_id = p_fight and owner_id = p_uid;
      perform public.world_mb_fall(p_fight, p_uid, substr(k, 6), p_round, p_why);
      return;
    end if;
    c := nx;
  end loop;
  update public.world_gw_members set prev = pv, pos = c where fight_id = p_fight and owner_id = p_uid;
  if c <> m.pos then perform public.world_gw_pushed(p_fight, p_uid, p_round); end if;
end $f$;

create or replace function public.world_mb_steps(p_fight uuid, p_round integer)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; f public.world_gw_fights%rowtype; b jsonb; x record; t int; left_cells int[] := '{}';
  heave int[]; pin text[]; newpin text[] := '{}'; na int; nb_ int; ok boolean; anch uuid[] := '{}'; grown boolean; dry int[]; base int; gate int[]; k text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  b := coalesce(f.board, '{}'::jsonb);
  heave := array(select jsonb_array_elements_text(coalesce(b -> 'heave', '[]'::jsonb))::int);
  pin := array(select jsonb_array_elements_text(coalesce(b -> 'pin', '[]'::jsonb)));
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and act ? 'm' and pos is not null order by joined_at, owner_id loop
    if x.owner_id::text = any (pin) then
      perform public.world_gw_say(p_fight, p_round, 'miss', x.name || ' — ' || coalesce(rb -> 'stack' ->> 'pin_say', '발이 묶여 옮겨 서지 못했습니다.'));
      continue;
    end if;
    t := (x.act ->> 'm')::int;
    if t = any (public.world_mb_nb(rb, b, x.pos)) then
      update public.world_gw_members set prev = pos::text, pos = t where fight_id = p_fight and owner_id = x.owner_id;
      left_cells := left_cells || x.pos::int;
      k := public.world_mb_kind(rb, b, t);
      if k like 'fall:%' then
        update public.world_gw_fights set board = b where fight_id = p_fight;
        perform public.world_mb_fall(p_fight, x.owner_id, substr(k, 6), p_round, coalesce(rb -> 'fall' -> substr(k, 6) ->> 'enter_why', ''));
        select board into b from public.world_gw_fights where fight_id = p_fight;
        continue;
      end if;
      if jsonb_typeof(rb -> 'heave') = 'object' and t = any (heave) and t <= base then
        perform public.world_mb_dmg(p_fight, x.owner_id, (rb -> 'heave' ->> 'raw')::numeric, p_round, rb -> 'heave' ->> 'why', false);
        newpin := newpin || x.owner_id::text;
        perform public.world_gw_say(p_fight, p_round, 'bad', x.name || ' — ' || (rb -> 'heave' ->> 'say'));
      end if;
    end if;
  end loop;
  if jsonb_typeof(rb -> 'sides') = 'object' then
    select count(*) filter (where pos::text in (select jsonb_array_elements_text(rb -> 'sides' -> 'a'))), count(*) filter (where pos::text in (select jsonb_array_elements_text(rb -> 'sides' -> 'b')))
      into na, nb_ from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and act ->> 'a' in ('attack', 'coop');
    b := b || jsonb_build_object('ob', case when na > 0 and nb_ > 0 then 1 else coalesce((rb -> 'sides' ->> 'mul')::numeric, 0.5) end);
  end if;
  if jsonb_typeof(rb -> 'hold') = 'object' then
    dry := array(select jsonb_array_elements_text(rb -> 'hold' -> 'cells')::int);
    anch := array(select owner_id from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and act ->> 'a' = 'hold' and pos = any (dry));
    loop
      grown := false;
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'hold' and not (y.owner_id = any (anch)) loop
        if exists (select 1 from public.world_gw_members z where z.fight_id = p_fight and z.owner_id = any (anch) and public.world_mb_dist(rb, z.pos, x.pos) = 1) then anch := anch || x.owner_id; grown := true; end if;
      end loop;
      exit when not grown;
    end loop;
    b := b || jsonb_build_object('anch', to_jsonb(anch));
    base := coalesce((rb -> 'sub' ->> 'base')::int, 100);
    if exists (select 1 from public.world_gw_members z where z.fight_id = p_fight and z.owner_id = any (anch) and z.pos::text in (select jsonb_array_elements_text(rb -> 'hold' -> 'reach'))) then
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.pos > base and y.act ->> 'a' = 'hold' and b -> 'inside' ? y.owner_id::text loop
        update public.world_gw_fights set board = b where fight_id = p_fight;
        perform public.world_mb_free(p_fight, x.owner_id, p_round, rb -> 'hold' ->> 'by');
        select board into b from public.world_gw_fights where fight_id = p_fight;
      end loop;
    end if;
  end if;
  gate := array(select jsonb_array_elements_text(coalesce(b -> 'gate', '[]'::jsonb))::int);
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.pos = any (gate) and b -> 'inside' ? y.owner_id::text loop
    update public.world_gw_fights set board = b where fight_id = p_fight;
    perform public.world_mb_free(p_fight, x.owner_id, p_round, '');
    select board into b from public.world_gw_fights where fight_id = p_fight;
  end loop;
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'call' and y.pos is not null loop
    k := b -> 'inside' -> (x.act ->> 't') ->> 'k';
    if k is null or rb -> 'fall' -> k -> 'free' ->> 'act' is distinct from 'call' then
      perform public.world_gw_say(p_fight, p_round, 'miss', x.name || ' — 부를 사람이 없습니다.'); continue;
    end if;
    if not (rb -> (rb -> 'fall' -> k -> 'free' ->> 'at') @> to_jsonb(x.pos)) then
      perform public.world_gw_say(p_fight, p_round, 'miss', x.name || ' — ' || (rb -> 'fall' -> k -> 'free' ->> 'where')); continue;
    end if;
    update public.world_gw_fights set board = b where fight_id = p_fight;
    perform public.world_mb_free(p_fight, (x.act ->> 't')::uuid, p_round, x.name || '이(가) 이름을 불러 ');
    select board into b from public.world_gw_fights where fight_id = p_fight;
  end loop;
  b := b || jsonb_build_object('heave', case when jsonb_typeof(rb -> 'heave') = 'object' then to_jsonb(left_cells) else '[]'::jsonb end, 'pin', to_jsonb(newpin));
  update public.world_gw_fights set board = b where fight_id = p_fight;
end $f$;

create or replace function public.world_mb_on_attack(p_fight uuid, p_uid uuid, p_round integer, p_d numeric)
 returns numeric language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare rb jsonb := public.world_boss_fight_rules(p_fight) -> 'board'; f public.world_gw_fights%rowtype; m public.world_gw_members%rowtype; d numeric := p_d;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into m from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if m.pos > coalesce((rb -> 'sub' ->> 'base')::int, 100) then return 0; end if;
  if jsonb_typeof(rb -> 'far') = 'object' and rb -> 'far' -> 'cells' @> to_jsonb(m.pos) then d := d * (rb -> 'far' ->> 'mul')::numeric; end if;
  d := d * coalesce((f.board ->> 'ob')::numeric, 1);
  if coalesce((m.fx -> 'stifle' ->> 'u')::int, 0) >= p_round then d := d * (m.fx -> 'stifle' ->> 'd')::numeric; end if;
  d := d * power(1 - coalesce((rb -> 'mimic' ->> 'guard')::numeric, 0) / 100.0, jsonb_array_length(coalesce(f.board -> 'mimic' -> 'guard', '[]'::jsonb)));
  return d;
end $f$;

create or replace function public.world_mb_mech(p_fight uuid, p_round integer, p_broke boolean, p_delayed boolean, p_freed uuid[])
 returns numeric language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; f public.world_gw_fights%rowtype; b jsonb; x record; h jsonb; sp jsonb; keep jsonb := '[]';
  extra numeric := 0; cells int[]; g jsonb; okn int; ng int; gatk numeric := 0; nm text; doers uuid[]; ok boolean; d int; anch uuid[]; stop int[]; base int; a int; c int; q jsonb; rep int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  b := f.board; base := coalesce((rb -> 'sub' ->> 'base')::int, 100);
  anch := array(select jsonb_array_elements_text(coalesce(b -> 'anch', '[]'::jsonb))::uuid);
  stop := array(select jsonb_array_elements_text(coalesce(b -> 'stop', '[]'::jsonb))::int);
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'press' loop
    if not exists (select 1 from jsonb_array_elements(b -> 'hz') e, jsonb_array_elements(coalesce(e -> 'groups', '[]'::jsonb)) gg where (e ->> 'left')::int <= 0 and gg @> to_jsonb(x.pos)) then
      perform public.world_gw_say(p_fight, p_round, 'miss', x.name || ' — ' || coalesce(br -> 'say' ->> 'press_miss', '지금은 그 칸에서 할 일이 없습니다.'));
    end if;
  end loop;
  for h in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) order by (value ->> 'type') = 'sweep', value ->> 'id' loop
    if (h ->> 'left')::int > 0 then keep := keep || jsonb_build_array(h); continue; end if;
    sp := rb -> 'mechs' -> (h ->> 'key');
    if h ->> 'type' = 'zone' then
      cells := array(select jsonb_array_elements_text(h -> 'cells')::int);
      perform public.world_gw_say(p_fight, p_round, 'boss', replace(sp ->> 'hit', '{c}', array_to_string(cells, '·')));
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos = any (cells) loop
        perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric * case when p_broke then 0.5 else 1 end, p_round, sp ->> 'why', true);
        if f.mode = 'ultimate' then perform public.world_ug_weak_add(p_fight, x.owner_id, p_round); end if;
      end loop;
      if coalesce((sp ->> 'mark')::boolean, false) then
        select coalesce(board -> 'mark', '{}'::jsonb) into q from public.world_gw_fights where fight_id = p_fight;
        b := b || jsonb_build_object('mark', q || (select jsonb_object_agg(z::text, p_round + 1) from unnest(cells) z));
        update public.world_gw_fights set board = jsonb_set(board, '{mark}', b -> 'mark') where fight_id = p_fight;
      end if;
    elsif h ->> 'type' = 'line' then
      cells := array(select jsonb_array_elements_text(h -> 'cells')::int);
      perform public.world_gw_say(p_fight, p_round, 'boss', sp ->> 'hit');
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos = any (cells) loop
        perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric, p_round, sp ->> 'why', true);
        if f.mode = 'ultimate' then perform public.world_ug_weak_add(p_fight, x.owner_id, p_round); end if;
        if x.owner_id = any (anch) then anch := array_remove(anch, x.owner_id); perform public.world_gw_say(p_fight, p_round, 'bad', x.name || ' — ' || coalesce(sp ->> 'unhold', '잡은 손이 풀렸습니다.')); end if;
        if coalesce(x.act ->> 'a', '') = 'brace' and coalesce((sp ->> 'brace_stop')::boolean, false) then
          stop := stop || x.pos::int;
          perform public.world_gw_say(p_fight, p_round, 'good', x.name || ' — ' || (sp ->> 'stop_say'));
        elsif sp ->> 'push' is not null then
          perform public.world_mb_push(p_fight, x.owner_id, sp ->> 'push', 1, p_round, sp ->> 'why');
        end if;
      end loop;
    elsif h ->> 'type' = 'tank' then
      select * into x from public.world_gw_members y where y.fight_id = p_fight and y.owner_id = (h ->> 't')::uuid;
      if found and x.out_rounds = 0 and not x.rest and x.pos is not null then
        perform public.world_gw_say(p_fight, p_round, 'boss', replace(sp ->> 'hit', '{n}', x.name));
        perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric * case when coalesce(x.act ->> 'a', 'guard') in ('guard', 'brace') then 0.5 else 1 end, p_round, sp ->> 'why', true);
        if sp ->> 'push' is not null and not (x.owner_id = any (anch)) then perform public.world_mb_push(p_fight, x.owner_id, sp ->> 'push', 1, p_round, sp ->> 'why'); end if;
      end if;
    elsif h ->> 'type' = 'pair' then
      select pos into a from public.world_gw_members where fight_id = p_fight and owner_id = (h ->> 'a')::uuid;
      select pos into c from public.world_gw_members where fight_id = p_fight and owner_id = (h ->> 'b')::uuid;
      if (sp ->> 'mode' = 'split' and not ((rb -> 'sides' -> 'a' @> to_jsonb(a) and rb -> 'sides' -> 'b' @> to_jsonb(c)) or (rb -> 'sides' -> 'b' @> to_jsonb(a) and rb -> 'sides' -> 'a' @> to_jsonb(c))))
         or (coalesce(sp ->> 'mode', 'apart') = 'apart' and public.world_mb_dist(rb, a, c) <= (sp ->> 'dist')::int)
         or (sp ->> 'mode' = 'near' and public.world_mb_dist(rb, a, c) > (sp ->> 'dist')::int) then
        perform public.world_gw_say(p_fight, p_round, 'bad', sp ->> 'bad');
        for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.owner_id in ((h ->> 'a')::uuid, (h ->> 'b')::uuid) and y.out_rounds = 0 loop
          perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric, p_round, sp ->> 'why', false);
          if jsonb_typeof(rb -> 'stack') = 'object' then
            update public.world_gw_members set gval = coalesce(gval, 0) + 1 where fight_id = p_fight and owner_id = x.owner_id returning gval into a;
            if a >= (rb -> 'stack' ->> 'pin_at')::int then
              update public.world_gw_members set gval = 0 where fight_id = p_fight and owner_id = x.owner_id;
              update public.world_gw_fights set board = jsonb_set(board, '{pin}', coalesce(board -> 'pin', '[]'::jsonb) || to_jsonb(x.owner_id::text)) where fight_id = p_fight;
              perform public.world_gw_say(p_fight, p_round, 'bad', x.name || ' — ' || (rb -> 'stack' ->> 'full_say'));
            end if;
          end if;
        end loop;
      else
        perform public.world_gw_say(p_fight, p_round, 'good', sp ->> 'good');
      end if;
    elsif h ->> 'type' = 'point' then
      okn := 0; ng := 0; doers := '{}';
      for g in select * from jsonb_array_elements(h -> 'groups') loop
        ng := ng + 1;
        if (select bool_and(exists (select 1 from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'press' and y.pos = (qq #>> '{}')::int))
            from jsonb_array_elements(g) qq) then
          okn := okn + 1;
          doers := doers || array(select y.owner_id from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.act ->> 'a' = 'press' and g @> to_jsonb(y.pos));
        end if;
      end loop;
      ok := case when coalesce(sp ->> 'need', 'all') = 'all' then okn = ng else okn > 0 end;
      select string_agg(y.name, '·'), coalesce(sum(coalesce((y.stats ->> 'attack')::numeric, 0)), 0) into nm, gatk
        from public.world_gw_members y where y.fight_id = p_fight and y.owner_id = any (doers);
      if okn > 0 then extra := extra + round(gatk * coalesce((sp ->> 'hit_mul')::numeric, 0)); end if;
      if ok and okn > 0 then
        perform public.world_gw_say(p_fight, p_round, 'good', nm || ' — ' || (sp ->> 'ok'));
        if sp -> 'clear' is not null then
          keep := coalesce((select jsonb_agg(e) from jsonb_array_elements(keep) e where not (sp -> 'clear' ? (e ->> 'key'))), '[]'::jsonb);
          b := b || jsonb_build_object('skip', sp -> 'clear');
        end if;
      else
        perform public.world_gw_say(p_fight, p_round, 'bad', sp ->> 'fail');
        if coalesce((h ->> 'wipe')::boolean, false) and sp -> 'soft' is not null
           and not exists (select 1 from public.world_gw_members y, jsonb_array_elements(h -> 'groups') gg, jsonb_array_elements(gg) qq
                            where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos is not null and public.world_mb_dist(rb, y.pos, (qq #>> '{}')::int) <= 1) then
          perform public.world_gw_say(p_fight, p_round, 'bad', sp -> 'soft' ->> 'say');
          for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null loop
            perform public.world_gw_hurt(p_fight, x.owner_id, (sp -> 'soft' ->> 'hurt')::int, p_round, coalesce(sp -> 'soft' ->> 'why', sp ->> 'why', ''));
          end loop;
          update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * (sp -> 'soft' ->> 'regain')::numeric / 100.0)::int) where fight_id = p_fight;
        elsif coalesce((h ->> 'wipe')::boolean, false) then
          perform public.world_ug_wipe(p_fight, p_round, br -> 'say' ->> 'wipe_fail');
          return extra;
        end if;
        if (sp ->> 'regain')::numeric > 0 then
          update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * (sp ->> 'regain')::numeric / 100.0)::int) where fight_id = p_fight;
        end if;
        if (sp ->> 'raw')::numeric > 0 then
          for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos is not null loop
            perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric * case when p_broke then 0.5 else 1 end, p_round, sp ->> 'why', false);
          end loop;
        end if;
        if sp ->> 'boost' is not null then b := b || jsonb_build_object('boost', coalesce((b ->> 'boost')::int, 0) + 1); end if;
      end if;
    elsif h ->> 'type' = 'gone' then
      select board into q from public.world_gw_fights where fight_id = p_fight;
      b := b || jsonb_build_object('gone_perm', coalesce(q -> 'gone_perm', '[]'::jsonb) || (h -> 'cells'), 'gone', coalesce(q -> 'gone', '[]'::jsonb) || (h -> 'cells'));
      update public.world_gw_fights set board = board || jsonb_build_object('gone_perm', b -> 'gone_perm', 'gone', b -> 'gone') where fight_id = p_fight;
      perform public.world_gw_say(p_fight, p_round, 'boss', sp ->> 'hit');
      for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos::text in (select jsonb_array_elements_text(h -> 'cells')) loop
        perform public.world_mb_fall(p_fight, x.owner_id, coalesce(rb ->> 'gone_fall', 'out'), p_round, sp ->> 'why');
      end loop;
    elsif h ->> 'type' = 'check' then
      select string_agg(y.name, '·') into nm from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos is not null
        and not (y.owner_id = any (anch)) and not (rb -> (sp ->> 'cells') @> to_jsonb(y.pos));
      if nm is null then perform public.world_gw_say(p_fight, p_round, 'good', sp ->> 'ok');
      else
        perform public.world_gw_say(p_fight, p_round, 'bad', nm || ' — ' || (sp ->> 'fail'));
        if coalesce((h ->> 'wipe')::boolean, false) then perform public.world_ug_wipe(p_fight, p_round, br -> 'say' ->> 'wipe_fail'); return extra; end if;
      end if;
    elsif h ->> 'type' = 'sweep' then
      if coalesce(b -> 'skip', '[]'::jsonb) ? (h ->> 'key') then
        perform public.world_gw_say(p_fight, p_round, 'good', coalesce(sp ->> 'skipped', ''));
        b := b || jsonb_build_object('skip', (b -> 'skip') - (h ->> 'key'));
      else
        if sp ->> 'hit' is not null then perform public.world_gw_say(p_fight, p_round, 'boss', sp ->> 'hit'); end if;
        if sp ->> 'ungone' is not null then
          b := b || jsonb_build_object('gone', coalesce(b -> 'gone_perm', '[]'::jsonb));
          update public.world_gw_fights set board = jsonb_set(board, '{gone}', b -> 'gone') where fight_id = p_fight;
        end if;
        for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos is not null and y.pos <= base order by y.joined_at loop
          if x.owner_id = any (anch) then continue; end if;
          if coalesce(rb -> 'grip', '[]'::jsonb) ? coalesce(x.act ->> 'a', '') then continue; end if;
          if x.pos = any (stop) then stop := array_remove(stop, x.pos::int); continue; end if;
          if sp -> 'safe' is not null and rb -> (sp ->> 'safe') @> to_jsonb(x.pos) then continue; end if;
          perform public.world_mb_push(p_fight, x.owner_id, h ->> 'dir', coalesce((sp ->> 'n')::int, 1) + coalesce((b ->> 'boost')::int, 0), p_round, sp ->> 'why');
          if (sp ->> 'raw')::numeric > 0 then perform public.world_mb_dmg(p_fight, x.owner_id, (sp ->> 'raw')::numeric, p_round, sp ->> 'why', true); end if;
        end loop;
        b := b || jsonb_build_object('boost', 0);
        select board -> 'gone' into q from public.world_gw_fights where fight_id = p_fight;
        b := b || jsonb_build_object('gone', q);
        if sp ->> 'eat' is not null and (f.mode <> 'story' or coalesce((sp ->> 'story_eat')::boolean, false)) and (select (seq_i) from (select coalesce((b ->> 'seq')::int, 0) seq_i) z) >= (sp ->> 'eat_from')::int then
          b := b || jsonb_build_object('gone', coalesce(b -> 'gone', '[]'::jsonb) || (rb -> (sp ->> 'eat')));
          update public.world_gw_fights set board = jsonb_set(board, '{gone}', b -> 'gone') where fight_id = p_fight;
          perform public.world_gw_say(p_fight, p_round, 'boss', sp ->> 'eat_say');
          for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.pos::text in (select jsonb_array_elements_text(rb -> (sp ->> 'eat'))) loop
            perform public.world_mb_fall(p_fight, x.owner_id, coalesce(rb ->> 'gone_fall', 'out'), p_round, sp ->> 'why');
          end loop;
        end if;
        if sp -> 'then' is not null then
          keep := keep || jsonb_build_array(jsonb_build_object('id', (b ->> 'hid')::int * 100 + (h ->> 'id')::int, 'key', sp ->> 'then', 'type', 'sweep', 'dir', rb -> 'mechs' -> (sp ->> 'then') ->> 'dir', 'left', 1));
        end if;
        rep := coalesce((h ->> 'rep')::int, (sp ->> 'rep')::int, 1);
        if rep > 1 then keep := keep || jsonb_build_array(h || jsonb_build_object('left', 1, 'rep', rep - 1)); end if;
      end if;
    end if;
  end loop;
  select board into q from public.world_gw_fights where fight_id = p_fight;
  update public.world_gw_fights set board = q || jsonb_build_object('hz', keep, 'anch', to_jsonb(anch), 'stop', to_jsonb(stop), 'skip', coalesce(b -> 'skip', '[]'::jsonb), 'boost', coalesce(b -> 'boost', '0'::jsonb))
   where fight_id = p_fight;
  if q ->> 'wipe' = 'on' and not exists (select 1 from jsonb_array_elements(keep) e where coalesce((e ->> 'wipe')::boolean, false)) then
    update public.world_gw_fights set board = board || '{"wipe": "done"}'::jsonb where fight_id = p_fight;
    perform public.world_gw_say(p_fight, p_round, 'good', br -> 'say' ->> 'wipe_done');
  end if;
  if jsonb_typeof(rb -> 'stack') = 'object' and p_round % coalesce((rb -> 'stack' ->> 'decay')::int, 4) = 0 then
    update public.world_gw_members set gval = greatest(0, coalesce(gval, 0) - 1) where fight_id = p_fight and coalesce(gval, 0) > 0;
  end if;
  return extra;
end $f$;

create or replace function public.world_mb_after(p_fight uuid, p_round integer)
 returns boolean language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; f public.world_gw_fights%rowtype; hl int; sx jsonb; x record; c int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  if f.status <> 'fight' then return true; end if;
  sx := rb -> 'fall' -> 'inside' -> 'spit';
  if sx is not null and exists (select 1 from public.world_gw_members where fight_id = p_fight and out_rounds = 9000)
     and not exists (select 1 from public.world_gw_members where fight_id = p_fight and out_rounds = 0) then
    perform public.world_gw_say(p_fight, p_round, 'boss', sx ->> 'say');
    for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 9000 order by y.joined_at loop
      select z into c from jsonb_array_elements_text(rb -> 'fall' -> 'inside' -> 'back') with ordinality v(z0, o), lateral (select z0::int z) zz
       where public.world_mb_kind(rb, f.board, z) = 'floor' order by (select count(*) from public.world_gw_members y where y.fight_id = p_fight and y.pos = z), o limit 1;
      update public.world_gw_members set pos = coalesce(c, (rb -> 'start' ->> 0)::int), prev = null, out_rounds = 0, rest = false,
        hp = greatest(1, hp - (sx ->> 'hurt')::int), fx = fx || jsonb_build_object('stifle', jsonb_build_object('u', p_round + (sx ->> 'rounds')::int, 'd', (sx ->> 'deal')::numeric))
       where fight_id = p_fight and owner_id = x.owner_id;
      update public.world_gw_fights set board = jsonb_set(board, '{inside}', coalesce(board -> 'inside', '{}'::jsonb) - x.owner_id::text) where fight_id = p_fight;
      select * into f from public.world_gw_fights where fight_id = p_fight;
    end loop;
    update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * (sx ->> 'regain')::numeric / 100.0)::int) where fight_id = p_fight;
  end if;
  if not exists (select 1 from public.world_gw_members where fight_id = p_fight and out_rounds < 9999) then
    if f.mode = 'ultimate' then perform public.world_ug_wipe(p_fight, p_round, br -> 'say' ->> 'all_lost'); return true; end if;
    perform public.world_gw_say(p_fight, p_round, 'bad', br -> 'say' ->> 'all_lost');
    perform public.world_gw_settle(p_fight, false);
    return true;
  end if;
  if f.mode = 'ultimate' and jsonb_typeof(rb -> 'wipe') = 'array' and coalesce(f.board ->> 'wipe', '') = '' and f.hp * 4 <= f.max_hp then
    update public.world_gw_fights set board = board || '{"wipe": "go"}'::jsonb where fight_id = p_fight;
  end if;
  hl := jsonb_array_length(coalesce(f.board -> 'mimic' -> 'heal', '[]'::jsonb));
  if hl > 0 then
    update public.world_gw_fights set hp = least(max_hp, hp + round(max_hp * hl * coalesce((rb -> 'mimic' ->> 'heal')::numeric, 0) / 100.0)::int) where fight_id = p_fight;
  end if;
  update public.world_gw_members set hp = greatest(1, hp - coalesce((rb -> 'fall' -> (f.board -> 'inside' -> owner_id::text ->> 'k') ->> 'drain')::int, 0))
   where fight_id = p_fight and f.board -> 'inside' ? owner_id::text;
  if not coalesce((f.board ->> 'low')::boolean, false) and f.hp > 0 and f.hp * 100 < f.max_hp * 10 then
    perform public.world_gw_say(p_fight, p_round, 'boss', br -> 'say' ->> 'low');
    update public.world_gw_fights set board = board || '{"low": true}'::jsonb where fight_id = p_fight;
  end if;
  return false;
end $f$;

create or replace function public.world_mb_view(p_fight uuid, p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public
as $f$
declare br jsonb := public.world_boss_fight_rules(p_fight); rb jsonb := br -> 'board'; f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; b jsonb; cur jsonb;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  b := coalesce(f.board, '{}'::jsonb);
  cur := public.world_dh_seq(p_fight, f.hp, f.max_hp);
  return jsonb_build_object('engine', 'mb',
    'phase_name', br -> 'phases' ->> ((cur ->> 'i')::int), 'phases', br -> 'phases', 'mechs', cur -> 'm', 'mech_names', br -> 'mech_names', 'btn', br -> 'btn',
    'grid', jsonb_build_object('w', rb -> 'w', 'h', rb -> 'h', 'sub', rb -> 'sub', 'block', rb -> 'block', 'fall', (select coalesce(jsonb_object_agg(k, rb -> 'fall' -> k -> 'cells'), '{}'::jsonb)
      from jsonb_object_keys(coalesce(rb -> 'fall', '{}'::jsonb)) k where rb -> 'fall' -> k ? 'cells'), 'tags', rb -> 'tags'),
    'gone', coalesce(b -> 'gone', '[]'::jsonb), 'mark', coalesce(b -> 'mark', '{}'::jsonb), 'heave', coalesce(b -> 'heave', '[]'::jsonb), 'pin', coalesce(b -> 'pin', '[]'::jsonb),
    'anch', coalesce(b -> 'anch', '[]'::jsonb), 'inside', coalesce(b -> 'inside', '{}'::jsonb), 'gate', coalesce(b -> 'gate', '[]'::jsonb), 'fell', coalesce(b -> 'fell', '[]'::jsonb),
    'mimic', coalesce(b -> 'mimic', '{}'::jsonb), 'ob', b -> 'ob', 'wipe', b ->> 'wipe', 'stop', coalesce(b -> 'stop', '[]'::jsonb),
    'stacks', (select coalesce(jsonb_object_agg(x.owner_id::text, coalesce(x.gval, 0)), '{}'::jsonb) from public.world_gw_members x where x.fight_id = p_fight),
    'stack_max', rb -> 'stack' -> 'max', 'my_pos', me.pos,
    'moves', case when me.pos is not null and f.status = 'fight' and me.out_rounds = 0 then to_jsonb(public.world_mb_nb(rb, b, me.pos)) else '[]'::jsonb end,
    'cut', case when f.mode <> 'story' and br -> 'dps' -> 'cuts' is not null then jsonb_build_object('i', coalesce((b ->> 'cut')::int, 0), 'cuts', br -> 'dps' -> 'cuts',
      'next', (br -> 'dps' -> 'cuts' ->> coalesce((b ->> 'cut')::int, 0))::int) end,
    'hz', (select coalesce(jsonb_agg(e || jsonb_build_object('cells', case
        when e ->> 'type' in ('zone', 'line') then e -> 'cells'
        when e ->> 'type' = 'point' then (select coalesce(jsonb_agg(q), '[]'::jsonb) from jsonb_array_elements(e -> 'groups') g, jsonb_array_elements(g) q)
        when e ->> 'type' = 'pair' then (select coalesce(jsonb_agg(y.pos), '[]'::jsonb) from public.world_gw_members y where y.fight_id = p_fight and y.owner_id::text in (e ->> 'a', e ->> 'b') and y.pos is not null)
        when e ->> 'type' = 'tank' then (select coalesce(jsonb_agg(y.pos), '[]'::jsonb) from public.world_gw_members y where y.fight_id = p_fight and y.owner_id::text = e ->> 't' and y.pos is not null)
        else '[]'::jsonb end)), '[]'::jsonb) from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e));
end $f$;

create or replace function public.world_mb_settle(p_fight uuid, p_won boolean)
 returns void language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare r jsonb := public.world_boss_fight_rules(p_fight); s jsonb := r -> 'say'; f public.world_gw_fights%rowtype; m record; today date := (now() at time zone 'Asia/Seoul')::date;
  rec public.world_gw_records%rowtype; n int; solo boolean; flawless boolean; is_first boolean; xp int; msg text; lv int; v_gil int; v_got text; v_n int; bid text; nm text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight for update;
  if f.status not in ('fight', 'wait') then return; end if;
  update public.world_gw_fights set status = case when p_won then 'won' else 'failed' end, ended_at = now(), updated_at = now(), hp = case when p_won then 0 else hp end where fight_id = p_fight;
  select count(*), coalesce(sum(falls), 0) = 0 into n, flawless from public.world_gw_members where fight_id = p_fight;
  solo := n = 1; bid := f.boss_id; nm := r ->> 'name';
  for m in select * from public.world_gw_members where fight_id = p_fight and bot is null loop
    if f.mode = 'story' then
      update public.world_characters set health = greatest(1, m.hp), updated_at = now() where owner_id = m.owner_id;
      if p_won then
        insert into public.world_gw_records(owner_id, boss_id) values (m.owner_id, bid || '_story') on conflict do nothing;
        select * into rec from public.world_gw_records where owner_id = m.owner_id and boss_id = bid || '_story' for update;
        is_first := coalesce(rec.kills, 0) = 0;
        update public.world_gw_records set kills = kills + 1, last_kill_day = today, first_kill_at = coalesce(first_kill_at, now()) where owner_id = m.owner_id and boss_id = bid || '_story';
        v_gil := case when is_first then (r -> 'first' ->> 'gil')::int else 0 end;
        if v_gil > 0 then update public.world_characters set gil = gil + v_gil, updated_at = now() where owner_id = m.owner_id; end if;
        insert into public.world_notifications(user_id, kind, title, content, payload) values (m.owner_id, 'reward', s ->> 'win_title',
          case when is_first then (s ->> 'story_first') || ' ' || to_char(v_gil, 'FM999,999') || '전을 받았습니다. 이야기를 이어 가세요.' else s ->> 'story_again' end,
          jsonb_build_object('fight_id', p_fight, 'boss', bid, 'mode', 'story', 'first', is_first));
      else
        insert into public.world_notifications(user_id, kind, title, content, payload)
        values (m.owner_id, 'gw', s ->> 'fail_title', '이야기판은 밀려나도 잃는 것이 없습니다. 숨을 고르고 다시 서세요.', jsonb_build_object('fight_id', p_fight, 'boss', bid, 'mode', 'story'));
      end if;
      continue;
    end if;
    if p_won then
      update public.world_characters set health = greatest(1, m.hp), updated_at = now() where owner_id = m.owner_id;
      insert into public.world_gw_records(owner_id, boss_id) values (m.owner_id, bid) on conflict do nothing;
      select * into rec from public.world_gw_records where owner_id = m.owner_id and boss_id = bid for update;
      if rec.last_kill_day is distinct from today then
        is_first := coalesce(rec.kills, 0) = 0;
        update public.world_gw_records set kills = kills + 1, last_kill_day = today, first_kill_at = coalesce(first_kill_at, now()) where owner_id = m.owner_id and boss_id = bid;
        select level into lv from public.world_characters where owner_id = m.owner_id;
        xp := case when lv >= (r ->> 'xp_cap_lv')::int then 0
          else round(public.world_xp_need(lv) * case when is_first then (r -> 'first' ->> 'xp')::numeric else (r -> 'again' ->> 'xp')::numeric end) end;
        v_gil := case when is_first then (r -> 'first' ->> 'gil')::int else (r -> 'again' ->> 'gil')::int end;
        update public.world_characters set gil = gil + v_gil, updated_at = now() where owner_id = m.owner_id;
        if xp > 0 then xp := coalesce((public.world_grant_xp_got(m.owner_id, xp) ->> 'xp')::int, 0); end if;
        v_got := '';
        if is_first and r -> 'first' ->> 'mount' is not null then
          insert into public.world_owned_mounts(owner_id, mount_id) values (m.owner_id, r -> 'first' ->> 'mount') on conflict do nothing;
          v_got := v_got || ' · 탈것 「' || (r -> 'first' ->> 'mount_name') || '」';
        end if;
        if is_first and r -> 'first' ->> 'furniture_name' is not null then v_got := v_got || ' · 별채 가구 「' || (r -> 'first' ->> 'furniture_name') || '」'; end if;
        if r -> 'both' ->> 'name_style' is not null and exists (select 1 from public.world_gw_records g where g.owner_id = m.owner_id and g.boss_id = r -> 'both' ->> 'with' and g.kills > 0) then
          insert into public.world_faction_unlocks(owner_id, unlock_key) values (m.owner_id, r -> 'both' ->> 'name_style') on conflict do nothing;
          get diagnostics v_n = row_count;
          if v_n > 0 then v_got := v_got || ' · 이름 색 「' || (r -> 'both' ->> 'name_style_name') || '」'; end if;
        end if;
        msg := case when is_first then (s ->> 'first') || ' ' || to_char(v_gil, 'FM999,999') || '전' || case when xp > 0 then ' · 경험치 ' || xp else '' end || v_got || '을(를) 받았습니다.'
          else (s ->> 'again') || '(' || (coalesce(rec.kills, 0) + 1) || '번째). ' || v_gil || '전' || case when xp > 0 then ' · 경험치 ' || xp else '' end || v_got || '.' end;
        insert into public.world_notifications(user_id, kind, title, content, payload) values (m.owner_id, 'reward', s ->> 'win_title', msg, jsonb_build_object('fight_id', p_fight, 'first', is_first, 'boss', bid));
        insert into public.world_events(actor_id, actor_name, event_type, content, payload)
        values (m.owner_id, m.name, r ->> 'ev', m.name || (s ->> 'ev'),
                jsonb_build_object('fight_id', p_fight, 'boss', bid, 'first', is_first, 'solo', solo, 'flawless', flawless and n >= 2, 'members', n, 'kills', coalesce(rec.kills, 0) + 1));
      else
        insert into public.world_notifications(user_id, kind, title, content, payload) values (m.owner_id, 'reward', s ->> 'win_title', '오늘은 이미 처치를 인정받아 보상은 없습니다. 연습 삼아 몇 번이든 다시 설 수 있습니다.', jsonb_build_object('fight_id', p_fight, 'boss', bid));
      end if;
    else
      update public.world_item_durability d set durability = greatest(0, d.durability - ceil(public.world_item_max_durability(d.item_id) * (r -> 'fail' ->> 'dur')::numeric / 100.0)::int), updated_at = now()
        from public.world_character_equipment e where e.owner_id = m.owner_id and d.owner_id = m.owner_id and d.item_id = e.item_id;
      perform public.world_yohwa_overflow(m.owner_id, (select erosion from public.world_characters where owner_id = m.owner_id) + (r -> 'fail' ->> 'er')::int - 100);
      update public.world_characters set health = greatest(1, m.hp), erosion = least(100, erosion + (r -> 'fail' ->> 'er')::int),
             erosion_stage = case when least(100, erosion + (r -> 'fail' ->> 'er')::int) >= 80 then 4 when least(100, erosion + (r -> 'fail' ->> 'er')::int) >= 55 then 3
               when least(100, erosion + (r -> 'fail' ->> 'er')::int) >= 30 then 2 when least(100, erosion + (r -> 'fail' ->> 'er')::int) >= 10 then 1 else 0 end,
             updated_at = now() where owner_id = m.owner_id;
      insert into public.world_gw_records(owner_id, boss_id, last_fail_at) values (m.owner_id, bid, now()) on conflict (owner_id, boss_id) do update set last_fail_at = now();
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (m.owner_id, 'gw', s ->> 'fail_title', (s ->> 'fail') || ' 장착한 장비 내구도가 ' || (r -> 'fail' ->> 'dur') || '% 닳고 침식이 ' || (r -> 'fail' ->> 'er') || ' 올랐습니다. 바로 다시 도전할 수 있습니다.',
        jsonb_build_object('fight_id', p_fight, 'boss', bid));
    end if;
  end loop;
  perform public.world_gw_say(p_fight, f.round, case when p_won then 'win' else 'bad' end, case when p_won then s ->> 'end_win' else '도전이 끝났습니다.' end);
end $f$;

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$  if f.boss_id = 'ttangul' then v_who := '땅울이'; end if;$o$,
  $n$  if f.boss_id = 'ttangul' then v_who := '땅울이'; end if;
  if public.world_mb_on(f.boss_id) then v_who := public.world_boss_rules() -> f.boss_id ->> 'who'; end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$  if f.boss_id = 'ttangul' then perform public.world_du_steps(p_fight, r); end if;$o$,
  $n$  if f.boss_id = 'ttangul' then perform public.world_du_steps(p_fight, r); end if;
  if public.world_mb_on(f.boss_id) then perform public.world_mb_steps(p_fight, r); end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$      if f.boss_id = 'dohaesu' then d := public.world_dh_on_attack(p_fight, m.owner_id, r, d); end if;$o$,
  $n$      if f.boss_id = 'dohaesu' then d := public.world_dh_on_attack(p_fight, m.owner_id, r, d); end if;
      if public.world_mb_on(f.boss_id) then d := public.world_mb_on_attack(p_fight, m.owner_id, r, d); end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$    elsif av in ('move', 'stop') and f.boss_id = 'ttangul' then$o$,
  $n$    elsif av in ('move', 'press', 'call', 'hold') and public.world_mb_on(f.boss_id) then
      null;
    elsif av in ('move', 'stop') and f.boss_id = 'ttangul' then$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$  if f.boss_id in ('baekya', 'dohaesu', 'ttangul') then null;$o$,
  $n$  if public.world_mb_on(f.boss_id) then boss_dmg := boss_dmg + public.world_mb_mech(p_fight, r, broke, delayed, freed); end if;
  if f.boss_id in ('baekya', 'dohaesu', 'ttangul') or public.world_mb_on(f.boss_id) then null;$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$  if f.boss_id = 'ttangul' then
    update public.world_gw_fights set bfx = vbfx where fight_id = p_fight;
    if public.world_du_after(p_fight, r) then return; end if;$o$,
  $n$  if public.world_mb_on(f.boss_id) then
    update public.world_gw_fights set bfx = vbfx where fight_id = p_fight;
    if public.world_mb_after(p_fight, r) then return; end if;
    select * into f from public.world_gw_fights where fight_id = p_fight;
  end if;
  if f.boss_id = 'ttangul' then
    update public.world_gw_fights set bfx = vbfx where fight_id = p_fight;
    if public.world_du_after(p_fight, r) then return; end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$    if f.boss_id in ('baekya', 'dohaesu', 'ttangul') then raw := public.world_mk_raw(p_fight); end if;$o$,
  $n$    if f.boss_id in ('baekya', 'dohaesu', 'ttangul') or public.world_mb_on(f.boss_id) then raw := public.world_mk_raw(p_fight); end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$        when f.boss_id = 'ttangul' then '땅울이가 땅을 울립니다!$o$,
  $n$        when public.world_mb_on(f.boss_id) then (public.world_boss_rules() -> f.boss_id -> 'say' ->> 'aoe') || case when broke then ' (퇴마 결계가 절반으로 꺾었습니다)' else '' end
        when f.boss_id = 'ttangul' then '땅울이가 땅을 울립니다!$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$when f.boss_id = 'ttangul' then '땅울음에'$o$,
  $n$when public.world_mb_on(f.boss_id) then public.world_boss_rules() -> f.boss_id -> 'say' ->> 'aoe_why' when f.boss_id = 'ttangul' then '땅울음에'$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$when f.boss_id = 'ttangul' then '모두가 물러났습니다. 고임터에$o$,
  $n$when public.world_mb_on(f.boss_id) then public.world_boss_rules() -> f.boss_id -> 'say' ->> 'all_out' when f.boss_id = 'ttangul' then '모두가 물러났습니다. 고임터에$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$when f.boss_id = 'ttangul' then '시간이 다 되었습니다. 땅울이가$o$,
  $n$when public.world_mb_on(f.boss_id) then public.world_boss_rules() -> f.boss_id -> 'say' ->> 'timeout' when f.boss_id = 'ttangul' then '시간이 다 되었습니다. 땅울이가$n$, 1);

select pg_temp.yh_patch('public.world_gw_next_round(uuid)',
  $o$  if f.boss_id = 'ttangul' then perform public.world_du_round(p_fight); return; end if;$o$,
  $n$  if public.world_mb_on(f.boss_id) then perform public.world_mb_round(p_fight); return; end if;
  if f.boss_id = 'ttangul' then perform public.world_du_round(p_fight); return; end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_start(uuid)',
  $o$  if f.boss_id = 'ttangul' then v_item := public.world_boss_rules() -> 'ttangul' ->> 'item'; end if;$o$,
  $n$  if f.boss_id = 'ttangul' then v_item := public.world_boss_rules() -> 'ttangul' ->> 'item'; end if;
  if public.world_mb_on(f.boss_id) then v_item := public.world_boss_rules() -> f.boss_id ->> 'item'; end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_start(uuid)',
  $o$  if f.boss_id = 'ttangul' then
    br := public.world_boss_fight_rules(p_fight);$o$,
  $n$  if public.world_mb_on(f.boss_id) then
    br := public.world_boss_fight_rules(p_fight);
    update public.world_gw_fights set status = 'fight', max_hp = public.world_dh_hp(p_fight, n), hp = public.world_dh_hp(p_fight, n), phase = 1, round = 0, cycle = 0,
           ends_at = now() + make_interval(mins => (br ->> 'min')::int), updated_at = now() where fight_id = p_fight;
    perform public.world_hold_apply(p_fight);
    perform public.world_mb_begin(p_fight, n);
    perform public.world_gw_next_round(p_fight);
    return;
  end if;
  if f.boss_id = 'ttangul' then
    br := public.world_boss_fight_rules(p_fight);$n$, 1);

select pg_temp.yh_patch('public.world_gw_settle(uuid,boolean)',
  $o$  if f.boss_id = 'ttangul' then perform public.world_du_settle(p_fight, p_won); return; end if;$o$,
  $n$  if public.world_mb_on(f.boss_id) then perform public.world_mb_settle(p_fight, p_won); return; end if;
  if f.boss_id = 'ttangul' then perform public.world_du_settle(p_fight, p_won); return; end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_snapshot(uuid,text)',
  $o$when f.boss_id = 'ttangul' then public.world_du_view(fid, uid)$o$,
  $n$when public.world_mb_on(f.boss_id) then public.world_mb_view(fid, uid) when f.boss_id = 'ttangul' then public.world_du_view(fid, uid)$n$, 1);

select pg_temp.yh_patch('public.world_gw_snapshot(uuid,text)',
  $o$'pushed', coalesce(f.boss_id in ('dohaesu', 'ttangul') and$o$,
  $n$'pushed', coalesce((f.boss_id in ('dohaesu', 'ttangul') or public.world_mb_on(f.boss_id)) and$n$, 1);

select pg_temp.yh_patch('public.world_gw_snapshot(uuid,text)',
  $o$'fell', f.boss_id in ('dohaesu', 'ttangul') and$o$,
  $n$'fell', (f.boss_id in ('dohaesu', 'ttangul') or public.world_mb_on(f.boss_id)) and$n$, 1);

select pg_temp.yh_patch('public.world_gw_hit(uuid,uuid,numeric,integer,text,boolean)',
  $o$  if exists (select 1 from public.world_gw_fights x where x.fight_id = p_fight and x.boss_id = 'dohaesu') then p_raw := p_raw * public.world_dh_hurt_mul(p_fight, p_uid); end if;$o$,
  $n$  if exists (select 1 from public.world_gw_fights x where x.fight_id = p_fight and x.boss_id = 'dohaesu') then p_raw := p_raw * public.world_dh_hurt_mul(p_fight, p_uid); end if;
  if exists (select 1 from public.world_gw_fights x where x.fight_id = p_fight and public.world_mb_on(x.boss_id)) then p_raw := p_raw * public.world_mb_hurt_mul(p_fight, p_uid); end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_act(uuid,text,uuid,text,smallint)',
  $o$  if me.out_rounds > 0 then raise exception '물러나 있습니다. %라운드 뒤 돌아옵니다.', me.out_rounds; end if;$o$,
  $n$  if me.out_rounds >= 9999 then raise exception '이 싸움에서 빠졌습니다.'; end if;
  if me.out_rounds >= 9000 then raise exception '몸 안에 갇혀 있습니다. 동료가 이름을 불러 주어야 빠져나옵니다.'; end if;
  if me.out_rounds > 0 then raise exception '물러나 있습니다. %라운드 뒤 돌아옵니다.', me.out_rounds; end if;$n$, 1);

select pg_temp.yh_patch('public.world_gw_act(uuid,text,uuid,text,smallint)',
  $o$'recall', 'deal', 'move', 'light', 'sweep', 'guide', 'stop') then raise exception$o$,
  $n$'recall', 'deal', 'move', 'light', 'sweep', 'guide', 'stop', 'press', 'hold') then raise exception$n$, 1);

select pg_temp.yh_patch('public.world_gw_act(uuid,text,uuid,text,smallint)',
  $o$  if (f.boss_id <> 'baekya' and p_action in ('light', 'sweep')) or (f.boss_id not in ('baekya', 'gapgwi', 'dohaesu', 'ttangul') and not public.world_ux_on(p_fight) and p_action = 'move')$o$,
  $n$  if public.world_mb_on(f.boss_id) then
    if p_action not in ('attack', 'guard', 'brace', 'coop', 'item', 'move') and not (public.world_boss_rules() -> f.boss_id -> 'btn' ? p_action) then raise exception '알 수 없는 행동입니다.'; end if;
    if me.pos is null then raise exception '몸 안에 갇혀 있습니다. 동료가 이름을 불러 주어야 빠져나옵니다.'; end if;
    if p_move is not null and p_move = me.pos then p_move := null; end if;
    if p_move is not null and not (p_move::int = any (public.world_mb_nb(public.world_boss_fight_rules(p_fight) -> 'board', f.board, me.pos))) then raise exception '바로 옆(가로·세로) 칸으로만 옮겨 설 수 있습니다.'; end if;
    if p_action = 'move' and p_move is null then raise exception '옮겨 설 칸을 고르세요.'; end if;
  elsif (f.boss_id <> 'baekya' and p_action in ('light', 'sweep')) or (f.boss_id not in ('baekya', 'gapgwi', 'dohaesu', 'ttangul') and not public.world_ux_on(p_fight) and p_action = 'move')$n$, 1);

select pg_temp.yh_patch('public.world_gw_act(uuid,text,uuid,text,smallint)',
  $o$  if not mk and f.boss_id not in ('baekya', 'gapgwi', 'dohaesu', 'ttangul') and not public.world_ux_on(p_fight) and (p_action = 'recall' or p_move is not null) then$o$,
  $n$  if not mk and f.boss_id not in ('baekya', 'gapgwi', 'dohaesu', 'ttangul') and not public.world_mb_on(f.boss_id) and not public.world_ux_on(p_fight) and (p_action = 'recall' or p_move is not null) then$n$, 1);

select pg_temp.yh_patch('public.world_gw_ready_check(uuid,text,text)',
  $o$  if p_boss in ('mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul') then$o$,
  $n$  if p_boss in ('mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul') or public.world_mb_on(p_boss) then$n$, 1);

select pg_temp.yh_patch('public.world_gw_ready_check(uuid,text,text)',
  $o$case when p_boss in ('gapgwi', 'baekya', 'dohaesu', 'ttangul') then br ->> 'hard_quest_name'$o$,
  $n$case when p_boss in ('gapgwi', 'baekya', 'dohaesu', 'ttangul') or public.world_mb_on(p_boss) then br ->> 'hard_quest_name'$n$, 1);

select pg_temp.yh_patch('public.world_gw_open(text,text)',
  $o$    elsif boss = 'ttangul' then$o$,
  $n$    elsif public.world_mb_on(boss) then
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (x.owner_id, 'gw_invite', br -> 'say' ->> 'invite_title', c.character_name || (br -> 'say' ->> 'invite'), jsonb_build_object('fight_id', fid, 'boss', boss, 'mode', md));
    elsif boss = 'ttangul' then$n$, 1);

select pg_temp.yh_patch('public.world_gw_tips(text)',
  $o$  select case when p_boss = 'ttangul' then jsonb_build_array($o$,
  $n$  select case when public.world_mb_on(p_boss) then public.world_boss_rules() -> p_boss -> 'tips' when p_boss = 'ttangul' then jsonb_build_array($n$, 1);

select pg_temp.yh_patch('public.world_quest_task_count(uuid,jsonb,timestamp with time zone)',
  $o$tt not in ('gw', 'mj', 'gg', 'by', 'dh', 'du', 'raid',$o$,
  $n$tt not in ('gw', 'mj', 'gg', 'by', 'dh', 'du', 'cx', 'sg', 'raid',$n$, 1);

select pg_temp.yh_patch('public.world_quest_task_count(uuid,jsonb,timestamp with time zone)',
  $o$  if tt in ('gw', 'mj', 'gg', 'by', 'dh', 'du') then$o$,
  $n$  if tt in ('gw', 'mj', 'gg', 'by', 'dh', 'du', 'cx', 'sg') then$n$, 1);

select pg_temp.yh_patch('public.world_quest_task_count(uuid,jsonb,timestamp with time zone)',
  $o$when tt = 'du' then 'ttangul' else$o$,
  $n$when tt = 'du' then 'ttangul' when tt = 'cx' then 'cheonhyeong' when tt = 'sg' then 'sugyeja' else$n$, 1);

select pg_temp.yh_patch('public.world_quest_task_label(jsonb)',
  $o$    when p_task ->> 't' = 'du' then$o$,
  $n$    when p_task ->> 't' = 'cx' then case when p_task ->> 'mode' = 'story' then '갈무리 터에서 천형수와 싸우기(이야기판)' else '깊은 보관실에서 천형수의 숨 돌려주기' end
    when p_task ->> 't' = 'sg' then case when p_task ->> 'mode' = 'story' then '방벽 안에서 수계자 쓰러뜨리기(이야기판)' else '깊은 방벽에서 수계자의 당김 끊기' end
    when p_task ->> 't' = 'du' then$n$, 1);

select pg_temp.yh_patch('public.world_raid_action(uuid,text,text,uuid,text)',
  $o$      if k in ('heal', 'cleanse_heal') then
        select coalesce((x.fx -> 'ink' ->> 'n')::int, 0) into gx$o$,
  $n$      if k in ('heal', 'cleanse_heal') or (k = 'shield' and v ? 'heal') then
        select coalesce((x.fx -> 'ink' ->> 'n')::int, 0) into gx$n$, 1);

select pg_temp.yh_patch('public.world_raid_action(uuid,text,text,uuid,text)',
  $o$      elsif k = 'heal_all' then
        select coalesce(sum((x.fx -> 'ink' ->> 'n')::int), 0) into gx$o$,
  $n$      elsif k = 'heal_all' or (k = 'shield_all' and v ? 'heal') then
        select coalesce(sum((x.fx -> 'ink' ->> 'n')::int), 0) into gx$n$, 1);

select pg_temp.yh_patch('public.world_raid_action(uuid,text,text,uuid,text)',
  $o$      f := f || jsonb_build_object('shield', coalesce((f ->> 'shield')::int, 0) + (v ->> 'amt')::int, 'shield_by', uid);
    elsif k = 'taunt' then$o$,
  $n$      f := f || jsonb_build_object('shield', coalesce((f ->> 'shield')::int, 0) + (v ->> 'amt')::int, 'shield_by', uid);
      if v ? 'heal' then
        select sum(greatest(0, least(100, ch.health + (v ->> 'heal')::int) - ch.health)) into acc from public.world_characters ch join public.world_raid_members x on x.owner_id = ch.owner_id
         where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and ch.health > 0;
        update public.world_characters ch set health = least(100, ch.health + (v ->> 'heal')::int), updated_at = now()
          from public.world_raid_members x where x.raid_id = p_raid and x.owner_id = ch.owner_id and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and ch.health > 0;
        mb.heal := mb.heal + coalesce(acc, 0)::int; perform public.world_raid_credit(p_raid, uid, coalesce(acc, 0), 'heal');
      end if;
    elsif k = 'taunt' then$n$, 1);

select pg_temp.yh_patch('public.world_raid_action(uuid,text,text,uuid,text)',
  $o$    if k in ('heal', 'cleanse_heal', 'revive', 'sp', 'gward') then
$o$,
  $n$    if k = 'shield' and v ? 'heal' then
      select health into h1 from public.world_characters where owner_id = tgt;
      update public.world_characters set health = least(100, health + (v ->> 'heal')::int), updated_at = now() where owner_id = tgt and health > 0;
      amt := case when coalesce(h1, 0) > 0 then greatest(0, least(100, h1 + (v ->> 'heal')::int) - h1) else 0 end;
      if amt > 0 then mb.heal := mb.heal + amt; perform public.world_raid_credit(p_raid, uid, amt, case when tgt = uid then 'heal_self' else 'heal' end); end if;
    end if;
    if k in ('heal', 'cleanse_heal', 'revive', 'sp', 'gward') then
$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$where fight_id = p_fight and owner_id = tgt and out_rounds = 0;
      when 'shield_all' then$o$,
  $n$where fight_id = p_fight and owner_id = tgt and out_rounds = 0;
        if e ? 'heal' then
          select least((e ->> 'heal')::int, 100 - x.hp) into d from public.world_gw_members x where x.fight_id = p_fight and x.owner_id = tgt and x.out_rounds = 0;
          perform public.world_gw_credit(p_fight, m.owner_id, d, case when tgt = m.owner_id then 'heal_self' else 'heal' end);
          update public.world_gw_members set heal = heal + greatest(0, coalesce(d, 0))::int where fight_id = p_fight and owner_id = m.owner_id;
          update public.world_gw_members set hp = least(100, hp + (e ->> 'heal')::int) where fight_id = p_fight and owner_id = tgt and out_rounds = 0;
        end if;
      when 'shield_all' then$n$, 1);

select pg_temp.yh_patch('public.world_gw_resolve(uuid)',
  $o$where fight_id = p_fight and out_rounds = 0 and not rest;
      when 'cover' then$o$,
  $n$where fight_id = p_fight and out_rounds = 0 and not rest;
        if e ? 'heal' then
          select sum(least((e ->> 'heal')::int, 100 - x.hp)) into d from public.world_gw_members x where x.fight_id = p_fight and x.out_rounds = 0 and not rest;
          perform public.world_gw_credit(p_fight, m.owner_id, d, 'heal');
          update public.world_gw_members set heal = heal + greatest(0, coalesce(d, 0))::int where fight_id = p_fight and owner_id = m.owner_id;
          update public.world_gw_members set hp = least(100, hp + (e ->> 'heal')::int) where fight_id = p_fight and out_rounds = 0 and not rest;
        end if;
      when 'cover' then$n$, 1);

update public.world_coop_skills set effect = effect || '{"heal": 5}'::jsonb, description = '동료 하나에게 보호막 25를 둘러 주고 체력 5를 채웁니다. 묵흔처럼 회복하면 지워지는 수법도 지웁니다.' where skill_id = 'fm_point';
update public.world_coop_skills set effect = effect || '{"heal": 5}'::jsonb, description = '모두에게 보호막 20을 둘러 주고 체력 5를 채웁니다. 묵흔처럼 회복하면 지워지는 수법도 지웁니다.' where skill_id = 'fm_nine';

do $$
begin
  execute format('create or replace function public.world_ultimate_rules() returns jsonb language plpgsql immutable set search_path = '''' as $f$ begin return %L::jsonb; end $f$',
    jsonb_set(public.world_ultimate_rules(), '{boards,cheonhyeong}', $j${"boss": "cheonhyeong", "name": "무용담 · 천형수", "token": "ug_tok_cheonhyeong", "token_name": "숨결 패", "region": "rb_vault", "open_quest": "nrq_15", "level": 55, "token_desc": "무용담 「천형수」를 깨고 얻은 숨결 패 하나다. 보관실의 숨소리와 방벽의 당김이 한 장에 새겨져 있다. 무용담 교환에서 수결전의 물건으로 바꾼다."}$j$::jsonb));
end $$;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select 'ug_tok_cheonhyeong', '숨결 패', 'material', 5, public.world_ultimate_rules() -> 'boards' -> 'cheonhyeong' ->> 'token_desc', true, '{}'::jsonb, 1, '{}'::jsonb, false, 0, 50, 0, false
on conflict (item_id) do update set item_name = excluded.item_name, description = excluded.description, tradeable = excluded.tradeable;

select pg_temp.yh_patch('public.world_ug_begin_act(uuid,integer)',
  $o$  elsif act ->> 'boss' = 'dohaesu' then
    perform public.world_dh_begin(p_fight, n);$o$,
  $n$  elsif public.world_mb_on(act ->> 'boss') then
    perform public.world_mb_begin(p_fight, n);
    perform public.world_gw_say(p_fight, f.round, 'phase', public.world_boss_rules() -> (act ->> 'boss') -> 'say' ->> 'ug_begin');
  elsif act ->> 'boss' = 'dohaesu' then
    perform public.world_dh_begin(p_fight, n);$n$, 1);

select pg_temp.yh_patch('public.world_ug_begin_act(uuid,integer)',
  $o$case when act ->> 'boss' in ('dohaesu', 'ttangul') and$o$,
  $n$case when (act ->> 'boss' in ('dohaesu', 'ttangul') or public.world_mb_on(act ->> 'boss')) and$n$, 1);

select pg_temp.yh_patch('public.world_ug_round(uuid)',
  $o$  elsif f.boss_id = 'dohaesu' then perform public.world_dh_round(p_fight);$o$,
  $n$  elsif public.world_mb_on(f.boss_id) then perform public.world_mb_round(p_fight);
  elsif f.boss_id = 'dohaesu' then perform public.world_dh_round(p_fight);$n$, 1);

select pg_temp.yh_patch('public.world_ug_view(uuid,uuid)',
  $o$  elsif f.boss_id = 'dohaesu' then
    v := public.world_dh_view(p_fight, p_uid) - 'cut';$o$,
  $n$  elsif public.world_mb_on(f.boss_id) then
    v := public.world_mb_view(p_fight, p_uid) - 'cut';
  elsif f.boss_id = 'dohaesu' then
    v := public.world_dh_view(p_fight, p_uid) - 'cut';$n$, 1);

select pg_temp.yh_patch('public.world_gw_ready_check(uuid,text,text)',
  $o$    if p_boss = 'dohaesu' and not exists$o$,
  $n$    if p_boss = 'cheonhyeong' and not exists (select 1 from public.world_gw_records r where r.owner_id = p_uid and r.boss_id = 'sugyeja' and r.kills > 0) then
      raise exception '수계자 「%」도 한 번 이상 깨야 %에 들어갈 수 있습니다.', public.world_boss_rules() -> 'sugyeja' -> 'modes' ->> 'hard', public.world_ultimate_rules() -> 'boards' -> 'cheonhyeong' ->> 'name'; end if;
    if p_boss = 'dohaesu' and not exists$n$, 1);

create or replace function public.world_ug_wm_hold(p_fight uuid)
 returns boolean language sql stable security definer set search_path = pg_catalog, public
as $f$ select coalesce((select f.mode = 'ultimate' and ((coalesce(f.board -> 'wm' ->> 'status', '') <> 'done' and public.world_ug_wm_cfg(p_fight) is not null)
  or (public.world_mb_on(f.boss_id) and coalesce(f.board ->> 'wipe', '') <> 'done'))
  from public.world_gw_fights f where f.fight_id = p_fight), false) $f$;

revoke all on function public.world_mb_on(text), public.world_mb_step(jsonb,integer,text), public.world_mb_kind(jsonb,jsonb,integer), public.world_mb_nb(jsonb,jsonb,integer), public.world_mb_dist(jsonb,integer,integer), public.world_mb_hurt_mul(uuid,uuid), public.world_mb_dmg(uuid,uuid,numeric,integer,text,boolean), public.world_mb_fall(uuid,uuid,text,integer,text), public.world_mb_free(uuid,uuid,integer,text), public.world_mb_begin(uuid,integer), public.world_mb_round(uuid), public.world_mb_push(uuid,uuid,text,integer,integer,text), public.world_mb_steps(uuid,integer), public.world_mb_on_attack(uuid,uuid,integer,numeric), public.world_mb_mech(uuid,integer,boolean,boolean,uuid[]), public.world_mb_after(uuid,integer), public.world_mb_view(uuid,uuid), public.world_mb_settle(uuid,boolean) from public, anon, authenticated;
grant execute on function public.world_mb_on(text), public.world_mb_step(jsonb,integer,text), public.world_mb_kind(jsonb,jsonb,integer), public.world_mb_nb(jsonb,jsonb,integer), public.world_mb_dist(jsonb,integer,integer), public.world_mb_hurt_mul(uuid,uuid), public.world_mb_dmg(uuid,uuid,numeric,integer,text,boolean), public.world_mb_fall(uuid,uuid,text,integer,text), public.world_mb_free(uuid,uuid,integer,text), public.world_mb_begin(uuid,integer), public.world_mb_round(uuid), public.world_mb_push(uuid,uuid,text,integer,integer,text), public.world_mb_steps(uuid,integer), public.world_mb_on_attack(uuid,uuid,integer,numeric), public.world_mb_mech(uuid,integer,boolean,boolean,uuid[]), public.world_mb_after(uuid,integer), public.world_mb_view(uuid,uuid), public.world_mb_settle(uuid,boolean) to service_role, fn_owner_field;

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

create or replace function public.world_bot_mb_after(rb jsonb, b jsonb, c int, dir text, n int) returns int
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare i int; nx int; k text;
begin
  for i in 1 .. greatest(0, n) loop
    nx := public.world_mb_step(rb, c, dir);
    k := public.world_mb_kind(rb, b, nx);
    if k in ('off', 'block') then exit; end if;
    if k like 'fall:%' then return -1; end if;
    c := nx;
  end loop;
  return c;
end $f$;
select pg_temp.yh_share('public.world_bot_mb_after(jsonb, jsonb, int, text, int)');

create or replace function public.world_bot_mb_bfs(rb jsonb, b jsonb, t int) returns jsonb
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare d jsonb := jsonb_build_object(t::text, 0); fr int[] := array[t]; nf int[]; c int; z int; dr text; k int := 0;
begin
  loop
    nf := '{}'; k := k + 1;
    foreach c in array fr loop
      if c <> t and public.world_mb_kind(rb, b, c) <> 'floor' then continue; end if;
      foreach dr in array array['N', 'S', 'E', 'W'] loop
        z := public.world_mb_step(rb, c, dr);
        if z is null or d ? z::text or public.world_mb_kind(rb, b, z) <> 'floor' then continue; end if;
        d := d || jsonb_build_object(z::text, k); nf := nf || z;
      end loop;
    end loop;
    exit when cardinality(nf) = 0;
    fr := nf;
  end loop;
  return d;
end $f$;
select pg_temp.yh_share('public.world_bot_mb_bfs(jsonb, jsonb, int)');

create or replace function public.world_bot_mb_go(rb jsonb, b jsonb, c int, t int) returns int
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare d jsonb; z int; best int := c; bd int;
begin
  if c = t then return c; end if;
  d := public.world_bot_mb_bfs(rb, b, t);
  bd := coalesce((d ->> c::text)::int, 999);
  foreach z in array public.world_mb_nb(rb, b, c) loop
    if z = t then return z; end if;
    if public.world_mb_kind(rb, b, z) <> 'floor' then continue; end if;
    if coalesce((d ->> z::text)::int, 999) < bd then best := z; bd := (d ->> z::text)::int; end if;
  end loop;
  return best;
end $f$;
select pg_temp.yh_share('public.world_bot_mb_go(jsonb, jsonb, int, int)');

create or replace function public.world_bot_mb_plan(p_fight uuid, p_all boolean) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; rb jsonb; b jsonb; x public.world_gw_members; hz jsonb; sp jsonb; done_u uuid[] := '{}'; g jsonb; q jsonb; c int; t int; u uuid;
  s numeric; bs numeric; bc int; bbr boolean; k int; fin int; hard boolean; side_a int := 0; side_b int := 0; z int; partner int; base int; gate int;
  plan jsonb := '{}'; uk text; entry int[]; tr int; soon boolean; diver uuid; s8 int := 0; s18 int := 0; free_m int[];
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.status <> 'fight' or not public.world_mb_on(f.boss_id) then return '{}'::jsonb; end if;
  rb := public.world_boss_fight_rules(p_fight) -> 'board'; b := coalesce(f.board, '{}'::jsonb); base := coalesce((rb -> 'sub' ->> 'base')::int, 100); hard := f.mode <> 'story';
  gate := (b -> 'gate' ->> 0)::int;
  for uk in select jsonb_object_keys(coalesce(b -> 'inside', '{}'::jsonb)) loop
    if b -> 'inside' -> uk ->> 'k' <> 'inside' then continue; end if;
    select y.owner_id, (select z0 from unnest(array(select jsonb_array_elements_text(rb -> 'side')::int)) z0 order by public.world_mb_dist(rb, y.pos, z0) limit 1)
      into u, t from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and y.pos <= base and not (y.owner_id = any (done_u))
        and (p_all or y.bot is not null) and (not y.rest or y.bot is not null)
      order by (select min(public.world_mb_dist(rb, y.pos, z0)) from unnest(array(select jsonb_array_elements_text(rb -> 'side')::int)) z0), y.joined_at limit 1;
    if u is null then continue; end if;
    select * into x from public.world_gw_members where fight_id = p_fight and owner_id = u;
    c := public.world_bot_mb_go(rb, b, x.pos, t);
    plan := plan || jsonb_build_object(u::text, case when c = t then jsonb_build_object('a', 'call', 't', uk, 'need', true, 'miss', jsonb_build_object('a', 'attack'))
      else jsonb_build_object('a', 'attack', 'need', true, 'miss', jsonb_build_object('a', 'attack')) end || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
    done_u := done_u || u;
  end loop;
  for hz in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) order by (value ->> 'left')::int loop
    continue when hz ->> 'type' <> 'point' or (hz ->> 'left')::int > 8;
    continue when hz ? 'no' and exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e2 where e2 ->> 'key' = hz ->> 'key' and (e2 ->> 'no')::int = (hz ->> 'no')::int - 1
      and (e2 ->> 'left')::int = (hz ->> 'left')::int - 1 and public.world_mb_dist(rb, (e2 -> 'groups' -> 0 ->> 0)::int, (hz -> 'groups' -> 0 ->> 0)::int) = 1);
    for g in select * from jsonb_array_elements(hz -> 'groups') loop
      for q in select * from jsonb_array_elements(g) loop
        t := (q #>> '{}')::int; u := null;
        if t > base then
          select y.owner_id into u from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos > base and not (y.owner_id = any (done_u))
            and (p_all or y.bot is not null) and (not y.rest or y.bot is not null)
            and coalesce((b -> 'inside' -> y.owner_id::text ->> 'left')::int, 0) >= (hz ->> 'left')::int + case when p_all then 0 else 1 end
              + (select min(public.world_mb_dist(rb, t, gz::int)) from jsonb_array_elements_text(rb -> 'sub' -> 'gates') gz)
            order by public.world_mb_dist(rb, y.pos, t) limit 1;
          if u is null then
            entry := array(select jsonb_array_elements_text(rb -> 'fall' -> 'beyond' -> 'cells')::int)
              || case when rb ->> 'gone_fall' = 'beyond' then array(select jsonb_array_elements_text(coalesce(b -> 'gone', '[]'::jsonb))::int) else '{}'::int[] end;
            select y.owner_id into u from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and y.pos <= base and not (y.owner_id = any (done_u))
              and (p_all or y.bot is not null) and (not y.rest or y.bot is not null)
              order by (select min(coalesce((public.world_bot_mb_bfs(rb, b, e) ->> y.pos::text)::int, 99)) from unnest(entry) e), y.joined_at limit 1;
            if u is null then continue; end if;
            select * into x from public.world_gw_members where fight_id = p_fight and owner_id = u;
            select e into tr from unnest(entry) e order by coalesce((public.world_bot_mb_bfs(rb, b, e) ->> x.pos::text)::int, 99) limit 1;
            if coalesce((public.world_bot_mb_bfs(rb, b, tr) ->> x.pos::text)::int, 99) + public.world_mb_dist(rb, (rb -> 'sub' ->> 'start')::int, t) >= (hz ->> 'left')::int then
              c := public.world_bot_mb_go(rb, b, x.pos, tr);
            else c := x.pos; end if;
            plan := plan || jsonb_build_object(u::text, jsonb_build_object('a', 'attack', 'need', true, 'miss', jsonb_build_object('a', 'attack')) || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
            done_u := done_u || u; continue;
          end if;
        else
          continue when (hz ->> 'left')::int > 3;
          select y.owner_id into u from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and y.pos <= base and not (y.owner_id = any (done_u))
            and (p_all or y.bot is not null) and (not y.rest or y.bot is not null)
            order by public.world_mb_dist(rb, y.pos, t), y.joined_at limit 1;
        end if;
        if u is null then continue; end if;
        select * into x from public.world_gw_members where fight_id = p_fight and owner_id = u;
        c := public.world_bot_mb_go(rb, b, x.pos, t);
        if c = t and (hz ->> 'left')::int <= 0 then
          plan := plan || jsonb_build_object(u::text, jsonb_build_object('a', 'press', 'need', true, 'miss', jsonb_build_object('a', 'attack')) || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
        else
          if c = t and exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'type' in ('zone', 'line') and (e ->> 'left')::int <= 0 and e -> 'cells' @> to_jsonb(c)) then
            select z0 into z from unnest(public.world_mb_nb(rb, b, c)) z0 where public.world_mb_kind(rb, b, z0) = 'floor'
              and not exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'type' in ('zone', 'line') and (e ->> 'left')::int <= 0 and e -> 'cells' @> to_jsonb(z0))
              order by z0 limit 1;
            if z is not null then c := z; end if;
          end if;
          plan := plan || jsonb_build_object(u::text, jsonb_build_object('a', case when c = t and exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'type' in ('sweep', 'tank') and (e ->> 'left')::int <= 0
              and (e ->> 'type' = 'sweep' or e ->> 't' = x.owner_id::text)) then 'brace' else 'attack' end, 'need', true, 'miss', jsonb_build_object('a', 'attack'))
            || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
        end if;
        done_u := done_u || u;
      end loop;
    end loop;
  end loop;
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos > base and not (y.owner_id = any (done_u)) and (p_all or y.bot is not null) loop
    if coalesce((rb -> 'sub' ->> 'open')::boolean, false) then
      select gz::int into tr from jsonb_array_elements_text(rb -> 'sub' -> 'gates') gz order by public.world_mb_dist(rb, x.pos, gz::int) limit 1;
    else
      select g0 into tr from (select gz::int g0, (select min(r0) from generate_series(f.round + greatest(0, public.world_mb_dist(rb, x.pos, gz::int) - 1), f.round + 20) r0
          where (rb -> 'sub' -> 'gates' ->> ((r0 / coalesce((rb -> 'sub' ->> 'gate_every')::int, 3)) % jsonb_array_length(rb -> 'sub' -> 'gates')))::int = gz::int) arr
        from jsonb_array_elements_text(coalesce(rb -> 'sub' -> 'gates', '[]'::jsonb)) gz) q0 order by arr nulls last limit 1;
    end if;
    c := case when tr is not null then public.world_bot_mb_go(rb, b, x.pos, tr) when gate is not null then public.world_bot_mb_go(rb, b, x.pos, gate) else x.pos end;
    plan := plan || jsonb_build_object(x.owner_id::text, jsonb_build_object('a', 'attack', 'need', true, 'miss', '{}'::jsonb) || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
    done_u := done_u || x.owner_id;
  end loop;
  if jsonb_typeof(rb -> 'sides') = 'object' then
    select count(*) filter (where rb -> 'sides' -> 'a' @> to_jsonb(y.pos)), count(*) filter (where rb -> 'sides' -> 'b' @> to_jsonb(y.pos)) into side_a, side_b
      from public.world_gw_members y where y.fight_id = p_fight and (y.owner_id = any (done_u) or (not p_all and y.bot is null)) and y.pos is not null;
  end if;
  soon := f.mode = 'ultimate' and rb ? 'wipe' and coalesce(b ->> 'wipe', '') = '' and f.hp * 100 <= f.max_hp * 30;
  if soon then
    select y.owner_id into diver from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and not (y.owner_id = any (done_u))
      and (p_all or y.bot is not null) order by y.joined_at desc limit 1;
    select count(*) filter (where pos in (7, 8, 9)), count(*) filter (where pos in (17, 18, 19)) into s8, s18 from public.world_gw_members y where y.fight_id = p_fight and y.owner_id = any (done_u);
  end if;
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and not (y.owner_id = any (done_u)) and (p_all or y.bot is not null) order by y.joined_at loop
    bs := -1e9; bc := x.pos; bbr := false;
    foreach c in array array[x.pos::int] || array(select z0 from unnest(public.world_mb_nb(rb, b, x.pos)) z0 where public.world_mb_kind(rb, b, z0) = 'floor') loop
      for k in 0 .. 1 loop
        s := case when k = 0 then 10 else 0 end - case when c <> x.pos then 0.5 else 0 end;
        if k = 0 and jsonb_typeof(rb -> 'far') = 'object' and rb -> 'far' -> 'cells' @> to_jsonb(c) then s := s - 5; end if;
        if k = 0 and jsonb_typeof(rb -> 'sides') = 'object' and (rb -> 'sides' ->> 'mul')::numeric < 1 then
          if rb -> 'sides' -> 'a' @> to_jsonb(c) then s := s + case when side_a <= side_b then 3 else 0 end; end if;
          if rb -> 'sides' -> 'b' @> to_jsonb(c) then s := s + case when side_b < side_a then 3 else 0 end; end if;
        end if;
        if c <> x.pos and coalesce(b -> 'heave', '[]'::jsonb) @> to_jsonb(c) then s := s - 30; end if;
        if coalesce((b -> 'mark' ->> c::text)::int, -1) >= f.round then s := s - 8; end if;
        if b -> 'pin' ? x.owner_id::text and c <> x.pos then s := s - 1e6; end if;
        if soon and jsonb_typeof(rb -> 'sides') = 'object' then
          s := s - 2 * public.world_mb_dist(rb, c, case when s8 <= s18 then 8 else 18 end);
        elsif soon and rb ? 'sub' then
          if x.owner_id = diver then
            free_m := array(select jsonb_array_elements_text(rb -> 'fall' -> 'beyond' -> 'cells')::int) || array(select jsonb_array_elements_text(coalesce(b -> 'gone', '[]'::jsonb))::int);
            s := s - 2 * (select min(coalesce((public.world_bot_mb_bfs(rb, b, e) ->> c::text)::int, 99)) from unnest(free_m) e);
          else s := s - 2 * (select min(public.world_mb_dist(rb, c, z0::int)) from jsonb_array_elements_text(coalesce(rb -> 'front_w', '[]'::jsonb)) z0); end if;
        end if;
        if exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'type' = 'check' and (e ->> 'left')::int <= 3) then
          s := s - 15 * coalesce((select min(public.world_mb_dist(rb, c, z0::int)) from jsonb_array_elements_text(rb -> (rb -> 'mechs' -> 'wipe_check' ->> 'cells')) z0), 0);
        end if;
        for hz in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) loop
          sp := rb -> 'mechs' -> (hz ->> 'key');
          if hz ->> 'type' = 'gone' and (hz ->> 'left')::int <= 1 and hz -> 'cells' @> to_jsonb(c) then
            s := s - 1000;
          elsif hz ->> 'type' in ('zone', 'line') and (hz ->> 'left')::int <= 1 and hz -> 'cells' @> to_jsonb(c) then
            s := s - case when (hz ->> 'left')::int = 0 then case when k = 1 then 20 else 40 end else 5 end;
          elsif hz ->> 'type' = 'pair' and (hz ->> 'left')::int <= 1 and x.owner_id::text in (hz ->> 'a', hz ->> 'b') then
            select pos into partner from public.world_gw_members where fight_id = p_fight and owner_id::text = case when x.owner_id::text = hz ->> 'a' then hz ->> 'b' else hz ->> 'a' end;
            if sp ->> 'mode' = 'split' then
              uk := case when rb -> 'sides' -> 'a' @> to_jsonb(partner) then 'b' when rb -> 'sides' -> 'b' @> to_jsonb(partner) then 'a' when x.owner_id::text = hz ->> 'a' then 'a' else 'b' end;
              if not (rb -> 'sides' -> uk @> to_jsonb(c)) then s := s - 40; end if;
            elsif public.world_mb_dist(rb, c, partner) <= (sp ->> 'dist')::int + 1 then s := s - 40; end if;
          elsif hz ->> 'type' = 'tank' and (hz ->> 'left')::int = 0 and hz ->> 't' = x.owner_id::text then
            if k = 0 then s := s - 25; end if;
            fin := public.world_bot_mb_after(rb, b, c, sp ->> 'push', case when k = 1 then 0 else 1 end);
            if fin = -1 then s := s - 1000; end if;
          elsif hz ->> 'type' = 'sweep' and (hz ->> 'left')::int <= 0 then
            if sp ->> 'safe' is not null and rb -> (sp ->> 'safe') @> to_jsonb(c) then continue; end if;
            fin := public.world_bot_mb_after(rb, b, c, hz ->> 'dir', coalesce((sp ->> 'n')::int, 1) + coalesce((b ->> 'boost')::int, 0) - k);
            if fin = -1 then s := s - 1000;
            elsif sp ->> 'eat' is not null and hard and coalesce((b ->> 'seq')::int, 0) >= (sp ->> 'eat_from')::int and rb -> (sp ->> 'eat') @> to_jsonb(fin) then s := s - 1000; end if;
          end if;
        end loop;
        if s > bs then bs := s; bc := c; bbr := k = 1; end if;
      end loop;
    end loop;
    if soon then if bc in (7, 8, 9) then s8 := s8 + 1; elsif bc in (17, 18, 19) then s18 := s18 + 1; end if; end if;
    if not bbr and jsonb_typeof(rb -> 'sides') = 'object' then
      if rb -> 'sides' -> 'a' @> to_jsonb(bc) then side_a := side_a + 1; elsif rb -> 'sides' -> 'b' @> to_jsonb(bc) then side_b := side_b + 1; end if;
    end if;
    plan := plan || jsonb_build_object(x.owner_id::text, case when bbr then jsonb_build_object('a', 'brace', 'need', true, 'miss', jsonb_build_object('a', 'attack')) else jsonb_build_object('need', false, 'base', true) end
      || case when bc <> x.pos then jsonb_build_object('m', bc) else '{}'::jsonb end);
  end loop;
  return plan;
end $f$;
select pg_temp.yh_share('public.world_bot_mb_plan(uuid, boolean)');

create or replace function public.world_bot_mech_mb(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare p jsonb := public.world_bot_mb_plan(p_fight, false) -> p_uid::text;
begin
  if p is null then return null; end if;
  return jsonb_build_object('need', coalesce((p ->> 'need')::boolean, false), 'act', p - 'need' - 'miss' - 'base',
    'miss', coalesce(p -> 'miss', '{}'::jsonb), 'noatk', false);
end $f$;
select pg_temp.yh_share('public.world_bot_mech_mb(uuid, uuid)');

select pg_temp.yh_patch('public.world_bot_mech(uuid,uuid)',
  $q$    when 'ttangul' then public.world_bot_mech_ttangul(p_fight, p_uid)
    else null end;$q$,
  $q$    when 'ttangul' then public.world_bot_mech_ttangul(p_fight, p_uid)
    else case when public.world_mb_on(b) then public.world_bot_mech_mb(p_fight, p_uid) end end;$q$);

do $$
begin
  execute format('create or replace function public.world_bot_rules() returns jsonb language plpgsql immutable set search_path = '''' as $g$ begin return %L::jsonb; end $g$',
    jsonb_set(public.world_bot_rules(), '{bosses}', (select jsonb_agg(distinct e) from jsonb_array_elements_text((public.world_bot_rules() -> 'bosses') || '["cheonhyeong", "sugyeja"]'::jsonb) e)));
end $$;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select x.item_id, x.item_name, 'furniture', x.tier, x.description, false, '{}'::jsonb, 1, x.equipment_traits, false, x.reference_price, 1, 0, false
  from jsonb_to_recordset($j$[{"item_id": "hf_ug_breath_bellows", "item_name": "숨결 풀무", "tier": 4, "reference_price": 800, "equipment_traits": {"hk": "ug_breath_bellows", "cat": "장치", "kind": "floor", "grade": 4, "w": 1, "d": 1, "top": 0}, "description": "별채 가구 · 장치. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hf_ug_sand_glass", "item_name": "벽 쪽으로 흐르는 모래시계", "tier": 4, "reference_price": 800, "equipment_traits": {"hk": "ug_sand_glass", "cat": "장치", "kind": "floor", "grade": 4, "w": 1, "d": 1, "top": 0}, "description": "별채 가구 · 장치. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hf_ug_light_reel", "item_name": "빛줄기 감개", "tier": 4, "reference_price": 800, "equipment_traits": {"hk": "ug_light_reel", "cat": "장치", "kind": "floor", "grade": 4, "w": 1, "d": 1, "top": 0}, "description": "별채 가구 · 장치. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hf_ug_rift_stone", "item_name": "벽 너머 틈돌", "tier": 4, "reference_price": 800, "equipment_traits": {"hk": "ug_rift_stone", "cat": "벽 너머", "kind": "floor", "grade": 4, "w": 1, "d": 1, "top": 0}, "description": "별채 가구 · 벽 너머. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hf_ug_net_hammock", "item_name": "산호석 그물 침상", "tier": 5, "reference_price": 2400, "equipment_traits": {"hk": "ug_net_hammock", "cat": "함께 쓰는 자리", "kind": "floor", "grade": 5, "w": 2, "d": 1, "top": 0}, "description": "별채 가구 · 함께 쓰는 자리. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hp_ug_breath", "item_name": "들숨 날숨 벽지", "tier": 4, "reference_price": 800, "equipment_traits": {"hk": "ug_breath", "cat": "벽지", "kind": "paper", "grade": 4}, "description": "별채 가구 · 벽지. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}, {"item_id": "hg_ug_sand", "item_name": "쓸리는 모래 바닥", "tier": 4, "reference_price": 800, "equipment_traits": {"hk": "ug_sand", "cat": "바닥재", "kind": "ground", "grade": 4}, "description": "별채 가구 · 바닥재. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다."}]$j$::jsonb) as x(item_id text, item_name text, tier int, description text, equipment_traits jsonb, reference_price bigint)
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, equipment_traits = excluded.equipment_traits, tradeable = false, reference_price = excluded.reference_price;
create or replace function pg_temp.yh_cx_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_cx_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, case when (select l.lanname from pg_proc f join pg_language l on l.oid = f.prolang where f.oid = p_fn) = 'plpgsql'
    then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;
do $m$
begin
  if exists (select 1 from public.world_mount_catalog where mount_name = '산호석 소라게' and mount_id <> 'sg_coral_crab') then raise exception '탈것 이름 겹침: 산호석 소라게'; end if;
  if not exists (select 1 from public.world_mount_catalog where mount_id = 'dh_wave_skiff') then
    raise exception '수계자 탈것: 본보기 탈것이 없음'; end if;
end $m$;
insert into public.world_mount_catalog(mount_id, mount_name, speed_multiplier, unlock_level, unlock_reputation, unlock_faction, unlock_region, unlock_item, price, description, tier, passenger_capacity, fare_tokens, fare_free, acquire_method)
select 'sg_coral_crab', '산호석 소라게', m.speed_multiplier, 55, m.unlock_reputation, m.unlock_faction, m.unlock_region, m.unlock_item, m.price, '수계자의 당김을 끊은 조사원을 태우는 큰 소라게. 방벽 너머에서 흰 산호석 한 덩이를 등딱지 삼아 지고 돌아왔고, 끊어진 빛줄기가 그 돌에 금빛으로 감겨 있다. 바위손을 닮은 돌 집게로 앞을 더듬으며 물 빠진 턱도 곧장 걸어 넘는다. 운임은 구간당 노정패 1.', m.tier, m.passenger_capacity, m.fare_tokens, m.fare_free, m.acquire_method
  from public.world_mount_catalog m where m.mount_id = 'dh_wave_skiff'
on conflict (mount_id) do update set mount_name = excluded.mount_name, speed_multiplier = excluded.speed_multiplier, unlock_level = excluded.unlock_level, description = excluded.description,
  tier = excluded.tier, passenger_capacity = excluded.passenger_capacity, fare_tokens = excluded.fare_tokens, fare_free = excluded.fare_free, acquire_method = excluded.acquire_method;
select pg_temp.yh_cx_setjson('public.world_mount_realm_rules()'::regprocedure, jsonb_set(public.world_mount_realm_rules(), '{mounts}',
  (public.world_mount_realm_rules() -> 'mounts') || jsonb_build_object('sg_coral_crab', public.world_region_realm('nk_wall'))));
select pg_temp.yh_cx_setjson('public.world_pet_skin_rules()'::regprocedure, jsonb_set(public.world_pet_skin_rules(), '{skins}', (public.world_pet_skin_rules() -> 'skins') || $j${"ug_breath_frog": {"pet": "little_toad", "name": "숨 부푼 맹꽁이", "how": "earn", "by": "shop", "src": "무용담 교환 · 무용담 · 천형수"}, "ug_wall_stonelion": {"pet": "baby_haetae", "name": "성문 아기 돌사자", "how": "earn", "by": "shop", "src": "무용담 교환 · 무용담 · 천형수"}, "ug_light_firefly": {"pet": "bj_silkmoth", "name": "빛꽁지 아기 반딧불이", "how": "earn", "by": "shop", "src": "무용담 교환 · 무용담 · 천형수"}, "ug_sand_fennec": {"pet": "hare", "name": "모래바람 아기 사막여우", "how": "earn", "by": "shop", "src": "무용담 교환 · 무용담 · 천형수"}, "cx_grain_chest": {"pet": "cracked_jar", "name": "갈무리 뒤주 정령", "how": "earn", "by": "boss", "boss": "cheonhyeong", "n": 1, "reveal": "nrq_6", "src": "천형수 「깊은 보관실」을 처음 진정시키기"}}$j$::jsonb));
select pg_temp.yh_cx_setjson('public.world_avatar_parts()'::regprocedure, public.world_avatar_parts()
  || jsonb_build_object('outfits', (public.world_avatar_parts() -> 'outfits') || $j${"top:ug_breath_coat": {"slot": "top", "name": "숨결 두른 대상 겉옷", "grade": 1}, "bottom:ug_pulled_skirt": {"slot": "bottom", "name": "벽 쪽으로 당겨진 자락 치마", "grade": 1}, "acc:ug_light_sash": {"slot": "acc", "name": "빛줄기 어깨끈", "grade": 1}}$j$::jsonb, 'masks', (public.world_avatar_parts() -> 'masks') || $j${"top:ug_breath_coat": {"n": 63, "deco": 3}, "bottom:ug_pulled_skirt": {"n": 66, "deco": 2}}$j$::jsonb));
select pg_temp.yh_cx_setjson('public.world_outfit_rules()'::regprocedure, jsonb_set(public.world_outfit_rules(), '{src}',
  coalesce(public.world_outfit_rules() -> 'src', '{}'::jsonb) || $j${"top:ug_breath_coat": "무용담 교환 · 무용담 · 천형수", "bottom:ug_pulled_skirt": "무용담 교환 · 무용담 · 천형수", "acc:ug_light_sash": "무용담 교환 · 무용담 · 천형수"}$j$::jsonb));
do $c$
begin
  if exists (select 1 from public.world_title_catalog where title_name = any (array['무용담 속 보관실을 건넌 이', '숨과 당김을 다스린 이', '숨을 돌려준 이', '당김을 끊은 이', '수결전의 끝'])
      and title_key not in ('ug_cheonhyeong_1', 'ug_cheonhyeong_10', 'cx_kill1', 'sg_kill1', 'nr_boss_both')) then raise exception '칭호 이름 겹침: 5.0 우두머리'; end if;
  if exists (select 1 from public.world_cosmetic_catalog where cosmetic_name = any (array['무용담 · 숨결', '낙관 「吸」', '낙관 「息」', '방벽'])
      and cosmetic_key not in ('fr_ug_cheonhyeong', 'sl_ug_heup', 'sl_sik', 'fr_bangbyeok')) then raise exception '꾸미기 이름 겹침: 5.0 우두머리'; end if;
  if exists (select 1 from public.world_item_catalog where item_name = any (array['숨결 풀무', '벽 쪽으로 흐르는 모래시계', '빛줄기 감개', '벽 너머 틈돌', '산호석 그물 침상', '들숨 날숨 벽지', '쓸리는 모래 바닥', '갈무리 보관함', '바위손 받침돌'])
      and item_id not in ('hf_ug_breath_bellows', 'hf_ug_sand_glass', 'hf_ug_light_reel', 'hf_ug_rift_stone', 'hf_ug_net_hammock', 'hp_ug_breath', 'hg_ug_sand', 'hf_cx_vault_shelf', 'hf_sg_hand_stone')) then raise exception '물품 이름 겹침: 5.0 우두머리 가구'; end if;
end $c$;
insert into public.world_cosmetic_catalog (cosmetic_key, kind, tier, cosmetic_name, condition_text, category, rule, hidden, active, sort)
select x.k, x.kind, 'legend', x.nm, '무용담 교환', '무용담', '{"shop": "ultimate"}'::jsonb, false, true, x.s
  from jsonb_to_recordset($j$[{"k": "fr_ug_cheonhyeong", "kind": "frame", "nm": "무용담 · 숨결", "s": 1715}, {"k": "sl_ug_heup", "kind": "seal", "nm": "낙관 「吸」", "s": 1716}]$j$::jsonb) as x(k text, kind text, nm text, s int)
on conflict (cosmetic_key) do update set kind = excluded.kind, cosmetic_name = excluded.cosmetic_name, condition_text = excluded.condition_text, category = excluded.category, rule = excluded.rule;
do $$
begin
  execute format('create or replace function public.world_ultimate_rules() returns jsonb language plpgsql immutable set search_path = '''' as $g$ begin return %L::jsonb; end $g$',
    jsonb_set(public.world_ultimate_rules(), '{shop}', coalesce((select jsonb_agg(e) from jsonb_array_elements(public.world_ultimate_rules() -> 'shop') e where e ->> 'board' <> 'cheonhyeong'), '[]'::jsonb) || $j$[{"id": "hf_ug_breath_bellows", "key": "cheonhyeong:hf_ug_breath_bellows", "kind": "item", "name": "숨결 풀무", "board": "cheonhyeong", "price": 16}, {"id": "hf_ug_sand_glass", "key": "cheonhyeong:hf_ug_sand_glass", "kind": "item", "name": "벽 쪽으로 흐르는 모래시계", "board": "cheonhyeong", "price": 16}, {"id": "hf_ug_light_reel", "key": "cheonhyeong:hf_ug_light_reel", "kind": "item", "name": "빛줄기 감개", "board": "cheonhyeong", "price": 18}, {"id": "hf_ug_rift_stone", "key": "cheonhyeong:hf_ug_rift_stone", "kind": "item", "name": "벽 너머 틈돌", "board": "cheonhyeong", "price": 24}, {"id": "hf_ug_net_hammock", "key": "cheonhyeong:hf_ug_net_hammock", "kind": "item", "name": "산호석 그물 침상", "board": "cheonhyeong", "price": 40}, {"id": "hp_ug_breath", "key": "cheonhyeong:hp_ug_breath", "kind": "item", "name": "들숨 날숨 벽지", "board": "cheonhyeong", "price": 10}, {"id": "hg_ug_sand", "key": "cheonhyeong:hg_ug_sand", "kind": "item", "name": "쓸리는 모래 바닥", "board": "cheonhyeong", "price": 10}, {"id": "top:ug_breath_coat", "key": "cheonhyeong:top:ug_breath_coat", "kind": "outfit", "name": "숨결 두른 대상 겉옷", "board": "cheonhyeong", "price": 26}, {"id": "bottom:ug_pulled_skirt", "key": "cheonhyeong:bottom:ug_pulled_skirt", "kind": "outfit", "name": "벽 쪽으로 당겨진 자락 치마", "board": "cheonhyeong", "price": 20}, {"id": "acc:ug_light_sash", "key": "cheonhyeong:acc:ug_light_sash", "kind": "outfit", "name": "빛줄기 어깨끈", "board": "cheonhyeong", "price": 18}, {"id": "fr_ug_cheonhyeong", "key": "cheonhyeong:fr_ug_cheonhyeong", "kind": "frame", "name": "무용담 · 숨결", "board": "cheonhyeong", "price": 22}, {"id": "sl_ug_heup", "key": "cheonhyeong:sl_ug_heup", "kind": "seal", "name": "낙관 「吸」", "board": "cheonhyeong", "price": 18}, {"id": "ns:1051", "key": "cheonhyeong:ns:1051", "kind": "name_style", "name": "이름 색 「들숨」", "board": "cheonhyeong", "price": 32}, {"id": "furn_pattern", "key": "cheonhyeong:furn_pattern", "kind": "item", "name": "가구 그리기 도안", "board": "cheonhyeong", "price": 8}, {"id": "ug_breath_frog", "key": "cheonhyeong:ug_breath_frog", "kind": "skin", "pet": "little_toad", "name": "숨 부푼 맹꽁이", "board": "cheonhyeong", "price": 45}, {"id": "ug_wall_stonelion", "key": "cheonhyeong:ug_wall_stonelion", "kind": "skin", "pet": "baby_haetae", "name": "성문 아기 돌사자", "board": "cheonhyeong", "price": 40}, {"id": "ug_light_firefly", "key": "cheonhyeong:ug_light_firefly", "kind": "skin", "pet": "bj_silkmoth", "name": "빛꽁지 아기 반딧불이", "board": "cheonhyeong", "price": 36}, {"id": "ug_sand_fennec", "key": "cheonhyeong:ug_sand_fennec", "kind": "skin", "pet": "hare", "name": "모래바람 아기 사막여우", "board": "cheonhyeong", "price": 32}]$j$::jsonb));
end $$;
insert into public.world_title_catalog(title_key, title_name, description, condition_text, bonus, active, hidden, rule, sort, category, grade)
select x.k, x.nm, x.cond || '.', x.cond, '{}'::jsonb, true, false, jsonb_build_object('n', x.n, 'ev', 'ug_win', 'p', jsonb_build_object('board', 'cheonhyeong')), x.s, '무용담', 5
  from jsonb_to_recordset($j$[{"k": "ug_cheonhyeong_1", "nm": "무용담 속 보관실을 건넌 이", "n": 1, "cond": "무용담 · 천형수를 깬다", "s": 3995}, {"k": "ug_cheonhyeong_10", "nm": "숨과 당김을 다스린 이", "n": 10, "cond": "무용담 · 천형수를 10번 깬다", "s": 3996}]$j$::jsonb) as x(k text, nm text, n int, cond text, s int)
on conflict (title_key) do update set title_name = excluded.title_name, description = excluded.description, condition_text = excluded.condition_text, rule = excluded.rule, category = excluded.category, grade = excluded.grade;
insert into public.world_title_catalog(title_key, title_name, description, condition_text, bonus, active, hidden, rule, sort, category, grade)
select x.k, x.nm, x.d, x.c, x.b, true, false, x.r, x.s, '수결전', 5 from jsonb_to_recordset($j$[{"k": "cx_kill1", "nm": "숨을 돌려준 이", "d": "깊은 보관실에서 천형수의 숨을 돌려주었다.", "c": "깊은 보관실에서 천형수의 숨을 돌려준다", "b": {"presence": 6, "erosion_pct": -6, "combat_damage_pct": 3}, "r": {"n": 1, "ev": "cx_win"}, "s": 3301}, {"k": "sg_kill1", "nm": "당김을 끊은 이", "d": "깊은 방벽에서 수계자의 당김을 끊었다.", "c": "깊은 방벽에서 수계자의 당김을 끊는다", "b": {"presence": 6, "erosion_pct": -6, "combat_damage_pct": 3}, "r": {"n": 1, "ev": "sg_win"}, "s": 3302}, {"k": "nr_boss_both", "nm": "수결전의 끝", "d": "보관실의 숨과 방벽의 당김을 모두 제 자리로 돌려보냈다.", "c": "깊은 보관실의 천형수와 깊은 방벽의 수계자를 모두 진정시킨다", "b": {}, "r": {"all": [{"ev": "cx_win"}, {"ev": "sg_win"}]}, "s": 3303}]$j$::jsonb) as x(k text, nm text, d text, c text, b jsonb, r jsonb, s int)
on conflict (title_key) do update set title_name = excluded.title_name, description = excluded.description, condition_text = excluded.condition_text, bonus = excluded.bonus,
  rule = excluded.rule, sort = excluded.sort, category = excluded.category, grade = excluded.grade;
insert into public.world_cosmetic_catalog(cosmetic_key, kind, tier, cosmetic_name, condition_text, category, rule, hidden, active, sort)
select x.k, x.kind, x.tier, x.nm, x.c, '수결전', x.r, false, true, x.s from jsonb_to_recordset($j$[{"k": "sl_sik", "kind": "seal", "tier": "legend", "nm": "낙관 「息」", "c": "깊은 보관실에서 천형수의 숨을 10번 돌려준다", "r": {"n": 10, "ev": "cx_win"}, "s": 1150}, {"k": "fr_bangbyeok", "kind": "frame", "tier": "legend", "nm": "방벽", "c": "깊은 방벽에서 수계자의 당김을 끊는다", "r": {"ev": "sg_win"}, "s": 1151}]$j$::jsonb) as x(k text, kind text, tier text, nm text, c text, r jsonb, s int)
on conflict (cosmetic_key) do update set cosmetic_name = excluded.cosmetic_name, condition_text = excluded.condition_text, rule = excluded.rule, tier = excluded.tier, category = excluded.category;
select pg_temp.yh_patch('public.world_gwiryeong_chance(text,jsonb)',
  $q$'dh_win', 'du_win')$q$, $q$'dh_win', 'du_win', 'cx_win', 'sg_win')$q$);
drop trigger if exists trg_world_gwiryeong_roll on public.world_events;
create trigger trg_world_gwiryeong_roll after insert on public.world_events for each row
  when (new.event_type = any (array['gather', 'combat', 'expedition_end', 'gw_win', 'mk_win', 'gg_win', 'by_win', 'dh_win', 'du_win', 'cx_win', 'sg_win'])) execute function public.world_gwiryeong_roll();
insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select x.item_id, x.item_name, 'furniture', 5, x.description, false, '{}'::jsonb, 1, x.equipment_traits, false, 2000, 1, 0, false
  from jsonb_to_recordset($j$[{"item_id": "hf_cx_vault_shelf", "item_name": "갈무리 보관함", "description": "별채 가구 · 장치. 깊은 보관실에서 천형수의 숨을 처음 돌려준 이에게 남는 보관함입니다. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.", "equipment_traits": {"hk": "cx_vault_shelf", "cat": "장치", "kind": "floor", "grade": 5, "w": 1, "d": 1, "top": 0}}, {"item_id": "hf_sg_hand_stone", "item_name": "바위손 받침돌", "description": "별채 가구 · 벽 너머. 깊은 방벽에서 수계자의 당김을 처음 끊은 이에게 남는 받침돌입니다. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.", "equipment_traits": {"hk": "sg_hand_stone", "cat": "벽 너머", "kind": "floor", "grade": 5, "w": 1, "d": 1, "top": 0}}]$j$::jsonb) as x(item_id text, item_name text, description text, equipment_traits jsonb)
on conflict (item_id) do update set item_name = excluded.item_name, description = excluded.description, equipment_traits = excluded.equipment_traits, tradeable = false, reference_price = excluded.reference_price;
insert into public.world_furniture_sources(source, item_id, chance) values ('cx_first', 'hf_cx_vault_shelf', 1), ('sg_first', 'hf_sg_hand_stone', 1) on conflict do nothing;
select pg_temp.yh_patch('public.world_housing_event_trg()',
  $q$  elsif new.event_type = 'du_win' then
    perform public.world_housing_grant_once(new.actor_id, 'du_first', '땅울이 첫 진정');
$q$,
  $q$  elsif new.event_type = 'du_win' then
    perform public.world_housing_grant_once(new.actor_id, 'du_first', '땅울이 첫 진정');
  elsif new.event_type = 'cx_win' then
    perform public.world_housing_grant_once(new.actor_id, 'cx_first', '천형수 첫 진정');
  elsif new.event_type = 'sg_win' then
    perform public.world_housing_grant_once(new.actor_id, 'sg_first', '수계자 첫 진정');
$q$);
drop trigger if exists trg_world_housing_event on public.world_events;
create trigger trg_world_housing_event after insert on public.world_events for each row
  when (new.event_type = any (array['combat', 'expedition_end', 'story', 'gw_win', 'mk_win', 'gg_win', 'by_win', 'dh_win', 'du_win', 'cx_win', 'sg_win'])) execute function public.world_housing_event_trg();
select public.world_title_counts_sync();

select set_config('yh.unit', 'beast', true);
create or replace function public.world_beast_rules()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select jsonb_build_object(
    'realm', 'hanul', 'open_quest', null, 'stay_h', 72, 'next_n', 3,
    'seats', jsonb_build_object('walk', '걷게 두기', 'fire', '모닥불', 'onsen', '온천', 'head', '짐승 머리맡', 'rail', '난간', 'table', '함께 먹는 식탁', 'bench', '별 보는 평상', 'brush', '털 빗질 자리'),
    'rest_seats', jsonb_build_array('fire', 'onsen'),
    'soak', jsonb_build_object('seat', 'onsen', 'min', 30, 'status', 'well_rested', 'buff_min', 60),
    'regen', jsonb_build_object('hp', 6, 'mn', 3, 'sp', 6, 'per_hp', 2, 'per_mn', 1, 'per_sp', 3, 'with_max', 3, 'fresh_min', 30),
    'show', 30, 'fresh_min', 30, 'gap_s', 3, 'per_min', 12, 'same_s', 30,
    'emotes', jsonb_build_object(
      'hug', jsonb_build_object('name', '포옹하기', 'to', true), 'hand', jsonb_build_object('name', '손 잡기', 'to', true), 'pat', jsonb_build_object('name', '머리 쓰다듬기', 'to', true),
      'tease', jsonb_build_object('name', '장난치기', 'to', true), 'praise', jsonb_build_object('name', '칭찬하기', 'to', true), 'comfort', jsonb_build_object('name', '위로하기', 'to', true),
      'five', jsonb_build_object('name', '하이파이브', 'to', true), 'dance', jsonb_build_object('name', '함께 춤추기', 'to', true),
      'hello', jsonb_build_object('name', '인사', 'to', false), 'wave', jsonb_build_object('name', '손 흔들기', 'to', false), 'clap', jsonb_build_object('name', '박수', 'to', false),
      'bow', jsonb_build_object('name', '절', 'to', false), 'cheers', jsonb_build_object('name', '건배', 'to', false), 'yawn', jsonb_build_object('name', '하품', 'to', false),
      'stretch', jsonb_build_object('name', '기지개', 'to', false), 'sing', jsonb_build_object('name', '노래', 'to', false), 'solo', jsonb_build_object('name', '춤', 'to', false),
      'nod', jsonb_build_object('name', '고개 끄덕', 'to', false),
      'thanks', jsonb_build_object('name', '고마워하기', 'to', true), 'sorry', jsonb_build_object('name', '사과하기', 'to', true), 'cheer', jsonb_build_object('name', '응원하기', 'to', true),
      'bye', jsonb_build_object('name', '작별 인사', 'to', false), 'surprise', jsonb_build_object('name', '놀라기', 'to', false), 'laugh', jsonb_build_object('name', '웃기', 'to', false),
      'shy', jsonb_build_object('name', '부끄러워하기', 'to', false), 'think', jsonb_build_object('name', '생각하기', 'to', false)),
    'emote_order', jsonb_build_array('hello', 'bye', 'wave', 'bow', 'nod', 'clap', 'cheers', 'laugh', 'surprise', 'shy', 'think', 'sing', 'solo', 'yawn', 'stretch', 'thanks', 'sorry', 'cheer', 'praise', 'comfort', 'hug', 'hand', 'pat', 'five', 'tease', 'dance'),
    'feed', jsonb_build_object('items', (select coalesce(jsonb_agg(item_id order by item_id), '[]'::jsonb) from public.world_item_catalog where item_id like 'fd\_%' and base_item_id is null)),
    'stages', jsonb_build_array(0, 150, 500, 1200, 2500),
    'deco', jsonb_build_array('등불 줄', '천막', '풍경 종', '작은 정원', '짐승 등 위 깃발'),
    'stall', jsonb_build_object('tax', 0.03, 'here_tax', 0.01, 'hours', 6, 'per_person', 1, 'list', 30),
    'ride', jsonb_build_object('per_day', 1),
    'kinder', jsonb_build_object('item', 'pet_token', 'cost', 1, 'hours', 4, 'per_day', 2, 'affinity', 5, 'show', 30,
      'share', jsonb_build_object('common', 55, 'uncommon', 30, 'rare', 11, 'epic', 4),
      'favor_w', 2, 'favor', jsonb_build_object('water', 'fish', 'shell', 'fish', 'bird', 'food', 'giant', 'food', 'swarm', 'food', 'wood', 'gather', 'ghost', 'gather', 'shadow', 'gather',
        'breaker', 'loot', 'venom', 'loot', 'sky', 'loot', 'ward', 'etc', 'mirror', 'etc'))));
end $f$;

create table if not exists public.world_beast (
  id smallint primary key default 1 check (id = 1),
  region_id text not null, since timestamptz not null default now(), prev_region text, round int not null default 1);
create table if not exists public.world_beast_seats (
  owner_id uuid primary key, round int not null, seat text not null, at timestamptz not null default now(),
  last_at timestamptz, last_key text, last_to uuid, min_at timestamptz, min_n int not null default 0, emotes int not null default 0, quiet boolean not null default false, inside boolean not null default false, place text);
alter table public.world_beast_seats add column if not exists inside boolean not null default false;
alter table public.world_beast_seats add column if not exists place text;
alter table public.world_beast_seats add column if not exists seat_at timestamptz;
create index if not exists idx_world_beast_seats_round on public.world_beast_seats (round, at desc);
create table if not exists public.world_beast_feeds (owner_id uuid not null, day date not null, primary key (owner_id, day));
create table if not exists public.world_beast_kinder (
  owner_id uuid primary key, pet_id text, at timestamptz, until timestamptz, day date, n int not null default 0, was jsonb);
create index if not exists idx_world_beast_kinder_until on public.world_beast_kinder (until desc);
create table if not exists public.world_beast_rides (owner_id uuid not null, day date not null, primary key (owner_id, day));
alter table public.world_trade_offers add column if not exists stall_until timestamptz;
create index if not exists idx_world_trade_offers_stall on public.world_trade_offers (stall_until) where stall_until is not null;
do $d$ declare t text; begin
  foreach t in array array['world_beast', 'world_beast_seats', 'world_beast_feeds', 'world_beast_kinder', 'world_beast_rides'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
  end loop;
end $d$;

create or replace function public.world_beast_regions()
 returns setof text language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select r.region_id from public.world_map_regions r
   where r.active and not coalesce(r.is_safe_zone, false)
     and public.world_region_realm(r.region_id) = public.world_beast_rules() ->> 'realm'
     and coalesce(public.world_domain_rules() -> r.territory_id ->> 'pin', 'false') <> 'true'
$f$;

create or replace function public.world_beast_next(p_region text, p_from timestamptz, p_n int)
 returns jsonb language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select coalesce(jsonb_agg(x.region_id order by x.w desc, x.region_id), '[]'::jsonb) from (
    select n.region_id, coalesce((select sum(l.raw) from public.world_influence_ledger l where l.region_id = n.region_id and l.hr >= p_from and not coalesce(l.rite, false)), 0) w
      from (select public.world_region_neighbors(p_region) region_id) n
     where n.region_id in (select public.world_beast_regions()) order by 2 desc, 1 limit p_n) x
$f$;

create or replace function public.world_beast_move(p_at timestamptz)
 returns text language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare b public.world_beast%rowtype; ru jsonb := public.world_beast_rules(); nx text;
begin
  if ru ->> 'open_quest' is not null and not exists (select 1 from public.world_quest_progress q where q.quest_id = ru ->> 'open_quest' and q.done_at is not null) then return null; end if;
  select * into b from public.world_beast where id = 1 for update;
  if b.id is null then
    select x into nx from public.world_beast_regions() x order by md5(x || p_at::date::text) limit 1;
    if nx is null then return null; end if;
    insert into public.world_beast(id, region_id, since, round) values (1, nx, p_at, 1);
    return nx;
  end if;
  if b.since + make_interval(hours => (ru ->> 'stay_h')::int) > p_at then return null; end if;
  nx := public.world_beast_next(b.region_id, b.since, 1) ->> 0;
  if nx is null then select x into nx from public.world_beast_regions() x where x <> b.region_id order by md5(x || p_at::text) limit 1; end if;
  if nx is null then return null; end if;
  update public.world_beast set prev_region = region_id, region_id = nx, since = p_at, round = round + 1 where id = 1;
  return nx;
end $f$;

create or replace function public.world_beast_fx(p_key text)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare b public.world_beast%rowtype; here text; tw text; res jsonb := public.world_neol_rules() -> 'result' -> 'win';
begin
  select * into b from public.world_beast where id = 1;
  if b.id is null then return 0; end if;
  select r.region_id into here from public.world_characters c join public.world_map_regions r on r.region_name = c.location
   where c.owner_id = public.fn_owner_auth_uid() and not coalesce(r.is_safe_zone, false) limit 1;
  if here is null then return 0; end if;
  if here = b.region_id then return coalesce((res -> 'here' ->> p_key)::numeric, 0); end if;
  if here in (select n from public.world_region_neighbors(b.region_id) n join public.world_map_regions a on a.region_id = n join public.world_map_regions z on z.region_id = b.region_id where a.territory_id = z.territory_id) then
    return coalesce((res -> 'near' ->> p_key)::numeric, 0); end if;
  tw := public.world_beast_mirror(b.region_id);
  if here = tw then return round(coalesce((res -> 'here' ->> p_key)::numeric, 0) * 0.5, 2); end if;
  return 0;
end $f$;

create or replace function public.world_beast_mirror(p_region text)
 returns text language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select public.world_domain_rules() -> r.territory_id -> 'twins' ->> r.region_id from public.world_map_regions r where r.region_id = p_region
$f$;

create or replace function public.world_beast_here(p_uid uuid)
 returns boolean language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select exists (select 1 from public.world_characters c join public.world_map_regions r on r.region_name = c.location join public.world_beast b on r.region_id in (b.region_id, public.world_beast_mirror(b.region_id))
   where c.owner_id = p_uid and c.downed_at is null and (c.travel_arrives_at is null or c.travel_arrives_at <= now())
     and public.world_region_open(p_uid, r.region_id))
$f$;

create or replace function public.world_beast_inside(p_uid uuid)
 returns boolean language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select exists (select 1 from public.world_beast_seats s join public.world_beast b on b.id = 1 and b.round = s.round join public.world_characters c on c.owner_id = s.owner_id
   where s.owner_id = p_uid and s.inside and s.place = c.location) and public.world_beast_here(p_uid)
$f$;

create or replace function public.world_beast_touch(p_uid uuid)
 returns void language sql security definer set search_path to 'pg_catalog', 'public' as $f$
  update public.world_beast_seats set at = now() where owner_id = p_uid
$f$;

create or replace function public.world_beast_out_trg()
 returns trigger language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  update public.world_beast_seats set inside = false where owner_id = new.owner_id and inside;
  return null;
end $f$;
drop trigger if exists trg_world_beast_out on public.world_characters;
create trigger trg_world_beast_out after update of location on public.world_characters
  for each row when (old.location is distinct from new.location) execute function public.world_beast_out_trg();

create or replace function public.world_beast_in_round()
 returns int language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select case when public.world_beast_inside(public.fn_owner_auth_uid()) then (select b.round from public.world_beast b where b.id = 1) end
$f$;

create or replace function public.world_beast_view()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); b public.world_beast%rowtype; ru jsonb := public.world_beast_rules(); rows jsonb; seats jsonb; tot int; today date := (now() at time zone 'Asia/Seoul')::date; k public.world_beast_kinder%rowtype; st jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into b from public.world_beast where id = 1;
  if b.id is null then return jsonb_build_object('open', false, 'rules', ru); end if;
  select coalesce(jsonb_agg(jsonb_build_object('id', s.owner_id, 'role', 'watch', 'n', s.emotes) order by s.at desc), '[]'::jsonb),
         coalesce(jsonb_object_agg(s.owner_id, s.seat), '{}'::jsonb)
    into rows, seats
    from (select * from public.world_beast_seats s where s.round = b.round and s.inside and s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int) order by s.at desc limit (ru ->> 'show')::int) s;
  select count(*) into tot from public.world_beast_feeds;
  select * into k from public.world_beast_kinder where owner_id = uid;
  select jsonb_build_object('offer_id', o.offer_id, 'item', o.item_id, 'qty', o.quantity, 'price', o.unit_price, 'until', o.stall_until) into st
    from public.world_trade_offers o where o.seller_id = uid and o.status = 'open' and o.stall_until > now() limit 1;
  return jsonb_build_object('open', true, 'round', b.round, 'region', b.region_id,
    'mirror', public.world_beast_mirror(b.region_id), 'mirror_name', (select region_name from public.world_map_regions where region_id = public.world_beast_mirror(b.region_id)),
    'region_name', (select region_name from public.world_map_regions where region_id = b.region_id),
    'land', (select territory_id from public.world_map_regions where region_id = b.region_id),
    'leave_at', b.since + make_interval(hours => (ru ->> 'stay_h')::int), 'next', public.world_beast_next(b.region_id, b.since, (ru ->> 'next_n')::int),
    'here', public.world_beast_here(uid), 'folks', public.world_scene_folks(rows), 'seats', seats,
    'more', greatest(0, (select count(*) from public.world_beast_seats s where s.round = b.round and s.inside and s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int)) - (ru ->> 'show')::int),
    'me', jsonb_build_object('inside', public.world_beast_inside(uid), 'seat', (select s.seat from public.world_beast_seats s where s.owner_id = uid and s.round = b.round and public.world_beast_inside(uid)), 'quiet', coalesce((select s.quiet from public.world_beast_seats s where s.owner_id = uid), false),
      'fed', exists (select 1 from public.world_beast_feeds f where f.owner_id = uid and f.day = today),
      'kinder', case when k.pet_id is not null then jsonb_build_object('pet', k.pet_id, 'until', k.until, 'ready', k.until <= now()) end,
      'kinder_left', (ru -> 'kinder' ->> 'per_day')::int - case when k.day = today then k.n else 0 end, 'stall', st),
    'care', jsonb_build_object('total', tot, 'stage', (select count(*) - 1 from jsonb_array_elements_text(ru -> 'stages') x where x::int <= tot)),
    'kinder', (select coalesce(jsonb_agg(jsonb_build_object('pet', y.pet_id, 'skin', p.skin, 'adult', public.world_pet_look_adult(p.affinity, p.baby_look)) order by y.at desc), '[]'::jsonb)
       from (select * from public.world_beast_kinder where until > now() and pet_id is not null order by at desc limit (ru -> 'kinder' ->> 'show')::int) y join public.world_pets p on p.owner_id = y.owner_id and p.pet_id = y.pet_id),
    'stalls', (select count(*) from public.world_trade_offers o where o.status = 'open' and o.stall_until > now()),
    'stall_list', (select coalesce(jsonb_agg(jsonb_build_object('offer', o.offer_id, 'item', o.item_id, 'qty', o.quantity, 'price', o.unit_price, 'until', o.stall_until,
        'seller', (select w.character_name from public.world_characters w where w.owner_id = o.seller_id), 'mine', o.seller_id = uid) order by o.created_at desc), '[]'::jsonb)
       from (select * from public.world_trade_offers o where o.status = 'open' and o.stall_until > now()
              and not exists (select 1 from public.world_blocks bl where (bl.owner_id = uid and bl.blocked_id = o.seller_id) or (bl.owner_id = o.seller_id and bl.blocked_id = uid))
             order by o.created_at desc limit coalesce((ru -> 'stall' ->> 'list')::int, 30)) o),
    'ride', case when b.prev_region is not null then jsonb_build_object('from', b.prev_region,
        'from_name', (select region_name from public.world_map_regions where region_id = b.prev_region),
        'used', exists (select 1 from public.world_beast_rides x where x.owner_id = uid and x.day = today),
        'mirror_name', (select region_name from public.world_map_regions where region_id = public.world_beast_mirror(b.prev_region)),
        'at', (select case when r.region_id = b.region_id or r.region_id = public.world_beast_mirror(b.region_id) then 'here' when r.region_id = b.prev_region or r.region_id = public.world_beast_mirror(b.prev_region) then 'prev' end
                 from public.world_characters c join public.world_map_regions r on r.region_name = c.location where c.owner_id = uid),
        'side', (select case when r.region_id in (public.world_beast_mirror(b.region_id), public.world_beast_mirror(b.prev_region)) then 'main' else 'hanul' end
                 from public.world_characters c join public.world_map_regions r on r.region_name = c.location where c.owner_id = uid)) end,
    'rules', ru);
end $f$;

create or replace function public.world_beast_kinder_roll(p_uid uuid, p_pet text)
 returns text language plpgsql volatile security definer set search_path to 'pg_catalog', 'public' as $f$
declare lv int; tr int; kr jsonb := public.world_beast_rules() -> 'kinder'; sh jsonb := kr -> 'share'; r numeric := random() * 100; acc numeric := 0; g text; k text; out text;
  fav text := kr -> 'favor' ->> (select s.kind from public.world_pet_species s where s.pet_id = p_pet); grp jsonb := public.world_item_mat_groups(); fw numeric := coalesce((kr ->> 'favor_w')::numeric, 1);
begin
  select level into lv from public.world_characters where owner_id = p_uid;
  tr := greatest(1, least(9, ceil(coalesce(lv, 1) / 6.2)::int));
  for g, k in select key, value from jsonb_each_text(sh) loop acc := acc + k::numeric; if r < acc then exit; end if; end loop;
  select i.item_id into out from public.world_item_catalog i
   where i.category in ('material', 'consumable') and i.tradeable and i.base_item_id is null and i.rarity = g
     and i.tier <= tr and coalesce(i.reference_price, 0) > 0 and coalesce(grp ->> i.item_id, '') <> 'quest'
     and i.item_id not like 'mz\_%' and i.item_id not like 'pet\_%' and i.item_id not like 'bj\_map%' and i.item_id not in ('gwiryeong_cho', 'reset_identity', 'reset_stats')
     and not exists (select 1 from public.world_fish_species f where f.fish_id = i.item_id and f.named)
   order by -ln(1 - random()) / case when fav is not null and coalesce(grp ->> i.item_id, 'etc') = fav then fw else 1 end limit 1;
  if out is null then select i.item_id into out from public.world_item_catalog i where i.category = 'material' and i.tradeable and i.base_item_id is null and i.rarity = 'common' and i.tier <= tr order by random() limit 1; end if;
  return out;
end $f$;

create or replace function public.world_beast_act(p_act text, p_arg jsonb default '{}'::jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); b public.world_beast%rowtype; ru jsonb := public.world_beast_rules(); c public.world_characters%rowtype; s public.world_beast_seats%rowtype;
  today date := (now() at time zone 'Asia/Seoul')::date; inv jsonb; it text; to_id uuid; k public.world_beast_kinder%rowtype; got text; res jsonb; oid uuid; was jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  select * into b from public.world_beast where id = 1;
  if b.id is null then raise exception '큰 짐승이 아직 보이지 않습니다.'; end if;
  if p_act not in ('kinder_take', 'ride') and not public.world_beast_here(uid) then raise exception '큰 짐승이 머무는 곳에 서 있어야 합니다.' using hint = 'beast_far'; end if;
  if p_act in ('seat', 'emote', 'quiet') then
    select * into s from public.world_beast_seats where owner_id = uid for update;
    if p_act = 'emote' and s.last_at > now() - make_interval(secs => (ru ->> 'gap_s')::int) then raise exception '조금 뒤에 다시 하세요.' using hint = 'rate'; end if;
    if s.min_at > now() - interval '1 minute' and s.min_n >= (ru ->> 'per_min')::int then raise exception '조금 쉬었다가 다시 하세요.' using hint = 'rate'; end if;
  end if;
  if p_act = 'enter' then
    insert into public.world_beast_seats as x (owner_id, round, seat, at, last_at, min_at, min_n, inside, place) values (uid, b.round, 'walk', now(), null, now(), 0, true, (select location from public.world_characters where owner_id = uid))
    on conflict (owner_id) do update set round = b.round, seat = case when x.round = b.round and x.inside and x.place = excluded.place then x.seat else 'walk' end, at = now(), inside = true, place = excluded.place,
      seat_at = case when x.round = b.round and x.inside and x.place = excluded.place then x.seat_at else now() end;
    perform realtime.send(jsonb_build_object('k', 'seat', 'who', uid, 'seat', (select seat from public.world_beast_seats where owner_id = uid), 'quiet', false), 'act', 'beast:' || b.round, true);
    return jsonb_build_object('ok', true, 'inside', true);
  elsif p_act = 'leave' then
    update public.world_beast_seats set inside = false where owner_id = uid;
    perform realtime.send(jsonb_build_object('k', 'leave', 'who', uid), 'act', 'beast:' || b.round, true);
    return jsonb_build_object('ok', true, 'inside', false);
  elsif p_act = 'seat' then
    it := p_arg ->> 'seat';
    if not (ru -> 'seats') ? coalesce(it, '') then raise exception '고를 수 없는 자리입니다.'; end if;
    insert into public.world_beast_seats as x (owner_id, round, seat, at, last_at, min_at, min_n, inside, place) values (uid, b.round, it, now(), null, now(), 1, true, (select location from public.world_characters where owner_id = uid))
    on conflict (owner_id) do update set round = b.round, seat = it, at = now(), inside = true, place = excluded.place,
      seat_at = case when x.round = b.round and x.inside and x.seat = it then coalesce(x.seat_at, now()) else now() end,
      min_at = case when x.min_at > now() - interval '1 minute' then x.min_at else now() end, min_n = case when x.min_at > now() - interval '1 minute' then x.min_n + 1 else 1 end;
    perform realtime.send(jsonb_build_object('k', 'seat', 'who', uid, 'seat', it, 'quiet', coalesce(s.quiet, false)), 'act', 'beast:' || b.round, true);
    perform public.world_title_award_check(uid, 'beast');
    return jsonb_build_object('ok', true, 'seat', it);
  elsif p_act = 'emote' then
    it := p_arg ->> 'key';
    if not (ru -> 'emotes') ? coalesce(it, '') then raise exception '고를 수 없는 감정 표현입니다.'; end if;
    if not public.world_beast_inside(uid) then raise exception '먼저 쉼터에 들어가세요.'; end if;
    if (ru -> 'emotes' -> it ->> 'to')::boolean then
      to_id := nullif(p_arg ->> 'to', '')::uuid;
      if to_id is null or to_id = uid or not exists (select 1 from public.world_beast_seats y where y.owner_id = to_id and y.round = b.round and y.inside and y.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int)) then raise exception '쉼터에 있는 조사원을 골라 주세요.'; end if;
      if exists (select 1 from public.world_blocks bl where (bl.owner_id = uid and bl.blocked_id = to_id) or (bl.owner_id = to_id and bl.blocked_id = uid)) then raise exception '그 조사원에게는 할 수 없습니다.'; end if;
    end if;
    update public.world_beast_seats set last_at = now(), last_key = it, last_to = to_id, emotes = emotes + 1, at = greatest(at, now() - interval '1 second'),
      min_at = case when min_at > now() - interval '1 minute' then min_at else now() end, min_n = case when min_at > now() - interval '1 minute' then min_n + 1 else 1 end where owner_id = uid;
    if not (s.last_key is not distinct from it and s.last_to is not distinct from to_id and s.last_at > now() - make_interval(secs => (ru ->> 'same_s')::int)) then
      perform realtime.send(jsonb_build_object('k', 'emote', 'who', uid, 'key', it, 'to', to_id, 'quiet', s.quiet), 'act', 'beast:' || b.round, true);
    end if;
    if (s.emotes + 1) % 10 = 0 then perform public.world_title_award_check(uid, 'beast'); end if;
    return jsonb_build_object('ok', true, 'emotes', s.emotes + 1);
  elsif p_act = 'quiet' then
    update public.world_beast_seats set quiet = coalesce((p_arg ->> 'on')::boolean, not quiet) where owner_id = uid returning quiet into res;
    return jsonb_build_object('quiet', res);
  elsif p_act = 'feed' then
    it := p_arg ->> 'item';
    if not (ru -> 'feed' -> 'items') ? coalesce(it, '') then raise exception '짐승은 식재료(고기 말고)만 받아 먹습니다.'; end if;
    perform public.world_travel_guard('짐승 먹이 주기');
    select * into c from public.world_characters where owner_id = uid for update;
    inv := coalesce(c.inventory, '{}'::jsonb);
    if coalesce((inv ->> it)::int, 0) < 1 then raise exception '가방에 그 식재료가 없습니다.'; end if;
    perform public.world_item_give_guard(uid, it, (inv ->> it)::int, 1);
    insert into public.world_beast_feeds(owner_id, day) values (uid, today) on conflict do nothing;
    if not found then raise exception '오늘은 이미 먹이를 주었습니다.'; end if;
    inv := case when (inv ->> it)::int <= 1 then inv - it else jsonb_set(inv, array[it], to_jsonb((inv ->> it)::int - 1)) end;
    update public.world_characters set inventory = inv where owner_id = uid;
    perform public.world_title_award_check(uid, 'beast');
    return jsonb_build_object('ok', true, 'inventory', inv, 'total', public.world_beast_care_gift());
  elsif p_act = 'kinder_put' then
    it := p_arg ->> 'pet';
    perform public.world_travel_guard('동무 맡기기');
    select * into c from public.world_characters where owner_id = uid for update;
    if not exists (select 1 from public.world_pets p where p.owner_id = uid and p.pet_id = it) then raise exception '내 동무만 맡길 수 있습니다.'; end if;
    select * into k from public.world_beast_kinder where owner_id = uid for update;
    if k.pet_id is not null then raise exception '이미 맡긴 동무가 있습니다. 먼저 찾아가세요.'; end if;
    if k.day = today and k.n >= (ru -> 'kinder' ->> 'per_day')::int then raise exception '오늘은 더 맡길 수 없습니다.'; end if;
    inv := coalesce(c.inventory, '{}'::jsonb);
    if coalesce((inv ->> (ru -> 'kinder' ->> 'item'))::int, 0) < (ru -> 'kinder' ->> 'cost')::int then raise exception '동무 정표가 필요합니다.'; end if;
    perform public.world_item_give_guard(uid, ru -> 'kinder' ->> 'item', (inv ->> (ru -> 'kinder' ->> 'item'))::int, (ru -> 'kinder' ->> 'cost')::int);
    inv := jsonb_set(inv, array[ru -> 'kinder' ->> 'item'], to_jsonb((inv ->> (ru -> 'kinder' ->> 'item'))::int - (ru -> 'kinder' ->> 'cost')::int));
    if (inv ->> (ru -> 'kinder' ->> 'item'))::int <= 0 then inv := inv - (ru -> 'kinder' ->> 'item'); end if;
    update public.world_characters set inventory = inv where owner_id = uid;
    was := jsonb_build_object('profile', exists (select 1 from public.world_pet_profile f where f.owner_id = uid and f.pet_id = it),
      'room', (select h.room from public.world_housing_pets h where h.keeper_id = uid and h.pet_id = it));
    delete from public.world_pet_profile where owner_id = uid and pet_id = it;
    delete from public.world_housing_pets where keeper_id = uid and pet_id = it;
    insert into public.world_beast_kinder as x (owner_id, pet_id, at, until, day, n, was)
    values (uid, it, now(), now() + make_interval(hours => (ru -> 'kinder' ->> 'hours')::int), today, 1, was)
    on conflict (owner_id) do update set pet_id = it, at = now(), until = now() + make_interval(hours => (ru -> 'kinder' ->> 'hours')::int), was = excluded.was,
      n = case when x.day = today then x.n + 1 else 1 end, day = today;
    return jsonb_build_object('ok', true, 'inventory', inv, 'until', now() + make_interval(hours => (ru -> 'kinder' ->> 'hours')::int));
  elsif p_act = 'kinder_take' then
    select * into k from public.world_beast_kinder where owner_id = uid for update;
    if k.pet_id is null then raise exception '맡긴 동무가 없습니다.'; end if;
    if k.until > now() then raise exception '아직 노는 중입니다.' using hint = 'kinder_wait'; end if;
    perform public.world_travel_guard('동무 찾기');
    select * into c from public.world_characters where owner_id = uid for update;
    got := public.world_beast_kinder_roll(uid, k.pet_id);
    inv := coalesce(c.inventory, '{}'::jsonb);
    if got is not null then
      if public.world_bag_room(inv, got, public.world_bag_limit(uid), uid) < 1 then raise exception '가방에 자리가 없습니다. 한 칸 비운 뒤 다시 찾아가세요.' using hint = 'bag'; end if;
      inv := jsonb_set(inv, array[got], to_jsonb(coalesce((inv ->> got)::int, 0) + 1));
      update public.world_characters set inventory = inv where owner_id = uid;
    end if;
    update public.world_pets set affinity = least(300, affinity + (ru -> 'kinder' ->> 'affinity')::int) where owner_id = uid and pet_id = k.pet_id;
    if (k.was ->> 'profile')::boolean and not exists (select 1 from public.world_pet_profile f where f.owner_id = uid) then insert into public.world_pet_profile(owner_id, pet_id, set_at) values (uid, k.pet_id, now()); end if;
    if k.was ->> 'room' is not null and (select (public.world_pet_slot_info(uid) ->> 'used')::int < (public.world_pet_slot_info(uid) ->> 'cap')::int) then
      insert into public.world_housing_pets(keeper_id, pet_id, room, set_at) values (uid, k.pet_id, (k.was ->> 'room')::int, now()) on conflict do nothing; end if;
    update public.world_beast_kinder set pet_id = null, at = null, until = null, was = null where owner_id = uid;
    return jsonb_build_object('ok', true, 'pet', k.pet_id, 'item', got, 'item_name', (select item_name from public.world_item_catalog where item_id = got), 'inventory', inv);
  elsif p_act = 'stall_put' then
    if exists (select 1 from public.world_trade_offers o where o.seller_id = uid and o.status = 'open' and o.stall_until > now()) then raise exception '가판은 한 사람에 하나입니다.'; end if;
    it := p_arg ->> 'item';
    if coalesce((select (c2.inventory ->> it)::int from public.world_characters c2 where c2.owner_id = uid), 0) < (p_arg ->> 'qty')::int then
      perform public.world_storage_take(it, (p_arg ->> 'qty')::int - coalesce((select (c2.inventory ->> it)::int from public.world_characters c2 where c2.owner_id = uid), 0));
    end if;
    perform set_config('yh.beast_stall', '1', true);
    res := public.world_trade_offer_create(p_arg ->> 'item', (p_arg ->> 'qty')::int, (p_arg ->> 'price')::bigint);
    perform set_config('yh.beast_stall', '', true);
    oid := (res ->> 'offer_id')::uuid;
    update public.world_trade_offers set stall_until = now() + make_interval(hours => (ru -> 'stall' ->> 'hours')::int),
      expires_at = least(expires_at, now() + make_interval(hours => (ru -> 'stall' ->> 'hours')::int)) where offer_id = oid;
    return res || jsonb_build_object('stall', true);
  elsif p_act = 'stall_buy' then
    oid := nullif(p_arg ->> 'offer', '')::uuid;
    if not exists (select 1 from public.world_trade_offers o where o.offer_id = oid and o.status = 'open' and o.stall_until > now()) then raise exception '이미 거둔 가판입니다.'; end if;
    perform set_config('yh.beast_stall', '1', true);
    res := public.world_trade_offer_buy(oid, coalesce((p_arg ->> 'qty')::int, 1));
    perform set_config('yh.beast_stall', '', true);
    return res || jsonb_build_object('stall', true);
  elsif p_act = 'ride' then
    perform public.world_travel_guard('지름길 타기');
    select * into c from public.world_characters where owner_id = uid for update;
    if c.downed_at is not null or coalesce(c.is_dead, false) then raise exception '전투불능 상태에서는 탈 수 없습니다.'; end if;
    if b.prev_region is null then raise exception '짐승이 아직 한 곳에만 머물렀습니다.'; end if;
    it := (select r.region_id from public.world_map_regions r where r.region_name = c.location);
    got := case it when b.region_id then b.prev_region when b.prev_region then b.region_id
      when public.world_beast_mirror(b.region_id) then public.world_beast_mirror(b.prev_region)
      when public.world_beast_mirror(b.prev_region) then public.world_beast_mirror(b.region_id) end;
    if it is null or got is null then raise exception '짐승이 지금 머무는 곳이나 바로 전에 머문 곳(또는 그 본토 짝 지역)에 서 있어야 합니다.' using hint = 'beast_far'; end if;
    if not public.world_region_open(uid, got) then raise exception '아직 갈 수 없는 지역입니다.'; end if;
    if coalesce((select r.min_level from public.world_map_regions r where r.region_id = got), 1) > c.level then raise exception '레벨이 모자라 그쪽으로 건너갈 수 없습니다.'; end if;
    if public.world_my_fight(uid) is not null then raise exception '싸우는 중에는 탈 수 없습니다.'; end if;
    if exists (select 1 from public.world_active_encounters a where a.owner_id = uid and not a.defeated and not coalesce(a.fled, false)) then raise exception '요괴와 싸우는 중입니다.'; end if;
    if exists (select 1 from public.world_overflow_items o where o.owner_id = uid) then raise exception '짐 보따리를 먼저 정리하세요.'; end if;
    insert into public.world_beast_rides(owner_id, day) values (uid, today) on conflict do nothing;
    if not found then raise exception '지름길은 하루 한 번입니다.' using hint = 'ride_used'; end if;
    update public.world_characters set location = (select region_name from public.world_map_regions where region_id = got), current_exploration_node_id = null, updated_at = now() where owner_id = uid;
    perform public.world_title_award_check(uid, 'beast');
    return jsonb_build_object('ok', true, 'region', got, 'location', (select region_name from public.world_map_regions where region_id = got));
  elsif p_act = 'stall_take' then
    select o.offer_id into oid from public.world_trade_offers o where o.seller_id = uid and o.status = 'open' and o.stall_until > now() limit 1;
    if oid is null then raise exception '펼친 가판이 없습니다.'; end if;
    return public.world_trade_offer_cancel(oid);
  end if;
  raise exception '알 수 없는 행동입니다.';
end $f$;

create or replace function public.world_beast_travel()
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return public.world_beast_act('ride');
end $f$;

do $g$ declare f text; begin
  foreach f in array array['world_beast_view()', 'world_beast_act(text,jsonb)', 'world_beast_travel()'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to authenticated, service_role', f);
  end loop;
  foreach f in array array['world_beast_rules()', 'world_beast_regions()', 'world_beast_next(text,timestamptz,integer)', 'world_beast_move(timestamptz)', 'world_beast_fx(text)', 'world_beast_here(uuid)', 'world_beast_inside(uuid)', 'world_beast_in_round()', 'world_beast_touch(uuid)', 'world_beast_out_trg()', 'world_beast_mirror(text)', 'world_beast_kinder_roll(uuid,text)'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
  end loop;
end $g$;
grant execute on function public.world_beast_rules() to authenticated;
grant execute on function public.world_beast_fx(text) to authenticated;
grant execute on function public.world_beast_in_round() to authenticated;
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_fix('world_influence_tick', array[
  $a$  rel := public.world_care_rel_tick(t1);$a$,
  $a$  rel := public.world_care_rel_tick(t1);
  perform public.world_beast_move(t1);$a$]);

select pg_temp.yh_fix('world_raid_lock_effect', array[
  $a$  if not exists (select 1 from public.world_raid_locks where until > now()) then return 0; end if;$a$,
  $a$  if not exists (select 1 from public.world_raid_locks where until > now()) then return public.world_beast_fx(p_key); end if;$a$,
  $a$  if p_key in ('rare_loot_pct', 'healing_pct') then return v; end if;$a$,
  $a$  if p_key in ('rare_loot_pct', 'healing_pct') then return v + public.world_beast_fx(p_key); end if;$a$,
  $a$  end loop;
  return v;
end$a$,
  $a$  end loop;
  return v + public.world_beast_fx(p_key);
end$a$]);

select pg_temp.yh_fix('world_safe_regen', array[
  $a$  get diagnostics n = row_count;
  return n;$a$,
  $a$  get diagnostics n = row_count;
  n := n + public.world_beast_regen();
  return n;$a$]);

create or replace function public.world_beast_regen()
 returns integer language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_beast_rules() -> 'regen'; rs jsonb := public.world_beast_rules() -> 'rest_seats'; n int;
begin
  with b as (select * from public.world_beast where id = 1),
  s as (select s.owner_id, s.seat, count(*) over (partition by s.seat) - 1 w from public.world_beast_seats s, b
         where s.round = b.round and rs ? s.seat and s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int))
  update public.world_characters c set
      health = least(100, c.health + (ru ->> 'hp')::int + (ru ->> 'per_hp')::int * least(s.w, (ru ->> 'with_max')::int)),
      mental = least(100, c.mental + (ru ->> 'mn')::int + (ru ->> 'per_mn')::int * least(s.w, (ru ->> 'with_max')::int)),
      spiritual_power = least(100, c.spiritual_power + (ru ->> 'sp')::int + (ru ->> 'per_sp')::int * least(s.w, (ru ->> 'with_max')::int))
    from s, b, public.world_map_regions r
   where c.owner_id = s.owner_id and r.region_id = b.region_id and c.location = r.region_name
     and (c.health < 100 or c.mental < 100 or c.spiritual_power < 100) and c.health > 0 and c.downed_at is null and not coalesce(c.is_dead, false)
     and (c.travel_arrives_at is null or c.travel_arrives_at <= now())
     and not exists (select 1 from public.world_expeditions e where e.owner_id = c.owner_id and e.status = 'active');
  get diagnostics n = row_count;
  with so as (select public.world_beast_rules() -> 'soak' r),
  q as (select c.owner_id from public.world_beast_seats s cross join so join public.world_beast b on b.id = 1 and b.round = s.round
          join public.world_characters c on c.owner_id = s.owner_id join public.world_map_regions r on r.region_id = b.region_id and c.location = r.region_name
         where s.inside and s.seat = so.r ->> 'seat' and s.seat_at <= now() - make_interval(mins => (so.r ->> 'min')::int) and s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int)
           and c.health > 0 and c.downed_at is null and not coalesce(c.is_dead, false) and (c.travel_arrives_at is null or c.travel_arrives_at <= now())),
  up as (update public.world_character_statuses t set expires_at = greatest(t.expires_at, now() + make_interval(mins => (so.r ->> 'buff_min')::int))
           from q, so where t.owner_id = q.owner_id and t.status_key = so.r ->> 'status' and t.expires_at > now() returning t.owner_id)
  insert into public.world_character_statuses(owner_id, status_key, potency, source_activity, expires_at)
  select q.owner_id, so.r ->> 'status', 1, 'beast_soak', now() + make_interval(mins => (so.r ->> 'buff_min')::int) from q, so
   where not exists (select 1 from public.world_character_statuses t where t.owner_id = q.owner_id and t.status_key = so.r ->> 'status' and t.expires_at > now())
     and public.world_status_room(q.owner_id, so.r ->> 'status');
  return n;
end $f$;
revoke all on function public.world_beast_regen() from public, anon, authenticated;

select pg_temp.yh_fix('world_rt_can', array[
  $a$  if k = 'gw' then$a$,
  $a$  if k = 'beast' then
    return v = (select b.round::text from public.world_beast b where b.id = 1) and public.world_beast_here(uid);
  end if;
  if k = 'gw' then$a$]);

select pg_temp.yh_fix('world_trade_offer_buy(uuid,integer)', array[
  $a$then 0.10 else 0.05 end)$a$,
  $a$then 0.10 when s.stall_until is not null then (public.world_beast_rules() -> 'stall' ->> case when coalesce(current_setting('yh.beast_stall', true), '') = '1' then 'here_tax' else 'tax' end)::numeric else 0.05 end)$a$,
  $a$insert into public.world_trade_offers(seller_id,item_id,quantity,unit_price,status,created_at,expires_at)
   values(s.seller_id,s.item_id,s.quantity-q,s.unit_price,'open',s.created_at,s.expires_at)$a$,
  $a$insert into public.world_trade_offers(seller_id,item_id,quantity,unit_price,status,created_at,expires_at,stall_until)
   values(s.seller_id,s.item_id,s.quantity-q,s.unit_price,'open',s.created_at,s.expires_at,s.stall_until)$a$]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$  delete from public.world_mount_last where owner_id = p_uid;$a$,
  $a$  delete from public.world_mount_last where owner_id = p_uid;
  delete from public.world_beast_seats where owner_id = p_uid;
  delete from public.world_beast_kinder where owner_id = p_uid;
  delete from public.world_beast_rides where owner_id = p_uid;$a$]);

create or replace function public.world_beast_brief(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare b public.world_beast%rowtype;
begin
  select * into b from public.world_beast where id = 1;
  if b.id is null or not public.world_beast_here(p_uid) then return null; end if;
  return jsonb_build_object('round', b.round, 'leave_at', b.since + make_interval(hours => (public.world_beast_rules() ->> 'stay_h')::int),
    'n', (select count(*) from public.world_beast_seats s where s.round = b.round and s.at > now() - make_interval(mins => (public.world_beast_rules() ->> 'fresh_min')::int)));
end $f$;
revoke all on function public.world_beast_brief(uuid) from public, anon, authenticated;
grant execute on function public.world_beast_brief(uuid) to fn_owner_field;

select pg_temp.yh_fix('world_field_snapshot', array[
  $a$'regular', public.world_regular_brief(uid), $a$,
  $a$'regular', public.world_regular_brief(uid), 'beast', public.world_beast_brief(uid), $a$]);

select pg_temp.yh_fix('world_guard_action_context', array[
  $a$IF k = 'trade' AND (p ? 'unit_price' OR (p ? 'gil' AND NOT (p ? 'trade_id'))) AND (r.region_id IS NULL OR NOT r.is_safe_zone) THEN$a$,
  $a$IF k = 'trade' AND (p ? 'unit_price' OR (p ? 'gil' AND NOT (p ? 'trade_id'))) AND (r.region_id IS NULL OR NOT r.is_safe_zone) AND coalesce(current_setting('yh.beast_stall', true), '') <> '1' AND NOT public.world_beast_inside(new.actor_id) THEN$a$,
  $a$IF k = 'trade' AND p ? 'unit_price' AND public.world_weak_safe(r.region_id) AND NOT public.world_weak_lift(new.actor_id, r.region_id, 'market') THEN$a$,
  $a$IF k = 'trade' AND p ? 'unit_price' AND public.world_weak_safe(r.region_id) AND NOT public.world_weak_lift(new.actor_id, r.region_id, 'market') AND NOT public.world_beast_inside(new.actor_id) THEN$a$]);

select pg_temp.yh_fix('world_storage_check', array[
  $a$if not exists (select 1 from public.world_current_shop(p_uid)) then raise exception '창고는 안전지대에서만 열 수 있습니다.'; end if;
  if public.world_weak_here(p_uid, 'storage') then$a$,
  $a$if not exists (select 1 from public.world_current_shop(p_uid)) and not public.world_beast_inside(p_uid) then raise exception '창고는 안전지대나 큰 짐승 등 위 쉼터에서만 열 수 있습니다.'; end if;
  if public.world_weak_here(p_uid, 'storage') and not public.world_beast_inside(p_uid) then$a$]);

create or replace function public.world_beast_where()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select jsonb_build_object('region', b.region_id, 'mirror', public.world_beast_mirror(b.region_id), 'round', b.round, 'leave_at', b.since + make_interval(hours => (public.world_beast_rules() ->> 'stay_h')::int)) from public.world_beast b where b.id = 1);
end $f$;
revoke all on function public.world_beast_where() from public, anon, authenticated;
grant execute on function public.world_beast_where() to authenticated;

select pg_temp.yh_fix('world_map_me', array[
  $a$'care',care,$a$,
  $a$'care',care,'beast',public.world_beast_where(),$a$]);
select pg_temp.yh_fix('world_map_snapshot', array[
  $a$'current_region_id',current_region);$a$,
  $a$'current_region_id',current_region,'beast',public.world_beast_where());$a$]);


select pg_temp.yh_fix('world_hud_snapshot', array[
  $a$'job_cd', public.world_job_change_until(uid),$a$,
  $a$'job_cd', public.world_job_change_until(uid), 'beast_in', public.world_beast_in_round(),$a$]);
alter table public.world_chat_messages drop constraint world_chat_messages_channel_type_check;
alter table public.world_chat_messages add constraint world_chat_messages_channel_type_check check (channel_type = any (array['global', 'region', 'whisper', 'faction', 'beast']));

select pg_temp.yh_fix('world_chat_send', array[
  $a$ if p_channel not in ('global','region','whisper','faction') then$a$,
  $a$ if p_channel not in ('global','region','whisper','faction','beast') then$a$,
  $a$ elsif p_channel='faction' then$a$,
  $a$ elsif p_channel='beast' then
  if not public.world_beast_inside(uid) then raise exception '쉼터에 들어가야 쉼터에서 말할 수 있습니다.' using hint = 'beast_far'; end if;
  perform public.world_beast_touch(uid);
 elsif p_channel='faction' then$a$,
  $a$if coalesce(c.location,'')='' then raise exception '현재 지역을 확인할 수 없습니다.'; end if;$a$,
  $a$if coalesce(c.location,'')='' then raise exception '현재 지역을 확인할 수 없습니다.'; end if;
  if public.world_beast_inside(uid) then raise exception '쉼터 안에서는 지역 채팅 대신 쉼터 채팅을 씁니다.' using hint = 'beast_in'; end if;$a$,
  $a$values(p_channel,uid,c.character_name,case when p_channel='region' then c.location else null end,$a$,
  $a$values(p_channel,uid,c.character_name,case when p_channel='region' then c.location when p_channel='beast' then 'beast:' || (public.world_beast_where() ->> 'round') else null end,$a$]);

select pg_temp.yh_fix('world_rt_out', array[
  $a$    elsif new.channel_type = 'faction' and new.faction_id is not null then perform realtime.send(j, 'msg', 'chat:faction:' || new.faction_id, true);$a$,
  $a$    elsif new.channel_type = 'faction' and new.faction_id is not null then perform realtime.send(j, 'msg', 'chat:faction:' || new.faction_id, true);
    elsif new.channel_type = 'beast' and new.region is not null then perform realtime.send(jsonb_build_object('k', 'chat', 'm', jsonb_build_object('id', new.id, 'who', new.sender_id, 'name', new.sender_name, 'color', new.sender_color, 'content', new.content, 'at', new.created_at)), 'act', new.region, true);$a$]);

create or replace function public.world_beast_chat()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); rnd int := (select b.round from public.world_beast b where b.id = 1);
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if rnd is null or not public.world_beast_inside(uid) then return '[]'::jsonb; end if;
  return (select coalesce(jsonb_agg(x order by x ->> 'at'), '[]'::jsonb) from (
    select jsonb_build_object('id', m.id, 'who', m.sender_id, 'name', m.sender_name, 'color', m.sender_color, 'content', m.content, 'at', m.created_at) x
    from public.world_chat_messages m
    where m.channel_type = 'beast' and m.region = 'beast:' || rnd
      and not exists (select 1 from public.world_blocks bl where (bl.owner_id = uid and bl.blocked_id = m.sender_id) or (bl.owner_id = m.sender_id and bl.blocked_id = uid))
    order by m.created_at desc limit 50) q);
end $f$;
revoke all on function public.world_beast_chat() from public, anon, authenticated;
grant execute on function public.world_beast_chat() to authenticated;
create or replace function public.world_beast_rule_count(p_owner uuid, p_rule jsonb)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return case p_rule ->> 'beast'
    when 'seat' then (select count(*) from public.world_beast_seats s where s.owner_id = p_owner)
    when 'fed' then (select count(*) from public.world_beast_feeds f where f.owner_id = p_owner)
    when 'emotes' then coalesce((select s.emotes from public.world_beast_seats s where s.owner_id = p_owner), 0)
    when 'ride' then (select count(*) from public.world_beast_rides r where r.owner_id = p_owner)
    else 0 end;
end $f$;
revoke all on function public.world_beast_rule_count(uuid, jsonb) from public, anon, authenticated;

select pg_temp.yh_fix('world_title_rule_ok', array[
  $a$ELSIF p_rule ? 'mentor' THEN RETURN public.world_mentor_rule_count(p_owner, p_rule) >= n;$a$,
  $a$ELSIF p_rule ? 'mentor' THEN RETURN public.world_mentor_rule_count(p_owner, p_rule) >= n;
  ELSIF p_rule ? 'beast' THEN RETURN public.world_beast_rule_count(p_owner, p_rule) >= n;$a$]);
select pg_temp.yh_fix('world_title_rule_progress', array[
  $a$elsif p_rule ? 'mentor' then v := public.world_mentor_rule_count(p_owner, p_rule);$a$,
  $a$elsif p_rule ? 'mentor' then v := public.world_mentor_rule_count(p_owner, p_rule); elsif p_rule ? 'beast' then v := public.world_beast_rule_count(p_owner, p_rule);$a$]);
select pg_temp.yh_fix('world_title_award_check', array[
  $a$    IF r ? 'mentor' AND p_event_type IS NOT NULL AND p_event_type <> 'mentor' THEN CONTINUE; END IF;$a$,
  $a$    IF r ? 'mentor' AND p_event_type IS NOT NULL AND p_event_type <> 'mentor' THEN CONTINUE; END IF;
    IF r ? 'beast' AND p_event_type IS NOT NULL AND p_event_type <> 'beast' THEN CONTINUE; END IF;$a$]);

insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired) values
 ('bs_first', '첫 오름', 'route', '흐르는 등 위에 처음 발을 디뎠다.', '큰 짐승의 등 위 쉼터에서 자리를 고른다', '{}', true, false, '{"beast":"seat","n":1}', 4001, '큰 짐승', 1, false),
 ('bs_feed30', '짐승지기', 'leaf', '서른 날, 짐승은 그 손을 알아본다.', '서로 다른 날 짐승에게 먹이를 30번 준다', '{}', true, false, '{"beast":"fed","n":30}', 4002, '큰 짐승', 3, false),
 ('bs_emote100', '등 위의 너스레', 'users', '쉼터에서 나눈 몸짓이 백 번을 넘었다.', '쉼터에서 감정 표현을 100번 한다', '{}', true, false, '{"beast":"emotes","n":100}', 4003, '큰 짐승', 2, false),
 ('bs_ride', '지름길 손님', 'map', '짐승이 먼 길을 한달음에 데려다주었다.', '짐승의 지름길을 탄다', '{}', true, false, '{"beast":"ride","n":1}', 4004, '큰 짐승', 3, false)
on conflict (title_key) do nothing;
do $c$
begin
  if exists (select 1 from public.world_item_catalog where item_name in ('짐승 털 깔개', '모닥불 화로') and item_id not in ('hf_y_beast_rug', 'hf_y_beast_brazier')) then
    raise exception '물품 이름 겹침: 큰 짐승 마당 가구'; end if;
end $c$;
insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select x.item_id, x.item_name, 'furniture', 3, x.description, false, '{}'::jsonb, 1, x.equipment_traits, false, 0, 1, 0, false
  from jsonb_to_recordset($J$[
    {"item_id": "hf_y_beast_rug", "item_name": "짐승 털 깔개", "description": "마당 가구 · 큰 짐승. 큰 짐승 돌봄이 둘째 단계에 오른 날까지 짐승을 돌본 조사원에게 한 번 주어집니다. 별채 마당에만 놓을 수 있습니다.", "equipment_traits": {"hk": "y_beast_rug", "kind": "rug", "w": 2, "d": 2, "top": 0, "cat": "마당", "grade": 3, "yard": "only"}},
    {"item_id": "hf_y_beast_brazier", "item_name": "모닥불 화로", "description": "마당 가구 · 큰 짐승. 큰 짐승 돌봄이 넷째 단계에 오른 날까지 짐승을 돌본 조사원에게 한 번 주어집니다. 별채 마당에만 놓을 수 있습니다.", "equipment_traits": {"hk": "y_beast_brazier", "kind": "floor", "w": 1, "d": 1, "top": 0, "cat": "마당", "grade": 3, "yard": "only"}}
  ]$J$::jsonb) as x(item_id text, item_name text, description text, equipment_traits jsonb)
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, equipment_traits = excluded.equipment_traits, tradeable = false, reference_price = 0;
insert into public.world_furniture_sources(source, item_id, chance)
select x.s, x.i, 1 from (values ('beast:2', 'hf_y_beast_rug'), ('beast:4', 'hf_y_beast_brazier')) x(s, i)
 where not exists (select 1 from public.world_furniture_sources f where f.source = x.s and f.item_id = x.i);

create or replace function public.world_beast_care_gift()
 returns int language plpgsql security definer set search_path to ''
as $function$
declare st jsonb := public.world_beast_rules() -> 'stages'; n int; r record; p_total int := (select count(*) from public.world_beast_feeds);
begin
  foreach n in array array[2, 4] loop
    if p_total >= (st ->> n)::int then
      perform pg_advisory_xact_lock(hashtext('beast_care_gift'), n);
      continue when exists (select 1 from public.world_housing_rewards h where h.source = 'beast:' || n);
      for r in select distinct f.owner_id from public.world_beast_feeds f loop
        perform public.world_housing_grant_once(r.owner_id, 'beast:' || n, '큰 짐승 돌봄 ' || n || '단계 기념');
      end loop;
    end if;
  end loop;
  return p_total;
end $function$;
revoke all on function public.world_beast_care_gift() from public, anon, authenticated;
do $g$ declare r record; begin
  for r in with f as (select p.proname, o.rolname owner, p.prosrc from pg_proc p join pg_roles o on o.oid = p.proowner where p.prosecdef and p.pronamespace = 'public'::regnamespace and p.prosrc like '%world_beast%'),
    c as (select distinct f.owner, m[1] callee from f, regexp_matches(f.prosrc, 'public\.(world_beast_[a-z_]+)\(', 'g') m)
    select c.owner, q.oid::regprocedure fn from c join pg_proc q on q.proname = c.callee and q.pronamespace = 'public'::regnamespace
    where c.owner <> 'postgres' and not has_function_privilege(c.owner, q.oid, 'execute')
  loop execute format('grant execute on function %s to %I', r.fn, r.owner); end loop;
end $g$;

select public.world_beast_move(now());

select set_config('yh.unit', 'yard', true);
lock table public.world_characters in access exclusive mode;
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

alter table public.world_housing drop constraint if exists world_housing_pet_room_check;
alter table public.world_housing add constraint world_housing_pet_room_check check (pet_room between 0 and 4);
alter table public.world_housing drop constraint if exists world_housing_look_room_check;
alter table public.world_housing add constraint world_housing_look_room_check check (look_room between 0 and 4);
create or replace function public.world_housing_room_rules()
 returns jsonb language plpgsql immutable set search_path to ''
as $function$
begin
  return $J${"names":["안채","옆방","2층","마당","2층 둘째 방"],"cap":{"6":15,"7":20,"8":26,"9":32},"store":{"base":100,"per_size":20,"per_room":40},"stair":"numaru_stair","rooms":[{"steps":{"7":{"gil":2500,"level":15,"items":{"lumber":10}},"8":{"gil":6000,"level":20,"items":{"reinforced_lumber":4,"lacquer":6}},"9":{"gil":15000,"level":25,"items":{"reinforced_lumber":6,"spirit_bark":4,"jade_shard":2}}}},{"after":{"room":0,"size":9},"steps":{"6":{"gil":18000,"level":28,"items":{"reinforced_lumber":16,"spirit_bark":12,"lacquer":20}},"7":{"gil":21000,"level":28,"items":{"reinforced_lumber":20,"spirit_bark":16,"jade_shard":6}},"8":{"gil":24000,"level":28,"items":{"steel_ingot":12,"moonless_silk":8,"jade_shard":8}},"9":{"gil":28000,"level":28,"items":{"gwiheo_iron":12,"moonless_silk":12,"mz_wood":4}}}},{"after":{"room":1},"stair":true,"steps":{"6":{"gil":32000,"level":32,"items":{"reinforced_lumber":24,"gwiheo_iron":12,"lacquer":30}},"7":{"gil":36000,"level":32,"items":{"gwiheo_iron":16,"yoin_blood":8,"moonless_silk":12}},"8":{"gil":40000,"level":32,"items":{"gwiheo_pearl":6,"yoin_blood":12,"mz_stone":4}},"9":{"gil":45000,"level":32,"items":{"gwiheo_pearl":10,"mz_wood":6,"mz_stone":6,"mz_herb":6}}}},{"after":{"room":0,"size":9},"yard":true,"sizes":[8,10,12],"cap":{"8":24,"10":32,"12":40},"steps":{"8":{"gil":12000,"level":50,"items":{"lumber":20,"volcanic_glass":10,"lacquer":10}},"10":{"gil":80000,"level":50,"items":{"reinforced_lumber":20,"bamboo_shoot_husk":30,"dawn_scale":20,"kelp_scale_shell":40,"coconut_fiber":30,"flow_essence":30}},"12":{"gil":150000,"level":50,"items":{"flow_essence":60,"pooled_light_shard":60,"cold_ember_filings":40,"volcanic_glass":40,"inkrain_bark":40,"yak_wool":40}}}},{"after":{"room":2},"stair":true,"steps":{"6":{"gil":60000,"level":50,"items":{"lacquer":40,"gwiheo_iron":20,"coconut_fiber":20,"lotus_seed":20,"flow_essence":10}},"7":{"gil":75000,"level":50,"items":{"inkrain_bark":30,"bamboo_shoot_husk":30,"yak_wool":40,"flow_essence":20}},"8":{"gil":90000,"level":50,"items":{"volcanic_glass":30,"pooled_light_shard":50,"gwiheo_pearl":10,"flow_essence":30}},"9":{"gil":120000,"level":50,"items":{"flow_essence":70,"gwiheo_pearl":20,"cold_ember_filings":50,"dawn_scale":40,"pooled_light_shard":60}}}}],"yard":{"room":3,"territory":"capital","fence":"yd_stone","ground":"yd_grass","first_view":true}}$J$::jsonb;
end $function$;
select pg_temp.yh_fix('world_housing_room_ok', array[
  $a$if p_room is null or p_room not between 0 and 2 then return '알 수 없는 방입니다.'; end if;$a$,
  $a$if p_room is null or p_room not between 0 and 4 then return '알 수 없는 방입니다.'; end if;$a$]);
select pg_temp.yh_fix('world_housing_room_next', array[
  $a$if p_room is null or p_room not between 0 and 2 then return null; end if;$a$,
  $a$if p_room is null or p_room not between 0 and 4 then return null; end if;$a$,
  $a$    return (r -> 'steps' -> '6') || jsonb_build_object('size', 6, 'open', true, 'why', why);$a$,
  $a$    return (r -> 'steps' -> coalesce(r -> 'sizes' ->> 0, '6')) || jsonb_build_object('size', coalesce((r -> 'sizes' ->> 0)::int, 6), 'open', true, 'why', why);$a$,
  $a$  if sz >= 9 then return null; end if;
  nx := r -> 'steps' -> (sz + 1)::text;
  return nx || jsonb_build_object('size', sz + 1, 'open', false);$a$,
  $a$  asz := case when r ? 'sizes' then (select min(v::int) from jsonb_array_elements_text(r -> 'sizes') v where v::int > sz) when sz < 9 then sz + 1 end;
  if asz is null then return null; end if;
  nx := r -> 'steps' -> asz::text;
  return nx || jsonb_build_object('size', asz, 'open', false);$a$]);
select pg_temp.yh_fix('world_housing_room_cap', array[
  $a$  return public.world_housing_cap((select (h.rooms -> p_room::text ->> 'size')::int from public.world_housing h where h.owner_id = p_home)) * public.world_housing_kind_mul(p_home);$a$,
  $a$  return coalesce((public.world_housing_room_rules() -> 'rooms' -> p_room -> 'cap' ->> (select h.rooms -> p_room::text ->> 'size' from public.world_housing h where h.owner_id = p_home))::int,
    public.world_housing_cap((select (h.rooms -> p_room::text ->> 'size')::int from public.world_housing h where h.owner_id = p_home))) * public.world_housing_kind_mul(p_home);$a$]);
select pg_temp.yh_fix('world_housing_room_view', array[
  $a$return jsonb_build_object('room', p_room, 'name', ru -> 'names' ->> p_room, 'open', o, 'size', sz,$a$,
  $a$return jsonb_build_object('room', p_room, 'name', ru -> 'names' ->> p_room, 'open', o, 'size', sz, 'yard', coalesce((ru -> 'rooms' -> p_room ->> 'yard')::boolean, false),$a$]);
select pg_temp.yh_fix('world_housing_expand', array[
  $a$  if rm not between 0 and 2 then raise exception '알 수 없는 방입니다.'; end if;$a$,
  $a$  if rm not between 0 and 4 then raise exception '알 수 없는 방입니다.'; end if;$a$,
  $a$public.world_josa(nm, '은', '는') || ' 9×9가 가장 넓습니다.'$a$,
  $a$public.world_josa(nm, '은', '는') || ' 더 넓힐 수 없습니다.'$a$,
  $a$  if opening and coalesce((ru -> 'rooms' -> rm ->> 'stair')::boolean, false) then$a$,
  $a$  if opening and coalesce((ru -> 'rooms' -> rm ->> 'stair')::boolean, false) and rm = 2 then$a$,
  $a$case when coalesce((ru -> 'rooms' -> rm ->> 'stair')::boolean, false) then ' 곳간에 든$a$,
  $a$case when coalesce((ru -> 'rooms' -> rm ->> 'stair')::boolean, false) and rm = 2 then ' 곳간에 든$a$,
  $a$'별채를 ' || sz || '×' || sz || '로 넓$a$,
  $a$'별채를 ' || sz || '×' || sz || '(으)로 넓$a$,
  $a$'을', '를') || ' ' || sz || '×' || sz || '로 넓$a$,
  $a$'을', '를') || ' ' || sz || '×' || sz || '(으)로 넓$a$]);
select pg_temp.yh_fix('world_housing_save', array[
  $a$(p_state ->> 'room')::numeric not in (0, 1, 2)$a$,
  $a$(p_state ->> 'room')::numeric not in (0, 1, 2, 3, 4)$a$,
  $a$  why := public.world_housing_room_ok(own, rm);$a$,
  $a$  why := public.world_housing_room_ok(own, rm);
  if coalesce((public.world_housing_room_rules() -> 'rooms' -> rm ->> 'yard')::boolean, false) and jsonb_array_length(v_wall) > 0 then raise exception '마당에는 벽에 거는 장식을 둘 수 없습니다.' using hint = 'yard_wall'; end if;$a$,
  $a$sz, cap, 'house', public.world_housing_kind_mul(own), rm)$a$,
  $a$sz, cap, case when coalesce((public.world_housing_room_rules() -> 'rooms' -> rm ->> 'yard')::boolean, false) then 'yard' else 'house' end, public.world_housing_kind_mul(own), rm)$a$]);
select pg_temp.yh_fix('world_housing_unshare', array[
  $a$foreach rm in array array[1, 2, 0] loop$a$,
  $a$foreach rm in array array[3, 1, 2, 4, 0] loop$a$]);
select pg_temp.yh_fix('world_housing_snapshot', array[
  $a$from generate_series(0, 2) i)$a$,
  $a$from generate_series(0, 4) i)$a$,
  $a$    'merge', case when role = 'owner' then public.world_housing_merge_info(uid) end,$a$,
  $a$    'first_room', case when role is null and h.rooms ? '3' and public.world_housing_room_ok(own, 3) is null then 3 else 0 end,
    'yard_env', jsonb_build_object('phase', public.world_time_phase(now()), 'weather', public.world_weather_key(public.world_housing_room_rules() -> 'yard' ->> 'territory', now())),
    'merge', case when role = 'owner' then public.world_housing_merge_info(uid) end,$a$]);

create or replace function public.world_furn_place_check(p_id text, p_traits jsonb, p_place text)
 returns void language plpgsql stable security definer set search_path to ''
as $function$
begin
  if p_place = 'cabin' and not coalesce((p_traits ->> 'cabin')::boolean, false) then
    raise exception '「%」은(는) 배 객실에 놓을 수 없습니다.', (select item_name from public.world_item_catalog where item_id = p_id) using hint = 'not_cabin';
  end if;
  if p_place <> 'cabin' and coalesce((p_traits ->> 'ship_only')::boolean, false) then
    raise exception '「%」은(는) 배 객실에만 놓을 수 있습니다.', (select item_name from public.world_item_catalog where item_id = p_id) using hint = 'ship_only';
  end if;
  if p_place = 'yard' and not p_traits ? 'yard' then
    raise exception '「%」은(는) 마당에 놓을 수 없습니다.', (select item_name from public.world_item_catalog where item_id = p_id) using hint = 'not_yard';
  end if;
  if p_place <> 'yard' and p_traits ->> 'yard' = 'only' then
    raise exception '「%」은(는) 마당에만 놓을 수 있습니다.', (select item_name from public.world_item_catalog where item_id = p_id) using hint = 'yard_only';
  end if;
end $function$;

create or replace function public.world_cabin_fit(p_t jsonb)
 returns boolean language sql immutable set search_path to '' as $f$
  select case
    when p_t is null then false
    when coalesce((p_t ->> 'ship_only')::boolean, false) then true
    when p_t ->> 'yard' = 'only' then false
    when p_t ->> 'cat' = any (array(select jsonb_array_elements_text(public.world_cabin_rules() -> 'fit' -> 'no_cat'))) then false
    when p_t ->> 'kind' in ('floor', 'rug', 'surface') then coalesce((p_t ->> 'w')::int, 1) * coalesce((p_t ->> 'd')::int, 1) <= (public.world_cabin_rules() -> 'fit' ->> 'floor_cells')::int
    when p_t ->> 'kind' = 'wall' then coalesce((p_t ->> 'ww')::numeric, 1) <= (public.world_cabin_rules() -> 'fit' ->> 'wall_w')::numeric
      and coalesce((p_t ->> 'wh')::numeric, 0) <= (public.world_cabin_rules() -> 'fit' ->> 'wall_h')::numeric
      and not (coalesce(p_t ->> 'wall', 'deco') = any (array(select jsonb_array_elements_text(public.world_cabin_rules() -> 'fit' -> 'no_wall'))))
    when p_t ->> 'kind' in ('paper', 'ground') then true
    else false end
$f$;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, minimum_level, equipment_traits, tradeable, reference_price, stack_size, required_stats, rarity, acquisition_difficulty, drop_rate_modifier)
select x.item_id, x.item_name, x.category, x.tier, x.description, x.stackable, x.minimum_level, x.equipment_traits, x.tradeable, x.reference_price, x.stack_size, '{}'::jsonb, case x.tier when 1 then 'common' when 2 then 'uncommon' when 3 then 'rare' else 'epic' end, least(5, x.tier), 1
  from jsonb_to_recordset($J$[{"item_id":"hf_y_log_stool","item_name":"통나무 걸상","category":"furniture","tier":1,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":1,"equipment_traits":{"hk":"y_log_stool","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_pyeongsang","item_name":"들마루 평상","category":"furniture","tier":1,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":12,"equipment_traits":{"hk":"y_pyeongsang","kind":"floor","w":2,"d":2,"top":0.38,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_toetdol","item_name":"툇돌 걸터앉기","category":"furniture","tier":1,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":6,"equipment_traits":{"hk":"y_toetdol","kind":"floor","w":2,"d":1,"top":0.36,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_stone_table","item_name":"돌 탁자와 돌 걸상","category":"furniture","tier":2,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":28,"equipment_traits":{"hk":"y_stone_table","kind":"floor","w":2,"d":2,"top":0.62,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_swing","item_name":"끈 그네","category":"furniture","tier":2,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":24,"equipment_traits":{"hk":"y_swing","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only","pet":"toy"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_hammock","item_name":"나무 사이 그물 침상","category":"furniture","tier":3,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":36,"equipment_traits":{"hk":"y_hammock","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":3,"yard":"only","pet":"bed"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_rocker","item_name":"흔들 걸상","category":"furniture","tier":3,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":44,"equipment_traits":{"hk":"y_rocker","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_awning_deck","item_name":"차양 친 들마루","category":"furniture","tier":3,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":32,"equipment_traits":{"hk":"y_awning_deck","kind":"floor","w":2,"d":2,"top":0.38,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_wondumak","item_name":"원두막","category":"furniture","tier":3,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"y_wondumak","kind":"floor","w":3,"d":3,"top":1.18,"cat":"마당","grade":3,"yard":"only","pet":"perch"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_bal_shade","item_name":"대발 드리운 그늘막","category":"furniture","tier":4,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":47,"equipment_traits":{"hk":"y_bal_shade","kind":"floor","w":2,"d":2,"top":0.3,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_pavilion","item_name":"단청 정자","category":"furniture","tier":4,"description":"마당 가구 · 앉고 쉬는 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":50,"equipment_traits":{"hk":"y_pavilion","kind":"floor","w":3,"d":3,"top":0.5,"cat":"마당","grade":4,"yard":"only","pet":"perch"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_bonfire","item_name":"화톳불","category":"furniture","tier":1,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":4,"equipment_traits":{"hk":"y_bonfire","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_torch_post","item_name":"횃불 기둥","category":"furniture","tier":1,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":10,"equipment_traits":{"hk":"y_torch_post","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_stonelamp","item_name":"마당 석등","category":"furniture","tier":2,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":16,"equipment_traits":{"hk":"y_stonelamp","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_pole_lantern","item_name":"장대 초롱","category":"furniture","tier":2,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":22,"equipment_traits":{"hk":"y_pole_lantern","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_lotus_string","item_name":"마당 연등 줄","category":"furniture","tier":3,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":34,"equipment_traits":{"hk":"y_lotus_string","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_firefly_jar","item_name":"반딧불 유리병","category":"furniture","tier":3,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":42,"equipment_traits":{"hk":"y_firefly_jar","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_out_stove","item_name":"바깥 아궁이","category":"furniture","tier":4,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":48,"equipment_traits":{"hk":"y_out_stove","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_obsidian_brazier","item_name":"화산 유리 화로","category":"furniture","tier":4,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":50,"equipment_traits":{"hk":"y_obsidian_brazier","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_pool_lamp","item_name":"물빛 고임등","category":"furniture","tier":4,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":50,"equipment_traits":{"hk":"y_pool_lamp","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_salt_lamp","item_name":"소금 눈등","category":"furniture","tier":4,"description":"마당 가구 · 불과 빛. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":50,"equipment_traits":{"hk":"y_salt_lamp","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_stepstone","item_name":"디딤돌","category":"furniture","tier":1,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":2,"equipment_traits":{"hk":"y_stepstone","kind":"rug","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_gravel","item_name":"자갈 깐 길","category":"furniture","tier":1,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":6,"equipment_traits":{"hk":"y_gravel","kind":"rug","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_dolhwak","item_name":"돌확 물받이","category":"furniture","tier":1,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"y_dolhwak","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_well","item_name":"두레박 우물","category":"furniture","tier":2,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":18,"equipment_traits":{"hk":"y_well","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_pond","item_name":"마당 작은 못","category":"furniture","tier":2,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":26,"equipment_traits":{"hk":"y_pond","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_shishi","item_name":"대통 물받이","category":"furniture","tier":2,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":30,"equipment_traits":{"hk":"y_shishi","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_rainbow_bridge","item_name":"무지개 돌다리","category":"furniture","tier":3,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":38,"equipment_traits":{"hk":"y_rainbow_bridge","kind":"rug","w":3,"d":1,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_rock_garden","item_name":"괴석 뜰","category":"furniture","tier":4,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":46,"equipment_traits":{"hk":"y_rock_garden","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_spring_box","item_name":"샘물 돌함","category":"furniture","tier":4,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":50,"equipment_traits":{"hk":"y_spring_box","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_waterwheel","item_name":"연밥 둑 물레방아","category":"furniture","tier":4,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":49,"equipment_traits":{"hk":"y_waterwheel","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_neol_basin","item_name":"너울 수반","category":"furniture","tier":4,"description":"마당 가구 · 물과 돌. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":50,"equipment_traits":{"hk":"y_neol_basin","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_flower_shelf","item_name":"꽃 선반","category":"furniture","tier":1,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":3,"equipment_traits":{"hk":"y_flower_shelf","kind":"floor","w":2,"d":1,"top":0.62,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_sunflower","item_name":"해바라기 두둑","category":"furniture","tier":1,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":12,"equipment_traits":{"hk":"y_sunflower","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_flowerbed","item_name":"꽃밭 두둑","category":"furniture","tier":1,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":14,"equipment_traits":{"hk":"y_flowerbed","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_bamboo","item_name":"대숲 한 무더기","category":"furniture","tier":2,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":16,"equipment_traits":{"hk":"y_bamboo","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_lotus_jar","item_name":"연꽃 큰 독","category":"furniture","tier":2,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":24,"equipment_traits":{"hk":"y_lotus_jar","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_pine","item_name":"늙은 소나무","category":"furniture","tier":2,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":28,"equipment_traits":{"hk":"y_pine","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_mum_row","item_name":"국화 화분 줄","category":"furniture","tier":2,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":30,"equipment_traits":{"hk":"y_mum_row","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_plum","item_name":"매화나무","category":"furniture","tier":3,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":35,"equipment_traits":{"hk":"y_plum","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_persimmon","item_name":"감나무","category":"furniture","tier":3,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":38,"equipment_traits":{"hk":"y_persimmon","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_wisteria","item_name":"등나무 시렁","category":"furniture","tier":3,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"y_wisteria","kind":"floor","w":3,"d":2,"top":1.5,"cat":"마당","grade":3,"yard":"only","pet":"perch"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_cherry","item_name":"왕벚나무","category":"furniture","tier":3,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":44,"equipment_traits":{"hk":"y_cherry","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_spice_bed","item_name":"붉은 향신 꽃밭","category":"furniture","tier":4,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":47,"equipment_traits":{"hk":"y_spice_bed","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_palm","item_name":"야자 그늘 나무","category":"furniture","tier":4,"description":"마당 가구 · 나무와 꽃. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":50,"equipment_traits":{"hk":"y_palm","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_woodpile","item_name":"장작더미","category":"furniture","tier":1,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":5,"equipment_traits":{"hk":"y_woodpile","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_mat","item_name":"곡식 말리는 멍석","category":"furniture","tier":1,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"y_mat","kind":"rug","w":2,"d":2,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_mailbox","item_name":"마당 서신함","category":"furniture","tier":1,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":10,"equipment_traits":{"hk":"y_mailbox","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_millstone","item_name":"맷돌","category":"furniture","tier":1,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":14,"equipment_traits":{"hk":"y_millstone","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_sotdae","item_name":"솟대","category":"furniture","tier":2,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":18,"equipment_traits":{"hk":"y_sotdae","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_iron_pot","item_name":"바깥 무쇠솥","category":"furniture","tier":2,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":20,"equipment_traits":{"hk":"y_iron_pot","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_jars","item_name":"큰 장독대","category":"furniture","tier":2,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":22,"equipment_traits":{"hk":"y_jars","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_pepper_rack","item_name":"고추 말리는 평상","category":"furniture","tier":2,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":26,"equipment_traits":{"hk":"y_pepper_rack","kind":"floor","w":2,"d":1,"top":0.34,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_bamboo_spout","item_name":"대나무 물대롱","category":"furniture","tier":3,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":32,"equipment_traits":{"hk":"y_bamboo_spout","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_jangseung","item_name":"풍류 장승 한 쌍","category":"furniture","tier":3,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":34,"equipment_traits":{"hk":"y_jangseung","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_handcart","item_name":"짐 싣는 손수레","category":"furniture","tier":3,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":36,"equipment_traits":{"hk":"y_handcart","kind":"floor","w":2,"d":1,"top":0.42,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_log_shed","item_name":"먹비 껍질 장작 헛간","category":"furniture","tier":4,"description":"마당 가구 · 살림과 풍속. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":48,"equipment_traits":{"hk":"y_log_shed","kind":"floor","w":2,"d":1,"top":1.2,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_kite_pole","item_name":"바람자루 장대","category":"furniture","tier":2,"description":"마당 가구 · 바람·하늘·별. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":26,"equipment_traits":{"hk":"y_kite_pole","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_windbell","item_name":"바람 방울 기둥","category":"furniture","tier":3,"description":"마당 가구 · 바람·하늘·별. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":38,"equipment_traits":{"hk":"y_windbell","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":3,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_sundial","item_name":"앙부 해시계","category":"furniture","tier":4,"description":"마당 가구 · 바람·하늘·별. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":46,"equipment_traits":{"hk":"y_sundial","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_armillary","item_name":"별바라기 혼천대","category":"furniture","tier":4,"description":"마당 가구 · 바람·하늘·별. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":48,"equipment_traits":{"hk":"y_armillary","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_vane","item_name":"첫볕 풍향계","category":"furniture","tier":4,"description":"마당 가구 · 바람·하늘·별. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":50,"equipment_traits":{"hk":"y_vane","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":4,"yard":"only"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_doghouse","item_name":"짚 지붕 개집","category":"furniture","tier":1,"description":"마당 가구 · 동무를 위한 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":10,"equipment_traits":{"hk":"y_doghouse","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":1,"yard":"only","pet":"bed"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_straw_nest","item_name":"짚더미 숨숨집","category":"furniture","tier":1,"description":"마당 가구 · 동무를 위한 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"y_straw_nest","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":1,"yard":"only","pet":"bed"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_bird_pole","item_name":"장대 새집","category":"furniture","tier":2,"description":"마당 가구 · 동무를 위한 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":16,"equipment_traits":{"hk":"y_bird_pole","kind":"floor","w":1,"d":1,"top":1.86,"cat":"마당","grade":2,"yard":"only","pet":"perch"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_play_tub","item_name":"물놀이 함지","category":"furniture","tier":2,"description":"마당 가구 · 동무를 위한 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":30,"equipment_traits":{"hk":"y_play_tub","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":2,"yard":"only","pet":"toy"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_y_yak_bed","item_name":"털소 털 쉼자리","category":"furniture","tier":4,"description":"마당 가구 · 동무를 위한 것. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":50,"equipment_traits":{"hk":"y_yak_bed","kind":"floor","w":1,"d":1,"top":0,"cat":"마당","grade":4,"yard":"only","pet":"bed"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hp_yd_stone","item_name":"기와 얹은 돌담","category":"furniture","tier":2,"description":"마당 담장. 별채 마당의 둘레에 씁니다. 시간대와 날씨에 따라 빛깔이 물듭니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"yd_stone","kind":"paper","cat":"담장","grade":2,"yard":"only","scene":"stone"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hp_yd_brush","item_name":"싸리 울타리","category":"furniture","tier":2,"description":"마당 담장. 별채 마당의 둘레에 씁니다. 시간대와 날씨에 따라 빛깔이 물듭니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"yd_brush","kind":"paper","cat":"담장","grade":2,"yard":"only","scene":"brush"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hp_yd_earth","item_name":"기와 얹은 흙담","category":"furniture","tier":2,"description":"마당 담장. 별채 마당의 둘레에 씁니다. 시간대와 날씨에 따라 빛깔이 물듭니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"yd_earth","kind":"paper","cat":"담장","grade":2,"yard":"only","scene":"earth"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hp_yd_bamboo","item_name":"대나무 울","category":"furniture","tier":2,"description":"마당 담장. 별채 마당의 둘레에 씁니다. 시간대와 날씨에 따라 빛깔이 물듭니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"yd_bamboo","kind":"paper","cat":"담장","grade":2,"yard":"only","scene":"bamboo"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hg_yd_grass","item_name":"잔디 마당","category":"furniture","tier":2,"description":"마당 땅. 별채 마당의 바닥에 씁니다. 시간대와 날씨에 따라 빛깔이 물듭니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"yd_grass","kind":"ground","cat":"마당 땅","grade":2,"yard":"only","scene":"grass"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hg_yd_dirt","item_name":"다진 흙 마당","category":"furniture","tier":2,"description":"마당 땅. 별채 마당의 바닥에 씁니다. 시간대와 날씨에 따라 빛깔이 물듭니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"yd_dirt","kind":"ground","cat":"마당 땅","grade":2,"yard":"only","scene":"dirt"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hg_yd_gravel","item_name":"자갈 마당","category":"furniture","tier":2,"description":"마당 땅. 별채 마당의 바닥에 씁니다. 시간대와 날씨에 따라 빛깔이 물듭니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"yd_gravel","kind":"ground","cat":"마당 땅","grade":2,"yard":"only","scene":"gravel"},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hg_yd_flag","item_name":"박석 마당","category":"furniture","tier":2,"description":"마당 땅. 별채 마당의 바닥에 씁니다. 시간대와 날씨에 따라 빛깔이 물듭니다.","stackable":false,"minimum_level":40,"equipment_traits":{"hk":"yd_flag","kind":"ground","cat":"마당 땅","grade":2,"yard":"only","scene":"flag"},"tradeable":true,"reference_price":0,"stack_size":1}]$J$::jsonb) as x(item_id text, item_name text, category text, tier int, description text, stackable boolean, minimum_level int, equipment_traits jsonb, tradeable boolean, reference_price bigint, stack_size int)
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, minimum_level = excluded.minimum_level,
  equipment_traits = excluded.equipment_traits, tradeable = excluded.tradeable;
insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_location, description, minimum_level, recipe_difficulty, craft_field, required_tool_tier, quality_bonus, required_skill, required_skill_rank)
select x.recipe_id, x.recipe_name, x.output_item, x.output_qty, x.ingredients, x.required_location, x.description, x.minimum_level, x.recipe_difficulty, x.craft_field, 1, 0, null, 1
  from jsonb_to_recordset($J$[{"recipe_id":"r_hf_y_log_stool","recipe_name":"통나무 걸상 만들기","output_item":"hf_y_log_stool","output_qty":1,"ingredients":{"wood":3},"required_location":"백등 야시장","description":"별채 마당에 놓을 통나무 걸상을(를) 만든다.","minimum_level":1,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_pyeongsang","recipe_name":"들마루 평상 만들기","output_item":"hf_y_pyeongsang","output_qty":1,"ingredients":{"lumber":4,"river_reed":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 들마루 평상을(를) 만든다.","minimum_level":12,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_toetdol","recipe_name":"툇돌 걸터앉기 만들기","output_item":"hf_y_toetdol","output_qty":1,"ingredients":{"ore":3,"inkstone":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 툇돌 걸터앉기을(를) 만든다.","minimum_level":6,"recipe_difficulty":1,"craft_field":"smithing"},{"recipe_id":"r_hf_y_stone_table","recipe_name":"돌 탁자와 돌 걸상 만들기","output_item":"hf_y_stone_table","output_qty":1,"ingredients":{"ore":4,"inkstone":2,"lacquer":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 돌 탁자와 돌 걸상을(를) 만든다.","minimum_level":28,"recipe_difficulty":2,"craft_field":"smithing"},{"recipe_id":"r_hf_y_swing","recipe_name":"끈 그네 만들기","output_item":"hf_y_swing","output_qty":1,"ingredients":{"lumber":2,"silk":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 끈 그네을(를) 만든다.","minimum_level":24,"recipe_difficulty":2,"craft_field":"weaving"},{"recipe_id":"r_hf_y_hammock","recipe_name":"나무 사이 그물 침상 만들기","output_item":"hf_y_hammock","output_qty":1,"ingredients":{"spirit_thread":2,"lumber":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 나무 사이 그물 침상을(를) 만든다.","minimum_level":36,"recipe_difficulty":3,"craft_field":"weaving"},{"recipe_id":"r_hf_y_rocker","recipe_name":"흔들 걸상 만들기","output_item":"hf_y_rocker","output_qty":1,"ingredients":{"meokbi_ebony":2,"beast_hide":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 흔들 걸상을(를) 만든다.","minimum_level":44,"recipe_difficulty":3,"craft_field":"leatherwork"},{"recipe_id":"r_hf_y_awning_deck","recipe_name":"차양 친 들마루 만들기","output_item":"hf_y_awning_deck","output_qty":1,"ingredients":{"lumber":3,"cloud_cotton":3,"river_reed":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 차양 친 들마루을(를) 만든다.","minimum_level":32,"recipe_difficulty":3,"craft_field":"weaving"},{"recipe_id":"r_hf_y_wondumak","recipe_name":"원두막 만들기","output_item":"hf_y_wondumak","output_qty":1,"ingredients":{"reinforced_lumber":3,"river_reed":6,"beast_hide":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 원두막을(를) 만든다.","minimum_level":40,"recipe_difficulty":3,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_bal_shade","recipe_name":"대발 드리운 그늘막 만들기","output_item":"hf_y_bal_shade","output_qty":1,"ingredients":{"bamboo_shoot_husk":4,"silk":2,"lumber":2},"required_location":"달맞이성","description":"별채 마당에 놓을 대발 드리운 그늘막을(를) 만든다.","minimum_level":47,"recipe_difficulty":4,"craft_field":"weaving"},{"recipe_id":"r_hf_y_pavilion","recipe_name":"단청 정자 만들기","output_item":"hf_y_pavilion","output_qty":1,"ingredients":{"lumber":6,"red_shrine_lacquer":2,"dawn_scale":2},"required_location":"달맞이성","description":"별채 마당에 놓을 단청 정자을(를) 만든다.","minimum_level":50,"recipe_difficulty":4,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_bonfire","recipe_name":"화톳불 만들기","output_item":"hf_y_bonfire","output_qty":1,"ingredients":{"wood":2,"charcoal":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 화톳불을(를) 만든다.","minimum_level":4,"recipe_difficulty":1,"craft_field":"smithing"},{"recipe_id":"r_hf_y_torch_post","recipe_name":"횃불 기둥 만들기","output_item":"hf_y_torch_post","output_qty":1,"ingredients":{"iron_ingot":1,"resin":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 횃불 기둥을(를) 만든다.","minimum_level":10,"recipe_difficulty":1,"craft_field":"smithing"},{"recipe_id":"r_hf_y_stonelamp","recipe_name":"마당 석등 만들기","output_item":"hf_y_stonelamp","output_qty":1,"ingredients":{"ore":3,"lantern_oil":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 마당 석등을(를) 만든다.","minimum_level":16,"recipe_difficulty":2,"craft_field":"smithing"},{"recipe_id":"r_hf_y_pole_lantern","recipe_name":"장대 초롱 만들기","output_item":"hf_y_pole_lantern","output_qty":1,"ingredients":{"seal_paper":2,"silk":1,"lantern_oil":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 장대 초롱을(를) 만든다.","minimum_level":22,"recipe_difficulty":2,"craft_field":"weaving"},{"recipe_id":"r_hf_y_lotus_string","recipe_name":"마당 연등 줄 만들기","output_item":"hf_y_lotus_string","output_qty":1,"ingredients":{"fine_paper":3,"cinnabar":1,"lantern_oil":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 마당 연등 줄을(를) 만든다.","minimum_level":34,"recipe_difficulty":3,"craft_field":"sealing"},{"recipe_id":"r_hf_y_firefly_jar","recipe_name":"반딧불 유리병 만들기","output_item":"hf_y_firefly_jar","output_qty":1,"ingredients":{"spirit_glass":2,"moon_moss":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 반딧불 유리병을(를) 만든다.","minimum_level":42,"recipe_difficulty":3,"craft_field":"alchemy"},{"recipe_id":"r_hf_y_out_stove","recipe_name":"바깥 아궁이 만들기","output_item":"hf_y_out_stove","output_qty":1,"ingredients":{"steel_ingot":2,"ember_crystal":1,"inkstone":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 바깥 아궁이을(를) 만든다.","minimum_level":48,"recipe_difficulty":4,"craft_field":"smithing"},{"recipe_id":"r_hf_y_obsidian_brazier","recipe_name":"화산 유리 화로 만들기","output_item":"hf_y_obsidian_brazier","output_qty":1,"ingredients":{"volcanic_glass":3,"cold_ember_filings":2},"required_location":"달맞이성","description":"별채 마당에 놓을 화산 유리 화로을(를) 만든다.","minimum_level":50,"recipe_difficulty":4,"craft_field":"smithing"},{"recipe_id":"r_hf_y_pool_lamp","recipe_name":"물빛 고임등 만들기","output_item":"hf_y_pool_lamp","output_qty":1,"ingredients":{"pooled_light_shard":3,"blue_salt":1,"iron_ingot":1},"required_location":"달맞이성","description":"별채 마당에 놓을 물빛 고임등을(를) 만든다.","minimum_level":50,"recipe_difficulty":4,"craft_field":"artifice"},{"recipe_id":"r_hf_y_salt_lamp","recipe_name":"소금 눈등 만들기","output_item":"hf_y_salt_lamp","output_qty":1,"ingredients":{"ice_salt":3,"pooled_light_shard":1},"required_location":"달맞이성","description":"별채 마당에 놓을 소금 눈등을(를) 만든다.","minimum_level":50,"recipe_difficulty":4,"craft_field":"alchemy"},{"recipe_id":"r_hf_y_stepstone","recipe_name":"디딤돌 만들기","output_item":"hf_y_stepstone","output_qty":1,"ingredients":{"ore":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 디딤돌을(를) 만든다.","minimum_level":2,"recipe_difficulty":1,"craft_field":"smithing"},{"recipe_id":"r_hf_y_gravel","recipe_name":"자갈 깐 길 만들기","output_item":"hf_y_gravel","output_qty":1,"ingredients":{"ore":1,"inkstone":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 자갈 깐 길을(를) 만든다.","minimum_level":6,"recipe_difficulty":1,"craft_field":"smithing"},{"recipe_id":"r_hf_y_dolhwak","recipe_name":"돌확 물받이 만들기","output_item":"hf_y_dolhwak","output_qty":1,"ingredients":{"ore":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 돌확 물받이을(를) 만든다.","minimum_level":8,"recipe_difficulty":1,"craft_field":"smithing"},{"recipe_id":"r_hf_y_well","recipe_name":"두레박 우물 만들기","output_item":"hf_y_well","output_qty":1,"ingredients":{"ore":4,"wood":3,"river_reed":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 두레박 우물을(를) 만든다.","minimum_level":18,"recipe_difficulty":2,"craft_field":"smithing"},{"recipe_id":"r_hf_y_pond","recipe_name":"마당 작은 못 만들기","output_item":"hf_y_pond","output_qty":1,"ingredients":{"spirit_glass":1,"moon_moss":2,"ore":3},"required_location":"백등 야시장","description":"별채 마당에 놓을 마당 작은 못을(를) 만든다.","minimum_level":26,"recipe_difficulty":2,"craft_field":"artifice"},{"recipe_id":"r_hf_y_shishi","recipe_name":"대통 물받이 만들기","output_item":"hf_y_shishi","output_qty":1,"ingredients":{"lumber":2,"river_reed":3,"carp_glue":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 대통 물받이을(를) 만든다.","minimum_level":30,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_rainbow_bridge","recipe_name":"무지개 돌다리 만들기","output_item":"hf_y_rainbow_bridge","output_qty":1,"ingredients":{"ore":6,"iron_ingot":2,"jade_shard":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 무지개 돌다리을(를) 만든다.","minimum_level":38,"recipe_difficulty":3,"craft_field":"smithing"},{"recipe_id":"r_hf_y_rock_garden","recipe_name":"괴석 뜰 만들기","output_item":"hf_y_rock_garden","output_qty":1,"ingredients":{"jade_shard":2,"inkstone":3,"moon_moss":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 괴석 뜰을(를) 만든다.","minimum_level":46,"recipe_difficulty":4,"craft_field":"artifice"},{"recipe_id":"r_hf_y_spring_box","recipe_name":"샘물 돌함 만들기","output_item":"hf_y_spring_box","output_qty":1,"ingredients":{"volcanic_glass":3,"blue_salt":2,"iron_ingot":2},"required_location":"달맞이성","description":"별채 마당에 놓을 샘물 돌함을(를) 만든다.","minimum_level":50,"recipe_difficulty":4,"craft_field":"smithing"},{"recipe_id":"r_hf_y_waterwheel","recipe_name":"연밥 둑 물레방아 만들기","output_item":"hf_y_waterwheel","output_qty":1,"ingredients":{"lumber":4,"lotus_seed":2,"kelp_scale_shell":2},"required_location":"달맞이성","description":"별채 마당에 놓을 연밥 둑 물레방아을(를) 만든다.","minimum_level":49,"recipe_difficulty":4,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_neol_basin","recipe_name":"너울 수반 만들기","output_item":"hf_y_neol_basin","output_qty":1,"ingredients":{"flow_essence":2,"kelp_scale_shell":3,"blue_salt":2},"required_location":"달맞이성","description":"별채 마당에 놓을 너울 수반을(를) 만든다.","minimum_level":50,"recipe_difficulty":4,"craft_field":"artifice"},{"recipe_id":"r_hf_y_flower_shelf","recipe_name":"꽃 선반 만들기","output_item":"hf_y_flower_shelf","output_qty":1,"ingredients":{"wood":2,"herb":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 꽃 선반을(를) 만든다.","minimum_level":3,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_sunflower","recipe_name":"해바라기 두둑 만들기","output_item":"hf_y_sunflower","output_qty":1,"ingredients":{"herb":3,"wood":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 해바라기 두둑을(를) 만든다.","minimum_level":12,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_flowerbed","recipe_name":"꽃밭 두둑 만들기","output_item":"hf_y_flowerbed","output_qty":1,"ingredients":{"wood":2,"herb":3,"moon_moss":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 꽃밭 두둑을(를) 만든다.","minimum_level":14,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_bamboo","recipe_name":"대숲 한 무더기 만들기","output_item":"hf_y_bamboo","output_qty":1,"ingredients":{"river_reed":4,"wood":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 대숲 한 무더기을(를) 만든다.","minimum_level":16,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_lotus_jar","recipe_name":"연꽃 큰 독 만들기","output_item":"hf_y_lotus_jar","output_qty":1,"ingredients":{"ore":2,"moon_moss":2,"inkstone":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 연꽃 큰 독을(를) 만든다.","minimum_level":24,"recipe_difficulty":2,"craft_field":"smithing"},{"recipe_id":"r_hf_y_pine","recipe_name":"늙은 소나무 만들기","output_item":"hf_y_pine","output_qty":1,"ingredients":{"wood":5,"resin":3},"required_location":"백등 야시장","description":"별채 마당에 놓을 늙은 소나무을(를) 만든다.","minimum_level":28,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_mum_row","recipe_name":"국화 화분 줄 만들기","output_item":"hf_y_mum_row","output_qty":1,"ingredients":{"herb":4,"resin":1,"lacquer":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 국화 화분 줄을(를) 만든다.","minimum_level":30,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_plum","recipe_name":"매화나무 만들기","output_item":"hf_y_plum","output_qty":1,"ingredients":{"spirit_bark":1,"wood":3,"cinnabar":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 매화나무을(를) 만든다.","minimum_level":35,"recipe_difficulty":3,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_persimmon","recipe_name":"감나무 만들기","output_item":"hf_y_persimmon","output_qty":1,"ingredients":{"spirit_bark":2,"lumber":2,"fd_chili":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 감나무을(를) 만든다.","minimum_level":38,"recipe_difficulty":3,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_wisteria","recipe_name":"등나무 시렁 만들기","output_item":"hf_y_wisteria","output_qty":1,"ingredients":{"reinforced_lumber":2,"spirit_bark":1,"carp_glue":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 등나무 시렁을(를) 만든다.","minimum_level":40,"recipe_difficulty":3,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_cherry","recipe_name":"왕벚나무 만들기","output_item":"hf_y_cherry","output_qty":1,"ingredients":{"spirit_bark":2,"silk":2,"cinnabar":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 왕벚나무을(를) 만든다.","minimum_level":44,"recipe_difficulty":3,"craft_field":"artifice"},{"recipe_id":"r_hf_y_spice_bed","recipe_name":"붉은 향신 꽃밭 만들기","output_item":"hf_y_spice_bed","output_qty":1,"ingredients":{"red_spice_pod":2,"turmeric_root":2,"lotus_seed":1},"required_location":"달맞이성","description":"별채 마당에 놓을 붉은 향신 꽃밭을(를) 만든다.","minimum_level":47,"recipe_difficulty":4,"craft_field":"alchemy"},{"recipe_id":"r_hf_y_palm","recipe_name":"야자 그늘 나무 만들기","output_item":"hf_y_palm","output_qty":1,"ingredients":{"coconut_fiber":3,"palm_sugar":1,"lumber":2},"required_location":"달맞이성","description":"별채 마당에 놓을 야자 그늘 나무을(를) 만든다.","minimum_level":50,"recipe_difficulty":4,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_woodpile","recipe_name":"장작더미 만들기","output_item":"hf_y_woodpile","output_qty":1,"ingredients":{"wood":3},"required_location":"백등 야시장","description":"별채 마당에 놓을 장작더미을(를) 만든다.","minimum_level":5,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_mat","recipe_name":"곡식 말리는 멍석 만들기","output_item":"hf_y_mat","output_qty":1,"ingredients":{"river_reed":4,"fd_rice":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 곡식 말리는 멍석을(를) 만든다.","minimum_level":8,"recipe_difficulty":1,"craft_field":"weaving"},{"recipe_id":"r_hf_y_mailbox","recipe_name":"마당 서신함 만들기","output_item":"hf_y_mailbox","output_qty":1,"ingredients":{"wood":2,"iron_ingot":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 마당 서신함을(를) 만든다.","minimum_level":10,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_millstone","recipe_name":"맷돌 만들기","output_item":"hf_y_millstone","output_qty":1,"ingredients":{"ore":3,"inkstone":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 맷돌을(를) 만든다.","minimum_level":14,"recipe_difficulty":1,"craft_field":"smithing"},{"recipe_id":"r_hf_y_sotdae","recipe_name":"솟대 만들기","output_item":"hf_y_sotdae","output_qty":1,"ingredients":{"wood":2,"lacquer":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 솟대을(를) 만든다.","minimum_level":18,"recipe_difficulty":2,"craft_field":"sealing"},{"recipe_id":"r_hf_y_iron_pot","recipe_name":"바깥 무쇠솥 만들기","output_item":"hf_y_iron_pot","output_qty":1,"ingredients":{"iron_ingot":2,"charcoal":1,"fd_potato":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 바깥 무쇠솥을(를) 만든다.","minimum_level":20,"recipe_difficulty":2,"craft_field":"cooking"},{"recipe_id":"r_hf_y_jars","recipe_name":"큰 장독대 만들기","output_item":"hf_y_jars","output_qty":1,"ingredients":{"ore":3,"charcoal":2,"frost_salt":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 큰 장독대을(를) 만든다.","minimum_level":22,"recipe_difficulty":2,"craft_field":"alchemy"},{"recipe_id":"r_hf_y_pepper_rack","recipe_name":"고추 말리는 평상 만들기","output_item":"hf_y_pepper_rack","output_qty":1,"ingredients":{"river_reed":2,"fd_chili":3},"required_location":"백등 야시장","description":"별채 마당에 놓을 고추 말리는 평상을(를) 만든다.","minimum_level":26,"recipe_difficulty":2,"craft_field":"cooking"},{"recipe_id":"r_hf_y_bamboo_spout","recipe_name":"대나무 물대롱 만들기","output_item":"hf_y_bamboo_spout","output_qty":1,"ingredients":{"lumber":3,"river_reed":2,"ore":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 대나무 물대롱을(를) 만든다.","minimum_level":32,"recipe_difficulty":3,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_jangseung","recipe_name":"풍류 장승 한 쌍 만들기","output_item":"hf_y_jangseung","output_qty":1,"ingredients":{"lumber":3,"cinnabar":2,"inkstone":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 풍류 장승 한 쌍을(를) 만든다.","minimum_level":34,"recipe_difficulty":3,"craft_field":"sealing"},{"recipe_id":"r_hf_y_handcart","recipe_name":"짐 싣는 손수레 만들기","output_item":"hf_y_handcart","output_qty":1,"ingredients":{"lumber":3,"iron_ingot":2,"beast_hide":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 짐 싣는 손수레을(를) 만든다.","minimum_level":36,"recipe_difficulty":3,"craft_field":"leatherwork"},{"recipe_id":"r_hf_y_log_shed","recipe_name":"먹비 껍질 장작 헛간 만들기","output_item":"hf_y_log_shed","output_qty":1,"ingredients":{"inkrain_bark":3,"lumber":3},"required_location":"달맞이성","description":"별채 마당에 놓을 먹비 껍질 장작 헛간을(를) 만든다.","minimum_level":48,"recipe_difficulty":4,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_kite_pole","recipe_name":"바람자루 장대 만들기","output_item":"hf_y_kite_pole","output_qty":1,"ingredients":{"seal_paper":2,"silk":1,"wood":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 바람자루 장대을(를) 만든다.","minimum_level":26,"recipe_difficulty":2,"craft_field":"weaving"},{"recipe_id":"r_hf_y_windbell","recipe_name":"바람 방울 기둥 만들기","output_item":"hf_y_windbell","output_qty":1,"ingredients":{"frost_bell_iron":1,"iron_ingot":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 바람 방울 기둥을(를) 만든다.","minimum_level":38,"recipe_difficulty":3,"craft_field":"smithing"},{"recipe_id":"r_hf_y_sundial","recipe_name":"앙부 해시계 만들기","output_item":"hf_y_sundial","output_qty":1,"ingredients":{"star_record_plate":1,"steel_ingot":1,"inkstone":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 앙부 해시계을(를) 만든다.","minimum_level":46,"recipe_difficulty":4,"craft_field":"smithing"},{"recipe_id":"r_hf_y_armillary","recipe_name":"별바라기 혼천대 만들기","output_item":"hf_y_armillary","output_qty":1,"ingredients":{"star_sand":2,"steel_ingot":2,"spirit_glass":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 별바라기 혼천대을(를) 만든다.","minimum_level":48,"recipe_difficulty":4,"craft_field":"artifice"},{"recipe_id":"r_hf_y_vane","recipe_name":"첫볕 풍향계 만들기","output_item":"hf_y_vane","output_qty":1,"ingredients":{"dawn_scale":2,"iron_ingot":1},"required_location":"달맞이성","description":"별채 마당에 놓을 첫볕 풍향계을(를) 만든다.","minimum_level":50,"recipe_difficulty":4,"craft_field":"smithing"},{"recipe_id":"r_hf_y_doghouse","recipe_name":"짚 지붕 개집 만들기","output_item":"hf_y_doghouse","output_qty":1,"ingredients":{"wood":4,"river_reed":2},"required_location":"백등 야시장","description":"별채 마당에 놓을 짚 지붕 개집을(를) 만든다.","minimum_level":10,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_straw_nest","recipe_name":"짚더미 숨숨집 만들기","output_item":"hf_y_straw_nest","output_qty":1,"ingredients":{"river_reed":3},"required_location":"백등 야시장","description":"별채 마당에 놓을 짚더미 숨숨집을(를) 만든다.","minimum_level":8,"recipe_difficulty":1,"craft_field":"weaving"},{"recipe_id":"r_hf_y_bird_pole","recipe_name":"장대 새집 만들기","output_item":"hf_y_bird_pole","output_qty":1,"ingredients":{"wood":2,"resin":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 장대 새집을(를) 만든다.","minimum_level":16,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_y_play_tub","recipe_name":"물놀이 함지 만들기","output_item":"hf_y_play_tub","output_qty":1,"ingredients":{"iron_ingot":2,"river_reed":1},"required_location":"백등 야시장","description":"별채 마당에 놓을 물놀이 함지을(를) 만든다.","minimum_level":30,"recipe_difficulty":2,"craft_field":"smithing"},{"recipe_id":"r_hf_y_yak_bed","recipe_name":"털소 털 쉼자리 만들기","output_item":"hf_y_yak_bed","output_qty":1,"ingredients":{"yak_wool":3,"coconut_fiber":2},"required_location":"달맞이성","description":"별채 마당에 놓을 털소 털 쉼자리을(를) 만든다.","minimum_level":50,"recipe_difficulty":4,"craft_field":"leatherwork"},{"recipe_id":"r_hp_yd_stone","recipe_name":"기와 얹은 돌담 만들기","output_item":"hp_yd_stone","output_qty":1,"ingredients":{"ore":20,"inkstone":10,"lacquer":4},"required_location":null,"description":"별채 마당에 쓸 기와 얹은 돌담을(를) 만든다.","minimum_level":40,"recipe_difficulty":2,"craft_field":"smithing"},{"recipe_id":"r_hp_yd_brush","recipe_name":"싸리 울타리 만들기","output_item":"hp_yd_brush","output_qty":1,"ingredients":{"wood":20,"river_reed":20},"required_location":null,"description":"별채 마당에 쓸 싸리 울타리을(를) 만든다.","minimum_level":40,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hp_yd_earth","recipe_name":"기와 얹은 흙담 만들기","output_item":"hp_yd_earth","output_qty":1,"ingredients":{"ore":10,"charcoal":10,"lumber":6},"required_location":null,"description":"별채 마당에 쓸 기와 얹은 흙담을(를) 만든다.","minimum_level":40,"recipe_difficulty":2,"craft_field":"smithing"},{"recipe_id":"r_hp_yd_bamboo","recipe_name":"대나무 울 만들기","output_item":"hp_yd_bamboo","output_qty":1,"ingredients":{"river_reed":30,"lumber":6},"required_location":null,"description":"별채 마당에 쓸 대나무 울을(를) 만든다.","minimum_level":40,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hg_yd_grass","recipe_name":"잔디 마당 만들기","output_item":"hg_yd_grass","output_qty":1,"ingredients":{"herb":20,"moon_moss":4},"required_location":null,"description":"별채 마당에 쓸 잔디 마당을(를) 만든다.","minimum_level":40,"recipe_difficulty":2,"craft_field":"alchemy"},{"recipe_id":"r_hg_yd_dirt","recipe_name":"다진 흙 마당 만들기","output_item":"hg_yd_dirt","output_qty":1,"ingredients":{"ore":10,"charcoal":10},"required_location":null,"description":"별채 마당에 쓸 다진 흙 마당을(를) 만든다.","minimum_level":40,"recipe_difficulty":2,"craft_field":"smithing"},{"recipe_id":"r_hg_yd_gravel","recipe_name":"자갈 마당 만들기","output_item":"hg_yd_gravel","output_qty":1,"ingredients":{"ore":20,"inkstone":6},"required_location":null,"description":"별채 마당에 쓸 자갈 마당을(를) 만든다.","minimum_level":40,"recipe_difficulty":2,"craft_field":"smithing"},{"recipe_id":"r_hg_yd_flag","recipe_name":"박석 마당 만들기","output_item":"hg_yd_flag","output_qty":1,"ingredients":{"ore":30,"inkstone":10},"required_location":null,"description":"별채 마당에 쓸 박석 마당을(를) 만든다.","minimum_level":40,"recipe_difficulty":2,"craft_field":"smithing"}]$J$::jsonb) as x(recipe_id text, recipe_name text, output_item text, output_qty int, ingredients jsonb, required_location text, description text, minimum_level int, recipe_difficulty int, craft_field text)
on conflict (recipe_id) do update set recipe_name = excluded.recipe_name, ingredients = excluded.ingredients, required_location = excluded.required_location,
  minimum_level = excluded.minimum_level, description = excluded.description, recipe_difficulty = excluded.recipe_difficulty, craft_field = excluded.craft_field;
update public.world_item_catalog i set reference_price = greatest(1,
    ceil(1.1 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)))
 where i.item_id in (select jsonb_array_elements_text($J$["hf_y_log_stool","hf_y_pyeongsang","hf_y_toetdol","hf_y_stone_table","hf_y_swing","hf_y_hammock","hf_y_rocker","hf_y_awning_deck","hf_y_wondumak","hf_y_bal_shade","hf_y_pavilion","hf_y_bonfire","hf_y_torch_post","hf_y_stonelamp","hf_y_pole_lantern","hf_y_lotus_string","hf_y_firefly_jar","hf_y_out_stove","hf_y_obsidian_brazier","hf_y_pool_lamp","hf_y_salt_lamp","hf_y_stepstone","hf_y_gravel","hf_y_dolhwak","hf_y_well","hf_y_pond","hf_y_shishi","hf_y_rainbow_bridge","hf_y_rock_garden","hf_y_spring_box","hf_y_waterwheel","hf_y_neol_basin","hf_y_flower_shelf","hf_y_sunflower","hf_y_flowerbed","hf_y_bamboo","hf_y_lotus_jar","hf_y_pine","hf_y_mum_row","hf_y_plum","hf_y_persimmon","hf_y_wisteria","hf_y_cherry","hf_y_spice_bed","hf_y_palm","hf_y_woodpile","hf_y_mat","hf_y_mailbox","hf_y_millstone","hf_y_sotdae","hf_y_iron_pot","hf_y_jars","hf_y_pepper_rack","hf_y_bamboo_spout","hf_y_jangseung","hf_y_handcart","hf_y_log_shed","hf_y_kite_pole","hf_y_windbell","hf_y_sundial","hf_y_armillary","hf_y_vane","hf_y_doghouse","hf_y_straw_nest","hf_y_bird_pole","hf_y_play_tub","hf_y_yak_bed","hp_yd_stone","hp_yd_brush","hp_yd_earth","hp_yd_bamboo","hg_yd_grass","hg_yd_dirt","hg_yd_gravel","hg_yd_flag"]$J$::jsonb));
insert into public.world_furniture_sources(source, item_id, chance) select x.source, x.item_id, x.chance from jsonb_to_recordset($J$[{"source":"drop_normal","item_id":"hf_y_pyeongsang","chance":1},{"source":"drop_normal","item_id":"hf_y_stone_table","chance":1},{"source":"drop_normal","item_id":"hf_y_swing","chance":1},{"source":"drop_guardian","item_id":"hf_y_hammock","chance":1},{"source":"expedition","item_id":"hf_y_hammock","chance":1},{"source":"drop_guardian","item_id":"hf_y_rocker","chance":1},{"source":"expedition","item_id":"hf_y_rocker","chance":1},{"source":"drop_normal","item_id":"hf_y_awning_deck","chance":1},{"source":"drop_guardian","item_id":"hf_y_wondumak","chance":1},{"source":"expedition","item_id":"hf_y_wondumak","chance":1},{"source":"drop_guardian","item_id":"hf_y_bal_shade","chance":1},{"source":"expedition","item_id":"hf_y_bal_shade","chance":1},{"source":"drop_guardian","item_id":"hf_y_pavilion","chance":1},{"source":"expedition","item_id":"hf_y_pavilion","chance":1},{"source":"drop_normal","item_id":"hf_y_torch_post","chance":1},{"source":"drop_normal","item_id":"hf_y_stonelamp","chance":1},{"source":"drop_normal","item_id":"hf_y_pole_lantern","chance":1},{"source":"drop_normal","item_id":"hf_y_lotus_string","chance":1},{"source":"drop_guardian","item_id":"hf_y_firefly_jar","chance":1},{"source":"expedition","item_id":"hf_y_firefly_jar","chance":1},{"source":"drop_guardian","item_id":"hf_y_out_stove","chance":1},{"source":"expedition","item_id":"hf_y_out_stove","chance":1},{"source":"drop_normal","item_id":"hf_y_pool_lamp","chance":1},{"source":"drop_normal","item_id":"hf_y_well","chance":1},{"source":"drop_normal","item_id":"hf_y_pond","chance":1},{"source":"drop_normal","item_id":"hf_y_shishi","chance":1},{"source":"drop_guardian","item_id":"hf_y_rainbow_bridge","chance":1},{"source":"expedition","item_id":"hf_y_rainbow_bridge","chance":1},{"source":"drop_guardian","item_id":"hf_y_rock_garden","chance":1},{"source":"expedition","item_id":"hf_y_rock_garden","chance":1},{"source":"drop_guardian","item_id":"hf_y_spring_box","chance":1},{"source":"expedition","item_id":"hf_y_spring_box","chance":1},{"source":"drop_guardian","item_id":"hf_y_waterwheel","chance":1},{"source":"expedition","item_id":"hf_y_waterwheel","chance":1},{"source":"drop_guardian","item_id":"hf_y_neol_basin","chance":1},{"source":"expedition","item_id":"hf_y_neol_basin","chance":1},{"source":"drop_normal","item_id":"hf_y_sunflower","chance":1},{"source":"drop_normal","item_id":"hf_y_flowerbed","chance":1},{"source":"drop_normal","item_id":"hf_y_bamboo","chance":1},{"source":"drop_normal","item_id":"hf_y_lotus_jar","chance":1},{"source":"drop_normal","item_id":"hf_y_pine","chance":1},{"source":"drop_normal","item_id":"hf_y_mum_row","chance":1},{"source":"drop_normal","item_id":"hf_y_plum","chance":1},{"source":"drop_guardian","item_id":"hf_y_persimmon","chance":1},{"source":"expedition","item_id":"hf_y_persimmon","chance":1},{"source":"drop_guardian","item_id":"hf_y_wisteria","chance":1},{"source":"expedition","item_id":"hf_y_wisteria","chance":1},{"source":"drop_guardian","item_id":"hf_y_cherry","chance":1},{"source":"expedition","item_id":"hf_y_cherry","chance":1},{"source":"drop_normal","item_id":"hf_y_spice_bed","chance":1},{"source":"drop_normal","item_id":"hf_y_palm","chance":1},{"source":"drop_normal","item_id":"hf_y_millstone","chance":1},{"source":"drop_normal","item_id":"hf_y_sotdae","chance":1},{"source":"drop_normal","item_id":"hf_y_iron_pot","chance":1},{"source":"drop_normal","item_id":"hf_y_jars","chance":1},{"source":"drop_normal","item_id":"hf_y_pepper_rack","chance":1},{"source":"drop_normal","item_id":"hf_y_bamboo_spout","chance":1},{"source":"drop_guardian","item_id":"hf_y_jangseung","chance":1},{"source":"expedition","item_id":"hf_y_jangseung","chance":1},{"source":"drop_normal","item_id":"hf_y_handcart","chance":1},{"source":"drop_normal","item_id":"hf_y_log_shed","chance":1},{"source":"drop_normal","item_id":"hf_y_kite_pole","chance":1},{"source":"drop_normal","item_id":"hf_y_windbell","chance":1},{"source":"drop_guardian","item_id":"hf_y_sundial","chance":1},{"source":"expedition","item_id":"hf_y_sundial","chance":1},{"source":"drop_guardian","item_id":"hf_y_armillary","chance":1},{"source":"expedition","item_id":"hf_y_armillary","chance":1},{"source":"drop_normal","item_id":"hf_y_vane","chance":1},{"source":"drop_normal","item_id":"hf_y_bird_pole","chance":1},{"source":"drop_normal","item_id":"hf_y_play_tub","chance":1}]$J$::jsonb) as x(source text, item_id text, chance numeric)
 where not exists (select 1 from public.world_furniture_sources s where s.source = x.source and s.item_id = x.item_id);
insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select x.shop_id, x.item_id, (select greatest(1, round(i.reference_price * 1.3)) from public.world_item_catalog i where i.item_id = x.item_id), 1, 1, 2
  from jsonb_to_recordset($J$[{"shop_id":"capital_market","item_id":"hf_y_log_stool"},{"shop_id":"astral_market","item_id":"hf_y_log_stool"},{"shop_id":"frontier_market","item_id":"hf_y_toetdol"},{"shop_id":"night_office_store","item_id":"hf_y_toetdol"},{"shop_id":"north_market","item_id":"hf_y_bonfire"},{"shop_id":"river_market","item_id":"hf_y_bonfire"},{"shop_id":"pd_city_shop","item_id":"hf_y_obsidian_brazier"},{"shop_id":"bs_town_shop","item_id":"hf_y_obsidian_brazier"},{"shop_id":"jb_village_shop","item_id":"hf_y_salt_lamp"},{"shop_id":"nm_village_shop","item_id":"hf_y_salt_lamp"},{"shop_id":"south_market","item_id":"hf_y_stepstone"},{"shop_id":"underworld_market","item_id":"hf_y_stepstone"},{"shop_id":"capital_market","item_id":"hf_y_gravel"},{"shop_id":"astral_market","item_id":"hf_y_gravel"},{"shop_id":"frontier_market","item_id":"hf_y_dolhwak"},{"shop_id":"night_office_store","item_id":"hf_y_dolhwak"},{"shop_id":"north_market","item_id":"hf_y_flower_shelf"},{"shop_id":"river_market","item_id":"hf_y_flower_shelf"},{"shop_id":"south_market","item_id":"hf_y_woodpile"},{"shop_id":"underworld_market","item_id":"hf_y_woodpile"},{"shop_id":"capital_market","item_id":"hf_y_mat"},{"shop_id":"astral_market","item_id":"hf_y_mat"},{"shop_id":"frontier_market","item_id":"hf_y_mailbox"},{"shop_id":"night_office_store","item_id":"hf_y_mailbox"},{"shop_id":"north_market","item_id":"hf_y_doghouse"},{"shop_id":"river_market","item_id":"hf_y_doghouse"},{"shop_id":"south_market","item_id":"hf_y_straw_nest"},{"shop_id":"underworld_market","item_id":"hf_y_straw_nest"},{"shop_id":"dm_city_shop","item_id":"hf_y_yak_bed"},{"shop_id":"ho_city_shop","item_id":"hf_y_yak_bed"}]$J$::jsonb) as x(shop_id text, item_id text)
on conflict (shop_id, item_id) do update set base_price = excluded.base_price, daily_cap = excluded.daily_cap;
update public.world_item_catalog set equipment_traits = equipment_traits || '{"yard": true}'::jsonb
 where item_id in (select jsonb_array_elements_text($J$["hf_stone_lamp","hf_garden_suban","hf_hw_lotus_pond","hf_bonsai_pine","hf_bonsai_yeonri","hf_pot_bamboo","hf_pot_orchid","hf_hw_part_stone","hf_hw_part_rail","hf_hw_part_planter","hf_hw_part_bamboo","hf_hw_part_rattan","hf_hw_kit_jars","hf_hw_kit_waterjar","hf_hw_wash_line","hf_hw_wash_quiltrack","hf_hw_wash_bucket","hf_hw_wash_basket","hf_hw_wash_broom","hf_hw_wash_dadeumi","hf_rug_straw"]$J$::jsonb)) or (category = 'furniture' and equipment_traits ->> 'cat' = '동무 가구' and not equipment_traits ? 'yard');
do $c$ begin
  if exists (select 1 from jsonb_array_elements_text($J$["hf_stone_lamp","hf_garden_suban","hf_hw_lotus_pond","hf_bonsai_pine","hf_bonsai_yeonri","hf_pot_bamboo","hf_pot_orchid","hf_hw_part_stone","hf_hw_part_rail","hf_hw_part_planter","hf_hw_part_bamboo","hf_hw_part_rattan","hf_hw_kit_jars","hf_hw_kit_waterjar","hf_hw_wash_line","hf_hw_wash_quiltrack","hf_hw_wash_bucket","hf_hw_wash_basket","hf_hw_wash_broom","hf_hw_wash_dadeumi","hf_rug_straw"]$J$::jsonb) k where not exists (select 1 from public.world_item_catalog i where i.item_id = k)) then raise exception '마당에도 놓을 가구 id가 없습니다'; end if;
  if exists (select 1 from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x where cr.recipe_id like 'r\_hf\_y\_%' and not exists (select 1 from public.world_item_catalog m where m.item_id = x.key)) then raise exception '마당 가구 재료가 없습니다'; end if;
  if exists (select 1 from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text($J$["hf_y_log_stool","hf_y_pyeongsang","hf_y_toetdol","hf_y_stone_table","hf_y_swing","hf_y_hammock","hf_y_rocker","hf_y_awning_deck","hf_y_wondumak","hf_y_bal_shade","hf_y_pavilion","hf_y_bonfire","hf_y_torch_post","hf_y_stonelamp","hf_y_pole_lantern","hf_y_lotus_string","hf_y_firefly_jar","hf_y_out_stove","hf_y_obsidian_brazier","hf_y_pool_lamp","hf_y_salt_lamp","hf_y_stepstone","hf_y_gravel","hf_y_dolhwak","hf_y_well","hf_y_pond","hf_y_shishi","hf_y_rainbow_bridge","hf_y_rock_garden","hf_y_spring_box","hf_y_waterwheel","hf_y_neol_basin","hf_y_flower_shelf","hf_y_sunflower","hf_y_flowerbed","hf_y_bamboo","hf_y_lotus_jar","hf_y_pine","hf_y_mum_row","hf_y_plum","hf_y_persimmon","hf_y_wisteria","hf_y_cherry","hf_y_spice_bed","hf_y_palm","hf_y_woodpile","hf_y_mat","hf_y_mailbox","hf_y_millstone","hf_y_sotdae","hf_y_iron_pot","hf_y_jars","hf_y_pepper_rack","hf_y_bamboo_spout","hf_y_jangseung","hf_y_handcart","hf_y_log_shed","hf_y_kite_pole","hf_y_windbell","hf_y_sundial","hf_y_armillary","hf_y_vane","hf_y_doghouse","hf_y_straw_nest","hf_y_bird_pole","hf_y_play_tub","hf_y_yak_bed","hp_yd_stone","hp_yd_brush","hp_yd_earth","hp_yd_bamboo","hg_yd_grass","hg_yd_dirt","hg_yd_gravel","hg_yd_flag"]$J$::jsonb)) and i.reference_price < 1) then raise exception '마당 가구 시세'; end if;
end $c$;
select pg_temp.yh_fix('world_home_rule_count', array[
  $a$    when 'open' then (select count(*) from public.world_housing where owner_id = p_owner)$a$,
  $a$    when 'yard' then (select coalesce((rooms -> '3' ->> 'size')::int, 0) from public.world_housing where owner_id = p_owner)
    when 'open' then (select count(*) from public.world_housing where owner_id = p_owner)$a$]);

insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired)
select x.k, x.n, x.i, x.d, x.c, '{}'::jsonb, true, false, x.r, x.s, '별채', x.g, false from jsonb_to_recordset($J$[{"k":"hs_yard","n":"마당이 있는 집","i":"home","d":"대문을 열면 하늘이 먼저 들어온다.","c":"별채 마당을 연다","r":{"home":"yard","n":8},"s":4101,"g":2},{"k":"hs_yard12","n":"열두 칸 마당","i":"home","d":"담장 안이 한 마을만큼 넓어졌다.","c":"별채 마당을 12×12로 넓힌다","r":{"home":"yard","n":12},"s":4102,"g":4}]$J$::jsonb) as x(k text, n text, i text, d text, c text, r jsonb, s int, g int)
on conflict (title_key) do nothing;
alter table public.world_housing add column if not exists site text not null default 'hq_dorm';
alter table public.world_housing add column if not exists moved_at timestamptz;
alter table public.world_housing add column if not exists moves int not null default 0;
alter table public.world_housing add column if not exists move_ask jsonb;

create or replace function public.world_housing_move_rules()
 returns jsonb language plpgsql immutable set search_path to ''
as $function$
begin return $J${"sites":["hq_dorm","lantern_market","bone_market","hidden_bazaar","iron_monastery","river_ferry","ember_village","star_observatory"],"base":{"gil":2000,"items":{"lumber":4}},"per_room":{"gil":1500,"items":{"river_reed":4}},"yard":{"gil":2500,"items":{"reinforced_lumber":2}},"first_free":true,"cd_h":24,"ask_h":24}$J$::jsonb; end $function$;

create or replace function public.world_housing_move_cost(p_home uuid)
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
declare ru jsonb := public.world_housing_move_rules(); h public.world_housing%rowtype; g int; it jsonb; k text; n int; add jsonb;
begin
  select * into h from public.world_housing where owner_id = p_home;
  if not found then return null; end if;
  if coalesce((ru ->> 'first_free')::boolean, false) and h.moves = 0 then return jsonb_build_object('gil', 0, 'items', '{}'::jsonb, 'free', true); end if;
  g := (ru -> 'base' ->> 'gil')::int; it := ru -> 'base' -> 'items';
  n := (select count(*) from jsonb_object_keys(coalesce(h.rooms, '{}'::jsonb)) x where x <> '3');
  if h.rooms ? '3' then
    g := g + (ru -> 'yard' ->> 'gil')::int;
    for k in select jsonb_object_keys(ru -> 'yard' -> 'items') loop it := jsonb_set(it, array[k], to_jsonb(coalesce((it ->> k)::int, 0) + (ru -> 'yard' -> 'items' ->> k)::int)); end loop;
  end if;
  if n > 0 then
    g := g + n * (ru -> 'per_room' ->> 'gil')::int;
    for k in select jsonb_object_keys(ru -> 'per_room' -> 'items') loop it := jsonb_set(it, array[k], to_jsonb(coalesce((it ->> k)::int, 0) + n * (ru -> 'per_room' -> 'items' ->> k)::int)); end loop;
  end if;
  return jsonb_build_object('gil', g, 'items', it, 'free', false);
end $function$;

create or replace function public.world_housing_move_info()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
declare ru jsonb := public.world_housing_move_rules(); h public.world_housing%rowtype; here text; mate uuid; p_uid uuid := public.fn_owner_auth_uid(); p_home uuid := public.world_housing_home(public.fn_owner_auth_uid());
begin
  select * into h from public.world_housing where owner_id = p_home;
  if not found then return null; end if;
  select r.region_id into here from public.world_characters c join public.world_map_regions r on r.region_name = c.location where c.owner_id = p_uid;
  mate := case when p_home = p_uid then public.world_housing_mate(p_home) else p_home end;
  return jsonb_build_object('site', h.site, 'here', here,
    'can_here', here is not null and here <> h.site and ru -> 'sites' ? here and public.world_region_open(p_uid, here),
    'until', case when h.moved_at is not null then h.moved_at + make_interval(hours => (ru ->> 'cd_h')::int) end,
    'cost', public.world_housing_move_cost(p_home),
    'mate', mate is not null,
    'ask', case when h.move_ask is not null and (h.move_ask ->> 'at')::timestamptz > now() - make_interval(hours => (ru ->> 'ask_h')::int) then h.move_ask - 'at' || jsonb_build_object('mine', (h.move_ask ->> 'by')::uuid = p_uid) end);
end $function$;

create or replace function public.world_housing_move(p_site text)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_housing_move_rules(); c public.world_characters%rowtype; h public.world_housing%rowtype;
  why text; here text; mate uuid; cost jsonb; g int; half int; st jsonb; mt jsonb; nm text; sn text; left_s int;
begin
  perform public.world_travel_guard('별채 이사');
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  why := public.world_housing_edit_block(uid);
  if why is not null then raise exception '%', replace(why, '별채를 고칠', '별채를 옮길'); end if;
  if not (ru -> 'sites' ? p_site) then raise exception '그곳으로는 별채를 옮길 수 없습니다.'; end if;
  select * into c from public.world_characters where owner_id = uid for update;
  select r.region_id, r.region_name into here, sn from public.world_map_regions r where r.region_name = c.location;
  if here is distinct from p_site then raise exception '옮겨 갈 곳에 서 있어야 별채를 옮길 수 있습니다.'; end if;
  if not public.world_region_open(uid, p_site) then raise exception '아직 열리지 않은 곳입니다.'; end if;
  select * into h from public.world_housing where owner_id = public.world_housing_home(uid) for update;
  if not found then raise exception '아직 별채가 없습니다.'; end if;
  if h.site = p_site then raise exception '별채가 이미 %에 있습니다.', sn; end if;
  if h.moved_at is not null and h.moved_at + make_interval(hours => (ru ->> 'cd_h')::int) > now() then
    left_s := ceil(extract(epoch from h.moved_at + make_interval(hours => (ru ->> 'cd_h')::int) - now()))::int;
    raise exception '별채를 옮긴 지 얼마 안 되었습니다. % 뒤에 다시 옮길 수 있습니다.', case when left_s >= 3600 then (left_s / 3600) || '시간 ' || ((left_s % 3600) / 60) || '분' else greatest(1, left_s / 60) || '분' end using hint = 'cd:' || left_s;
  end if;
  mate := case when h.owner_id = uid then public.world_housing_mate(h.owner_id) else h.owner_id end;
  select character_name into nm from public.world_characters where owner_id = uid;
  if mate is not null and not (h.move_ask is not null and (h.move_ask ->> 'by')::uuid = mate and h.move_ask ->> 'to' = p_site
      and (h.move_ask ->> 'at')::timestamptz > now() - make_interval(hours => (ru ->> 'ask_h')::int)) then
    update public.world_housing set move_ask = jsonb_build_object('to', p_site, 'by', uid, 'at', now(), 'name', sn) where owner_id = h.owner_id;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (mate, 'housing_merge', '별채 이사 제안', nm || '님이 함께 사는 별채를 ' || sn || '(으)로 옮기자고 합니다. ' || (ru ->> 'ask_h') || '시간 안에 ' || sn || '에서 별채 › 이사로 받으면 옮겨 갑니다.', jsonb_build_object('from', uid, 'move', p_site));
    return jsonb_build_object('ok', true, 'asked', true, 'content', '정인에게 ' || sn || '(으)로 옮기자고 전했습니다. 정인이 ' || sn || '에서 받으면 옮겨 갑니다.');
  end if;
  cost := public.world_housing_move_cost(h.owner_id);
  g := (cost ->> 'gil')::int; half := case when mate is not null then g / 2 else 0 end;
  if c.gil < g - half then raise exception '%전이 필요합니다. (가진 전 %)', g - half, c.gil; end if;
  if half > 0 then
    update public.world_characters set gil = gil - half, updated_at = now() where owner_id = mate and gil >= half;
    if not found then raise exception '정인의 전이 모자랍니다(반씩 %전).', half; end if;
    insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (mate, 'housing_move', -half, true, jsonb_build_object('site', p_site, 'half', true));
  end if;
  select items into st from public.world_storage where owner_id = uid for update;
  mt := public.world_materials_take(coalesce(c.inventory, '{}'::jsonb), coalesce(st, '{}'::jsonb), coalesce(cost -> 'items', '{}'::jsonb), false);
  update public.world_characters set inventory = mt -> 'inv', gil = gil - (g - half), updated_at = now() where owner_id = uid;
  if mt -> 'from_st' <> '{}'::jsonb then
    update public.world_storage set items = (select coalesce(jsonb_object_agg(key, value), '{}'::jsonb) from jsonb_each(mt -> 'st') where jsonb_typeof(value) = 'number' and value::text::int > 0), updated_at = now() where owner_id = uid;
  end if;
  update public.world_housing set site = p_site, moved_at = now(), moves = moves + 1, move_ask = null, updated_at = now() where owner_id = h.owner_id;
  if g - half > 0 then insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (uid, 'housing_move', -(g - half), true, jsonb_build_object('site', p_site)); end if;
  if mate is not null then
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (mate, 'housing_merge', '별채 이사', '함께 사는 별채를 ' || sn || '(으)로 옮겼습니다.', jsonb_build_object('from', uid, 'moved', p_site));
  end if;
  return jsonb_build_object('ok', true, 'site', p_site, 'from_storage', mt -> 'from_st',
    'content', '별채를 ' || sn || '(으)로 옮겼습니다.' || case when coalesce((cost ->> 'free')::boolean, false) then ' 처음 옮기는 것이라 값을 받지 않았습니다.' else '' end);
end $function$;

revoke all on function public.world_housing_move_cost(uuid) from public, anon, authenticated;
revoke all on function public.world_housing_move_info() from public, anon;
grant execute on function public.world_housing_move_info() to authenticated;
revoke all on function public.world_housing_move(text) from public, anon;
grant execute on function public.world_housing_move(text) to authenticated;
grant execute on function public.world_housing_move_rules() to authenticated;

select pg_temp.yh_fix('world_housing_snapshot', array[
  $a$'weather', public.world_weather_key(public.world_housing_room_rules() -> 'yard' ->> 'territory', now())),$a$,
  $a$'weather', public.world_weather_key(coalesce((select r.territory_id from public.world_map_regions r where r.region_id = h.site), public.world_housing_room_rules() -> 'yard' ->> 'territory'), now()), 'site', h.site, 'site_name', (select r.region_name from public.world_map_regions r where r.region_id = h.site), 'land', (select r.territory_id from public.world_map_regions r where r.region_id = h.site)),
    'move', case when role = 'owner' then public.world_housing_move_info() end,$a$]);

insert into public.world_mount_catalog(mount_id, mount_name, speed_multiplier, unlock_level, unlock_reputation, unlock_faction, unlock_region, unlock_item, price, description, tier,
  passenger_capacity, fare_tokens, fare_free, acquire_method)
select x.mount_id, x.mount_name, x.speed_multiplier, 55, 0, null, x.unlock_region, null, x.price, x.description, x.tier, x.passenger_capacity, x.fare_tokens, false, 'stable'
  from jsonb_to_recordset($J$[
  {"mount_id":"gr_cloud_horse","mount_name":"구름 갈기 산말","speed_multiplier":2.2,"unlock_region":"gr_city","price":12000,"tier":"희귀","passenger_capacity":2,"fare_tokens":1,
   "description":"구름성 망루 사이 벼랑길을 오르내리는 산말. 회색 털에 구름처럼 흰 갈기가 나부끼고, 붉은 술 달린 굴레를 쓴다."},
  {"mount_id":"rb_date_camel","mount_name":"대추야자 낙타","speed_multiplier":2.3,"unlock_region":"rb_spring","price":15000,"tier":"영물","passenger_capacity":4,"fare_tokens":2,
   "description":"대추샘 대상이 부리는 낙타. 쪽빛 안장 깔개에 금실을 두르고, 소금벌 모래 위를 넷을 싣고 느긋하게 걷는다."},
  {"mount_id":"bu_karez_cart","mount_name":"물길 당나귀 수레","speed_multiplier":2.2,"unlock_region":"bu_town","price":12000,"tier":"희귀","passenger_capacity":3,"fare_tokens":2,
   "description":"밤울림골 땅속 물길 둑을 따라 포도 짐을 나르던 당나귀 수레. 포도빛 방석에 셋이 앉는다."},
  {"mount_id":"nk_outrigger","mount_name":"산호 날개배","speed_multiplier":2.3,"unlock_region":"nk_isle","price":15000,"tier":"영물","passenger_capacity":3,"fare_tokens":2,
   "description":"양옆에 날개 같은 뜬나무를 단 너울끝섬의 쪽배. 산호빛 뱃전으로 석호와 얕은 물길을 셋을 싣고 미끄러진다."}
]$J$::jsonb) as x(mount_id text, mount_name text, speed_multiplier numeric, unlock_region text, price bigint, description text, tier text, passenger_capacity int, fare_tokens int)
on conflict (mount_id) do update set mount_name = excluded.mount_name, speed_multiplier = excluded.speed_multiplier, unlock_level = excluded.unlock_level, unlock_region = excluded.unlock_region,
  description = excluded.description, tier = excluded.tier, passenger_capacity = excluded.passenger_capacity, fare_tokens = excluded.fare_tokens, price = excluded.price, acquire_method = 'stable';
update public.world_map_regions set has_stable = true where region_id in ('gr_city', 'rb_spring', 'bu_town', 'nk_isle') and not has_stable;
do $$ declare fn regprocedure := 'public.world_mount_realm_rules()'::regprocedure; j jsonb := public.world_mount_realm_rules(); src text; body text; lang text;
begin
  j := jsonb_set(j, '{mounts}', (j -> 'mounts') || '{"gr_cloud_horse":"hanul","rb_date_camel":"hanul","bu_karez_cart":"hanul","nk_outrigger":"hanul"}'::jsonb);
  src := pg_get_functiondef(fn); select prosrc, l.lanname into body, lang from pg_proc p join pg_language l on l.oid = p.prolang where p.oid = fn;
  execute replace(src, body, case when lang = 'plpgsql' then ' begin return ' || quote_literal(j::text) || '::jsonb; end ' else ' select ' || quote_literal(j::text) || '::jsonb ' end);
  if exists (select mount_name from public.world_mount_catalog group by mount_name having count(*) > 1) then raise exception '탈것 이름 겹침'; end if;
end $$;

do $c$
begin
  if exists (select 1 from public.world_item_catalog where item_name in ('망루 돌탑 등', '대추야자 화분과 무늬 깔개', '포도 덩굴 시렁', '산호 조개 물그릇', '네 마을 기념 등주') and item_id not in ('hf_y_v_gureum', 'hf_y_v_pulbaram', 'hf_y_v_bamul', 'hf_y_v_neoul', 'hf_y_v_all')) then raise exception '물품 이름 겹침: 마을 마당 가구'; end if;
end $c$;
insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select x.item_id, x.item_name, 'furniture', x.tier, x.description, false, '{}'::jsonb, 1, x.equipment_traits, false, 0, 1, 0, false
  from jsonb_to_recordset($J$[{"item_id": "hf_y_v_gureum", "item_name": "망루 돌탑 등", "tier": 3, "description": "마당 가구 · 마을 되살리기. 구름성 마을의 첫 바퀴 집이 다 차는 날, 그 마을을 함께 지은 조사원에게 한 번 주어집니다. 별채 마당에만 놓을 수 있습니다.", "equipment_traits": {"hk": "y_v_gureum", "kind": "floor", "w": 1, "d": 1, "top": 0, "cat": "마당", "grade": 3, "yard": "only"}}, {"item_id": "hf_y_v_pulbaram", "item_name": "대추야자 화분과 무늬 깔개", "tier": 3, "description": "마당 가구 · 마을 되살리기. 대추샘 마을의 첫 바퀴 집이 다 차는 날, 그 마을을 함께 지은 조사원에게 한 번 주어집니다. 별채 마당에만 놓을 수 있습니다.", "equipment_traits": {"hk": "y_v_pulbaram", "kind": "floor", "w": 2, "d": 1, "top": 0, "cat": "마당", "grade": 3, "yard": "only"}}, {"item_id": "hf_y_v_bamul", "item_name": "포도 덩굴 시렁", "tier": 3, "description": "마당 가구 · 마을 되살리기. 밤울림골 마을의 첫 바퀴 집이 다 차는 날, 그 마을을 함께 지은 조사원에게 한 번 주어집니다. 별채 마당에만 놓을 수 있습니다.", "equipment_traits": {"hk": "y_v_bamul", "kind": "floor", "w": 2, "d": 1, "top": 0, "cat": "마당", "grade": 3, "yard": "only"}}, {"item_id": "hf_y_v_neoul", "item_name": "산호 조개 물그릇", "tier": 3, "description": "마당 가구 · 마을 되살리기. 너울끝섬 마을의 첫 바퀴 집이 다 차는 날, 그 마을을 함께 지은 조사원에게 한 번 주어집니다. 별채 마당에만 놓을 수 있습니다.", "equipment_traits": {"hk": "y_v_neoul", "kind": "floor", "w": 1, "d": 1, "top": 0, "cat": "마당", "grade": 3, "yard": "only"}}, {"item_id": "hf_y_v_all", "item_name": "네 마을 기념 등주", "tier": 4, "description": "마당 가구 · 마을 되살리기. 네 마을을 모두 되살린 날, 함께 지은 조사원에게 한 번 주어집니다. 별채 마당에만 놓을 수 있습니다.", "equipment_traits": {"hk": "y_v_all", "kind": "floor", "w": 1, "d": 1, "top": 0, "cat": "마당", "grade": 4, "yard": "only"}}]$J$::jsonb) as x(item_id text, item_name text, tier int, description text, equipment_traits jsonb)
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, equipment_traits = excluded.equipment_traits, tradeable = false, reference_price = 0;

select set_config('yh.unit', 'living', true);
insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, minimum_level, equipment_traits, tradeable, reference_price, stack_size, required_stats, rarity, acquisition_difficulty, drop_rate_modifier)
select x.item_id, x.item_name, x.category, x.tier, x.description, x.stackable, x.minimum_level, x.equipment_traits, x.tradeable, x.reference_price, x.stack_size, '{}'::jsonb, case x.tier when 1 then 'common' when 2 then 'uncommon' else 'rare' end, least(5, x.tier), 1
  from jsonb_to_recordset($J$[{"item_id":"hf_lv_jangchim","item_name":"장침과 사방침","category":"furniture","tier":1,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":1,"equipment_traits":{"hk":"lv_jangchim","kind":"floor","w":1,"d":1,"cat":"좌석·탁자","grade":1,"pet":"bed","cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_long_bench","item_name":"대청 긴 평상","category":"furniture","tier":1,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":1,"equipment_traits":{"hk":"lv_long_bench","kind":"floor","w":2,"d":1,"cat":"좌석·탁자","grade":1,"top":0.34,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_baduk","item_name":"바둑판과 돌통","category":"furniture","tier":1,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":1,"equipment_traits":{"hk":"lv_baduk","kind":"floor","w":1,"d":1,"cat":"좌석·탁자","grade":1,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_yut","item_name":"윷판 깔개","category":"furniture","tier":1,"description":"별채 가구 · 깔개. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":1,"equipment_traits":{"hk":"lv_yut","kind":"rug","w":1,"d":1,"cat":"깔개","grade":1,"pet":"bed","cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_tea","item_name":"찻상과 다관","category":"furniture","tier":1,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":1,"equipment_traits":{"hk":"lv_tea","kind":"floor","w":1,"d":1,"cat":"좌석·탁자","grade":1,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_longtable","item_name":"대청 긴 탁자","category":"furniture","tier":1,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":1,"equipment_traits":{"hk":"lv_longtable","kind":"floor","w":2,"d":1,"cat":"좌석·탁자","grade":1,"top":0.44,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_soban_meal","item_name":"밥상 차린 소반","category":"furniture","tier":1,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":1,"equipment_traits":{"hk":"lv_soban_meal","kind":"floor","w":1,"d":1,"cat":"좌석·탁자","grade":1,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_boryo","item_name":"보료와 안석","category":"furniture","tier":2,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"lv_boryo","kind":"floor","w":2,"d":1,"cat":"좌석·탁자","grade":2,"pet":"bed","cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_gyoui","item_name":"등받이 교의","category":"furniture","tier":2,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"lv_gyoui","kind":"floor","w":1,"d":1,"cat":"좌석·탁자","grade":2,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_mungap","item_name":"문갑","category":"furniture","tier":2,"description":"별채 가구 · 수납. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"lv_mungap","kind":"floor","w":2,"d":1,"cat":"수납","grade":2,"top":0.56,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_shelf","item_name":"장식 선반","category":"furniture","tier":2,"description":"별채 가구 · 수납. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"lv_shelf","kind":"floor","w":1,"d":1,"cat":"수납","grade":2,"top":1.24,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_geomungo","item_name":"거문고","category":"furniture","tier":2,"description":"별채 가구 · 악기. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"lv_geomungo","kind":"floor","w":2,"d":1,"cat":"악기","grade":2,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_embroider","item_name":"수놓는 틀","category":"furniture","tier":2,"description":"별채 가구 · 소품. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"lv_embroider","kind":"floor","w":1,"d":1,"cat":"소품","grade":2,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_longtable_cloth","item_name":"식탁보 깐 긴 탁자","category":"furniture","tier":2,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"lv_longtable_cloth","kind":"floor","w":2,"d":1,"cat":"좌석·탁자","grade":2,"top":0.47,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_duriban","item_name":"대청 둥근 두리반","category":"furniture","tier":2,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"lv_duriban","kind":"floor","w":2,"d":2,"cat":"좌석·탁자","grade":2,"top":0.43},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_sunrug","item_name":"들창 볕 깔개","category":"furniture","tier":2,"description":"별채 가구 · 깔개. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":8,"equipment_traits":{"hk":"lv_sunrug","kind":"rug","w":2,"d":1,"cat":"깔개","grade":2,"pet":"bed","cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_sabang","item_name":"사방탁자","category":"furniture","tier":3,"description":"별채 가구 · 수납. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":15,"equipment_traits":{"hk":"lv_sabang","kind":"floor","w":1,"d":1,"cat":"수납","grade":3,"top":1.46,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_clock","item_name":"대청 괘종","category":"furniture","tier":3,"description":"별채 가구 · 장치. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":15,"equipment_traits":{"hk":"lv_clock","kind":"floor","w":1,"d":1,"cat":"장치","grade":3,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_mirror","item_name":"거울 경대","category":"furniture","tier":3,"description":"별채 가구 · 수납. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":15,"equipment_traits":{"hk":"lv_mirror","kind":"floor","w":1,"d":1,"cat":"수납","grade":3,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_sabangdeung","item_name":"대청 사방등","category":"furniture","tier":3,"description":"별채 가구 · 조명. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":15,"equipment_traits":{"hk":"lv_sabangdeung","kind":"floor","w":1,"d":1,"cat":"조명","grade":3,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_duriban_cloth","item_name":"상보 깐 두리반","category":"furniture","tier":3,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":15,"equipment_traits":{"hk":"lv_duriban_cloth","kind":"floor","w":2,"d":2,"cat":"좌석·탁자","grade":3,"top":0.46},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_duriban_feast","item_name":"한 상 차린 두리반","category":"furniture","tier":3,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":15,"equipment_traits":{"hk":"lv_duriban_feast","kind":"floor","w":2,"d":2,"cat":"좌석·탁자","grade":3},"tradeable":true,"reference_price":0,"stack_size":1},{"item_id":"hf_lv_longtable_feast","item_name":"잔치 차린 긴 탁자","category":"furniture","tier":3,"description":"별채 가구 · 좌석·탁자. 별채에 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","stackable":false,"minimum_level":15,"equipment_traits":{"hk":"lv_longtable_feast","kind":"floor","w":2,"d":1,"cat":"좌석·탁자","grade":3,"cabin":true},"tradeable":true,"reference_price":0,"stack_size":1}]$J$::jsonb) as x(item_id text, item_name text, category text, tier int, description text, stackable boolean, minimum_level int, equipment_traits jsonb, tradeable boolean, reference_price bigint, stack_size int)
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, minimum_level = excluded.minimum_level,
  equipment_traits = excluded.equipment_traits, tradeable = excluded.tradeable;
insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_location, description, minimum_level, recipe_difficulty, craft_field, required_tool_tier, quality_bonus, required_skill, required_skill_rank)
select x.recipe_id, x.recipe_name, x.output_item, x.output_qty, x.ingredients, x.required_location, x.description, x.minimum_level, x.recipe_difficulty, x.craft_field, 1, 0, null, 1
  from jsonb_to_recordset($J$[{"recipe_id":"r_hf_lv_jangchim","recipe_name":"장침과 사방침 만들기","output_item":"hf_lv_jangchim","output_qty":1,"ingredients":{"silk":1,"river_reed":3},"required_location":null,"description":"장침과 사방침을(를) 만든다.","minimum_level":1,"recipe_difficulty":1,"craft_field":"weaving"},{"recipe_id":"r_hf_lv_long_bench","recipe_name":"대청 긴 평상 만들기","output_item":"hf_lv_long_bench","output_qty":1,"ingredients":{"wood":6,"resin":1},"required_location":null,"description":"대청 긴 평상을(를) 만든다.","minimum_level":1,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_lv_baduk","recipe_name":"바둑판과 돌통 만들기","output_item":"hf_lv_baduk","output_qty":1,"ingredients":{"wood":4,"resin":1,"ore":2},"required_location":null,"description":"바둑판과 돌통을(를) 만든다.","minimum_level":1,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_lv_yut","recipe_name":"윷판 깔개 만들기","output_item":"hf_lv_yut","output_qty":1,"ingredients":{"river_reed":4,"wood":1},"required_location":null,"description":"윷판 깔개을(를) 만든다.","minimum_level":1,"recipe_difficulty":1,"craft_field":"weaving"},{"recipe_id":"r_hf_lv_tea","recipe_name":"찻상과 다관 만들기","output_item":"hf_lv_tea","output_qty":1,"ingredients":{"wood":3,"lacquer":1,"ore":2},"required_location":null,"description":"찻상과 다관을(를) 만든다.","minimum_level":1,"recipe_difficulty":1,"craft_field":"artifice"},{"recipe_id":"r_hf_lv_longtable","recipe_name":"대청 긴 탁자 만들기","output_item":"hf_lv_longtable","output_qty":1,"ingredients":{"wood":6,"resin":2},"required_location":null,"description":"대청 긴 탁자을(를) 만든다.","minimum_level":1,"recipe_difficulty":1,"craft_field":"carpentry"},{"recipe_id":"r_hf_lv_soban_meal","recipe_name":"밥상 차린 소반 만들기","output_item":"hf_lv_soban_meal","output_qty":1,"ingredients":{"hf_soban":1,"dish_chestnut_rice":1,"dish_greens":1,"dish_mushroom_soup":1},"required_location":null,"description":"개다리소반을(를) 꾸며 밥상 차린 소반을(를) 만든다.","minimum_level":1,"recipe_difficulty":1,"craft_field":"cooking"},{"recipe_id":"r_hf_lv_boryo","recipe_name":"보료와 안석 만들기","output_item":"hf_lv_boryo","output_qty":1,"ingredients":{"silk":3,"river_reed":4},"required_location":null,"description":"보료와 안석을(를) 만든다.","minimum_level":8,"recipe_difficulty":2,"craft_field":"weaving"},{"recipe_id":"r_hf_lv_gyoui","recipe_name":"등받이 교의 만들기","output_item":"hf_lv_gyoui","output_qty":1,"ingredients":{"lumber":3,"lacquer":1,"silk":1},"required_location":null,"description":"등받이 교의을(를) 만든다.","minimum_level":8,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_lv_mungap","recipe_name":"문갑 만들기","output_item":"hf_lv_mungap","output_qty":1,"ingredients":{"lumber":4,"lacquer":2,"iron_ingot":1},"required_location":null,"description":"문갑을(를) 만든다.","minimum_level":8,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_lv_shelf","recipe_name":"장식 선반 만들기","output_item":"hf_lv_shelf","output_qty":1,"ingredients":{"lumber":4,"lacquer":1},"required_location":null,"description":"장식 선반을(를) 만든다.","minimum_level":8,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_lv_geomungo","recipe_name":"거문고 만들기","output_item":"hf_lv_geomungo","output_qty":1,"ingredients":{"lumber":3,"lacquer":1,"spirit_thread":1},"required_location":null,"description":"거문고을(를) 만든다.","minimum_level":8,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_lv_embroider","recipe_name":"수놓는 틀 만들기","output_item":"hf_lv_embroider","output_qty":1,"ingredients":{"lumber":1,"silk":2,"spirit_thread":1},"required_location":null,"description":"수놓는 틀을(를) 만든다.","minimum_level":8,"recipe_difficulty":2,"craft_field":"weaving"},{"recipe_id":"r_hf_lv_longtable_cloth","recipe_name":"식탁보 깐 긴 탁자 만들기","output_item":"hf_lv_longtable_cloth","output_qty":1,"ingredients":{"hf_lv_longtable":1,"silk":2},"required_location":null,"description":"대청 긴 탁자을(를) 꾸며 식탁보 깐 긴 탁자을(를) 만든다.","minimum_level":8,"recipe_difficulty":2,"craft_field":"weaving"},{"recipe_id":"r_hf_lv_duriban","recipe_name":"대청 둥근 두리반 만들기","output_item":"hf_lv_duriban","output_qty":1,"ingredients":{"lumber":5,"lacquer":2},"required_location":null,"description":"대청 둥근 두리반을(를) 만든다.","minimum_level":8,"recipe_difficulty":2,"craft_field":"carpentry"},{"recipe_id":"r_hf_lv_sunrug","recipe_name":"들창 볕 깔개 만들기","output_item":"hf_lv_sunrug","output_qty":1,"ingredients":{"river_reed":6,"silk":1},"required_location":null,"description":"들창 볕 깔개을(를) 만든다.","minimum_level":8,"recipe_difficulty":2,"craft_field":"weaving"},{"recipe_id":"r_hf_lv_sabang","recipe_name":"사방탁자 만들기","output_item":"hf_lv_sabang","output_qty":1,"ingredients":{"lumber":3,"reinforced_lumber":2,"lacquer":1},"required_location":null,"description":"사방탁자을(를) 만든다.","minimum_level":15,"recipe_difficulty":3,"craft_field":"carpentry"},{"recipe_id":"r_hf_lv_clock","recipe_name":"대청 괘종 만들기","output_item":"hf_lv_clock","output_qty":1,"ingredients":{"reinforced_lumber":1,"iron_ingot":3,"mirror_shard":1},"required_location":null,"description":"대청 괘종을(를) 만든다.","minimum_level":15,"recipe_difficulty":3,"craft_field":"artifice"},{"recipe_id":"r_hf_lv_mirror","recipe_name":"거울 경대 만들기","output_item":"hf_lv_mirror","output_qty":1,"ingredients":{"lacquer":3,"mirror_shard":1,"reinforced_lumber":1},"required_location":null,"description":"거울 경대을(를) 만든다.","minimum_level":15,"recipe_difficulty":3,"craft_field":"artifice"},{"recipe_id":"r_hf_lv_sabangdeung","recipe_name":"대청 사방등 만들기","output_item":"hf_lv_sabangdeung","output_qty":1,"ingredients":{"reinforced_lumber":1,"fine_paper":2,"spirit_dust":2},"required_location":null,"description":"대청 사방등을(를) 만든다.","minimum_level":15,"recipe_difficulty":3,"craft_field":"artifice"},{"recipe_id":"r_hf_lv_duriban_cloth","recipe_name":"상보 깐 두리반 만들기","output_item":"hf_lv_duriban_cloth","output_qty":1,"ingredients":{"hf_lv_duriban":1,"silk":3,"talisman_thread":1},"required_location":null,"description":"대청 둥근 두리반을(를) 꾸며 상보 깐 두리반을(를) 만든다.","minimum_level":15,"recipe_difficulty":3,"craft_field":"weaving"},{"recipe_id":"r_hf_lv_duriban_feast","recipe_name":"한 상 차린 두리반 만들기","output_item":"hf_lv_duriban_feast","output_qty":1,"ingredients":{"hf_lv_duriban_cloth":1,"dish_chestnut_rice":4,"dish_minari_pancake":2,"dish_lotus_braise":2,"dish_potato_braise":2},"required_location":null,"description":"상보 깐 두리반을(를) 꾸며 한 상 차린 두리반을(를) 만든다.","minimum_level":15,"recipe_difficulty":3,"craft_field":"cooking"},{"recipe_id":"r_hf_lv_longtable_feast","recipe_name":"잔치 차린 긴 탁자 만들기","output_item":"hf_lv_longtable_feast","output_qty":1,"ingredients":{"hf_lv_longtable_cloth":1,"dish_sweet_candy":2,"dish_chestnut_rice":2,"dish_mushroom_soup":2,"dish_potato_braise":2},"required_location":null,"description":"식탁보 깐 긴 탁자을(를) 꾸며 잔치 차린 긴 탁자을(를) 만든다.","minimum_level":15,"recipe_difficulty":3,"craft_field":"cooking"}]$J$::jsonb) as x(recipe_id text, recipe_name text, output_item text, output_qty int, ingredients jsonb, required_location text, description text, minimum_level int, recipe_difficulty int, craft_field text)
on conflict (recipe_id) do update set recipe_name = excluded.recipe_name, ingredients = excluded.ingredients, required_location = excluded.required_location,
  minimum_level = excluded.minimum_level, description = excluded.description, recipe_difficulty = excluded.recipe_difficulty, craft_field = excluded.craft_field;
update public.world_item_catalog i set reference_price = greatest(1,
    ceil(1.1 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)))
 where i.item_id in (select jsonb_array_elements_text($J$["hf_lv_jangchim","hf_lv_long_bench","hf_lv_baduk","hf_lv_yut","hf_lv_tea","hf_lv_longtable","hf_lv_soban_meal","hf_lv_boryo","hf_lv_gyoui","hf_lv_mungap","hf_lv_shelf","hf_lv_geomungo","hf_lv_embroider","hf_lv_longtable_cloth","hf_lv_duriban","hf_lv_sunrug","hf_lv_sabang","hf_lv_clock","hf_lv_mirror","hf_lv_sabangdeung","hf_lv_duriban_cloth","hf_lv_duriban_feast","hf_lv_longtable_feast"]$J$::jsonb));
update public.world_item_catalog i set reference_price = greatest(1,
    ceil(1.1 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)))
 where i.item_id in (select jsonb_array_elements_text($J$["hf_lv_jangchim","hf_lv_long_bench","hf_lv_baduk","hf_lv_yut","hf_lv_tea","hf_lv_longtable","hf_lv_soban_meal","hf_lv_boryo","hf_lv_gyoui","hf_lv_mungap","hf_lv_shelf","hf_lv_geomungo","hf_lv_embroider","hf_lv_longtable_cloth","hf_lv_duriban","hf_lv_sunrug","hf_lv_sabang","hf_lv_clock","hf_lv_mirror","hf_lv_sabangdeung","hf_lv_duriban_cloth","hf_lv_duriban_feast","hf_lv_longtable_feast"]$J$::jsonb));
update public.world_item_catalog i set reference_price = greatest(1,
    ceil(1.1 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int * 1.0 / greatest(1, cr.output_qty)) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)))
 where i.item_id in (select jsonb_array_elements_text($J$["hf_lv_jangchim","hf_lv_long_bench","hf_lv_baduk","hf_lv_yut","hf_lv_tea","hf_lv_longtable","hf_lv_soban_meal","hf_lv_boryo","hf_lv_gyoui","hf_lv_mungap","hf_lv_shelf","hf_lv_geomungo","hf_lv_embroider","hf_lv_longtable_cloth","hf_lv_duriban","hf_lv_sunrug","hf_lv_sabang","hf_lv_clock","hf_lv_mirror","hf_lv_sabangdeung","hf_lv_duriban_cloth","hf_lv_duriban_feast","hf_lv_longtable_feast"]$J$::jsonb));
insert into public.world_furniture_sources(source, item_id, chance) select x.source, x.item_id, x.chance from jsonb_to_recordset($J$[{"source":"drop_normal","item_id":"hf_lv_boryo","chance":1},{"source":"drop_normal","item_id":"hf_lv_gyoui","chance":1},{"source":"drop_normal","item_id":"hf_lv_mungap","chance":1},{"source":"drop_normal","item_id":"hf_lv_shelf","chance":1},{"source":"drop_normal","item_id":"hf_lv_geomungo","chance":1},{"source":"drop_normal","item_id":"hf_lv_embroider","chance":1},{"source":"drop_normal","item_id":"hf_lv_duriban","chance":1},{"source":"drop_normal","item_id":"hf_lv_sunrug","chance":1},{"source":"drop_guardian","item_id":"hf_lv_sabang","chance":1},{"source":"expedition","item_id":"hf_lv_sabang","chance":1},{"source":"drop_guardian","item_id":"hf_lv_clock","chance":1},{"source":"expedition","item_id":"hf_lv_clock","chance":1},{"source":"drop_guardian","item_id":"hf_lv_mirror","chance":1},{"source":"expedition","item_id":"hf_lv_mirror","chance":1},{"source":"drop_guardian","item_id":"hf_lv_sabangdeung","chance":1},{"source":"expedition","item_id":"hf_lv_sabangdeung","chance":1}]$J$::jsonb) as x(source text, item_id text, chance numeric)
 where not exists (select 1 from public.world_furniture_sources s where s.source = x.source and s.item_id = x.item_id);
insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select x.shop_id, x.item_id, (select greatest(1, i.reference_price) from public.world_item_catalog i where i.item_id = x.item_id), 0, 10, null
  from jsonb_to_recordset($J$[{"shop_id":"capital_market","item_id":"hf_lv_jangchim"},{"shop_id":"astral_market","item_id":"hf_lv_jangchim"},{"shop_id":"frontier_market","item_id":"hf_lv_long_bench"},{"shop_id":"night_office_store","item_id":"hf_lv_long_bench"},{"shop_id":"north_market","item_id":"hf_lv_baduk"},{"shop_id":"river_market","item_id":"hf_lv_baduk"},{"shop_id":"south_market","item_id":"hf_lv_yut"},{"shop_id":"underworld_market","item_id":"hf_lv_yut"},{"shop_id":"capital_market","item_id":"hf_lv_tea"},{"shop_id":"astral_market","item_id":"hf_lv_tea"},{"shop_id":"frontier_market","item_id":"hf_lv_longtable"},{"shop_id":"night_office_store","item_id":"hf_lv_longtable"}]$J$::jsonb) as x(shop_id text, item_id text)
on conflict (shop_id, item_id) do update set base_price = excluded.base_price;
do $c$ begin
  if exists (select 1 from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x where cr.recipe_id like 'r\_hf\_lv\_%' and not exists (select 1 from public.world_item_catalog m where m.item_id = x.key)) then raise exception '거실 가구 재료가 없습니다'; end if;
  if exists (select 1 from public.world_item_catalog i where i.item_id in (select jsonb_array_elements_text($J$["hf_lv_jangchim","hf_lv_long_bench","hf_lv_baduk","hf_lv_yut","hf_lv_tea","hf_lv_longtable","hf_lv_soban_meal","hf_lv_boryo","hf_lv_gyoui","hf_lv_mungap","hf_lv_shelf","hf_lv_geomungo","hf_lv_embroider","hf_lv_longtable_cloth","hf_lv_duriban","hf_lv_sunrug","hf_lv_sabang","hf_lv_clock","hf_lv_mirror","hf_lv_sabangdeung","hf_lv_duriban_cloth","hf_lv_duriban_feast","hf_lv_longtable_feast"]$J$::jsonb)) and i.reference_price < 1) then raise exception '거실 가구 시세'; end if;
end $c$;

select set_config('yh.unit', 'masil', true);
lock table public.world_characters in access exclusive mode;
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

create or replace function public.world_masil_rules()
 returns jsonb language plpgsql immutable set search_path to '' as $f$
begin
  return '{
    "per_day": 1, "hours": 4, "guests": 3, "active_days": 2, "affinity": 3, "pat": 1, "feed": 1, "food": "pet_food", "show": 5, "titles": [5, 15, 30],
    "notes": {
      "head": "{집}님 {곳}에 다녀왔습니다.",
      "place": {"yard": "마당", "house": "별채"},
      "furn": ["{가구} 곁에서 한참을 놀다 왔는지, 털 끝에 낯선 집 냄새가 배어 있습니다.", "{가구} 쪽을 자꾸 돌아보는 걸 보니, 거기가 꽤 마음에 들었던 모양입니다."],
      "pat": ["그 집 주인이 쓰다듬어 주었는지, 돌아와서도 머리를 내밀며 눈을 가늘게 뜹니다.", "정수리 털이 반들반들합니다. 누군가 한참 쓰다듬어 준 듯합니다."],
      "fed": ["배를 두둑이 채우고 왔는지, 돌아오자마자 꾸벅꾸벅 졸기 시작합니다.", "입가에 무언가 먹은 흔적이 남아 있습니다. 슬쩍 닦아 주자 꼬리를 흔듭니다."],
      "met": ["다른 손님 동무를 만나고 왔는지, 대문 쪽을 몇 번이나 돌아봅니다.", "낯선 동무와 뛰어놀았는지 숨을 고르며 발을 동동 구릅니다."],
      "none": ["낯선 집을 한 바퀴 돌고 왔는지, 발바닥에 흙이 묻어 있습니다.", "남의 집 볕을 조용히 쬐다 왔는지 털이 보송보송합니다."]
    }
  }'::jsonb;
end $f$;

create table if not exists public.world_pet_visits (
  id bigserial primary key,
  owner_id uuid not null, pet_id text not null, home_id uuid not null,
  at timestamptz not null default now(), until timestamptz not null, day date not null,
  done_at timestamptz, was jsonb not null default '{}'::jsonb, log jsonb not null default '{}'::jsonb, note text, first boolean not null default false);
create index if not exists idx_world_pet_visits_owner on public.world_pet_visits (owner_id, at desc);
create index if not exists idx_world_pet_visits_home on public.world_pet_visits (home_id, until) where done_at is null;
create table if not exists public.world_pet_visit_book (
  owner_id uuid primary key, homes jsonb not null default '[]'::jsonb, updated_at timestamptz not null default now());
alter table public.world_pet_visits enable row level security;
alter table public.world_pet_visit_book enable row level security;
revoke all on public.world_pet_visits, public.world_pet_visit_book from public, anon, authenticated;
revoke all on sequence public.world_pet_visits_id_seq from public, anon, authenticated;

create or replace function public.world_pet_masil_settle(p_uid uuid)
 returns integer language plpgsql security definer set search_path to '' as $f$
declare v public.world_pet_visits%rowtype; ru jsonb := public.world_masil_rules(); h public.world_housing%rowtype; nm text; fu text; met boolean; parts text[]; lines jsonb;
  bk jsonb; nw boolean; n int := 0; grew boolean := false; pick text; rm text;
begin
  if p_uid is null then return 0; end if;
  for v in select * from public.world_pet_visits where owner_id = p_uid and done_at is null and until <= now() order by id for update skip locked loop
    select * into h from public.world_housing where owner_id = v.home_id;
    nm := (select character_name from public.world_characters where owner_id = v.home_id);
    rm := public.world_pet_masil_room(v.home_id)::text;
    fu := (select c.item_name from jsonb_array_elements(coalesce(h.items, '[]'::jsonb)) x join public.world_item_catalog c on c.item_id = 'hf_' || (x ->> 'k')
            where coalesce(x ->> 'm', '0') = rm order by (c.equipment_traits ? 'pet') desc, random() limit 1);
    met := exists (select 1 from public.world_pet_visits o where o.home_id = v.home_id and o.owner_id <> v.owner_id and o.at < v.until and o.until > v.at);
    parts := array[replace(replace(ru -> 'notes' ->> 'head', '{집}', coalesce(nm, '어느 조사원')), '{곳}', ru -> 'notes' -> 'place' ->> case when rm = '3' then 'yard' else 'house' end)];
    foreach pick in array array['pat', 'fed', 'met', 'furn'] loop
      exit when array_length(parts, 1) >= 3;
      if (pick = 'pat' and (v.log ->> 'pat') is not null) or (pick = 'fed' and (v.log ->> 'fed') is not null) or (pick = 'met' and met) or (pick = 'furn' and fu is not null) then
        lines := ru -> 'notes' -> pick;
        parts := parts || replace(lines ->> (floor(random() * jsonb_array_length(lines)))::int, '{가구}', '「' || coalesce(fu, '') || '」');
      end if;
    end loop;
    if array_length(parts, 1) = 1 then lines := ru -> 'notes' -> 'none'; parts := parts || (lines ->> (floor(random() * jsonb_array_length(lines)))::int); end if;
    insert into public.world_pet_visit_book(owner_id) values (p_uid) on conflict (owner_id) do nothing;
    select homes into bk from public.world_pet_visit_book where owner_id = p_uid for update;
    nw := not (bk ? v.home_id::text);
    if nw then update public.world_pet_visit_book set homes = homes || to_jsonb(v.home_id::text), updated_at = now() where owner_id = p_uid; grew := true; end if;
    update public.world_pets set affinity = least(300, affinity + (ru ->> 'affinity')::int) where owner_id = p_uid and pet_id = v.pet_id;
    if (v.was ->> 'profile')::boolean and not exists (select 1 from public.world_pet_profile f where f.owner_id = p_uid) then
      insert into public.world_pet_profile(owner_id, pet_id, set_at) values (p_uid, v.pet_id, now());
    elsif v.was ? 'room' and not exists (select 1 from public.world_pet_profile f where f.owner_id = p_uid and f.pet_id = v.pet_id)
      and (select (public.world_pet_slot_info(p_uid) ->> 'used')::int < (public.world_pet_slot_info(p_uid) ->> 'cap')::int) then
      insert into public.world_housing_pets(keeper_id, pet_id, room, set_at) values (p_uid, v.pet_id, coalesce((v.was ->> 'room')::int, 0), now()) on conflict do nothing;
    end if;
    update public.world_pet_visits set done_at = now(), note = array_to_string(parts, ' '), first = nw, log = log || jsonb_build_object('met', met, 'furn', fu, 'home', nm, 'room', rm::int) where id = v.id;
    n := n + 1;
  end loop;
  if grew then perform public.world_title_award_check(p_uid, 'home'); perform public.world_pet_skin_check(p_uid, 'masil'); end if;
  return n;
end $f$;

create or replace function public.world_pet_masil_brief(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to '' as $f$
declare ru jsonb := public.world_masil_rules(); today date := public.world_housing_today();
begin
  return jsonb_build_object(
    'left', greatest(0, (ru ->> 'per_day')::int - (select count(*) from public.world_pet_visits v where v.owner_id = p_uid and v.day = today)::int),
    'hours', (ru ->> 'hours')::int,
    'book', coalesce((select jsonb_array_length(b.homes) from public.world_pet_visit_book b where b.owner_id = p_uid), 0),
    'out', (select coalesce(jsonb_agg(jsonb_build_object('pet', v.pet_id, 'home', c.character_name, 'until', v.until, 'back', v.until <= now()) order by v.at), '[]'::jsonb)
      from public.world_pet_visits v left join public.world_characters c on c.owner_id = v.home_id where v.owner_id = p_uid and v.done_at is null),
    'notes', (select coalesce(jsonb_agg(jsonb_build_object('pet', x.pet_id, 'note', x.note, 'at', x.done_at, 'first', x.first, 'home', x.log ->> 'home') order by x.done_at desc), '[]'::jsonb)
      from (select * from public.world_pet_visits v where v.owner_id = p_uid and v.done_at is not null order by v.done_at desc limit (ru ->> 'show')::int) x));
end $f$;

create or replace function public.world_pet_masil_room(p_home uuid)
 returns integer language plpgsql stable security definer set search_path to '' as $f$
begin
  return (select case when h.rooms ? '3' then 3 else 0 end from public.world_housing h where h.owner_id = p_home);
end $f$;

create or replace function public.world_pet_masil_guests(p_home uuid)
 returns jsonb language plpgsql stable security definer set search_path to '' as $f$
begin
  return (select coalesce(jsonb_agg(jsonb_build_object('owner', v.owner_id, 'owner_name', c.character_name, 'id', v.pet_id, 'name', s.pet_name, 'nick', p.nickname,
      'adult', public.world_pet_look_adult(p.affinity, p.baby_look), 'skin', p.skin, 'until', v.until, 'room', public.world_pet_masil_room(p_home), 'pat', (v.log ->> 'pat') is not null, 'fed', (v.log ->> 'fed') is not null) order by v.at), '[]'::jsonb)
    from public.world_pet_visits v join public.world_pets p on p.owner_id = v.owner_id and p.pet_id = v.pet_id join public.world_pet_species s on s.pet_id = v.pet_id
    left join public.world_characters c on c.owner_id = v.owner_id
   where v.home_id = p_home and v.done_at is null and v.until > now());
end $f$;

create or replace function public.world_pet_masil(p_act text, p_pet text default null, p_owner uuid default null)
 returns jsonb language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_masil_rules(); today date := public.world_housing_today(); home uuid; tgt uuid; nm text; pn text;
  vr public.world_pet_visits%rowtype; c public.world_characters%rowtype; inv jsonb; fd text; was jsonb; bk jsonb; pl text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_act not in ('view', 'send', 'pat', 'feed') then raise exception '알 수 없는 일입니다.'; end if;
  perform public.world_pet_masil_settle(uid);
  if p_act = 'view' then return public.world_pet_masil_brief(uid); end if;
  perform public.world_seal_guard();
  if p_act = 'send' then
    perform pg_advisory_xact_lock(hashtext('yh_pet_slot:' || uid::text));
    select coalesce(p.nickname, s.pet_name) into pn from public.world_housing_pets hp join public.world_pets p on p.owner_id = hp.keeper_id and p.pet_id = hp.pet_id
      join public.world_pet_species s on s.pet_id = hp.pet_id where hp.keeper_id = uid and hp.pet_id = p_pet;
    if pn is null then raise exception '별채에 둔 동무만 마실을 보낼 수 있습니다.' using hint = 'masil_pet'; end if;
    if (select count(*) from public.world_pet_visits v where v.owner_id = uid and v.day = today) >= (ru ->> 'per_day')::int then
      raise exception '오늘은 마실을 더 보낼 수 없습니다(하루 %번).', ru ->> 'per_day' using hint = 'masil_day'; end if;
    home := public.world_housing_home(uid);
    select homes into bk from public.world_pet_visit_book where owner_id = uid;
    bk := coalesce(bk, '[]'::jsonb);
    select h.owner_id into tgt from public.world_housing h join public.world_characters hc on hc.owner_id = h.owner_id
     where public.world_housing_home(h.owner_id) = h.owner_id and h.owner_id <> home and not coalesce(hc.is_dead, false)
       and public.world_housing_can_view(uid, h.owner_id, h.gate) is null
       and (select count(*) from public.world_pet_visits o where o.home_id = h.owner_id and o.done_at is null and o.until > now()) < (ru ->> 'guests')::int
     order by (hc.updated_at > now() - make_interval(days => (ru ->> 'active_days')::int)
               or exists (select 1 from public.world_characters mc where mc.owner_id = public.world_housing_mate(h.owner_id) and mc.updated_at > now() - make_interval(days => (ru ->> 'active_days')::int))) desc,
              (bk ? h.owner_id::text), random() limit 1;
    if tgt is null then raise exception '지금은 놀러 갈 별채가 없습니다. 별채를 연 조사원이 늘면 다시 보내 보세요.' using hint = 'masil_none'; end if;
    was := jsonb_build_object('room', (select hp.room from public.world_housing_pets hp where hp.keeper_id = uid and hp.pet_id = p_pet));
    delete from public.world_housing_pets where keeper_id = uid and pet_id = p_pet;
    insert into public.world_pet_visits(owner_id, pet_id, home_id, until, day, was) values (uid, p_pet, tgt, now() + make_interval(hours => (ru ->> 'hours')::int), today, was);
    nm := (select character_name from public.world_characters where owner_id = tgt);
    pl := ru -> 'notes' -> 'place' ->> case when public.world_pet_masil_room(tgt) = 3 then 'yard' else 'house' end;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    select u, 'masil_arrive', '마실 손님', c2.character_name || '님의 동무 ' || public.world_josa(pn, '이', '가') || ' ' || pl || '에 놀러 왔습니다.', jsonb_build_object('home', tgt, 'owner', uid, 'pet', p_pet)
      from unnest(array[tgt, public.world_housing_mate(tgt)]) u, public.world_characters c2 where u is not null and c2.owner_id = uid;
    return jsonb_build_object('ok', true, 'pet', p_pet, 'home', nm, 'until', now() + make_interval(hours => (ru ->> 'hours')::int),
      'content', public.world_josa(pn, '이', '가') || ' ' || nm || '님 ' || public.world_josa(pl, '으로', '로') || ' 마실을 나갔습니다. ' || (ru ->> 'hours') || '시간 뒤에 돌아옵니다.');
  end if;
  home := public.world_housing_home(uid);
  select * into vr from public.world_pet_visits where owner_id = p_owner and pet_id = p_pet and home_id = home and done_at is null and until > now() for update;
  if not found then raise exception '놀러 온 손님 동무가 아닙니다.' using hint = 'masil_gone'; end if;
  pn := (select coalesce(p.nickname, s.pet_name) from public.world_pets p join public.world_pet_species s using (pet_id) where p.owner_id = p_owner and p.pet_id = p_pet);
  if p_act = 'pat' then
    if (vr.log ->> 'pat') is not null then raise exception '이번 마실에는 이미 쓰다듬어 주었습니다.'; end if;
    update public.world_pet_visits set log = log || jsonb_build_object('pat', uid) where id = vr.id;
    update public.world_pets set affinity = least(300, affinity + (ru ->> 'pat')::int) where owner_id = p_owner and pet_id = p_pet;
    return jsonb_build_object('ok', true, 'act', 'pat', 'content', public.world_josa(pn, '이', '가') || ' 눈을 가늘게 뜨고 손에 머리를 비빕니다.');
  end if;
  if (vr.log ->> 'fed') is not null then raise exception '이번 마실에는 이미 먹이를 주었습니다.'; end if;
  fd := ru ->> 'food';
  select * into c from public.world_characters where owner_id = uid for update;
  inv := coalesce(c.inventory, '{}'::jsonb);
  if coalesce((inv ->> fd)::int, 0) < 1 then raise exception '%이(가) 필요합니다.', (select item_name from public.world_item_catalog where item_id = fd) using hint = 'masil_food'; end if;
  perform public.world_item_give_guard(uid, fd, (inv ->> fd)::int, 1);
  inv := jsonb_set(inv, array[fd], to_jsonb((inv ->> fd)::int - 1));
  if (inv ->> fd)::int <= 0 then inv := inv - fd; end if;
  update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
  update public.world_pet_visits set log = log || jsonb_build_object('fed', uid) where id = vr.id;
  update public.world_pets set affinity = least(300, affinity + (ru ->> 'feed')::int) where owner_id = p_owner and pet_id = p_pet;
  return jsonb_build_object('ok', true, 'act', 'feed', 'inventory', inv, 'content', public.world_josa(pn, '이', '가') || ' 먹이를 맛있게 먹고 꼬리를 흔듭니다.');
end $f$;

do $g$ declare f text; x text; begin
  foreach f in array array['public.world_masil_rules()', 'public.world_pet_masil_settle(uuid)', 'public.world_pet_masil_brief(uuid)', 'public.world_pet_masil_guests(uuid)', 'public.world_pet_masil_room(uuid)', 'public.world_pet_masil(text,text,uuid)'] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop execute format('grant execute on function %s to %I', f, x); end loop;
  end loop;
  grant execute on function public.world_pet_masil(text, text, uuid) to authenticated;
end $g$;
do $g$ declare x text; begin
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' loop
    execute format('grant select on public.world_pet_visits, public.world_pet_visit_book to %I', x);
    if to_regclass('public.world_beast_kinder') is not null then execute format('grant select on public.world_beast_kinder to %I', x); end if;
  end loop;
end $g$;

select pg_temp.yh_fix('world_housing_snapshot', array[
  $a$    if role = 'owner' then perform public.world_housing_stair_keep(own); end if;$a$,
  $a$    perform public.world_pet_masil_settle(uid);
    if role = 'owner' then perform public.world_housing_stair_keep(own); end if;$a$,
  $a$'pets', public.world_housing_pets_view(own, uid),$a$,
  $a$'pets', public.world_housing_pets_view(own, uid), 'guests', public.world_pet_masil_guests(own),$a$]);
select pg_temp.yh_fix('world_pet_snapshot', array[
  $a$'skin_book', public.world_pet_skin_book(uid),$a$,
  $a$'skin_book', public.world_pet_skin_book(uid), 'masil', public.world_pet_masil_brief(uid),$a$]);
select pg_temp.yh_fix('world_home_rule_count', array[
  $a$    when 'open' then (select count(*) from public.world_housing where owner_id = p_owner)$a$,
  $a$    when 'masil' then (select coalesce(jsonb_array_length(homes), 0) from public.world_pet_visit_book where owner_id = p_owner)
    when 'open' then (select count(*) from public.world_housing where owner_id = p_owner)$a$]);
select pg_temp.yh_fix('world_notify_group', array[
  $a$'pet_new', 'drawing_gift', 'outfit_gift')$a$,
  $a$'pet_new', 'drawing_gift', 'outfit_gift', 'masil_arrive')$a$]);
select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$  delete from public.world_mount_last where owner_id = p_uid;$a$,
  $a$  delete from public.world_mount_last where owner_id = p_uid;
  delete from public.world_pet_visits where owner_id = p_uid;
  delete from public.world_pet_visit_book where owner_id = p_uid;$a$]);

do $d$
declare kc text := case when to_regclass('public.world_beast_kinder') is not null then ' or exists (select 1 from public.world_beast_kinder k where k.owner_id = uid and k.pet_id = p_pet)' else '' end;
  chk text;
begin
  chk := $a$if nm is null then raise exception '함께하는 동무가 아닙니다.'; end if;$a$;
  perform pg_temp.yh_fix('world_pet_place', array[chk, chk || $a$
  perform public.world_pet_masil_settle(uid);
  if exists (select 1 from public.world_pet_visits v where v.owner_id = uid and v.pet_id = p_pet and v.done_at is null)$a$ || kc || $a$ then
    raise exception '%은(는) 지금 다른 곳에 나가 있습니다(마실·동무 유치원). 돌아온 뒤에 둘 수 있습니다.', nm using hint = 'pet_away'; end if;$a$]);
  perform pg_temp.yh_fix('world_pet_profile_set', array[chk, chk || $a$
  perform public.world_pet_masil_settle(uid);
  if exists (select 1 from public.world_pet_visits v where v.owner_id = uid and v.pet_id = p_pet and v.done_at is null)$a$ || kc || $a$ then
    raise exception '%은(는) 지금 다른 곳에 나가 있습니다(마실·동무 유치원). 돌아온 뒤에 데리고 다닐 수 있습니다.', nm using hint = 'pet_away'; end if;$a$]);
  if to_regprocedure('public.world_beast_act(text,jsonb)') is not null then
    perform pg_temp.yh_fix('world_beast_act(text,jsonb)', array[
      $a$then raise exception '내 동무만 맡길 수 있습니다.'; end if;$a$,
      $a$then raise exception '내 동무만 맡길 수 있습니다.'; end if;
    perform public.world_pet_masil_settle(uid);
    if exists (select 1 from public.world_pet_visits v where v.owner_id = uid and v.pet_id = it and v.done_at is null) then raise exception '마실을 나간 동무는 맡길 수 없습니다.' using hint = 'pet_away'; end if;$a$]);
  end if;
end $d$;

insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired) values
 ('mv_5', '마실 다니는 동무', 'heart', '동무가 다른 집 별채 다섯 곳을 기억한다.', '동무가 마실로 처음 가 본 별채가 5곳이 된다', '{}', true, false, '{"home":"masil","n":5}', 4111, '별채', 1, false),
 ('mv_15', '골목을 아는 동무', 'heart', '어느 대문이 열려 있는지 동무가 먼저 안다.', '동무가 마실로 처음 가 본 별채가 15곳이 된다', '{}', true, false, '{"home":"masil","n":15}', 4112, '별채', 2, false),
 ('mv_30', '온 동네 손님', 'heart', '서른 집 어디서나 반기는 얼굴이다.', '동무가 마실로 처음 가 본 별채가 30곳이 된다', '{}', true, false, '{"home":"masil","n":30}', 4113, '별채', 3, false)
on conflict (title_key) do nothing;

create or replace function pg_temp.yh_ms_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_ms_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, case when (select l.lanname from pg_proc f join pg_language l on l.oid = f.prolang where f.oid = p_fn) = 'plpgsql'
    then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;
select pg_temp.yh_fix('world_pet_skin_prog(uuid,jsonb,jsonb)', array[
  $a$  elsif by_ = 'catch' then$a$,
  $a$  elsif by_ = 'masil' then
    select coalesce(jsonb_array_length(b.homes), 0) into v from public.world_pet_visit_book b where b.owner_id = p_uid;
  elsif by_ = 'catch' then$a$]);
select pg_temp.yh_ms_setjson('public.world_pet_skin_rules()'::regprocedure, jsonb_set(public.world_pet_skin_rules(), '{skins}', (public.world_pet_skin_rules() -> 'skins') || '{
  "masil_white_eye": {"pet": "snow_tit", "name": "동박새", "how": "earn", "by": "masil", "n": 5, "src": "동무가 마실로 처음 다녀온 별채 5곳"},
  "masil_anteater": {"pet": "baby_tapir", "name": "아기 개미핥기", "how": "earn", "by": "masil", "n": 15, "src": "동무가 마실로 처음 다녀온 별채 15곳"},
  "masil_arctic_fox": {"pet": "pink_pomeranian", "name": "아기 북극여우", "how": "earn", "by": "masil", "n": 30, "src": "동무가 마실로 처음 다녀온 별채 30곳"}
}'::jsonb));
create index if not exists idx_world_pet_visits_home_all on public.world_pet_visits (home_id);
select pg_temp.yh_fix('world_pet_skin_prog(uuid,jsonb,jsonb)', array[
  $a$  elsif by_ = 'masil' then$a$,
  $a$  elsif by_ = 'masil_trips' then
    select count(*) into v from public.world_pet_visits x where x.owner_id = p_uid and x.done_at is not null;
  elsif by_ = 'masil_guests' then
    select count(*) into v from public.world_pet_visits x where x.home_id in (p_uid, public.world_housing_home(p_uid)) and x.owner_id <> p_uid;
  elsif by_ = 'masil' then$a$]);
select pg_temp.yh_fix('world_pet_masil_settle(uuid)', array[
  $a$  if grew then perform public.world_title_award_check(p_uid, 'home'); perform public.world_pet_skin_check(p_uid, 'masil'); end if;$a$,
  $a$  if grew then perform public.world_title_award_check(p_uid, 'home'); perform public.world_pet_skin_check(p_uid, 'masil'); end if;
  if n > 0 then perform public.world_pet_skin_check(p_uid, 'masil_trips'); end if;$a$]);
select pg_temp.yh_fix('world_pet_masil(text,text,uuid)', array[
  $a$    nm := (select character_name from public.world_characters where owner_id = tgt);$a$,
  $a$    perform public.world_pet_skin_check(u, 'masil_guests') from unnest(array[tgt, public.world_housing_mate(tgt)]) u where u is not null;
    nm := (select character_name from public.world_characters where owner_id = tgt);$a$]);
select pg_temp.yh_ms_setjson('public.world_pet_skin_rules()'::regprocedure, jsonb_set(public.world_pet_skin_rules(), '{skins}', (public.world_pet_skin_rules() -> 'skins') || '{
  "masil_leopard_cat": {"pet": "ink_cat", "name": "아기 삵", "how": "earn", "by": "masil_trips", "n": 10, "src": "동무가 마실을 10번 다녀옴"},
  "masil_jindo": {"pet": "neun_puppy", "name": "아기 진돗개", "how": "earn", "by": "masil_trips", "n": 25, "src": "동무가 마실을 25번 다녀옴"},
  "masil_owlet": {"pet": "little_hawk", "name": "아기 부엉이", "how": "earn", "by": "masil_trips", "n": 50, "src": "동무가 마실을 50번 다녀옴"},
  "masil_flying_squirrel": {"pet": "ug_whitenight_bat", "name": "아기 하늘다람쥐", "how": "earn", "by": "masil_trips", "n": 80, "src": "동무가 마실을 80번 다녀옴"},
  "masil_crayfish": {"pet": "baby_scorpion", "name": "아기 가재", "how": "earn", "by": "masil_trips", "n": 120, "src": "동무가 마실을 120번 다녀옴"},
  "masil_bumblebee": {"pet": "bee_trio", "name": "호박벌", "how": "earn", "by": "masil_guests", "n": 5, "src": "내 별채에 마실 손님 동무가 5마리 놀러 옴"},
  "masil_alpaca": {"pet": "baby_girin", "name": "아기 알파카", "how": "earn", "by": "masil_guests", "n": 15, "src": "내 별채에 마실 손님 동무가 15마리 놀러 옴"},
  "masil_red_panda": {"pet": "ug_brush_panda", "name": "아기 레서판다", "how": "earn", "by": "masil_guests", "n": 30, "src": "내 별채에 마실 손님 동무가 30마리 놀러 옴"},
  "masil_snow_leopard": {"pet": "baby_jangsanbeom", "name": "아기 눈표범", "how": "earn", "by": "masil_guests", "n": 60, "src": "내 별채에 마실 손님 동무가 60마리 놀러 옴"},
  "masil_pangolin": {"pet": "ug_tally_hedgehog", "name": "아기 천산갑", "how": "earn", "by": "masil_guests", "n": 100, "src": "내 별채에 마실 손님 동무가 100마리 놀러 옴"}
}'::jsonb));

select set_config('yh.unit', 'lantern_pack', true);
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;
lock table public.world_characters in access exclusive mode;

do $$
begin
  execute format('create or replace function public.world_mentor_rules() returns jsonb language plpgsql immutable set search_path = '''' as $f$ begin return %L::jsonb; end $f$',
    (public.world_mentor_rules() - 'gift') || jsonb_build_object('gift', $j${"packs": [{"key": "small", "name": "작은 꾸러미", "price": 250, "items": {"travel_ration": 3}, "gil": 0, "merit": 1}, {"key": "road", "name": "길 채비 꾸러미", "price": 800, "items": {"travel_ration": 4, "fish_porridge": 2, "tonic_hq": 2}, "gil": 0, "merit": 2}, {"key": "hearty", "name": "든든 꾸러미", "price": 2000, "items": {"dried_croaker_hq": 3, "fish_porridge": 3, "tonic_hq": 4, "ward_talisman_hq": 2, "spirit_qi_pill_hq": 1}, "gil": 0, "merit": 4}, {"key": "big", "name": "큰 꾸러미", "price": 5000, "items": {"travel_ration": 6, "dried_croaker_hq": 4, "tonic_hq": 6, "spirit_qi_pill_hq": 3, "ward_talisman_hq": 3, "revival_charm": 1, "tk_bundle": 2}, "gil": 1000, "merit": 8}, {"key": "rare", "name": "귀한 꾸러미", "price": 20000, "items": {"travel_ration": 10, "dried_croaker_hq": 6, "tonic_hq": 10, "spirit_qi_pill_hq": 5, "ward_talisman_hq": 5, "revival_charm": 2, "repair_kit_hq": 3, "rejuv_pill_hq": 2, "tk_bundle": 3}, "gil": 3000, "merit": 20}, {"key": "feast", "name": "잔칫상 꾸러미", "price": 50000, "feast": true, "n": 5, "each": "hearty", "gil": 3000, "merit": 40, "items": {"dried_croaker_hq": 3, "fish_porridge": 3, "tonic_hq": 4, "ward_talisman_hq": 2, "spirit_qi_pill_hq": 1}}], "buy_day": 3, "feast_day": 1, "recv_day": 2, "recv_week": 10, "recv_feast_day": 1, "max_lv": 40, "active_days": 2, "poor_n": 3, "wait_days": 3, "recent": 5, "chat": "익명의 선배가 잔칫상을 차려 새내기 {n}에게 꾸러미가 닿았습니다.", "titles": [{"key": "mt_feast1", "n": 1}, {"key": "mt_feast5", "n": 5}, {"key": "mt_feast20", "n": 20}]}$j$::jsonb));
end $$;

create table if not exists public.world_mentor_gifts (
  id bigserial primary key,
  buyer_id uuid not null,
  pack text not null,
  feast_id bigint,
  recv_id uuid,
  refund int not null default 0,
  status text not null default 'wait' check (status in ('wait', 'sent', 'back')),
  created_at timestamptz not null default now(),
  done_at timestamptz
);
create index if not exists idx_world_mentor_gifts_buyer on public.world_mentor_gifts(buyer_id);
create index if not exists idx_world_mentor_gifts_recv on public.world_mentor_gifts(recv_id);
create index if not exists idx_world_mentor_gifts_wait on public.world_mentor_gifts(id) where status = 'wait';
create table if not exists public.world_mentor_gift_day (
  owner_id uuid not null,
  day date not null,
  buys int not null default 0,
  feasts int not null default 0,
  recv int not null default 0,
  recv_feast int not null default 0,
  primary key (owner_id, day)
);
do $g$
declare t text;
begin
  foreach t in array array['world_mentor_gifts', 'world_mentor_gift_day'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to fn_owner_field', t);
  end loop;
  revoke all on sequence public.world_mentor_gifts_id_seq from public, anon, authenticated;
  grant usage on sequence public.world_mentor_gifts_id_seq to fn_owner_field;
end $g$;

create or replace function public.world_mentor_gift_give(p_id bigint)
 returns uuid language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare gr jsonb := public.world_mentor_rules() -> 'gift'; g public.world_mentor_gifts%rowtype; pk jsonb; feast boolean;
  d date := public.world_mentor_today(); wk date := d - (extract(isodow from d)::int - 1);
  rid uuid; mk int; inv jsonb; cap int; room int; k int; spill jsonb := '{}'::jsonb; x record; got text[] := '{}'; v_gil int;
begin
  select * into g from public.world_mentor_gifts where id = p_id and status = 'wait' for update;
  if not found then return null; end if;
  select p into pk from jsonb_array_elements(gr -> 'packs') p where p ->> 'key' = g.pack;
  if pk is null then return null; end if;
  feast := coalesce((pk ->> 'feast')::boolean, false);
  with cand as (
    select c.owner_id, c.level, c.gil from public.world_characters c
     where c.owner_id <> g.buyer_id and not coalesce(c.is_dead, false)
       and c.updated_at > now() - make_interval(days => (gr ->> 'active_days')::int)
       and not exists (select 1 from public.world_staff s where s.owner_id = c.owner_id)
       and not exists (select 1 from public.world_blocks b where (b.owner_id = g.buyer_id and b.blocked_id = c.owner_id) or (b.owner_id = c.owner_id and b.blocked_id = g.buyer_id))
       and (g.feast_id is null or not exists (select 1 from public.world_mentor_gifts o where o.feast_id = g.feast_id and o.recv_id = c.owner_id))
       and case when feast then coalesce((select y.recv_feast from public.world_mentor_gift_day y where y.owner_id = c.owner_id and y.day = d), 0) < (gr ->> 'recv_feast_day')::int
         else coalesce((select y.recv from public.world_mentor_gift_day y where y.owner_id = c.owner_id and y.day = d), 0) < (gr ->> 'recv_day')::int
          and coalesce((select sum(y.recv) from public.world_mentor_gift_day y where y.owner_id = c.owner_id and y.day >= wk), 0) < (gr ->> 'recv_week')::int end)
  select coalesce(
    (select owner_id from cand where level <= (gr ->> 'max_lv')::int order by random() limit 1),
    (select owner_id from (select owner_id from cand order by gil, owner_id limit (gr ->> 'poor_n')::int) p order by random() limit 1)) into rid;
  if rid is null then return null; end if;
  select coalesce(inventory, '{}'::jsonb) into inv from public.world_characters where owner_id = rid for update;
  cap := public.world_bag_limit(rid);
  for x in select key, value::int n from jsonb_each_text(pk -> 'items') order by key loop
    room := public.world_bag_room(inv, x.key, cap, rid);
    k := greatest(0, least(room, x.n));
    if k > 0 then inv := public.world_inv_add(inv, x.key, k); end if;
    if x.n > k then spill := spill || jsonb_build_object(x.key, x.n - k); end if;
    got := got || ((select item_name from public.world_item_catalog where item_id = x.key) || ' ' || x.n);
  end loop;
  v_gil := coalesce((pk ->> 'gil')::int, 0);
  update public.world_characters set inventory = inv, gil = gil + v_gil, updated_at = now() where owner_id = rid;
  perform public.world_letter_spill(rid, spill);
  if v_gil > 0 then
    insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (rid, 'mentor_gift_get', v_gil, false, jsonb_build_object('pack', g.pack));
  end if;
  insert into public.world_mentor_gift_day(owner_id, day, recv, recv_feast) values (rid, d, case when feast then 0 else 1 end, case when feast then 1 else 0 end)
  on conflict (owner_id, day) do update set recv = world_mentor_gift_day.recv + excluded.recv, recv_feast = world_mentor_gift_day.recv_feast + excluded.recv_feast;
  update public.world_mentor_gifts set recv_id = rid, status = 'sent', done_at = now() where id = p_id;
  mk := greatest(0, least((pk ->> 'merit')::int / coalesce((pk ->> 'n')::int, 1),
    (public.world_mentor_rules() ->> 'day_cap')::int - coalesce((select sum(l.merit) from public.world_mentor_log l where l.day = d and l.mentor_id = g.buyer_id), 0)));
  insert into public.world_mentor_log(day, mentor_id, mentee_id, kind, n, merit, xp) values (d, g.buyer_id, g.buyer_id, 'gift', 1, mk, 0)
  on conflict (day, mentor_id, mentee_id, kind) do update set n = world_mentor_log.n + 1, merit = world_mentor_log.merit + excluded.merit;
  if mk > 0 then
    insert into public.world_mentor_merit(owner_id, merit, total) values (g.buyer_id, mk, mk)
    on conflict (owner_id) do update set merit = world_mentor_merit.merit + excluded.merit, total = world_mentor_merit.total + excluded.total, updated_at = now();
  end if;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (rid, 'mentor_gift', case when feast then '익명의 선배가 차린 잔칫상' else '익명의 선배가 보낸 꾸러미' end,
    public.world_josa(pk ->> 'name', '이', '가') || ' 닿았습니다. ' || array_to_string(got, ' · ')
      || case when v_gil > 0 then ' · ' || v_gil || '전' else '' end
      || case when spill <> '{}'::jsonb then ' (가방이 차서 일부는 창고에 넣었습니다)' else '' end,
    jsonb_build_object('pack', g.pack, 'feast', feast, 'stored', spill <> '{}'::jsonb));
  return rid;
end $f$;

create or replace function public.world_mentor_gift_buy(p_pack text)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); r jsonb := public.world_mentor_rules(); gr jsonb := public.world_mentor_rules() -> 'gift'; pk jsonb;
  c record; d date := public.world_mentor_today(); dy public.world_mentor_gift_day%rowtype; feast boolean; n int; price int; i int;
  gid bigint; last_id bigint; fid bigint; sent int := 0; m0 int; mk int; msg text; staff uuid;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if exists (select 1 from public.world_staff s where s.owner_id = uid) then raise exception '운영진은 등롱 꾸러미를 보낼 수 없습니다.'; end if;
  select p into pk from jsonb_array_elements(gr -> 'packs') p where p ->> 'key' = p_pack;
  if pk is null then raise exception '없는 꾸러미입니다.'; end if;
  feast := coalesce((pk ->> 'feast')::boolean, false);
  n := coalesce((pk ->> 'n')::int, 1);
  price := (pk ->> 'price')::int;
  perform pg_advisory_xact_lock(hashtextextended('mentor_gift', 0));
  m0 := coalesce((select total from public.world_mentor_merit where owner_id = uid), 0);
  select gil, health, downed_at into c from public.world_characters where owner_id = uid for update;
  if c.gil is null then raise exception '캐릭터가 없습니다.'; end if;
  if c.health <= 0 or c.downed_at is not null then raise exception '전투불능 상태에서는 꾸러미를 보낼 수 없습니다.'; end if;
  select * into dy from public.world_mentor_gift_day where owner_id = uid and day = d;
  if feast and coalesce(dy.feasts, 0) >= (gr ->> 'feast_day')::int then raise exception '잔칫상은 하루 %번까지 차릴 수 있습니다.', gr ->> 'feast_day' using hint = 'gift_day'; end if;
  if not feast and coalesce(dy.buys, 0) >= (gr ->> 'buy_day')::int then raise exception '꾸러미는 하루 %개까지 보낼 수 있습니다.', gr ->> 'buy_day' using hint = 'gift_day'; end if;
  if c.gil < price then raise exception '전이 모자랍니다(필요 %전).', price using hint = 'gil'; end if;
  update public.world_characters set gil = gil - price, updated_at = now() where owner_id = uid;
  insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (uid, 'mentor_gift_buy', -price, true, jsonb_build_object('pack', p_pack));
  insert into public.world_mentor_gift_day(owner_id, day, buys, feasts) values (uid, d, case when feast then 0 else 1 end, case when feast then 1 else 0 end)
  on conflict (owner_id, day) do update set buys = world_mentor_gift_day.buys + excluded.buys, feasts = world_mentor_gift_day.feasts + excluded.feasts;
  for i in 1 .. n loop
    insert into public.world_mentor_gifts(buyer_id, pack, feast_id, refund) values (uid, p_pack, fid, price / n + case when i = 1 then price % n else 0 end) returning id into last_id;
    if feast and fid is null then fid := last_id; update public.world_mentor_gifts set feast_id = last_id where id = last_id; end if;
  end loop;
  for gid in select id from public.world_mentor_gifts where buyer_id = uid and status = 'wait' and (id = last_id or (fid is not null and feast_id = fid)) order by id loop
    if public.world_mentor_gift_give(gid) is not null then sent := sent + 1; end if;
  end loop;
  mk := coalesce((select total from public.world_mentor_merit where owner_id = uid), 0) - m0;
  if feast then
    select s.owner_id into staff from public.world_staff s order by s.owner_id limit 1;
    if staff is not null and sent > 0 then
      insert into public.world_chat_messages(channel_type, sender_id, sender_name, content)
      values ('global', staff, '선배 소식', replace(gr ->> 'chat', '{n}', sent || '명'));
    end if;
  end if;
  if mk > 0 or feast then perform public.world_title_award_check(uid, 'mentor'); end if;
  msg := '익명으로 ' || public.world_josa(pk ->> 'name', '을', '를') || ' 보냈습니다.' || case when sent > 0 then ' ' || sent || '명에게 닿았습니다.' else '' end;
  if sent < n then msg := msg || ' ' || case when n > 1 then (n - sent) || '몫은 ' else '' end || '받을 사람을 기다립니다(' || (gr ->> 'wait_days') || '일 안에 닿지 않으면 전을 돌려받고, 챙김은 닿을 때 셉니다).'; end if;
  if mk > 0 then msg := msg || ' 챙김 +' || mk || '.'; end if;
  return jsonb_build_object('ok', true, 'content', msg, 'sent', sent, 'wait', n - sent, 'merit', mk);
end $f$;

create or replace function public.world_mentor_gift_tick()
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare gr jsonb := public.world_mentor_rules() -> 'gift'; g record; sent int := 0; back int := 0; nm text;
begin
  perform pg_advisory_xact_lock(hashtextextended('mentor_gift', 0));
  for g in select * from public.world_mentor_gifts where status = 'wait' order by id loop
    nm := (select p ->> 'name' from jsonb_array_elements(gr -> 'packs') p where p ->> 'key' = g.pack);
    if public.world_mentor_gift_give(g.id) is not null then
      sent := sent + 1;
      perform public.world_title_award_check(g.buyer_id, 'mentor');
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (g.buyer_id, 'mentor_gift_sent', '꾸러미가 닿았습니다', '기다리던 ' || public.world_josa(coalesce(nm, '꾸러미'), '이', '가') || ' 받을 사람에게 닿았습니다.', jsonb_build_object('pack', g.pack));
    elsif g.created_at < now() - make_interval(days => (gr ->> 'wait_days')::int) then
      update public.world_mentor_gifts set status = 'back', done_at = now() where id = g.id;
      update public.world_characters set gil = gil + g.refund, updated_at = now() where owner_id = g.buyer_id;
      if found and g.refund > 0 then
        insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (g.buyer_id, 'mentor_gift_refund', g.refund, false, jsonb_build_object('pack', g.pack));
        insert into public.world_notifications(user_id, kind, title, content, payload)
        values (g.buyer_id, 'mentor_gift_sent', '꾸러미 값을 돌려받았습니다', public.world_josa(coalesce(nm, '꾸러미'), '이', '가') || ' ' || (gr ->> 'wait_days') || '일 동안 받을 사람을 찾지 못해 ' || g.refund || '전을 돌려받았습니다.', jsonb_build_object('pack', g.pack, 'back', g.refund));
      end if;
      back := back + 1;
    end if;
  end loop;
  delete from public.world_mentor_gift_day where day < public.world_mentor_today() - 14;
  return jsonb_build_object('sent', sent, 'back', back);
end $f$;

create or replace function public.world_mentor_gift_view(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare gr jsonb := public.world_mentor_rules() -> 'gift'; d date := public.world_mentor_today(); dy public.world_mentor_gift_day%rowtype;
begin
  select * into dy from public.world_mentor_gift_day where owner_id = p_uid and day = d;
  return jsonb_build_object(
    'buys', coalesce(dy.buys, 0), 'feasts', coalesce(dy.feasts, 0),
    'sent', (select count(*) from public.world_mentor_gifts where buyer_id = p_uid and status = 'sent'),
    'wait', (select count(*) from public.world_mentor_gifts where buyer_id = p_uid and status = 'wait'),
    'got', (select count(*) from public.world_mentor_gifts where recv_id = p_uid),
    'recent', coalesce((select jsonb_agg(jsonb_build_object('pack', x.pack, 'at', x.done_at) order by x.done_at desc)
      from (select pack, done_at from public.world_mentor_gifts where recv_id = p_uid order by done_at desc limit (gr ->> 'recent')::int) x), '[]'::jsonb));
end $f$;

create or replace function public.world_mentor_rule_count(p_owner uuid, p_rule jsonb)
 returns numeric
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  select case p_rule ->> 'mentor'
    when 'total' then coalesce((select total from public.world_mentor_merit where owner_id = p_owner), 0)
    when 'mentees' then (select count(*) from public.world_mentor_pairs where mentor_id = p_owner)
    when 'follows' then coalesce((select sum(n) from public.world_mentor_pairs where mentee_id = p_owner), 0)
    when 'grad' then case when exists (select 1 from public.world_mentor_pairs where mentee_id = p_owner)
      then coalesce((select total from public.world_mentor_merit where owner_id = p_owner), 0) else 0 end
    when 'feast' then (select count(*) from public.world_mentor_gifts where buyer_id = p_owner and pack = 'feast' and id = feast_id)
    else 0 end::numeric
$function$;

select pg_temp.yh_fix('world_mentor_board()', array[
$q$    'owned', coalesce((select jsonb_agg(s ->> 'key')$q$,
$q$    'gift', public.world_mentor_gift_view(uid),
    'owned', coalesce((select jsonb_agg(s ->> 'key')$q$]);
select pg_temp.yh_fix('world_notify_group(text)', array[
$q$when p_kind in ('regular_stage', 'hfeast') then 'reward'$q$,
$q$when p_kind in ('regular_stage', 'hfeast', 'mentor_gift', 'mentor_gift_sent') then 'reward'$q$]);
select pg_temp.yh_fix('world_character_purge(uuid)', array[
$q$  delete from public.world_mentor_posts where owner_id = p_uid;$q$,
$q$  delete from public.world_mentor_posts where owner_id = p_uid;
  delete from public.world_mentor_gifts where buyer_id = p_uid or recv_id = p_uid;
  delete from public.world_mentor_gift_day where owner_id = p_uid;$q$]);
select pg_temp.yh_fix('world_housekeeping()', array[
$q$  delete from public.world_mentor_posts where until < now() - interval '2 days';$q$,
$q$  delete from public.world_mentor_posts where until < now() - interval '2 days';
  perform public.world_mentor_gift_tick();$q$]);

insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade) values
('mt_feast1', '잔칫상 차린 이', 'users', '이름 없이 차린 상에 새내기 다섯이 둘러앉았다.', '등롱 꾸러미 잔칫상을 1번 차린다', '{}', true, false, '{"mentor": "feast", "n": 1}', 1608, '선배와 새내기', 3),
('mt_feast5', '마을 잔치의 주인', 'users', '누가 차렸는지 아무도 모르지만, 상은 늘 넉넉했다.', '등롱 꾸러미 잔칫상을 5번 차린다', '{}', true, false, '{"mentor": "feast", "n": 5}', 1609, '선배와 새내기', 4),
('mt_feast20', '이름 없는 큰손', 'users', '야행국 새내기라면 한 번쯤 그 잔칫상에서 밥을 얻어먹었다.', '등롱 꾸러미 잔칫상을 20번 차린다', '{}', true, true, '{"mentor": "feast", "n": 20}', 1610, '선배와 새내기', 5)
on conflict (title_key) do update set title_name = excluded.title_name, description = excluded.description, condition_text = excluded.condition_text,
  bonus = excluded.bonus, hidden = excluded.hidden, rule = excluded.rule, sort = excluded.sort, category = excluded.category, grade = excluded.grade, active = true;

do $g$
declare f text; x text;
begin
  foreach f in array array['public.world_mentor_gift_give(bigint)', 'public.world_mentor_gift_buy(text)', 'public.world_mentor_gift_tick()', 'public.world_mentor_gift_view(uuid)', 'public.world_mentor_rules()'] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
      execute format('grant execute on function %s to %I', f, x);
    end loop;
  end loop;
  grant execute on function public.world_mentor_gift_buy(text) to authenticated;
end $g$;

do $$
declare x text;
begin
  foreach x in array array['dried_croaker_hq', 'fish_porridge', 'rejuv_pill_hq', 'repair_kit_hq', 'revival_charm', 'spirit_qi_pill_hq', 'tk_bundle', 'tonic_hq', 'travel_ration', 'ward_talisman_hq'] loop
    if not exists (select 1 from public.world_item_catalog where item_id = x) then raise exception '꾸러미 물품 %이 물품 목록에 없습니다', x; end if;
  end loop;
end $$;

select set_config('yh.unit', 'village', true);
create or replace function public.world_village_rules()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return $J${"hq":"hq_yard","day_div":10,"share_min":0.01,"aff":{"talk":8,"gift":10,"liked":18,"ask":12,"stages":[0,50,150,300],"ask_from":1,"ask_p":0.5,"ask_n":[2,3]},"talk":{"time_p":0.25,"weather_p":0.2,"tired_hp":35,"erosion":55,"far_min":60,"long_days":7,"mem":40},"style":"ns:1052","style_name":"온마을","villages":[{"key":"gureum","name":"구름성","region":"gr_city","terr":"gureum","kinds":["bird","ward","sky"],"stages":3,"cap":6,"cook":["hw_barley_ball","hw_flatbread"],"area":["gr_ledge","gr_ridge","gr_cliff","gr_pavilion"],"yard":"hf_y_v_gureum","why":"시간이 어긋나 새벽 종과 기도 깃발 줄이 끊겼고, 높은 길이 무너져 망루가 비었습니다."},{"key":"pulbaram","name":"대추샘","region":"rb_spring","terr":"pulbaram","kinds":["shell","venom","breaker","giant"],"stages":4,"cap":8,"cook":["hw_goby_crisp","hw_flatbread"],"area":["rb_salt","rb_glass","rb_shrine","rb_iron","rb_vault"],"yard":"hf_y_v_pulbaram","why":"대상 길이 끊겨 숙소가 비고, 샘이 말랐고, 깨진 사당 둘레가 버려졌습니다."},{"key":"bamul","name":"밤울림골","region":"bu_town","terr":"bamul","kinds":["swarm","shadow","wood"],"stages":3,"cap":6,"cook":["hw_flatbread","hw_rice_cookie"],"area":["bu_bend","bu_ledge","bu_lab"],"yard":"hf_y_v_bamul","why":"물이 빠진 옛 물길 턱과 막힌 수로, 빛 없는 굴방만 남았습니다."},{"key":"neoul","name":"너울끝섬","region":"nk_isle","terr":"neoul","kinds":["water","mirror","ghost"],"stages":3,"cap":6,"cook":["hw_rice_cookie","hw_goby_crisp"],"area":["nk_reed","nk_band","nk_turn","nk_wall"],"yard":"hf_y_v_neoul","why":"고향 돌을 잃은 섬 사람들이 떠났고, 부두는 물에 잠기고, 석호는 거울처럼 흐려졌습니다."}],"order":[["gureum","bird"],["gureum","ward"],["gureum","sky"],["pulbaram","shell"],["pulbaram","venom"],["pulbaram","breaker"],["pulbaram","giant"],["bamul","swarm"],["bamul","shadow"],["bamul","wood"],["neoul","water"],["neoul","mirror"],["neoul","ghost"]],"kinds":{"bird":{"name":"비금","art":"bigeum","mats":["thin_reed","ridge_stone_lichen","fd_hw_walnut"],"act":{"t":"search","quiet":true},"ship":"fd_buckwheat"},"ward":{"name":"금주","art":"geumju","mats":["echo_clay","wall_scale","red_salt"],"act":{"t":"win"},"ship":"fd_chestnut"},"sky":{"name":"천상","art":"cheonsang","mats":["glow_pebble","shrine_incense_ash","ridge_stone_lichen"],"act":{"t":"search","quiet":true},"ship":"fd_greens"},"shell":{"name":"갑각","art":"gapgak","mats":["red_salt","scour_sand","coral_stone"],"act":{"t":"win"},"ship":"fd_potato"},"venom":{"name":"독충","art":"dokchung","mats":["dry_stalk","fd_hw_saffron","path_moss"],"act":{"t":"gather"},"ship":"fd_chestnut"},"breaker":{"name":"파봉","art":"pabong","mats":["mirror_glass_shard","red_salt","wall_scale"],"act":{"t":"win"},"ship":"fd_potato"},"giant":{"name":"거괴","art":"geogoe","mats":["dry_stalk","coral_stone","unfaded_twig"],"act":{"t":"win"},"ship":"fd_sweet_potato"},"swarm":{"name":"군충","art":"gunchung","mats":["echo_clay","dry_stalk","fd_hw_flat_wheat"],"act":{"t":"gather"},"ship":"fd_sweet_potato"},"shadow":{"name":"은형","art":"eunhyeong","mats":["glow_pebble","fd_hw_raisin","shrine_incense_ash"],"act":{"t":"search","quiet":true},"ship":"fd_mushroom"},"wood":{"name":"목령","art":"mokryeong","mats":["path_moss","breath_mushroom","thin_reed"],"act":{"t":"gather"},"ship":"fd_deodeok"},"water":{"name":"수귀","art":"sugwi","mats":["coral_stone","scour_sand","fd_hw_island_lime"],"act":{"t":"fish"},"ship":"fd_minari"},"mirror":{"name":"경요","art":"gyeongyo","mats":["scour_sand","wall_scale","mirror_glass_shard"],"act":{"t":"fish"},"ship":"fd_lotus_root"},"ghost":{"name":"영귀","art":"yeonggwi","mats":["coral_stone","shrine_incense_ash","glow_pebble"],"act":{"t":"fish"},"ship":"fd_greens"}},"natures":{"blunt":"무뚝뚝","chatty":"수다","easy":"느긋","fussy":"깐깐","warm":"다정","brag":"허풍","shy":"수줍","brave":"씩씩"},"jobs":{"boat":{"name":"뱃사공","field":"carpentry","prop":"oar","items":["hf_hw_pado_bench","hf_hw_kit_waterjar","hf_hw_pado_perch"],"ask":["resin","river_reed"]},"herb":{"name":"약초꾼","field":"alchemy","prop":"basket","items":["calm_brew","purify_water"],"ask":["herb","medicine_base"]},"smith":{"name":"대장장이","field":"smithing","prop":"hammer","items":["hf_hw_kit_hearth","hf_hw_kit_stove"],"ask":["iron_ingot","charcoal"]},"music":{"name":"악사","field":"artifice","prop":"pipa","items":["hf_hw_tank_small","hf_hw_bulssi_lamp"],"ask":["wood","silk"]},"cook":{"name":"요리사","field":"cooking","prop":"ladle","items":["hw_leaf_rice","hw_rice_cookie","hw_barley_ball"],"ask":["fd_rice","fd_garlic"]},"scribe":{"name":"글쟁이","field":"weaving","prop":"brush","items":["hf_hw_dalmaji_moon_scroll","hf_hw_waxdye_cloth"],"ask":["seal_paper","inkstone"]},"knit":{"name":"뜨개꾼","field":"weaving","prop":"yarn","items":["hf_hw_floor_cushions","hf_hw_nunmaru_rug","hf_hw_wash_basket"],"ask":["talisman_thread","silk"]},"star":{"name":"별지기","field":"artifice","prop":"telescope","items":["hf_hw_haeoreum_lamp_tower","hf_hw_bulssi_lamp"],"ask":["spirit_dust","glow_pebble"]}},"names":{"bird":["나래","하늬","깃솔","휘루","바루","새롬","솔깃","가비","다래","버들","휘리","보라깃","마루새","소리개","날렵","깃담"],"ward":["무쇠","돌쇠","구리","놋이","단단","굳세","돌담","쇠북","방울","가마","동이","덩이","쇠별","놋방울","든든","모루"],"sky":["별이","한울","해솔","달빛","은하","미리내","하람","빛나","새별","단비","하늘","샛별","누리","소담","구름결","흰깃"],"shell":["소라","집게","딱지","바지락","모래","게발","꽃게","가재","고둥","투구","조가","등딱","굴껍","단단껍","갯돌","조개"],"venom":["쏘미","가시","따끔","노랑","침이","거미","실바","반딧","보리","사각","몽글","오색","줄무","나비","꿀침","독초"],"breaker":["우람","쾅쇠","돌깨","뚝심","방망","우뚝","불끈","덜컹","단숨","쿵이","와르","장대","버럭","깨비","바윗돌","뿔쇠"],"giant":["큰돌","산이","너럭","태산","둥치","덩실","바위솔","무던","느릿","태평","묵직","산마루","두툼","너른","듬직","큰바위"],"swarm":["붕붕","꿀이","잉잉","송이","떼구","꽃별","날래","부지","웅이","달콤","노랑벌","밀랍","앵앵","꿀단","방실","소복"],"shadow":["그늘","숨이","어스름","살금","검댕","밤비","소곤","몰래","땅거미","흐림","슬쩍","어둑","은밤","짙음","조용","희끗"],"wood":["솔잎","이끼","버섯","뿌리","가지","잎새","도토리","느티","오동","고사리","새싹","등걸","옹이","푸름","덩굴","참나무"],"water":["물결","너울","여울","물비늘","잔물","파랑","샘물","이슬","해초","물보라","윤슬","소용","물방울","갯벌","산호","물안개"],"mirror":["거울","비춤","맑음","반짝","유리","빛살","옥빛","달거울","은빛","결이","투명","영롱","비침","해맑","아롱","맑은솔"],"ghost":["넋이","등불","아련","희미","흰빛","하얀","연기","소망","기억","그리움","바람결","은은","초롱","아스라","꿈결","흰그늘"]},"slots":[{"k":"m1","g":"mat","need":70},{"k":"m2","g":"mat","need":70},{"k":"m3","g":"mat","need":70},{"k":"c1","g":"cook","need":25},{"k":"c2","g":"job","need":25},{"k":"h1","g":"area","need":320},{"k":"h2","g":"kind","need":320},{"k":"s1","g":"ship","need":400}],"group_of":{"mat":"mat","cook":"home","job":"home","area":"hand","kind":"hand","ship":"ship"},"groups":{"mat":"집 재료","home":"살림","hand":"손 보태기","ship":"뱃짐"},"act_names":{"search":"탐색","quiet":"조용히 살피기 탐색","win":"토벌","gather":"채집","fish":"낚시"},"yard_all":"hf_y_v_all"}$J$::jsonb;
end $f$;

create table if not exists public.world_village_houses (
  id bigserial primary key, seq int not null unique, village text not null, round int not null, kind text not null,
  nature text not null, job text not null, look int not null default 0, name text not null,
  slots jsonb not null, opened_at timestamptz not null default now(), moved_at timestamptz, left_at timestamptz);
create index if not exists idx_world_village_houses_village on public.world_village_houses (village, moved_at);
create index if not exists idx_world_village_houses_open on public.world_village_houses (seq) where moved_at is null;
create table if not exists public.world_village_contrib (
  house_id bigint not null references public.world_village_houses(id), owner_id uuid not null,
  got jsonb not null default '{}'::jsonb, day date, day_got jsonb not null default '{}'::jsonb, items jsonb not null default '{}'::jsonb,
  share numeric, updated_at timestamptz not null default now(), primary key (house_id, owner_id));
create index if not exists idx_world_village_contrib_owner on public.world_village_contrib (owner_id);
create table if not exists public.world_village_bonds (
  owner_id uuid not null, house_id bigint not null references public.world_village_houses(id), aff int not null default 0, stage int not null default 0,
  talk_day date, gift_day date, ask jsonb, ask_day date, last_at timestamptz, primary key (owner_id, house_id));
create index if not exists idx_world_village_bonds_house on public.world_village_bonds (house_id);
create table if not exists public.world_village_me (
  owner_id uuid primary key, day date, house_id bigint references public.world_village_houses(id), mem jsonb not null default '[]'::jsonb, talks int not null default 0);
create index if not exists idx_world_village_me_house on public.world_village_me (house_id);
create table if not exists public.world_village_lines (k text primary key, lines text[] not null);
do $d$ declare t text; begin
  foreach t in array array['world_village_houses', 'world_village_contrib', 'world_village_bonds', 'world_village_me', 'world_village_lines'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
  end loop;
end $d$;
revoke all on sequence public.world_village_houses_id_seq from public, anon, authenticated;


create or replace function public.world_village_pick(p_key text, p_avoid jsonb)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare a text[]; c int[]; i int;
begin
  select l.lines into a from public.world_village_lines l where l.k = p_key;
  if a is null or array_length(a, 1) is null then return null; end if;
  select array_agg(g) into c from generate_series(1, array_length(a, 1)) g where not coalesce(p_avoid, '[]'::jsonb) ? (p_key || '#' || g);
  if c is null then c := array(select generate_series(1, array_length(a, 1))); end if;
  i := c[1 + floor(random() * array_length(c, 1))::int];
  return jsonb_build_object('id', p_key || '#' || i, 't', a[i]);
end $f$;

create or replace function public.world_village_house_of(p_village text)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select v from jsonb_array_elements(public.world_village_rules() -> 'villages') v where v ->> 'key' = p_village);
end $f$;

create or replace function public.world_village_stage(p_village text)
 returns int language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return least((public.world_village_house_of(p_village) ->> 'stages')::int,
    (select count(*)::int from public.world_village_houses h where h.village = p_village and h.round = 1 and h.moved_at is not null));
end $f$;

create or replace function public.world_village_open_next()
 returns bigint language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); n int; s int; e jsonb; vk text; kd text; rd int; v jsonb; nat text; jb text; nm text;
  sl jsonb := '{}'::jsonb; x jsonb; mi int := 0; ck text; jitem text; nid bigint; act jsonb; area jsonb; it jsonb;
begin
  perform pg_advisory_xact_lock(hashtext('world_village'));
  select h.id into nid from public.world_village_houses h where h.moved_at is null order by h.seq limit 1;
  if nid is not null then return nid; end if;
  n := jsonb_array_length(ru -> 'order');
  s := coalesce((select max(h.seq) from public.world_village_houses h), 0) + 1;
  e := ru -> 'order' -> ((s - 1) % n); vk := e ->> 0; kd := e ->> 1; rd := (s - 1) / n + 1;
  v := public.world_village_house_of(vk);
  select a.k, b.k into nat, jb from jsonb_object_keys(ru -> 'natures') a(k), jsonb_object_keys(ru -> 'jobs') b(k)
   where not exists (select 1 from public.world_village_houses h where h.kind = kd and h.nature = a.k and h.job = b.k)
   order by (exists (select 1 from public.world_village_houses h where h.village = vk and h.left_at is null and h.nature = a.k))::int
          + (exists (select 1 from public.world_village_houses h where h.village = vk and h.left_at is null and h.job = b.k))::int, random() limit 1;
  if nat is null then
    select a.k, b.k into nat, jb from jsonb_object_keys(ru -> 'natures') a(k), jsonb_object_keys(ru -> 'jobs') b(k) order by random() limit 1;
  end if;
  select t into nm from jsonb_array_elements_text(ru -> 'names' -> kd) t
   where not exists (select 1 from public.world_village_houses h where h.village = vk and h.left_at is null and h.name = t) order by random() limit 1;
  if nm is null then nm := (ru -> 'names' -> kd) ->> floor(random() * jsonb_array_length(ru -> 'names' -> kd))::int; end if;
  ck := (v -> 'cook') ->> (s % jsonb_array_length(v -> 'cook'));
  select t into jitem from jsonb_array_elements_text(ru -> 'jobs' -> jb -> 'items') with ordinality o(t, i) where t <> ck order by (i + s) % 7, i limit 1;
  area := v -> 'area'; act := ru -> 'kinds' -> kd -> 'act';
  for x in select * from jsonb_array_elements(ru -> 'slots') loop
    it := jsonb_build_object('g', x ->> 'g', 'need', (x ->> 'need')::int, 'got', 0);
    if x ->> 'g' = 'mat' then it := it || jsonb_build_object('item', (ru -> 'kinds' -> kd -> 'mats') ->> mi); mi := mi + 1;
    elsif x ->> 'g' = 'cook' then it := it || jsonb_build_object('item', ck);
    elsif x ->> 'g' = 'job' then it := it || jsonb_build_object('item', jitem);
    elsif x ->> 'g' = 'ship' then it := it || jsonb_build_object('item', ru -> 'kinds' -> kd ->> 'ship');
    elsif x ->> 'g' = 'area' then it := it || jsonb_build_object('task', jsonb_build_object('t', 'search', 'r', area) || case when act ? 'quiet' then jsonb_build_object('quiet', false) else '{}'::jsonb end);
    elsif x ->> 'g' = 'kind' then it := it || jsonb_build_object('task', act || jsonb_build_object('r', area));
    end if;
    sl := sl || jsonb_build_object(x ->> 'k', it);
  end loop;
  insert into public.world_village_houses(seq, village, round, kind, nature, job, look, name, slots)
  values (s, vk, rd, kd, nat, jb, floor(random() * 4)::int, nm, sl) returning id into nid;
  return nid;
end $f$;

create or replace function public.world_village_current()
 returns bigint language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare nid bigint;
begin
  select h.id into nid from public.world_village_houses h where h.moved_at is null order by h.seq limit 1;
  if nid is null then nid := public.world_village_open_next(); end if;
  return nid;
end $f$;

create or replace function public.world_village_letter(p_uid uuid, p_house bigint, p_kind text)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); h public.world_village_houses%rowtype; v jsonb; v_mem jsonb; nm text; sc text; ks text[]; k text; x jsonb;
  parts text[] := '{}'; open_t text; close_t text; habit text; body text; title text; item text; grp text; nb public.world_village_houses%rowtype;
  ph text := public.world_time_phase(now()); wx text; ct public.world_village_contrib%rowtype; st int; lid bigint; sec text; vn text;
begin
  select * into h from public.world_village_houses where id = p_house;
  if h.id is null then return; end if;
  v := public.world_village_house_of(h.village);
  wx := public.world_weather_key(v ->> 'terr', now());
  select c.character_name into nm from public.world_characters c where c.owner_id = p_uid;
  if nm is null then return; end if;
  insert into public.world_village_me(owner_id) values (p_uid) on conflict do nothing;
  select m.mem into v_mem from public.world_village_me m where m.owner_id = p_uid for update;
  sc := case p_kind when 'move' then 'move' when 'bye' then 'bye' else 'bond' end;
  st := public.world_village_stage(h.village);
  select * into nb from public.world_village_houses o where o.village = h.village and o.id <> h.id and o.moved_at is not null and o.left_at is null order by random() limit 1;
  if p_kind = 'move' then
    select * into ct from public.world_village_contrib where house_id = h.id and owner_id = p_uid;
    select s.value ->> 'g', s.value ->> 'item' into grp, item from jsonb_each(h.slots) s
     order by coalesce((ct.got ->> s.key)::numeric, 0) / greatest(1, (s.value ->> 'need')::numeric) desc, s.key limit 1;
    ks := array['s:' || coalesce(ru -> 'group_of' ->> grp, 'hand'), 'v:' || h.village || ':' || st,
                case when random() < 0.5 then 'j:' || h.job || ':story' else 't:' || case when random() < 0.5 then ph else wx end end];
  elsif p_kind = 'bye' then
    ks := array['j:' || h.job || ':story', 'v:' || h.village || ':' || st];
  else
    ks := array['j:' || h.job || ':story', 't:' || case when random() < 0.5 then ph else wx end,
                case when nb.id is not null then 'e:' || nb.kind else 'v:' || h.village || ':' || st end];
  end if;
  x := public.world_village_pick('o:' || h.nature || ':' || sc, v_mem); open_t := x ->> 't'; v_mem := v_mem || jsonb_build_array(x ->> 'id');
  foreach k in array ks loop
    x := public.world_village_pick(k, v_mem);
    if x is not null then parts := parts || (x ->> 't'); v_mem := v_mem || jsonb_build_array(x ->> 'id'); end if;
  end loop;
  x := public.world_village_pick('c:' || h.nature || ':' || sc, v_mem); close_t := x ->> 't'; v_mem := v_mem || jsonb_build_array(x ->> 'id');
  x := public.world_village_pick('k:' || h.kind, v_mem); habit := x ->> 't'; v_mem := v_mem || jsonb_build_array(x ->> 'id');
  body := coalesce(open_t, '') || E'\n\n' || array_to_string(parts, ' ') || E'\n\n' || coalesce(close_t, '') || E'\n\n— ' || h.name || coalesce(E'\n(' || habit || ')', '');
  body := replace(replace(replace(replace(body, '{이름}', nm), '{주민}', coalesce(nb.name, h.name)), '{마을}', v ->> 'name'),
    '{물품}', coalesce((select i.item_name from public.world_item_catalog i where i.item_id = item), '보내 주신 것'));
  vn := (v ->> 'name') || ' 마을';
  title := vn || ' 소식';
  sec := '【' || h.name || case p_kind when 'move' then ' · 이사' when 'bye' then ' · 작별' else '' end || '】' || E'\n' || body;
  select l.id into lid from public.world_letters l
   where l.recipient_id = p_uid and l.sender_id is null and l.sender_name = vn and l.title = vn || ' 소식'
     and l.created_at >= ((now() at time zone 'Asia/Seoul')::date::timestamp at time zone 'Asia/Seoul')
   order by l.created_at desc limit 1 for update;
  if lid is not null then
    update public.world_letters w set body = w.body || E'\n\n· · ·\n\n' || sec, read_at = null where w.id = lid;
  else
    insert into public.world_letters(recipient_id, sender_id, sender_name, title, body) values (p_uid, null, vn, title, sec);
  end if;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (p_uid, 'letter', title, (v ->> 'name') || ' ' || (ru -> 'kinds' -> h.kind ->> 'name') || ' 주민 ' || public.world_josa(h.name, '이', '가') || case when lid is not null then ' 오늘 마을 소식에 한마디를 더했습니다.' else ' 마을 소식을 보냈습니다.' end,
    jsonb_build_object('village', h.village, 'house', h.id, 'letter', p_kind));
  if jsonb_array_length(v_mem) > (ru -> 'talk' ->> 'mem')::int then
    v_mem := (select jsonb_agg(e order by o) from jsonb_array_elements(v_mem) with ordinality q(e, o) where o > jsonb_array_length(v_mem) - (ru -> 'talk' ->> 'mem')::int);
  end if;
  update public.world_village_me set mem = v_mem where owner_id = p_uid;
end $f$;

create or replace function public.world_village_share(p_house bigint, p_uid uuid)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select coalesce(sum(least(1, coalesce((ct.got ->> s.key)::numeric, 0) / greatest(1, (s.value ->> 'need')::numeric))), 0) / greatest(1, count(*))
    from public.world_village_houses h cross join jsonb_each(h.slots) s left join public.world_village_contrib ct on ct.house_id = h.id and ct.owner_id = p_uid
   where h.id = p_house);
end $f$;

create or replace function public.world_village_movein(p_house bigint)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); h public.world_village_houses%rowtype; v jsonb; r record; b record; nx bigint; nh public.world_village_houses%rowtype;
  who uuid; mn numeric := (ru ->> 'share_min')::numeric; nv jsonb; gone text[] := '{}';
begin
  select * into h from public.world_village_houses where id = p_house for update;
  if h.moved_at is not null then return null; end if;
  v := public.world_village_house_of(h.village);
  update public.world_village_houses set moved_at = now() where id = h.id;
  update public.world_village_contrib ct set share = public.world_village_share(h.id, ct.owner_id) where ct.house_id = h.id;
  for r in select ct.owner_id from public.world_village_contrib ct where ct.house_id = h.id and ct.share >= mn loop
    perform public.world_village_letter(r.owner_id, h.id, 'move');
    perform public.world_title_award_check(r.owner_id, 'village');
  end loop;
  for r in select o.* from public.world_village_houses o where o.village = h.village and o.moved_at is not null and o.left_at is null
            order by o.moved_at desc, o.seq desc offset (v ->> 'cap')::int loop
    update public.world_village_houses set left_at = now() where id = r.id;
    gone := gone || r.name;
    for b in select bd.owner_id from public.world_village_bonds bd where bd.house_id = r.id and bd.aff >= ((ru -> 'aff' -> 'stages') ->> -1)::int loop
      perform public.world_village_letter(b.owner_id, r.id, 'bye');
    end loop;
  end loop;
  if h.round = 1 and h.kind = (v -> 'kinds') ->> -1 then
    for r in select distinct ct.owner_id from public.world_village_contrib ct join public.world_village_houses x on x.id = ct.house_id
              where x.village = h.village and x.round = 1 and ct.share >= mn loop
      perform public.world_housing_grant_once(r.owner_id, 'village:' || h.village, (v ->> 'name') || ' 마을을 되살린 기념');
    end loop;
    if h.seq = jsonb_array_length(ru -> 'order') then
      for r in select distinct ct.owner_id from public.world_village_contrib ct join public.world_village_houses x on x.id = ct.house_id
                where x.round = 1 and ct.share >= mn loop
        perform public.world_housing_grant_once(r.owner_id, 'village:all', '네 마을을 모두 되살린 기념');
      end loop;
    end if;
  end if;
  nx := public.world_village_open_next();
  select * into nh from public.world_village_houses where id = nx;
  nv := public.world_village_house_of(nh.village);
  who := coalesce((select owner_id from public.world_staff order by owner_id limit 1), (select owner_id from public.world_characters order by owner_id limit 1));
  if who is not null then
    insert into public.world_chat_messages(channel_type, sender_id, sender_name, content) values ('global', who, '마을 소식',
      (v ->> 'name') || '에 ' || (ru -> 'kinds' -> h.kind ->> 'name') || ' 주민 ' || public.world_josa(h.name, '이', '가') || ' 이사 왔습니다.'
      || case when array_length(gone, 1) > 0 then ' ' || public.world_josa(array_to_string(gone, '·'), '은', '는') || ' 짐을 꾸려 떠났습니다.' else '' end
      || ' 다음은 ' || (nv ->> 'name') || ' ' || (ru -> 'kinds' -> nh.kind ->> 'name') || ' 주민 ' || nh.name || '의 집입니다.');
  end if;
  return jsonb_build_object('moved', h.name, 'village', h.village, 'next', nh.name, 'next_village', nh.village, 'gone', to_jsonb(gone));
end $f$;

create or replace function public.world_village_slot_rows(p_uid uuid, p_house bigint, p_counts boolean)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); h public.world_village_houses%rowtype; ct public.world_village_contrib%rowtype; inv jsonb; st jsonb;
  today date := (now() at time zone 'Asia/Seoul')::date; out jsonb[] := '{}'; s record; it text; cap int; dg jsonb;
begin
  select * into h from public.world_village_houses where id = p_house;
  select * into ct from public.world_village_contrib where house_id = p_house and owner_id = p_uid;
  dg := case when ct.day = today then ct.day_got else '{}'::jsonb end;
  select coalesce(c.inventory, '{}'::jsonb) into inv from public.world_characters c where c.owner_id = p_uid;
  select coalesce(x.items, '{}'::jsonb) into st from public.world_storage x where x.owner_id = p_uid;
  st := coalesce(st, '{}'::jsonb);
  for s in select key, value from jsonb_each(h.slots) order by (select o from jsonb_array_elements(ru -> 'slots') with ordinality q(x, o) where x ->> 'k' = key) loop
    it := s.value ->> 'item'; cap := ceil((s.value ->> 'need')::numeric / (ru ->> 'day_div')::numeric)::int;
    out := out || (jsonb_build_object('k', s.key, 'g', s.value ->> 'g', 'need', (s.value ->> 'need')::int, 'got', (s.value ->> 'got')::int,
      'mine', coalesce((ct.got ->> s.key)::int, 0), 'today', coalesce((dg ->> s.key)::int, 0), 'cap', cap)
      || case when it is not null then jsonb_build_object('item', it, 'name', (select i.item_name from public.world_item_catalog i where i.item_id = it),
             'tier', (select i.tier from public.world_item_catalog i where i.item_id = it),
             'have', coalesce((inv ->> it)::int, 0) + coalesce((inv ->> (it || '_hq'))::int, 0), 'have_st', coalesce((st ->> it)::int, 0) + coalesce((st ->> (it || '_hq'))::int, 0))
         else jsonb_build_object('task', s.value -> 'task', 'act', case when s.value -> 'task' ? 'quiet' and (s.value -> 'task' ->> 'quiet')::boolean then 'quiet' else s.value -> 'task' ->> 't' end,
             'avail', case when p_counts then greatest(0, public.world_quest_task_count(p_uid, s.value -> 'task', h.opened_at) - coalesce((ct.got ->> s.key)::int, 0)) end) end);
  end loop;
  return to_jsonb(out);
end $f$;

create or replace function public.world_village_liked(p_job text, p_item text)
 returns boolean language sql stable as $f$
  select exists (select 1 from public.world_crafting_recipes r where r.output_item = public.world_item_base(p_item)
    and r.craft_field = public.world_village_rules() -> 'jobs' -> p_job ->> 'field')
$f$;

create or replace function public.world_village_view(p_village text default null)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_village_rules(); cur bigint; h public.world_village_houses%rowtype; v jsonb; rid text; here text;
  sel text; opn boolean; at_hub boolean; at_hq boolean; me public.world_village_me%rowtype; today date := (now() at time zone 'Asia/Seoul')::date; story text; a text[]; inv jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  cur := public.world_village_current();
  select coalesce(c.inventory, '{}'::jsonb) into inv from public.world_characters c where c.owner_id = uid;
  select * into h from public.world_village_houses where id = cur;
  v := public.world_village_house_of(h.village);
  select (public.world_region_at(c.location)).region_id into rid from public.world_characters c where c.owner_id = uid;
  select x ->> 'key' into here from jsonb_array_elements(ru -> 'villages') x where x ->> 'region' = rid;
  sel := coalesce(nullif(p_village, ''), here, h.village);
  if public.world_village_house_of(sel) is null then sel := h.village; end if;
  opn := public.world_region_open(uid, v ->> 'region');
  at_hub := rid = v ->> 'region'; at_hq := rid = ru ->> 'hq';
  select * into me from public.world_village_me where owner_id = uid;
  select l.lines into a from public.world_village_lines l where l.k = 'j:' || h.job || ':story';
  story := a[1 + h.seq % greatest(1, coalesce(array_length(a, 1), 1))];
  return jsonb_build_object(
    'villages', (select jsonb_agg(jsonb_build_object('key', x ->> 'key', 'name', x ->> 'name', 'region', x ->> 'region', 'stage', public.world_village_stage(x ->> 'key'),
        'stages', (x ->> 'stages')::int, 'cap', (x ->> 'cap')::int, 'why', x ->> 'why', 'open', public.world_region_open(uid, x ->> 'region'), 'cur', x ->> 'key' = h.village,
        'n', (select count(*) from public.world_village_houses y where y.village = x ->> 'key' and y.moved_at is not null and y.left_at is null)) order by o)
      from jsonb_array_elements(ru -> 'villages') with ordinality q(x, o)),
    'cur', jsonb_build_object('id', h.id, 'seq', h.seq, 'village', h.village, 'round', h.round, 'kind', h.kind, 'nature', h.nature, 'job', h.job, 'look', h.look, 'name', h.name,
      'opened_at', h.opened_at, 'story', story, 'why', v ->> 'why', 'givers', (select count(*) from public.world_village_contrib ct where ct.house_id = h.id),
      'share', round(public.world_village_share(h.id, uid) * 100, 1),
      'slots', public.world_village_slot_rows(uid, h.id, at_hub and opn)),
    'where', jsonb_build_object('here', here, 'hub', at_hub, 'hq', at_hq, 'open', opn, 'full', at_hub and opn, 'ship', at_hq or (at_hub and opn),
      'storage', public.world_project_st_ok(uid),
      'why', case when at_hub and opn then null when at_hub then (v ->> 'name') || '이 아직 열리지 않아 뱃짐만 보탤 수 있습니다.'
                  when at_hq then '본부 정청에서는 뱃짐 칸만 보탭니다. 나머지 칸은 ' || (v ->> 'name') || '에서 보탭니다.'
                  else (v ->> 'name') || '이나 본부 정청에서 보탭니다.' end),
    'sel', sel,
    'folks', (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'name', y.name, 'kind', y.kind, 'nature', y.nature, 'job', y.job, 'look', y.look, 'moved_at', y.moved_at,
        'aff', coalesce(b.aff, 0), 'stage', coalesce(b.stage, 0), 'talked', b.talk_day = today, 'gifted', b.gift_day = today,
        'ask', case when b.ask is not null and coalesce(b.ask_day, '1900-01-01') <> today then b.ask || jsonb_build_object('name', (select i.item_name from public.world_item_catalog i where i.item_id = b.ask ->> 'item')) end,
        'asked', b.ask_day = today, 'like_name', public.world_name_rules() -> 'field' ->> (ru -> 'jobs' -> y.job ->> 'field'),
        'likes', (select coalesce(jsonb_agg(distinct public.world_item_base(k.key)), '[]'::jsonb) from jsonb_each_text(inv) k
           where k.value ~ '^[0-9]+$' and k.value::int > 0 and public.world_village_liked(y.job, k.key))) order by y.moved_at), '[]'::jsonb)
      from public.world_village_houses y left join public.world_village_bonds b on b.house_id = y.id and b.owner_id = uid
     where y.village = sel and y.moved_at is not null and y.left_at is null),
    'album', (select coalesce(jsonb_agg(jsonb_build_object('name', y.name, 'kind', y.kind, 'nature', y.nature, 'job', y.job, 'look', y.look, 'village', y.village, 'moved_at', y.moved_at, 'left_at', y.left_at) order by y.left_at desc), '[]'::jsonb)
      from public.world_village_houses y join public.world_village_bonds b on b.house_id = y.id and b.owner_id = uid
     where y.left_at is not null and b.aff >= ((ru -> 'aff' -> 'stages') ->> -1)::int),
    'sel_here', here = sel and public.world_region_open(uid, public.world_village_house_of(sel) ->> 'region'),
    'today', case when me.day = today then jsonb_build_object('house', me.house_id, 'name', (select y.name from public.world_village_houses y where y.id = me.house_id)) end);
end $f$;

create or replace function public.world_village_give(p_items jsonb default '{}'::jsonb, p_report boolean default false)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_village_rules(); cur bigint; h public.world_village_houses%rowtype; v jsonb; c public.world_characters%rowtype;
  ct public.world_village_contrib%rowtype; today date := (now() at time zone 'Asia/Seoul')::date; rid text; v_full boolean; v_ship boolean; st jsonb; st_ok boolean;
  inv jsonb; e record; base text; sk text; slot jsonb; q int; q2 int; cap int; dg jsonb; v_got jsonb; v_its jsonb; left_over jsonb := '{}'::jsonb; st_take jsonb := '{}'::jsonb;
  free_inv int; take_inv int; take_st int; used_st boolean := false; n_items int := 0; acts jsonb := '{}'::jsonb; nm text; mv jsonb; done boolean; s record; av int; sl jsonb;
begin
  perform public.world_travel_guard('마을 일감');
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if (p_items is null or p_items = '{}'::jsonb) and not coalesce(p_report, false) then raise exception '보탤 물품을 고르세요.'; end if;
  cur := public.world_village_current();
  select * into h from public.world_village_houses where id = cur for update;
  if h.moved_at is not null then raise exception '방금 집이 다 지어졌습니다. 다음 집을 확인하세요.' using hint = 'village_moved'; end if;
  v := public.world_village_house_of(h.village);
  select * into c from public.world_characters where owner_id = uid for update;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  if coalesce(c.is_dead, false) or c.health <= 0 or c.downed_at is not null then raise exception '전투불능 상태에서는 보탤 수 없습니다.'; end if;
  rid := (public.world_region_at(c.location)).region_id;
  v_full := rid = v ->> 'region' and public.world_region_open(uid, v ->> 'region');
  v_ship := v_full or rid = ru ->> 'hq';
  if not v_ship then raise exception '%이나 본부 정청에서 보탭니다.', v ->> 'name' using hint = 'village_far'; end if;
  st_ok := public.world_project_st_ok(uid);
  if st_ok then
    insert into public.world_storage(owner_id) values (uid) on conflict do nothing;
    select x.items into st from public.world_storage x where x.owner_id = uid for update;
  end if;
  insert into public.world_village_contrib(house_id, owner_id, day) values (h.id, uid, today) on conflict do nothing;
  select * into ct from public.world_village_contrib where house_id = h.id and owner_id = uid for update;
  dg := case when ct.day = today then ct.day_got else '{}'::jsonb end;
  v_got := ct.got; v_its := ct.items; sl := h.slots;
  inv := coalesce(c.inventory, '{}'::jsonb);
  for e in select key, value from jsonb_each(coalesce(p_items, '{}'::jsonb)) loop
    if jsonb_typeof(e.value) <> 'number' or (e.value)::text::numeric <> floor((e.value)::text::numeric) or (e.value)::text::int < 1 or (e.value)::text::int > 999 then
      raise exception '수량이 올바르지 않습니다.'; end if;
    q := (e.value)::text::int;
    base := public.world_item_base(e.key);
    nm := coalesce((select item_name from public.world_item_catalog where item_id = e.key), e.key);
    sk := null;
    select x.key into sk from jsonb_each(sl) x where x.value ->> 'item' = base and (v_full or x.value ->> 'g' = 'ship')
     order by ((x.value ->> 'got')::int >= (x.value ->> 'need')::int)::int, x.key limit 1;
    if sk is null then
      if exists (select 1 from jsonb_each(sl) x where x.value ->> 'item' = base) then raise exception '「%」은(는) %에서만 보탤 수 있습니다.', nm, v ->> 'name' using hint = 'village_far'; end if;
      raise exception '「%」은(는) 지금 짓는 집에 드는 물품이 아닙니다.', nm;
    end if;
    slot := sl -> sk;
    cap := ceil((slot ->> 'need')::numeric / (ru ->> 'day_div')::numeric)::int;
    q2 := least(q, greatest(0, cap - coalesce((dg ->> sk)::int, 0)), greatest(0, (slot ->> 'need')::int - (slot ->> 'got')::int));
    if q2 < q then left_over := left_over || jsonb_build_object(e.key, coalesce((left_over ->> e.key)::int, 0) + q - q2); end if;
    continue when q2 <= 0;
    free_inv := public.world_give_check(uid, e.key, inv);
    perform public.world_item_lock_guard(uid, e.key, coalesce((inv ->> e.key)::int, 0), q2);
    take_inv := least(q2, free_inv); take_st := q2 - take_inv;
    if take_st > 0 and (not st_ok or coalesce((st ->> e.key)::int, 0) < take_st) then
      raise exception '「%」이(가) 모자랍니다(보탤 수 있는 것 %개 — 장착 중·강화한 것은 빠집니다).', nm, take_inv + case when st_ok then greatest(0, coalesce((st ->> e.key)::int, 0)) else 0 end;
    end if;
    if take_inv > 0 then inv := public.world_inv_add(inv, e.key, -take_inv); end if;
    if take_st > 0 then
      st := case when coalesce((st ->> e.key)::int, 0) - take_st <= 0 then st - e.key else jsonb_set(st, array[e.key], to_jsonb(coalesce((st ->> e.key)::int, 0) - take_st)) end;
      used_st := true; st_take := st_take || jsonb_build_object(e.key, coalesce((st_take ->> e.key)::int, 0) + take_st);
    end if;
    sl := jsonb_set(sl, array[sk, 'got'], to_jsonb((slot ->> 'got')::int + q2));
    v_got := v_got || jsonb_build_object(sk, coalesce((v_got ->> sk)::int, 0) + q2);
    dg := dg || jsonb_build_object(sk, coalesce((dg ->> sk)::int, 0) + q2);
    v_its := v_its || jsonb_build_object(base, coalesce((v_its ->> base)::int, 0) + q2);
    n_items := n_items + q2;
  end loop;
  if coalesce(p_report, false) and v_full then
    for s in select key, value from jsonb_each(sl) where value ? 'task' loop
      cap := ceil((s.value ->> 'need')::numeric / (ru ->> 'day_div')::numeric)::int;
      av := greatest(0, public.world_quest_task_count(uid, s.value -> 'task', h.opened_at) - coalesce((v_got ->> s.key)::int, 0));
      q2 := least(av, greatest(0, cap - coalesce((dg ->> s.key)::int, 0)), greatest(0, (s.value ->> 'need')::int - (s.value ->> 'got')::int));
      continue when q2 <= 0;
      sl := jsonb_set(sl, array[s.key, 'got'], to_jsonb((s.value ->> 'got')::int + q2));
      v_got := v_got || jsonb_build_object(s.key, coalesce((v_got ->> s.key)::int, 0) + q2);
      dg := dg || jsonb_build_object(s.key, coalesce((dg ->> s.key)::int, 0) + q2);
      acts := acts || jsonb_build_object(s.key, q2);
    end loop;
  end if;
  if n_items = 0 and acts = '{}'::jsonb then
    if left_over <> '{}'::jsonb then raise exception '오늘 그 칸에 보탤 수 있는 만큼 다 보탰습니다(칸마다 하루 목표의 1/%까지). 내일 다시 오세요.', ru ->> 'day_div' using hint = 'village_cap'; end if;
    raise exception '보탤 것이 없습니다.' using hint = 'village_none';
  end if;
  if n_items > 0 then
    perform set_config('yh.wear_leaves', 'on', true);
    update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
    if used_st then update public.world_storage set items = st, updated_at = now() where owner_id = uid; end if;
  end if;
  update public.world_village_contrib set got = v_got, day = today, day_got = dg, items = v_its, updated_at = now() where house_id = h.id and owner_id = uid;
  update public.world_village_houses set slots = sl where id = h.id;
  done := not exists (select 1 from jsonb_each(sl) x where (x.value ->> 'got')::int < (x.value ->> 'need')::int);
  if done then mv := public.world_village_movein(h.id); end if;
  return jsonb_build_object('n', n_items, 'acts', acts, 'left', left_over, 'from_storage', st_take, 'moved', mv,
    'content', concat_ws(' · ',
      case when n_items > 0 then to_char(n_items, 'FM999,990') || '개를 보탰습니다' end,
      case when acts <> '{}'::jsonb then '손 보태기 ' || (select to_char(sum((x.value)::text::int), 'FM999,990') from jsonb_each(acts) x) || '회를 알렸습니다' end,
      case when left_over <> '{}'::jsonb then (select sum((x.value)::text::int) from jsonb_each(left_over) x) || '개는 칸이 차거나 오늘 몫이 다 차 돌려받았습니다' end,
      case when mv is not null then public.world_josa(mv ->> 'moved', '이', '가') || ' 이사 왔습니다!' end),
    'view', public.world_village_view(h.village));
end $f$;

create or replace function public.world_village_talk_line(p_uid uuid, h public.world_village_houses, b public.world_village_bonds, mem jsonb)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules() -> 'talk'; c public.world_characters%rowtype; k text; rv numeric := random(); arr timestamptz;
begin
  select * into c from public.world_characters where owner_id = p_uid;
  select max(e.created_at) into arr from public.world_events e where e.actor_id = p_uid and e.event_type = 'travel' and e.created_at > now() - make_interval(mins => (ru ->> 'far_min')::int);
  k := case
    when h.moved_at > now() - interval '1 day' and b.talk_day is null then 'w:moved'
    when b.talk_day is null then 'w:first'
    when b.talk_day < (now() at time zone 'Asia/Seoul')::date - (ru ->> 'long_days')::int then 'w:long'
    when c.health < (ru ->> 'tired_hp')::int then 'w:tired'
    when coalesce(c.erosion, 0) >= (ru ->> 'erosion')::int then 'w:erosion'
    when arr is not null then 'w:far'
    when b.gift_day = (now() at time zone 'Asia/Seoul')::date then 'w:gift'
    when rv < (ru ->> 'time_p')::numeric then 'w:' || public.world_time_phase(now())
    when rv < (ru ->> 'time_p')::numeric + (ru ->> 'weather_p')::numeric then 'w:' || public.world_weather_key(public.world_village_house_of(h.village) ->> 'terr', now())
    else 'z:' || h.nature end;
  return coalesce(public.world_village_pick(k, mem), public.world_village_pick('z:' || h.nature, mem));
end $f$;

create or replace function public.world_village_act(p_house bigint, p_act text, p_item text default null)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_village_rules(); a jsonb := public.world_village_rules() -> 'aff'; h public.world_village_houses%rowtype; v jsonb;
  c public.world_characters%rowtype; b public.world_village_bonds%rowtype; me public.world_village_me%rowtype; today date := (now() at time zone 'Asia/Seoul')::date;
  rid text; gain int := 0; line jsonb; ask_line jsonb; liked boolean := false; base text; free_inv int; inv jsonb; nm text; ns int; v_mem jsonb; need int; v_ask jsonb; stg jsonb := a -> 'stages'; tk text;
begin
  perform public.world_travel_guard('마을 주민');
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if p_act not in ('talk', 'gift', 'ask') then raise exception '알 수 없는 행동입니다.'; end if;
  select * into h from public.world_village_houses where id = p_house;
  if h.id is null or h.moved_at is null or h.left_at is not null then raise exception '그 주민은 지금 마을에 살지 않습니다.'; end if;
  v := public.world_village_house_of(h.village);
  select * into c from public.world_characters where owner_id = uid for update;
  if coalesce(c.is_dead, false) or c.health <= 0 or c.downed_at is not null then raise exception '전투불능 상태에서는 찾아갈 수 없습니다.'; end if;
  rid := (public.world_region_at(c.location)).region_id;
  if rid is distinct from v ->> 'region' or not public.world_region_open(uid, v ->> 'region') then raise exception '%에 가야 주민을 만날 수 있습니다.', v ->> 'name' using hint = 'village_far'; end if;
  insert into public.world_village_me(owner_id) values (uid) on conflict do nothing;
  select * into me from public.world_village_me where owner_id = uid for update;
  if me.day = today and me.house_id is distinct from h.id then
    raise exception '오늘은 %과(와) 마음을 나눴습니다. 교감은 하루에 한 주민과 합니다.', (select y.name from public.world_village_houses y where y.id = me.house_id) using hint = 'village_day';
  end if;
  insert into public.world_village_bonds(owner_id, house_id) values (uid, h.id) on conflict do nothing;
  select * into b from public.world_village_bonds where owner_id = uid and house_id = h.id for update;
  v_mem := me.mem; inv := coalesce(c.inventory, '{}'::jsonb);
  if p_act = 'talk' then
    if b.talk_day = today then raise exception '오늘은 이미 말을 걸었습니다.' using hint = 'village_done'; end if;
    line := public.world_village_talk_line(uid, h, b, v_mem); v_mem := v_mem || jsonb_build_array(line ->> 'id');
    gain := (a ->> 'talk')::int;
    if b.stage >= (a ->> 'ask_from')::int and b.ask is null and coalesce(b.ask_day, '1900-01-01') <> today and random() < (a ->> 'ask_p')::numeric then
      ask_line := public.world_village_pick('j:' || h.job || ':ask', v_mem); v_mem := v_mem || jsonb_build_array(ask_line ->> 'id');
      v_ask := jsonb_build_object('item', (ru -> 'jobs' -> h.job -> 'ask') ->> floor(random() * jsonb_array_length(ru -> 'jobs' -> h.job -> 'ask'))::int,
        'n', ((a -> 'ask_n') ->> 0)::int + floor(random() * (((a -> 'ask_n') ->> 1)::int - ((a -> 'ask_n') ->> 0)::int + 1))::int, 'line', ask_line ->> 't');
    end if;
    update public.world_village_bonds set talk_day = today, ask = coalesce(v_ask, public.world_village_bonds.ask) where owner_id = uid and house_id = h.id;
  elsif p_act = 'gift' then
    if b.gift_day = today then raise exception '오늘은 이미 선물을 건넸습니다.' using hint = 'village_done'; end if;
    if p_item is null then raise exception '건넬 물품을 고르세요.'; end if;
    nm := coalesce((select item_name from public.world_item_catalog where item_id = p_item), p_item);
    if not coalesce((select i.tradeable from public.world_item_catalog i where i.item_id = p_item), false) then raise exception '「%」은(는) 건넬 수 없는 물품입니다.', nm; end if;
    free_inv := public.world_give_check(uid, p_item, inv);
    if free_inv < 1 then raise exception '「%」을(를) 건넬 수 없습니다(가방에 없거나 장착 중·잠금·강화한 것).', nm; end if;
    perform public.world_item_lock_guard(uid, p_item, coalesce((inv ->> p_item)::int, 0), 1);
    base := public.world_item_base(p_item);
    liked := public.world_village_liked(h.job, base);
    gain := case when liked then (a ->> 'liked')::int else (a ->> 'gift')::int end;
    inv := public.world_inv_add(inv, p_item, -1);
    perform set_config('yh.wear_leaves', 'on', true);
    update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
    update public.world_village_bonds set gift_day = today where owner_id = uid and house_id = h.id;
  else
    if b.ask is null or coalesce(b.ask_day, '1900-01-01') = today then raise exception '지금 받은 부탁이 없습니다.' using hint = 'village_done'; end if;
    tk := b.ask ->> 'item'; need := (b.ask ->> 'n')::int; nm := coalesce((select item_name from public.world_item_catalog where item_id = tk), tk);
    free_inv := public.world_give_check(uid, tk, inv);
    if free_inv < need then raise exception '「%」이(가) 모자랍니다(가방에 %개 필요).', nm, need; end if;
    perform public.world_item_lock_guard(uid, tk, coalesce((inv ->> tk)::int, 0), need);
    inv := public.world_inv_add(inv, tk, -need);
    perform set_config('yh.wear_leaves', 'on', true);
    update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
    gain := (a ->> 'ask')::int;
    update public.world_village_bonds set ask = null, ask_day = today where owner_id = uid and house_id = h.id;
  end if;
  select * into b from public.world_village_bonds where owner_id = uid and house_id = h.id;
  ns := (select count(*)::int - 1 from jsonb_array_elements_text(stg) x where x::int <= b.aff + gain);
  update public.world_village_bonds set aff = aff + gain, stage = greatest(stage, ns), last_at = now() where owner_id = uid and house_id = h.id;
  update public.world_village_me set day = today, house_id = h.id, mem = case when jsonb_array_length(v_mem) > (ru -> 'talk' ->> 'mem')::int
      then (select jsonb_agg(e order by o) from jsonb_array_elements(v_mem) with ordinality q(e, o) where o > jsonb_array_length(v_mem) - (ru -> 'talk' ->> 'mem')::int) else v_mem end,
    talks = talks + 1 where owner_id = uid;
  if ns > b.stage then
    perform public.world_village_letter(uid, h.id, 'bond');
    if ns >= jsonb_array_length(stg) - 1 then
      perform public.world_title_award_check(uid, 'village');
      if public.world_village_rule_count(uid, '{"village":"kinds"}'::jsonb) >= jsonb_array_length(ru -> 'order')
         and not exists (select 1 from public.world_faction_unlocks u where u.owner_id = uid and u.unlock_key = ru ->> 'style') then
        insert into public.world_faction_unlocks(owner_id, unlock_key) values (uid, ru ->> 'style');
        insert into public.world_notifications(user_id, kind, title, content, payload)
        values (uid, 'reward', '이름 색 「' || (ru ->> 'style_name') || '」', '열세 갈래 주민 모두와 오랜 벗이 되어 이름 색 「' || (ru ->> 'style_name') || '」을 받았습니다.', jsonb_build_object('name_style', ru ->> 'style'));
      end if;
    end if;
  end if;
  return jsonb_build_object('act', p_act, 'gain', gain, 'liked', liked, 'aff', b.aff + gain, 'stage', greatest(b.stage, ns), 'up', ns > b.stage,
    'line', case when line is not null then replace(line ->> 't', '{이름}', c.character_name) end,
    'ask', case when v_ask is not null then v_ask || jsonb_build_object('name', (select item_name from public.world_item_catalog where item_id = v_ask ->> 'item')) end,
    'content', case p_act when 'talk' then public.world_josa(h.name, '과', '와') || ' 이야기를 나눴습니다' when 'gift' then h.name || '에게 「' || nm || '」을(를) 건넸습니다' || case when liked then ' · 반가워합니다' else '' end
      else h.name || '의 부탁을 들어주었습니다' end || ' · 친밀도 +' || gain || case when ns > b.stage then ' · 사이가 한 단계 가까워졌습니다' else '' end,
    'view', public.world_village_view(h.village));
end $f$;

create or replace function public.world_village_brief(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); rid text; x jsonb; h public.world_village_houses%rowtype;
begin
  select (public.world_region_at(c.location)).region_id into rid from public.world_characters c where c.owner_id = p_uid;
  select y into x from jsonb_array_elements(ru -> 'villages') y where y ->> 'region' = rid;
  if x is null and rid is distinct from ru ->> 'hq' then return null; end if;
  select * into h from public.world_village_houses where moved_at is null order by seq limit 1;
  return jsonb_build_object('key', x ->> 'key', 'name', x ->> 'name', 'stage', case when x is not null then public.world_village_stage(x ->> 'key') end, 'stages', (x ->> 'stages')::int,
    'hq', x is null, 'open', x is null or public.world_region_open(p_uid, x ->> 'region'),
    'n', case when x is not null then (select count(*) from public.world_village_houses y where y.village = x ->> 'key' and y.moved_at is not null and y.left_at is null) end,
    'cur', case when h.id is not null then jsonb_build_object('village', h.village, 'name', h.name, 'kind', h.kind,
      'pct', (select floor(100 * sum(least(1, (s.value ->> 'got')::numeric / greatest(1, (s.value ->> 'need')::numeric))) / count(*)) from jsonb_each(h.slots) s)) end);
end $f$;

create or replace function public.world_village_where()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); h public.world_village_houses%rowtype;
begin
  select * into h from public.world_village_houses where moved_at is null order by seq limit 1;
  return jsonb_build_object('cur', public.world_village_house_of(h.village) ->> 'region', 'name', h.name, 'kind', h.kind,
    'stages', (select jsonb_object_agg(x ->> 'region', jsonb_build_array(public.world_village_stage(x ->> 'key'), (x ->> 'stages')::int)) from jsonb_array_elements(ru -> 'villages') x));
end $f$;

create or replace function public.world_village_rule_count(p_owner uuid, p_rule jsonb)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare top int := ((public.world_village_rules() -> 'aff' -> 'stages') ->> -1)::int;
begin
  return case p_rule ->> 'village'
    when 'bond' then (select count(*) from public.world_village_bonds b join public.world_village_houses h on h.id = b.house_id where b.owner_id = p_owner and b.aff >= top and h.village = p_rule ->> 'v')
    when 'kinds' then (select count(distinct h.kind) from public.world_village_bonds b join public.world_village_houses h on h.id = b.house_id where b.owner_id = p_owner and b.aff >= top)
    when 'houses' then (select count(*) from public.world_village_contrib ct where ct.owner_id = p_owner and ct.share >= (public.world_village_rules() ->> 'share_min')::numeric)
    else 0 end;
end $f$;

do $d$ declare f text; begin
  foreach f in array array['world_village_liked(text,text)', 'world_village_pick(text,jsonb)', 'world_village_house_of(text)', 'world_village_stage(text)', 'world_village_open_next()', 'world_village_current()',
    'world_village_letter(uuid,bigint,text)', 'world_village_share(bigint,uuid)', 'world_village_movein(bigint)', 'world_village_slot_rows(uuid,bigint,boolean)',
    'world_village_talk_line(uuid,world_village_houses,world_village_bonds,jsonb)', 'world_village_brief(uuid)', 'world_village_rule_count(uuid,jsonb)', 'world_village_rules()'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
  end loop;
  foreach f in array array['world_village_view(text)', 'world_village_give(jsonb,boolean)', 'world_village_act(bigint,text,text)', 'world_village_where()'] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $d$;
grant execute on function public.world_village_brief(uuid) to fn_owner_field;


insert into public.world_village_lines(k, lines)
select x.k, array(select jsonb_array_elements_text(x.lines)) from jsonb_to_recordset($J$[{"k":"c:blunt:bond","lines":["{이름} 님이 오면 큰 잔을 꺼냅니다. 작은 잔으론 얘기 끝까지 못 버텨요.","편지는 서랍에 둡니다. 열 때마다 종이 스치는 소리가 나요.","다음엔 그냥 들어오세요. {이름} 님이 두드리는 소리엔 이제 놀라지도 않아요."]},{"k":"c:blunt:bye","lines":["닳은 문패는 두고 갑니다. 손끝으로 쓸면 글씨가 아직 느껴져요.","길에서 마주치면 불러요. 멀어도 목소리는 알아듣습니다.","남은 찻잎은 가져가요. 뜨거운 물을 부으면 냄새가 오래갑니다."]},{"k":"c:blunt:move","lines":["돗자리 냄새가 좀 납니다. 그래도 앉을 데는 생겼어요.","이사 날 구운 빵은 아직 따뜻해요. 들르면 떼어 드리죠.","문에 기름을 발랐어요. 마르면 문을 열어 둘게요."]},{"k":"c:blunt:usual","lines":["오시면 문을 밀어요. 빗장 소리가 나도 걸어 둔 건 아닙니다.","차는 따뜻할 때 드세요. 식으면 떫습니다.","돌아가는 길에 자갈을 조심하세요. 발밑에서 잘 굴러요.","비가 오면 처마 밑으로 드세요. 문 앞은 미끄럽습니다.","해가 지면 창에 불을 켜 둡니다. 지나가다 보일 거예요.","손이 시리면 화로에 대세요. 숯은 남았습니다.","신 밑창은 보고 가세요. 젖은 모래가 잘 붙어요.","물병이 비었으면 채워 가요. 오늘 받은 물은 맑습니다.","배가 고프면 빵을 떼 가요. 겉이 좀 딱딱합니다.","바람이 세면 문을 잡고 닫으세요. 꽤 세게 울립니다.","눈이 부시면 안으로 드세요. 발을 쳐 뒀습니다.","졸리면 평상에 누워요. 볕 든 쪽은 아직 따뜻합니다."]},{"k":"c:brag:bond","lines":["님만 제 차가 너무 진하다고 할 수 있어요. 덕분에 물을 더 붓는 솜씨도 늘었죠.","{이름} 님이 앉던 자리에 천을 펴 둡니다. 온 마을에서 제일 부드러운 천이에요.","다음에도 제 얘기에 웃어 주세요. {이름} 님 웃음에 밀릴 만큼 크게 떠드는 연습을 해 둘게요."]},{"k":"c:brag:bye","lines":["멀리 가도 큰 종소리가 들리면 저를 떠올려요. 저도 그만한 목소리로 인사할 테니까요.","언제고 다시 만나면 그때는 같이 뜨거운 빵을 쪼개요. 오늘보다 크게 바삭거리게 구울게요.","제가 떠난 뒤 구운 차 냄새가 나면 제 솜씨를 따라 하는 사람이 생긴 줄 아세요."]},{"k":"c:brag:move","lines":["오늘 막 들어온 집인데 목소리가 쩌렁쩌렁해요. 오시면 어느 구석이 제일 잘 울리는지 알려 드리죠.","이삿짐에서 말린 꽃을 꺼내 놨어요. 이 집 냄새가 동네에서 제일 좋을 때 오세요.","새 문고리가 번쩍입니다. 손님이 더 와서 자꾸 만져야 사람 사는 집처럼 닳겠죠."]},{"k":"c:brag:usual","lines":["다음엔 제 박수 소리를 따라오세요. 저 멀리서부터 들리게 쳐 드리죠.","식기 전에 제 빵 드세요. 겉을 깨무는 소리가 온 동네에 퍼질 거예요.","더우면 그늘로 와요. 제가 서 있기만 해도 꽤 넓게 드리워지거든요.","밤길에 등불이 작으면 손을 흔들어요. 제가 창에 걸어 둔 불은 별보다 밝아요.","곧 만든 절임을 맛보여 드리죠. 그 신맛에 잠든 혀도 벌떡 일어날걸요.","찬바람은 제 문 앞에서 힘을 못 써요. 추운 날일수록 들러 보세요.","가실 때 물을 떠 가세요. 너무 맑아서 뚜껑을 열어야 든 줄 알아요.","먼 길 가기 전에 가죽 끈을 맡겨요. 매듭이 손에 배기기도 전에 매 드리죠.","봉투를 잘 접어서 보냅니다. 펴지는 소리부터 기막힐 거예요.","오시거든 돌계단을 천천히 오르세요. 저야 뛰어도 발소리 하나 안 나지만요.","다음엔 구운 콩 냄새를 따라 오세요. 제 솜씨면 문을 닫아도 향이 새요.","등 뒤가 따뜻하면 제가 피운 화롯불 덕인 줄 아세요. 열이 멀리까지 가거든요."]},{"k":"c:brave:bond","lines":["{이름} 님이 오시면 구운 빵을 뜨거울 때 갈라요. 서두르지 않아도 같이 먹을 시간이 있잖아요.","이젠 {이름} 님 발자국 소리가 멀어져도 알겠어요. 또 돌아올 소리니까요.","{이름} 님 편지는 밤에도 읽어요. 제일 환한 등잔 아래에 딱 펼쳐 놓고요."]},{"k":"c:brave:bye","lines":["다시 만날 땐 손바닥이 얼얼하게 마주쳐요. 인사부터 크게 합시다!","멀리서도 빵 냄새가 나면 저처럼 가운데부터 크게 뜯어 먹어요.","저는 떠나도 {이름} 님 목소리는 기억합니다. 다음에 부르는 소리 놓치지 않을게요."]},{"k":"c:brave:move","lines":["새집의 첫 지붕 소리를 꼭 들으러 와요. 바람이 불면 돌도 같이 웁니다.","이삿짐 위에 깔아 둔 천이 따뜻해졌어요. 자리가 없으면 거기 같이 앉아요.","오늘 새집에서 불을 피웠어요. 밖에서 연기 냄새가 나도 주저 말고 들어와요."]},{"k":"c:brave:usual","lines":["바람이 불어도 오세요. 문 앞 밝은 데까진 제가 마중 나갑니다.","돌아갈 때 찬물 챙겨요. 더울 때 한 모금이면 다시 걸을 만해요.","오다가 발밑이 질척거리면 신부터 벗고 들어와요. 제가 마른 걸 내드리죠.","뜨거운 국을 남겨 뒀어요. 배고프면 한 술 뜨고 가요!","다음엔 볕 드는 자리에서 만나요. 그늘은 아직 바닥이 차요.","저녁에 쿵 소리가 나도 걱정 마세요. 줄 당기는 연습을 하고 있을 거예요.","차가 너무 쓰면 그냥 뱉어요. 맛있는 걸로 다시 우리면 되죠.","길에 낙엽이 바삭거리면 그쪽으로 걸어와요. 제가 발소리를 듣고 문을 열게요.","등잔불이 보이면 잠깐이라도 들르세요. 다리 좀 펴고 가면 좋죠.","길에서 팔에 힘이 빠지면 짐 내려놔요. 손에 눌린 자국부터 펴야죠.","다음엔 제 손에 밴 솔 냄새를 맡아 봐요. 좋은 장작을 골라 놓을게요.","이 종이는 부드러워서 주머니에 푹 찔러 넣어도 돼요. 편히 들고 다녀요."]},{"k":"c:chatty:bond","lines":["{이름} 님한텐 말려 놓은 찻잎을 아끼지 않아요. 뜨거운 물을 더 부어도 오래 계시고요.","편지에서 낯익은 종이 냄새가 나면 몰래 웃어요. 이젠 들켜도 괜찮겠죠?","다음에 오시면 말없이 앉아 있어도 돼요. 찻물 끓는 소리도 같이 듣기 좋더라고요."]},{"k":"c:chatty:bye","lines":["어디서든 비슷한 종소리를 들으면 여기 얘기를 할 것 같아요. {이름} 님 얘기도 길게요.","다시 만날 땐 따뜻한 빵부터 반으로 갈라요. 어디부터 얘기할지는 씹으면서 고르고요.","멀리서 편지가 오면 봉투 모서리부터 만져 볼래요. {이름} 님은 접는 버릇이 있으니까요."]},{"k":"c:chatty:move","lines":["새집의 빈 솥이 얼마나 잘 울리는지 들려드릴게요. 오실 땐 귀만 챙겨 오세요.","새 현관 발이 너무 빳빳해요. {이름} 님도 오셔서 자주 밟아 주세요.","첫날부터 집 안에 차 향을 잔뜩 피웠어요. 향이 빠지기 전에 한 잔 하러 오세요."]},{"k":"c:chatty:usual","lines":["다음에 오시면 신 냄새 나는 절임을 같이 맛봐요. 저 혼자만 놀라기 억울하잖아요.","돌아오실 때 신발 소리를 크게 내 주세요. 제가 말하다 보면 두드리는 소리를 놓치거든요.","창을 열면 바람 소리가 커요. 멀리서 인사하실 거면 두 손을 흔들어 주세요.","볕 드는 의자는 {이름} 님 몫이에요. 저 앉고 싶어지기 전에 오세요.","빵 굽는 냄새가 나면 들러요. 제가 먼저 잘라 먹고도 많이 남겨 둘게요.","길에서 낯선 풀을 보면 얘기해 주세요. 냄새가 어땠는지도 꼭요.","종이 끝이 까슬해졌어요. 더 쓰기 전에 접어야겠죠?","찬바람이 들어오면 옷깃을 여미세요. 다음에 목 쉰 소리로 인사하면 속상하니까요.","물 마실 때 잔을 빙 돌려 보세요. 빛에 비친 무늬 얘기는 만날 때 해 드릴게요.","밤길에 휘파람이 들리면 저인 줄 아세요. 음이 틀리면 더 확실하고요.","다음엔 말린 대추를 가져가요. 씹을수록 다니까 말이 끊겨도 괜찮아요.","봉투 닫을 풀이 끈적해요. {이름} 님이 펼칠 자리는 조금 남겨 둘게요."]},{"k":"c:easy:bond","lines":["차가 식을 때까지 앉아 있어요. {이름} 님이랑 있으면 식은 차도 달아요.","{이름} 님은 천천히 와도 알아요. 문 앞 돌에 닿는 걸음이 요샌 귀에 익었어요.","보내 주신 종이는 만지면 부드러워요. 쓴 날이 오래 지나도 서랍에 둘래요."]},{"k":"c:easy:bye","lines":["먼 데서도 볶은 차 냄새를 맡으면 님하고 앉아 있던 때가 생각날 거예요.","또 만나면 찬물부터 나눠요. 걸어온 얘기는 숨이 고르면 하고요.","떠나는 날의 바람을 기억해 두려고요. {이름} 님한테 다음에 만날 때 들려주게요."]},{"k":"c:easy:move","lines":["새집에는 무슨 냄새가 날지 궁금해요. 첫 차는 {이름} 님 오실 때 우리려고요.","쌓아 둔 짐 옆에 볕이 드네요. 집 구경 오시면 거기부터 앉아요.","이사 온 날이라 문이 뻑뻑해요. 두드리시면 천천히 열어 드릴게요."]},{"k":"c:easy:usual","lines":["차에서 김이 나도 급히 마시지 마요. 두 손부터 녹이면 돼요.","오실 때 그늘을 따라 걸어요. 바닥이 뜨거우면 걸음이 바빠지니까요.","마당까지 드는 볕은 길어요. 언제 들러도 앉아서 쉴 데가 있어요.","잘 익은 열매는 살짝 눌러 보면 알아요. 문 앞 바구니에서 골라 가세요.","손이 비는 날엔 물 흐르는 소리나 같이 들어요.","낮잠이 오면 한숨 주무세요. 창가 발이 빛을 반쯤 가려 줘요.","돌아가는 길이 어두우면 등잔을 빌려 가요. 기름 넉넉히 넣었어요.","바람이 잠잠해지면 나서요. 옷이 펄럭이면 걷기도 번거롭잖아요.","다음엔 대추 과자를 같이 먹어요. 입이 붙으면 얘기도 좀 쉬었다 하고요.","흙길이 질면 처마에서 기다려요. 처마 끝에 떨어지는 물부터 잦아들 거예요.","해 저물면 걸음 줄여요. 멀리서 풀벌레 우는 게 잘 들려요.","따뜻한 천을 무릎에 얹어 두세요. 편지는 손이 풀리면 접고요."]},{"k":"c:fussy:bond","lines":["{이름} 님 잔의 이 빠진 부분은 바깥으로 돌려 놔요. 손가락에 걸리면 신경 쓰시잖아요.","{이름} 님이 보내는 편지는 가장 어두운 서랍에 둬요. 볕 먹은 먹빛은 돌아오지 않거든요.","다음에 오시면 덜 단 과자를 내죠. 지난번 것도 끝에 달다고 하셨으니까요."]},{"k":"c:fussy:bye","lines":["떠나도 끈을 다시 매는 법은 기억하세요. 손바닥이 쓸릴 만큼 당길 필요는 없어요.","남은 나무 그릇은 {이름} 님이 써요. 얇게 발린 기름 냄새는 곧 빠집니다.","작별 인사는 가까이서 해 주세요. 바람에 말끝을 놓치면 두고두고 궁금할 테니까요."]},{"k":"c:fussy:move","lines":["새집 문턱이 높아요. 오실 땐 발끝이 걸리지 않게 보세요.","집 안에 기름 냄새가 남았어요. 발라 놓은 게 마르면 차를 내죠.","오늘 짐은 들였어요. 바닥이 마르면 앉을 자리부터 펴겠습니다."]},{"k":"c:fussy:usual","lines":["봉한 풀은 마르거든 접으세요. 덜 마르면 손가락에 일어납니다.","길에 흰 돌이 있으면 밟고 지나가지 마세요. 발밑에서 잘 굴러요.","물 뜨고 뚜껑부터 닫으세요. 먼지 맛은 끓여도 그대로예요.","다음엔 끈이 젖기 전에 들르세요. 젖은 걸 당기면 손이 쓸립니다.","덜 익은 열매는 가져가지 마세요. 꼭지 둘레가 단단하면 아직 멀었어요.","등잔을 들일 땐 재를 털어요. 심지가 막히면 그을음 냄새만 납니다.","나가실 때 문을 살짝 당겨 봐요. 걸쇠가 걸리면 소리가 납니다.","식은 빵은 찬 곳에 두세요. 김이 남았을 때 싸면 눅눅해요.","눈이 부시거든 발을 내려요. 억지로 읽다가 줄을 놓치지 말고요.","먼 데 가실 때 이끼 낀 돌은 피해요. 보기보다 훨씬 미끄러워요.","신발은 뒤축까지 털고 가세요. 모래 한 알도 오래 걸으면 아픕니다.","찻잔은 식으면 씻으세요. 뜨거울 때 찬물을 대면 금이 가요."]},{"k":"c:shy:bond","lines":["이제는 {이름} 님 앞에서 차가 떫다고 말해도 될 것 같아요.","{이름} 님이 웃으면 저도 따라 웃어요. 소리가 조금 나도 모른 척해 주세요.","편지를 접는 소리가 납니다. {이름} 님이 다시 펴실 생각을 하니 좋네요."]},{"k":"c:shy:bye","lines":["다시 뵈면 그땐 먼저 인사할게요. 작은 소리라도 알아들으실 것 같아요.","먼 데서도 같은 꽃향이 나면 여기 생각을 할 것 같아요. {이름} 님 생각도요.","떠나며 남긴 천은 앉을 때 쓰세요. 마지막으로 햇볕에 한 번 말렸어요."]},{"k":"c:shy:move","lines":["이사 온 집에 볕이 잘 들어요. 구경 오시면 제가 발을 걷어 둘게요.","새방에서 나무 냄새가 나요. 익숙해지기 전에 {이름} 님도 맡아 보시면 좋겠어요.","아직 짐이 많아서 길이 좁아요. 오시기 전에 자리를 조금 비워 볼게요."]},{"k":"c:shy:usual","lines":["차가 아직 따뜻할 때 오시면 좋겠어요.","문짝이 삐걱대도 놀라지 마세요. 그 소리가 나면 제가 안에서 기다릴게요.","볕에 데운 돌이 식기 전까지는 아마 마당에 있을 거예요.","좋은 냄새가 나는 열매를 우연히 골랐어요. 하나 받아 주실래요?","옷에 바람이 들면 문 옆 천을 가져가셔도 돼요.","밤에 길이 어두우면 창에 걸린 등불을 찾아 주세요.","만져 보면 보드라운 실이 있어요. 다음에 오시면 보여 드리고 싶어요.","지금 먹어도 괜찮다면 따뜻한 빵이 있어요.","편지 모서리가 까칠하니까 손끝을 조심해 주세요.","돌아가는 길에 풀벌레 소리가 나면 잠깐 들어 보세요. 저는 그 소리가 좋아요.","맑은 물을 조금 남겼어요. 목이 마르실 때 가져가 주세요.","젖은 발로 오래 걷지 마세요. 마른 천을 여기 놓아 둘게요."]},{"k":"c:warm:bond","lines":["{이름} 님과는 식은 차가 맛없다고 솔직히 말해도 되겠어요. 같이 새로 우리면 되니까요.","{이름} 님 몫은 언제나 부드러운 쪽이에요. 아무 말 안 하셔도 그쪽을 남겨 둘게요.","이젠 조용히 걸어오셔도 알아요. 문밖에서 숨 고르는 소리가 익숙해져서요."]},{"k":"c:warm:bye","lines":["멀리 가도 볕에 마른 천을 만지면 {이름} 님과 쉬던 자리가 생각날 거예요.","다시 보게 되면 손부터 녹여요. 무슨 일이 있었는지는 차를 마시고요.","떠나기 전에 말린 열매를 남겨요. 멀리서도 {이름} 님이 달게 드시면 좋겠어요."]},{"k":"c:warm:move","lines":["새집에 들어오면 차 향부터 맡아 봐요. 손님 맞을 때 쓰려고 잎을 아껴 뒀어요.","새집 볕에 방석을 말렸어요. {이름} 님이 오시면 따뜻한 쪽으로 깔아 드릴게요.","오늘 걸어 둔 문발 사이로 빛이 듭니다. 언제든 걷고 들어오세요."]},{"k":"c:warm:usual","lines":["허기지면 들르세요. 푹 끓인 죽이 냄비에 남아 있어요.","멀리 다녀오신 날엔 찬물에 발부터 식혀요. 수건은 문 옆에 둘게요.","볕이 세면 그늘 쪽에 앉아요. 얼굴이 식을 때까지 여기 있어도 돼요.","갈라진 손에는 천을 한 겹 감아 두세요. 바람만 스쳐도 쓰리잖아요.","길에 바람이 불면 옷깃을 여미세요. 목덜미가 차면 밤새 잠이 안 와요.","다음에 오면 따뜻한 자리부터 내어 드릴게요. 아궁이 옆이 제일 먼저 데워져요.","잘 익은 과일은 다 못 먹으니 하나씩 가져가요. 꼭지에서 단내 나는 걸로 골랐어요.","눈이 피곤하면 글씨를 더 읽지 마요. 까만 데를 한동안 보고 쉬어요.","해가 졌으면 등불을 빌려 가세요. 발밑이 조금이라도 환하면 덜 무섭죠.","속이 더부룩하면 매운 건 두고 가요. 따뜻한 맑은 국도 있어요.","비 온 뒤에 오시면 신 속에 마른 풀부터 갈아 넣어요. 축축한 발로 오래 걷지 말고요.","다음엔 아무 말 없이 앉아도 돼요. 끓는 물 소리라도 같이 들어요."]},{"k":"e:bird","lines":["{주민}은(는) 깃을 털 때마다 옆에 걸어 둔 종을 울려요. 아침이면 다들 그 소리를 들어요.","{주민}은(는) 젖은 날개를 볕 쪽으로 펼쳐요. 물기가 마르면 깃빛이 훨씬 밝아져요."]},{"k":"e:breaker","lines":["{주민}은(는) 깨진 돌의 속이 환하면 물로 씻어 창턱에 올려 놔요.","{주민}은(는) 돌이 갈라지는 소리로 속에 틈이 있었는지 알아맞혀요."]},{"k":"e:ghost","lines":["{주민}은(는) 불가에 앉으면 손 너머로 불빛이 옅게 비쳐요.","{주민}은(는) 문에 걸린 얇은 발이 서늘하게 흔들리면 곧 안에서 인사를 해요."]},{"k":"e:giant","lines":["{주민}은(는) 커다란 손으로 젖은 빨래를 꼭 짜 줘요. 물이 쏟아져 바닥이 금세 흥건해져요.","{주민}은(는) 걸음을 아주 살살 옮겨요. 그래도 마룻장이 둔하게 울려서 금방 알아요."]},{"k":"e:mirror","lines":["{주민}은(는) 광을 닦을 때마다 맞은편 벽에 작은 볕이 생겨요.","{주민}은(는) 등을 돌려도 옆에 누가 오는지 알아채요. 몸에 비친 빛이 먼저 움직이거든요."]},{"k":"e:shadow","lines":["{주민}이(가) 그늘에서 오면 다가오는 줄도 몰라요. 솔잎 밟는 소리가 먼저 들려요.","{주민}은(는) 해가 높을 때 담 뒤에서 쉬어요. 그쪽에 가 보면 볕 아래보다 손이 금세 식어요."]},{"k":"e:shell","lines":["{주민}은(는) 문턱을 넘을 때 몸을 옆으로 돌려요. 껍데기가 문에 닿으면 꽤 큰 소리가 나거든요.","{주민}은(는) 저녁마다 껍데기에 기름을 발라요. 지나갈 때마다 고소한 냄새가 나요."]},{"k":"e:sky","lines":["{주민}은(는) 바람이 좋으면 소매를 펴고 섭니다. 가까이 가면 비 오기 전 냄새가 나요.","{주민}은(는) 흐린 날에 지붕 빛깔을 보고 해가 들 때를 알아맞혀요."]},{"k":"e:swarm","lines":["{주민}은(는) 좁은 틈으로 들어가 잃어버린 씨앗을 찾아요. 돌아오는 소리가 빗방울처럼 가벼워요.","{주민}은(는) 마른 꽃을 다 같이 옮겨요. 문 앞을 지날 때 향이 한꺼번에 났어요."]},{"k":"e:venom","lines":["{주민}은(는) 찻집에 들어서면 꿀 향부터 맡고 더듬이를 들어요.","{주민}은(는) 창에 앉아 볕을 쫴요. 등 쪽 무늬가 햇빛 아래선 보랏빛이에요."]},{"k":"e:ward","lines":["{주민}은(는) 장작을 나르면 쇠 팔에 톱밥이 붙어요. 손을 털어도 한동안 솔 향이 나요.","{주민}은(는) 창에 기대면 쇠 어깨가 반짝여요. 해 들 때 가면 문밖에서도 보여요."]},{"k":"e:water","lines":["{주민}은(는) 물항아리 곁을 지날 때마다 소매를 적셔요. 천이 짙어지는 걸 보면 방금 다녀갔구나 해요.","{주민}은(는) 맑은 물을 따라 줄 때 사발 바닥까지 보이는지 먼저 살펴요."]},{"k":"e:wood","lines":["{주민}은(는) 잎이 마르면 손목을 물그릇에 담가요. 물기 오른 뒤엔 풋내가 나요.","{주민}은(는) 바람에 가지가 흔들릴 때 손을 같이 흔들어요. 여린 잎은 그때 빛을 받아요."]},{"k":"j:boat:ask","lines":["뱃줄이 손바닥을 긁어요. 부드러운 삼실이 남으면 나눠 주실래요?","노 손잡이가 갈라졌어요. 질긴 천 조각으로 감게 조금만 구해 주실래요?","널빤지 틈으로 물이 차게 스며들어요. 틈을 막을 송진이 있을까요?","배 밑 물을 퍼낼 때마다 사발이 달각거려요. 나무 바가지가 있으면 빌려 주세요.","젖은 돛에서 쉰내가 나요. 널 곳을 비울 동안 저쪽 줄을 잡아 주실래요?","뱃전에 건 등잔이 흔들려요. 고리를 만들 굵은 철사가 있을까요?","닻에 흙이 말라붙었어요. 긁어낼 납작한 돌을 하나 찾아 주실래요?","노 받침이 너무 크게 울어요. 사이에 끼울 가죽 한 조각을 얻을 수 있을까요?"]},{"k":"j:boat:story","lines":["노 끝이 물 밑 자갈에 긁혔어요. 긁힌 쪽을 만지니 가시가 일었더군요.","뱃전에 앉아 줄을 꼬았어요. 삼 냄새가 손바닥에 오래 남아요.","물에 뜬 씨앗이 배보다 먼저 돌아가더군요. 노를 들어 물길을 살폈어요.","노 받침에 기름을 쳤어요. 밤에 저어도 끼익거리는 소리가 덜해요.","빈 배 밑에 물이 찼어요. 바가지로 푸니 배가 가벼워져 발에 느껴지더군요.","뱃짐 밑에 마른 풀을 깔았어요. 그릇 부딪히는 소리가 잦아들었어요.","해가 뜨니 물빛이 번쩍여서 그늘 쪽 물길을 탔어요.","어제는 발목까지 물을 맞았어요. 저녁까지 신 안이 서늘했죠.","돛을 펼쳤다가 바람에 귓바퀴를 맞았어요. 천 소리가 어찌나 큰지요.","진흙이 닻에 달라붙었어요. 널빤지 위로 올리니 젖은 흙내가 올라왔죠.","배 밑칠을 긁어냈더니 마른 송진 냄새가 나요.","나룻줄을 풀자 잔물결이 배를 툭 밀었어요. 노 젓기 좋은 아침이었죠."]},{"k":"j:cook:ask","lines":["절임이 아직 단맛만 나요. 새콤한 즙을 낼 열매가 있을까요?","빵이 뜨거워서 판에서 떼기 힘들어요. 넓적한 주걱을 빌려줄래요?","콩을 가르는데 껍질이 바삭거려요. 서로 섞이지 않게 빈 그릇을 내줄래요?","국에서 잡내가 조금 나요. 잎이 싱싱한 파를 구해 주실래요?","물이 너무 끓어 솥뚜껑이 떨려요. 마른 행주로 저 손잡이를 잡아 주세요.","가루가 눅눅해졌어요. 고운 체가 있으면 한 번 내리고 싶어요.","구운 씨앗 냄새가 아주 좋아요. 향이 빠지기 전에 담을 작은 병 좀 구해 주세요.","뜨거운 그릇을 그냥 상에 올리긴 어려워요. 마른 나무 받침이 있나요?"]},{"k":"j:cook:story","lines":["콩을 천천히 볶았어요. 한 알 깨물어 보니 안쪽까지 고소해요.","생강을 써는 동안 코가 찡했어요. 국에 넣을 건 생각보다 적더군요.","솥 바닥에서 기포가 톡톡 터져요. 약불로 두니 죽이 잘 풀렸어요.","절임 단지를 열었더니 새콤한 향이 얼굴을 덮었어요.","밀가루를 체에 치고 나니 손마디에 흰 선이 생겼어요.","잘 익은 무는 젓가락을 대기만 해도 갈라졌어요.","구운 빵을 나무판 위에 세웠어요. 껍질이 식으면서 바삭 소리가 났죠.","뜨거운 돌판에 물 한 방울이 지글대며 사라졌어요. 반죽 올릴 때가 됐더군요.","잎을 데치고 찬물에 헹궜어요. 색이 더 짙게 살아났어요.","말린 향신료를 갈아 두니 부엌이 저녁 내내 매콤했어요.","국을 한 술 떠보니 끝맛이 써요. 그릇에 담기 전에 파를 더 넣어 봤어요.","기름을 걸러서 작은 병에 담았어요. 햇빛을 받으니 맑은 금빛이 나요."]},{"k":"j:herb:ask","lines":["뿌리 끝이 자꾸 부러져요. 땅을 얕게 팔 나무 주걱이 있을까요?","말린 잎에 먼지가 앉아요. 덮어 둘 얇은 천을 구해 주실래요?","바구니 벽이 거칠어서 꽃잎이 걸려요. 안에 깔 부드러운 종이가 필요해요.","빻은 가루가 눅눅해져요. 뚜껑이 꼭 맞는 단지를 하나 찾아 주실래요?","손에 쓴 즙이 배었어요. 헹굴 물을 조금 떠다 주시겠어요?","잎 밑면이 잘 안 보여요. 잠깐 등잔을 가까이 대 주실래요?","씨앗이 발밑으로 톡톡 떨어져요. 넓은 쟁반 하나만 빌려 주세요.","가시가 손등을 긁고 지나갔어요. 남는 가죽 장갑이 있을까요?"]},{"k":"j:herb:story","lines":["말린 잎을 비볐더니 박하 향이 손에 묻었어요.","뿌리를 씻다가 가느다란 싹을 봤어요. 흙을 덮어 다시 심었죠.","약초가 덜 말라 손끝에 쩍 달라붙어요. 끈을 한 번 더 벌려 맸어요.","바구니에서 향이 섞여 버렸어요. 눈 감고도 가르던 건데 이번엔 한참 걸렸죠.","강황 뿌리를 자르니까 노란 즙이 손등을 타고 흘렀어요.","씨앗을 털었더니 종이에 톡톡 떨어졌어요. 맺힌 게 제법 많네요.","어린 잎을 씹었더니 혀끝만 써요. 잎맥이 굵어지면 다시 따려 해요.","꽃대에 남은 이슬이 소매를 적셨어요. 해가 들어올 때까지 채집을 미뤘죠.","뿌리를 볶았더니 견과처럼 고소한 냄새가 났어요.","풀잎 밑을 보니 솜털이 희게 빛났어요. 비슷하게 생긴 풀하고 거기서 갈라져요.","찧은 약초를 천에 짜니 짙은 풀물이 배더군요.","빈 약합을 열었는데도 생강 냄새가 나요. 뚜껑에 향이 밴 모양이에요."]},{"k":"j:knit:ask","lines":["실 뭉치가 바닥에서 구를 때마다 툭툭 소리가 나요. 넓은 사발 하나 빌려줄래요?","바늘 끝에 까슬한 데가 있어요. 문지를 고운 돌을 좀 찾아 주실래요?","물들인 실이 아직 묵직해요. 길게 펼 테니 저쪽을 들어 주세요.","손에 감기는 실이 너무 뻣뻣해요. 부드러운 털을 조금 나눠 주실래요?","옷자락에 남은 물든 냄새를 빼고 싶어요. 물 한 동이만 부탁해요.","연한 실 색이 볕 아래에서 거의 안 보여요. 그 밑에 깔 검은 베가 있을까요?","마지막 고리가 자꾸 손에서 빠져요. 걸어 둘 작은 나무핀을 구해 주실래요?","쪽물 냄새가 소매에 밸까 봐요. 팔을 걷고 매게 끈을 하나 주세요."]},{"k":"j:knit:story","lines":["뭉친 털을 손가락으로 폈어요. 이불처럼 따뜻하네요.","염색한 실을 짰더니 손마디에 붉은 물이 들었어요.","바늘 끝이 자꾸 걸렸어요. 기름을 살짝 바르니 조용히 빠져요.","잘 말린 실에서는 갓 벤 풀 같은 냄새가 나요.","사발에 털실을 담고 떴어요. 풀릴 때마다 공이 벽을 가볍게 쳤죠.","엉킨 실을 푸는 동안 개수대 물 떨어지는 소리가 자꾸 귀에 들어왔어요.","목도리를 떠서 둘러 봤는데 턱 밑에 닿는 감촉이 제법 포근해요.","매듭 하나가 헐거웠어요. 손끝에 빈 구멍이 느껴져서 다시 당겼죠.","오래 걸어 둔 베를 풀었더니 접힌 자리가 하얗게 바랬어요.","바늘을 서로 맞댔더니 맑은 소리가 났어요. 실을 들기 전에 잠깐 들어 봤죠.","실 끝이 눈에 잘 안 띄어 검은 천 위에 올렸어요. 흰 보풀이 다 보이네요.","덜 헹군 털실에서 비누 냄새가 나요. 다시 씻어 바람에 널었어요."]},{"k":"j:music:ask","lines":["북채 끝이 까슬해졌어요. 손에 맞는 단단한 가지 하나를 골라 주실래요?","현을 켤 때 털이 자꾸 미끄러져요. 활에 바를 송진이 조금 있을까요?","악보가 바람에 팔락여요. 한 귀퉁이를 눌러 줄 납작한 돌이 필요해요.","피리 속에서 먼지 냄새가 나요. 좁은 데 넣을 얇은 천이 있을까요?","새 장단이 너무 빨리 들리는지 봐 주세요. 제가 치면 손뼉으로 따라와 주실래요?","종걸이가 떨리면서 잡소리가 나요. 그 밑에 괼 가죽을 조금 구해 주세요.","악기 상자 안이 축축해요. 볕 드는 데로 같이 옮겨 주실래요?","입술이 말라서 소리가 갈라져요. 마실 물을 조금 얻을 수 있을까요?"]},{"k":"j:music:story","lines":["피리에 바람을 넣었는데 낮은 음만 나왔어요. 구멍 하나에 먼지가 들어갔더군요.","현을 갈았어요. 새 줄은 튕길 때 소리가 맑고 손끝엔 뻣뻣해요.","빗방울이 양동이 테두리를 두드렸어요. 낮 내내 그 장단을 따라 쳤죠.","장터 한쪽에서 노래했어요. 빵 굽는 향 때문에 가사를 잠깐 잊었네요.","북가죽이 덜 말라 둔하게 울어요. 오늘 저녁은 손뼉으로 장단을 잡으려고요.","처마에 달린 풍경을 떼어 와 닦았어요. 매달기 전부터 맑게 울더군요.","입술이 말라 물을 조금 마시고 불었어요. 숨이 더 고르게 나갑니다.","악기 주머니를 햇볕에 폈어요. 눅눅하던 천에서 풀 냄새가 나요.","오래 쥐던 나무 채가 손바닥 모양대로 닳았어요.","작은 종을 헝겊 위에 놓으니 울림이 금세 끊겨요. 밤 연습에는 좋네요.","무릎으로 장단을 치다가 손바닥이 뜨거워졌어요.","잘 안 닫히는 상자 틈에 천을 끼웠어요. 걸을 때도 피리가 덜컥거리지 않아요."]},{"k":"j:scribe:ask","lines":["이 종이가 손끝에 너무 거칠어요. 고운 결의 종이가 있으면 좀 나눠 주세요.","먹을 가는데 돌이 달그락거려요. 밑에 깔 두꺼운 천이 필요해요.","묶은 책이 자꾸 벌어져요. 손으로 당겨도 끊어지지 않을 실을 구해 주실래요?","봉을 닫던 풀이 바싹 말랐어요. 갓 지은 밥을 한 숟갈만 얻을 수 있을까요?","등잔 심지가 짧아 글씨가 흐려요. 새 심지로 쓸 천 조각이 있을까요?","붓끝에서 검은 조각이 떨어져요. 헹굴 깨끗한 물을 조금 가져와 주세요.","바람에 낱장이 팔락거려요. 읽어 내려갈 동안 여기 좀 눌러 주실래요?","붓 자루가 손에 자꾸 걸려요. 보드라운 대나무 자투리를 찾으면 가져다 주세요."]},{"k":"j:scribe:story","lines":["붓을 씻다가 먹물이 물 위에서 꽃처럼 펴졌어요.","종이를 널어 두었더니 아침 볕에 섬유 결이 다 보여요.","붓대에 금이 갔어요. 종이에 글씨를 쓰는 내내 손끝에 걸렸죠.","편지 봉을 닫다가 손에 풀을 묻혔어요. 마를 때까지 손가락이 자꾸 붙네요.","들어 본 이야기를 옮겨 적다가 물 긷는 소리에서 손을 멈췄어요.","글씨를 지우고 다시 쓰려고 긁었더니 종이에 잔털이 일었어요.","말려 둔 묵에서 솔 냄새가 나요. 갈아도 그 향이 남네요.","책장을 들어 빛에 비추니 벌레 먹은 자리가 밤하늘같이 보여요.","가장자리가 헐거운 책을 꿰맸어요. 책을 펼칠 때 종이가 덜 울어요.","은은한 불 아래에서 글을 읽었더니 먹빛이 푸르러 보였어요.","며칠 전 적은 말은 더듬어도 그날 장터의 기름 냄새는 선명해요.","마른 붓이 종이를 긁었어요. 물을 좀 먹이니 소리가 부드러워졌어요."]},{"k":"j:smith:ask","lines":["숯이 너무 잘게 부서져요. 불에 넣을 굵은 덩이를 골라 주실래요?","날 가는 돌이 손에 거칠게 걸려요. 결 곱고 평평한 숫돌을 구해 주실래요?","풀무 이음새에서 바람 소리가 나요. 덧댈 부드러운 가죽이 있을까요?","쇠를 식힐 물에 재가 떠요. 맑은 물을 한 바가지 떠다 주세요.","망치 자루에 가시가 일어났어요. 단단한 나무 자투리가 남나요?","손잡이를 달 때 쇠고리가 달각거려요. 잠깐 여기 눌러 주실래요?","숯가루가 목에 걸려요. 입가에 감을 천을 하나 빌려 주세요.","고리에 녹이 붉게 올라왔어요. 닦고 바를 기름이 조금 있을까요?"]},{"k":"j:smith:story","lines":["쇠를 물에 담그자 김이 손등을 덮었어요.","모루 끝을 쳤더니 평소보다 낮게 울렸어요. 받침을 다시 조였죠.","집게가 벌어져서 달군 쇠가 미끄러졌어요. 아직 손이 조금 떨려요.","숯을 체에 쳤어요. 검은 가루만 빠지고 쓸 만한 덩이가 남았죠.","낫 끝을 갈다가 반짝이는 선이 올라오는 걸 봤어요. 이제 날이 고릅니다.","화덕 문을 여니 뜨거운 바람이 눈썹에 닿았어요.","못 끝을 다듬었어요. 나뭇결에 대 봐도 가시가 거의 안 일어요.","쇠고리에 기름을 먹이니 구수한 냄새가 잠깐 났어요.","작은 못을 나무통에 담았어요. 걸음을 옮길 때마다 잘그락거렸죠.","풀무 가죽을 갈았어요. 이제 바람 새는 휘파람 소리가 안 나요.","돌아온 솥 손잡이가 그을려 있었어요. 닦으니 두드린 자국이 다시 나왔죠.","쇠막대를 식히다 손등에 열기가 닿았어요. 불에서 뺀 지 한참 된 건데요."]},{"k":"j:star:ask","lines":["바람이 불면 종이가 자꾸 팔락여요. 눌러 놓을 무거운 돌 하나만 가져다 주세요.","밤이면 돌이 너무 차요. 앉을 때 깔 수 있는 두꺼운 천이 있을까요?","장대 받침이 달각거려요. 틈에 괼 나무 조각 하나를 찾아 주세요.","달빛이 약해서 벽의 금이 안 보여요. 굵게 덧그을 흰 돌이 있을까요?","이슬이 종이 끝을 적셔요. 책 위에 얹을 마른 널빤지를 빌려 주세요.","등잔 냄새가 바람 타고 코로 들어와요. 반대 창을 잠깐 열어 주실래요?","가죽 물통이 밤에도 미지근해서 좋아요. 여분이 있으면 빌릴 수 있을까요?","실이 흔들려 별 옆에 고정되지 않아요. 끝에 매달 조그만 쇳조각이 필요해요."]},{"k":"j:star:story","lines":["별을 보느라 오래 서 있었어요. 들어와 보니 신 밑창이 이슬에 젖었더군요.","바늘에 실을 매달았어요. 바람만 멎으면 그림자가 고르게 보여요.","초저녁 별은 밝았는데 곧 엷은 구름에 잠겼어요.","별을 적다가 먹이 얼어 붓이 뻣뻣해졌어요. 입김으로 조금 녹였죠.","달이 먼저 져서 등잔불을 낮췄어요. 어둠에 눈이 익으니 잔별이 올라오네요.","밤늦게 솥을 데우는 냄새가 났어요. 덕분에 고개를 내려 목을 좀 풀었어요.","동틀 때까지 서 있었더니 찬 돌의 기운이 발목에 남았어요.","장대가 바람에 떨며 윙윙거렸어요. 별에 맞춘 눈금이 자꾸 어긋났죠.","벽에 눈금을 냈어요. 달빛이 닿아야 흰 자국이 보여요.","종이 위에 이슬이 앉았어요. 별을 찍던 먹이 조용히 퍼졌죠.","하늘이 희어질 때 장부를 접었어요. 밤새 쓴 종이가 손에 차게 닿았죠.","창에 비친 등잔불 때문에 없는 별을 하나 그렸어요. 창을 열고 다시 셌죠."]},{"k":"k:bird","lines":["봉투의 풀을 말리다 솜깃이 붙었어요.","날개 끝으로 재를 털었더니 검은 자국이 남았어요.","볕에 말린 깃대 하나를 끼워요. 손끝으로 만지면 매끈해요.","종이를 접을 때 깃이 스쳐 사각 소리가 났어요.","가슴깃에 품었다 꺼냈어요. 종이가 아직 따뜻할지도 몰라요.","깃 사이에서 찾은 마른 씨앗을 넣었어요. 봉투를 뒤집으면 달각거려요."]},{"k":"k:breaker","lines":["종이에 붙은 흰 가루는 손마디에 남았던 돌가루예요.","매끈한 돌 조각을 넣었어요. 봉투 안에서 달각 소리가 날 거예요.","손가락으로 끝을 너무 세게 눌렀어요. 거친 자국이 남았네요.","봉의 무늬는 쪼갠 돌에서 골랐어요. 갈라진 자리가 가늘게 찍혔죠.","먹을 갈던 돌이 쩍 울어서 먹물이 한 방울 튀었어요.","볕에 데운 바위를 받치고 썼어요. 종이 밑이 한동안 따뜻했죠."]},{"k":"k:ghost","lines":["손이 종이를 스치니 등잔 심지가 잠깐 파랗게 보였어요.","글씨가 마를 때까지 쥐고 있었더니 종이가 조금 서늘해요.","끝을 접는데 얇은 종이가 혼자 떨 듯 바스락거렸어요.","먹이 닿지 않은 자리에 옅은 손자국이 하나 생겼어요.","종이에 손을 얹으니 밑에 있던 나뭇결이 잠깐 비쳤어요.","아껴 둔 마른 꽃을 넣고 봉했어요. 손이 비쳐서 꽃이 어디 있는지 한참 찾았어요."]},{"k":"k:giant","lines":["종이가 손바닥만 해서 꾹 눌렀더니 손금이 남았어요.","큰손으로 잡은 탓에 접는 선이 조금 두툼해요.","봉을 누르는데 상이 낮게 울었어요. 편지는 다행히 멀쩡해요.","나무판을 무릎에 받쳤더니 종이에 나뭇결이 오돌토돌해요.","손에 묻은 밀가루를 털었는데 모서리가 조금 희어졌어요.","제 손가락보다 얇은 끈으로 맸어요. 만지면 말총처럼 뻣뻣해요."]},{"k":"k:mirror","lines":["봉투 안에 얇은 거울 조각을 끼웠어요. 펴는 순간 {이름} 님 얼굴이 먼저 비칠 거예요.","거울 같은 손등에 반사된 등잔빛으로 끝을 말렸어요.","봉투에 빛나는 가루가 조금 붙었어요. 고개를 옮기면 색이 달라져요.","손가락으로 봉투를 밀었더니 유리를 쓸 때처럼 짧게 울었어요.","이름 쓴 자리를 손에 비춰 보다가 먹이 번졌어요.","거울을 닦던 천으로 눌러 펴서 봉투 겉이 꽤 반들해요."]},{"k":"k:shadow","lines":["그늘에 두고 먹을 말렸어요. 종이 끝만 유난히 서늘해요.","손 그림자 안에서 썼더니 받는 자리만 먹이 조금 옅어요.","봉투 뒤에 검은 실을 붙였어요. 빛에 들면 그림자부터 보여요.","봉에 제 그림자 끝을 눌렀어요. 등불을 비추면 그 자리만 어둡네요.","발소리를 죽이고 와서 종이 펴는 소리가 평소보다 컸어요.","빛이 닿는 면만 따뜻해져서 그쪽이 밖으로 가게 접었어요."]},{"k":"k:shell","lines":["종이를 등껍데기에 대고 눌렀더니 둥근 자국이 났어요.","봉투에 껍데기 닦던 솔의 비누 향이 조금 묻었어요.","등딱지가 상에 닿는 소리에 놀라 끝을 조금 비뚤게 접었어요.","손끝 껍질이 종이를 긁었어요. 빛을 기울이면 가는 줄이 보여요.","껍질 밑에 편지를 끼워 둬서 종이가 약간 따뜻해요.","봉에 찍은 무늬는 등껍데기 마디예요. 만져 보면 볼록해요."]},{"k":"k:sky","lines":["종이를 하늘 쪽으로 들어 말렸어요. 가장자리에 서늘한 바람이 남아 있어요.","먹이 마를 때까지 종이를 구름 가까이 들었더니 끝이 촉촉해졌어요.","제 소매에서 작은 바람이 나와 모서리가 말렸어요.","손끝에 맺힌 맑은 물을 털다가 옅은 얼룩을 남겼어요.","햇빛을 통과할 자리를 남기려고 끝은 비워 뒀어요.","접는 사이 구름 그림자가 지나갔어요. 잠깐 종이가 회색이 됐죠."]},{"k":"k:swarm","lines":["모서리에 작은 발자국이 여럿 찍혔어요. 먹 냄새에 다들 몰려들었죠.","종이 귀를 여기저기서 같이 눌렀어요. 손끝에 닿는 잔주름은 그 때문이에요.","봉투 속 낟알이 잘그락대요. 집까지 옮기던 것에서 조금 덜었어요.","편지를 말리려 날개를 떨었어요. 바람이 겹치자 윙 소리가 났죠.","모두가 한 번씩 손댔더니 풀이 조금 하얗게 일었어요.","서명 옆이 옅은 건 여러 날개가 한꺼번에 빛을 가렸던 자리예요."]},{"k":"k:venom","lines":["봉투에 말린 향잎을 넣었어요. 날개에 스친 쌉싸래한 향이 남았어요.","더듬이로 눌러 봤더니 풀 마른 데가 매끈했어요.","배 끝 무늬를 보고 먹으로 점을 찍었어요. 마르고 나니 푸른빛이 돌아요.","다리 끝의 잔털이 종이에 걸렸어요. 각지게 잘 접힌 건 그 덕이에요.","날개를 접으니 바스락 소리가 났어요. 봉투도 같은 소리로 접혔네요.","마른 종이 위에 얇게 벗은 허물을 올려요. 빛에 비춰 보면 속이 비쳐요."]},{"k":"k:ward","lines":["쇠 손가락을 닦고 썼는데 종이에 쇠 냄새가 조금 배었어요.","끝에 조그만 쇳조각을 붙였어요. 상에 놓으면 맑게 울려요.","손끝으로 봉을 눌렀더니 자리에 얕은 홈이 났어요.","종이를 누르고 있던 제 손이 차서 끝만 서늘해요.","손톱을 대고 접었어요. 밑에 반짝이는 줄이 보일 거예요.","봉인을 두드렸더니 작은 쇳소리가 났어요."]},{"k":"k:water","lines":["젖은 손을 털고 썼는데 종이 끝이 조금 울어요.","봉투에 마른 수초를 끼웠어요. 풀과 물 냄새가 같이 나요.","편지 끝에 맑은 물방울을 찍었어요. 말라도 둥근 테는 남네요.","물에 닳아 매끈한 조약돌을 넣었어요. 손으로 쥐면 차가워요.","손끝에서 떨어진 방울 소리가 좋아서 빈 잔을 받쳐 두었어요.","바람에 말리는 동안 햇빛이 종이의 물무늬를 비췄어요."]},{"k":"k:wood","lines":["손끝의 나뭇결이 종이에 눌렸어요. 옆으로 비춰 보면 보여요.","봉하는 데 송진을 썼어요. 숲 냄새가 조금 날 거예요.","가느다란 잎 한 장을 끼워요. 접힌 자리에 잎맥이 볼록해요.","손목에서 떨어진 껍질이 바스락거려서 봉투에서 털어 냈어요.","그늘에서 말린 나무 꼬투리를 넣었어요. 흔들면 씨가 달각거려요.","이파리 끝의 물을 털고 썼어요. 모서리만 보시면 조금 울었어요."]},{"k":"o:blunt:bond","lines":["{이름} 님 발소리는 알아요. 문을 두드리기 전에 물을 올립니다.","편지에서 익숙한 먹 냄새가 나더군요. 봉을 뜯기 전에 알았어요.","요즘은 {이름} 님 앞에서 식은 차도 그냥 마셔요. 다시 덥히느라 일어날 일이 없어서요."]},{"k":"o:blunt:bye","lines":["짐을 쌌어요. 벽에서 못을 빼니 자국이 희게 남더군요.","떠나기 전에 선반을 닦았어요. 구석에서 마른 찻잎이 나왔습니다.","열쇠를 내려놨어요. 빈 상 위라 그런지 소리가 컸습니다."]},{"k":"o:blunt:move","lines":["대문을 처음 열었어요. 경첩은 손을 좀 봐야겠더군요.","짐을 들였어요. 신발을 벗으니 돌바닥이 서늘하더군요.","오늘부터 여기 삽니다. 제 그릇이 선반에서 달그락거리는군요."]},{"k":"o:blunt:usual","lines":["문 밑을 깎았어요. 이제 끌리는 소리가 안 납니다.","빈 항아리를 씻었어요. 흙내가 좀 빠졌네요.","밤에 서까래가 울더군요. 마른 나무라 그렇답니다.","우물 물맛은 괜찮았어요. 쇠 맛이 조금 납니다.","문고리가 차갑더군요. 헝겊을 감아 뒀어요.","평상 밑에 모래가 쌓였어요. 쓸어냈습니다.","콩을 볶았어요. 타는 냄새가 나기 전에 내렸습니다.","창에 종이를 발랐어요. 햇빛이 고르게 듭니다.","망치 자루가 헐거웠어요. 쐐기를 박았습니다.","담 아래 풀을 뽑았어요. 뿌리에서 쓴내가 나더군요.","빗물을 받아 뒀어요. 지붕 돌가루 때문에 좀 탁합니다.","새벽에 새가 울더군요. 어디 앉았는지는 못 봤어요."]},{"k":"o:brag:bond","lines":["{이름} 님 걸음은 돌 하나가 달각 굴러도 알아요. 그만큼 제 귀가 좋다니까요.","{이름} 님이 즐겨 마시는 차는 눈 감고도 우려요. 김 냄새로 때를 맞추거든요.","{이름} 님한테는 목청을 낮출 수 있어요. 저만큼 목소리 큰 사람이 이러기 쉽지 않아요."]},{"k":"o:brag:bye","lines":["짐을 들고 일어나니 등이 우두둑했어요. 짐이 저한테 작별 인사를 하더군요.","떠나는 날이라고 문을 살살 닫았는데 여전히 쾅 울었어요. 이 집도 아쉬운 모양이죠.","길 나서기 전에 찬물로 얼굴을 씻었어요. 눈가가 젖은 건 전부 그 물입니다."]},{"k":"o:brag:move","lines":["이사 오면서 짐을 쿵 내려놨어요. 이 집도 누가 들어왔는지 단번에 알았겠죠.","새집에 발을 들이니 마른 나무 냄새가 확 났어요. 통째로 숲을 가져다 지었나 봐요.","오늘 새 대문을 열었어요. 경첩 소리가 얼마나 우렁찬지 이웃들한테 인사를 돌릴 일도 없었어요."]},{"k":"o:brag:usual","lines":["오늘 문을 얼마나 세게 닫았는지 저 멀리 벽까지 울렸어요. 손가락으로 밀었을 뿐인데요.","제가 담근 절임 냄새에 지나가던 바람도 돌아섰다니까요.","아침 볕이 눈부시길래 제가 먼저 웃었어요. 볕이 창 뒤로 숨더군요.","손가락으로 콩을 튕겼더니 솥 뚜껑이 쨍 하고 울었어요. 솥이 항복한 거죠.","오늘 마당을 쓸었더니 모래 한 알도 못 찾아요. 제 신발 속까지 뒤져 보시든가요.","제가 볶은 차 한 잔이면 한겨울 돌벽도 땀을 흘려요.","바삭한 빵 한 입에 옆집에서 누가 장작 쪼개냐고 묻더군요.","발뒤꿈치로 마룻장을 한 번 눌렀어요. 집이 우둑 하면서 아침 인사를 했죠.","나무를 깎다 보니 솔 향이 진해서 온 산을 방에 들인 줄 알았어요.","지붕 위 새를 보고 콧노래를 불렀어요. 새가 입을 다물더군요.","오늘 갈아 놓은 먹은 밤보다 검어요. 등잔도 당겨 놓고 써야 보여요.","찬물을 한 모금 마셨더니 이가 얼 뻔했어요. 물 긷는 손이 워낙 야무져서 그래요."]},{"k":"o:brave:bond","lines":["{이름} 님 발소리면 하던 일을 멈추죠. {이름} 님 몫의 잔부터 꺼내려고요.","{이름} 님 앞에서는 숨이 찼다고 말할 수 있어요. 둘이 잠깐 서면 되잖아요!","{이름} 님이 종이를 펼칠 때 내는 소리도 이제 알아요. 대답하기 전에 그 소리가 먼저 나죠."]},{"k":"o:brave:bye","lines":["떠날 짐을 들어 봤어요. 끈이 손에 파고드는 걸 보니 이제 정말 나가는군요.","방에 남아 있던 풀 냄새까지 털고 나왔어요. 마지막이니까 문은 제가 닫고요.","떠나기 전에 문패를 두드렸어요. 딱 좋은 소리가 나길래 씩 웃었죠."]},{"k":"o:brave:move","lines":["오늘 새집에 짐을 들였어요. 바닥이 차길래 쉴 새 없이 움직여 데웠죠.","오늘 이사했어요. 문을 활짝 열자 나무 향이 훅 빠져나가더군요.","새집에 처음 들어가서 짐을 쿵 내려놨어요. 좋아, 여기서 사는 거예요!"]},{"k":"o:brave:usual","lines":["아침부터 걸쇠를 고쳤어요. 철컥 하는 소리가 이렇게 반가울 줄 몰랐네요!","장작을 패다 땀이 났어요. 찬물 한 바가지에 정신이 번쩍 들었죠.","빗자루질을 끝냈어요. 마당에서 이제 모래 밟는 소리 하나 안 나요.","어제 반죽한 빵을 오늘 꺼냈어요. 겉이 아주 잘 바삭거려요!","바람이 천을 벗겨 갔길래 뛰어가서 잡았어요. 아직도 손끝이 얼얼해요.","벽에 난 틈을 메웠어요. 손을 대 봐도 찬 기운이 들어오지 않네요.","물항아리를 닦았어요. 햇빛이 미끄러질 만큼 반들반들해요.","언덕을 올라 물을 받아 왔어요. 손목은 당겨도 물이 맑아 기분이 좋아요.","말린 열매에서 신맛이 나네요. 아침에 먹으니 잠이 싹 달아났어요.","나뭇가지를 뚝 꺾었더니 속에서 풋내가 났어요. 마른 걸 다시 찾았죠.","처마 밑에 등잔을 걸었어요. 불빛이 흔들려도 제가 묶은 줄은 끄떡없어요.","달궈 둔 돌 위에 신을 펼쳤어요. 해 지기 전에 바싹 말리려고요."]},{"k":"o:chatty:bond","lines":["{이름} 님이 웃을 때 잔을 내려놓는 소리까지 이제 익숙해요.","요샌 {이름} 님 편지를 읽으면 종이 너머로 말끝까지 들리는 것 같다니까요.","달콤한 과자를 보자마자 {이름} 님 몫을 쌌어요. 제가 다 먹기 전에 생각났으니 다행이죠."]},{"k":"o:chatty:bye","lines":["짐 속에서 납작해진 꽃을 찾았어요. 떠날 채비를 하다 말고 눌러 둔 날 얘기만 했지 뭐예요.","떠나기 전에 문패를 떼었어요. 벽에 남은 네모난 볕 자리를 한참 보고 있었어요.","보따리를 묶었어요. 끈이 손바닥에 배기는데도 자꾸 풀어서 뭘 더 넣게 되네요."]},{"k":"o:chatty:move","lines":["오늘 마련한 집에 처음 들어갔어요. 빈방에 제 인사가 두 번이나 울렸어요.","짐을 막 들였는데 보따리에서 말린 귤 껍질 냄새가 확 났어요. 집이 금세 제 집 같더라고요.","새집 벽에 손을 대 봤어요. 아직 회가 서늘한데 이웃한테 자랑부터 해 버렸어요."]},{"k":"o:chatty:usual","lines":["종이를 펴는데 짐 보따리가 쿵 넘어졌어요. 편지부터 쓴 벌인가 봐요.","아침에 콩 볶는 냄새를 따라갔다가 빈 그릇만 들고 돌아왔어요. 얘기하다 보니 콩이 다 떨어졌더라고요.","창 가리개가 달달 떨려서 바람하고 말다툼했어요. 제가 먼저 지쳤고요.","빗을 찾다가 옷 깊숙이 들었던 말린 꽃을 꺼냈어요. 빗은 여전히 못 찾았어요.","문 옆에 종을 달았더니 제 소매가 먼저 인사를 하더라고요.","밥 짓는 냄새가 나길래 밥때인 줄 알았죠. 제 솥은 아직 찬데 말이에요.","물동이를 내려놓다가 발등을 적셨어요. 시원하다고 말했더니 다들 웃었어요.","아침빛에 먼지가 떠다녀서 손을 휘저었어요. 빗자루질을 더 하게 생겼어요.","대문 앞에 마른 풀이 걸렸어요. 손님 온 줄 알고 한참 떠들었지 뭐예요.","찻물을 올린 걸 깜빡했어요. 요란하게 끓고 나서야 얘기를 멈췄다니까요.","옷감에서 햇볕 냄새가 나니까 장롱에 넣기가 아깝더라고요.","돌 틈에 난 풀에 이름을 붙였어요. 바람에 자꾸 고개를 끄덕이길래요."]},{"k":"o:easy:bond","lines":["{이름} 님 발끝이 보이면 물을 덥혀요. 끓을 때쯤 오실 걸 아니까요.","요즘은 {이름} 님과 얘기가 끊겨도 좋아요. 빗방울 소리를 한참 들어도 그만이니까요.","이젠 {이름} 님 글씨가 번져도 읽을 수 있어요. 속으로 {이름} 님 목소리를 떠올리면 되거든요."]},{"k":"o:easy:bye","lines":["떠날 짐을 묶었어요. 손에 밴 삼 냄새가 가실 때까지만 더 앉아 있으려고요.","빈집에 저녁 바람이 들어요. 이렇게 오래 앉아 본 건 떠날 때가 되어서네요.","짐을 빼니 방이 울리더군요. 집에 조용히 인사했는데 제 귀엔 크게 들렸어요."]},{"k":"o:easy:move","lines":["오늘 짐을 들였어요. 아직 차가운 바닥에 앉아 집 안까지 드는 볕을 봤어요.","새집 문을 처음 열었어요. 나무 냄새가 천천히 빠지게 활짝 열어 뒀어요.","이사 와서 가장 먼저 잔을 꺼냈어요. 달그락거리는 소리가 나니 살림 같네요."]},{"k":"o:easy:usual","lines":["찻물이 아직 미지근해서 물 위에 뜬 잎을 구경하고 있어요.","문에 걸린 천이 천천히 말라요. 바람이 쉬어 가나 봐요.","콩 껍질을 까는데 속이 매끈해서 한동안 손에 굴렸어요.","발밑으로 볕이 와요. 의자를 옮길 일은 없겠네요.","옷에서 풀 냄새가 나요. 풀밭에 누워 있다가 그대로 왔어요.","고운 모래가 들어찬 신을 뒤집었어요. 쏟아지는 소리가 작아서 귀를 가까이 댔죠.","물에 비친 구름이 먼저 가네요. 저는 여기 더 앉아 있으려고요.","솥에서 나는 구수한 냄새만 맡고도 조금 배가 부른 것 같아요.","나무 상자 뚜껑을 열었더니 안에 밴 솔 냄새가 그대로예요.","씻어 둔 사발이 아직 차요. 손바닥으로 감싸고 쉬었어요.","방바닥에 드는 빛이 길어졌어요. 하던 일은 내일 마저 하려고요.","걸어 놓은 끈이 벽을 톡톡 쳐요. 그 소리에 깜빡 졸았어요."]},{"k":"o:fussy:bond","lines":["{이름} 님 자리는 창가로 뒀어요. 잔이 식으면 바로 두 손으로 감싸시더군요.","{이름} 님이 쓴 종이는 모서리까지 반듯하게 접혀요. 펴지는 소리만 들어도 익숙하죠.","{이름} 님한테 내는 빵은 가장자리를 잘라 둬요. 가운데 부드러운 쪽부터 드시더군요."]},{"k":"o:fussy:bye","lines":["떠나기 전에 장롱 속을 말렸어요. 남는 냄새가 없어야 다음 사람이 쓰죠.","짐을 다 묶었어요. 매듭이 손에 배길 만큼 당겨 둬야 풀리지 않아요.","이제 떠납니다. 빈방에서 덜컥대는 창은 마지막으로 손봤어요."]},{"k":"o:fussy:move","lines":["오늘이 이사 날이에요. 문 아래로 찬바람이 들어와 천부터 괴어 뒀어요.","이사 짐을 풀자마자 바닥을 훑었어요. 사기 조각이 햇빛에 번쩍이더군요.","오늘 새집 열쇠를 받았어요. 자물쇠가 서걱대길래 기름을 쳤습니다."]},{"k":"o:fussy:usual","lines":["창틀에 실을 당겨 봤어요. 볕이 드니 기운 쪽이 딱 보이네요.","그릇 받침을 깎았어요. 이제 사발을 얹어도 딸깍거리지 않아요.","마른 행주와 젖은 행주를 따로 걸었어요. 함께 두면 쉰내가 나요.","땔감은 벽에서 조금 떼어 뒀어요. 손을 넣어 보니 벽 쪽은 아직 축축해요.","모래를 걸러 냈어요. 손가락에 알갱이가 걸리면 한 번 더 거릅니다.","기름병 마개를 다시 깎았어요. 입구에 꼭 맞아야 냄새가 안 새죠.","낮에 실을 골랐어요. 등잔 아래에선 누런 실이 죄다 흰 실 같거든요.","솥을 비울 때 바닥부터 긁었어요. 눌어붙은 데서 탄내가 났습니다.","문패를 옮겨 달았어요. 문을 열 때마다 벽을 치던 소리가 사라졌어요.","글씨를 쓰기 전에 붓을 헹궜어요. 마른 먹이 종이에 긁히더군요.","빵 반죽은 손등으로 눌러 봤어요. 손가락에 붙을 만큼 질면 덧가루를 뿌려야죠.","베갯잇을 뒤집어 빨았어요. 솔기 안쪽에 모래가 씹힐 만큼 들었더군요."]},{"k":"o:shy:bond","lines":["{이름} 님이 문 두드리는 소리는 이제 기다려져요.","요즘은 님하고 차를 마시면 잔이 다 식었다는 것도 잊어요.","{이름} 님 편지에 밴 향이 낯이 익어요. 그냥 한 번 더 펴 보고 싶더라고요."]},{"k":"o:shy:bye","lines":["떠나기 전에 문 옆에 남겨 둔 천을 만졌어요. 볕을 받아서 아직 따뜻했어요.","짐을 싸면서 종이를 구겼어요. 작별 인사는 입으로 하는 게 나을까 봐요.","빈 선반에 마지막 잔을 올려 봤어요. 달각 소리가 이렇게 큰 줄 몰랐어요."]},{"k":"o:shy:move","lines":["오늘 이사 왔어요. 빈방에 제 목소리가 울려서 첫 인사는 조그맣게 했어요.","이사 짐을 풀었어요. 마른 풀 냄새가 나니까 이제 조금 마음이 놓여요.","새집 열쇠를 받았어요. 손에 차가운 느낌이 오래 남아요."]},{"k":"o:shy:usual","lines":["바깥누리까지 갈 편지라 잘 펴 보려다 손에 땀이 나서 구겼어요.","차 향이 좋길래 그 얘기를 쓰고 싶었어요.","문 밖에서 나뭇가지 소리가 났어요. 누가 온 줄 알고 한참 기다렸어요.","밤새 접었던 천이 아직도 따뜻해요. 잘 말려 둔 것 같아요.","화분 흙에서 비 냄새가 나는데, 꽃은 아직 안 폈어요.","빵이 톡 하고 갈라졌어요. 꽤 잘 구워진 것 같아 저도 조금 웃었어요.","옷깃에 꽂은 꽃이 자꾸 턱에 닿아요. 편지 쓸 때만 빼 두었어요.","창가에 앉았더니 볕이 붓 끝까지 왔어요.","종을 잘못 건드렸어요. 소리가 멀리 들렸을까 봐 얼른 줄을 잡았어요.","저녁 차는 조금 달아요. 쓰면서 홀짝이려고 꿀을 넣었어요.","나무 상자가 자꾸 삐걱거려요. 혼자 있을 때도 누군가 있는 것 같아요.","새로 깐 자리가 좀 까슬해요. 앉을 곳만 천을 덮었어요."]},{"k":"o:warm:bond","lines":["{이름} 님이 오면 찻잔부터 데워 둬요. 요즘은 싫어하는 차 맛도 알아요.","{이름} 님이 툇돌에 신을 놓는 소리를 들으면 저도 모르게 자리를 내요.","종이를 만져 보니 지난번 것처럼 매끈하네요. {이름} 님이 어디를 접을지도 이제 알겠어요."]},{"k":"o:warm:bye","lines":["떠날 짐을 묶다가 {이름} 님이 앉던 방석만 펴 뒀어요. 손에 닿는 감촉을 좀 기억하고 싶어서요.","빈집에서 마지막으로 찻물을 끓였어요. 향이 창으로 빠져나갈 때까지 기다렸어요.","문을 닫고 나니 안쪽에 볕이 얼마나 들었는지 생각났어요. 이제 떠날 시간이네요."]},{"k":"o:warm:move","lines":["오늘 새집에 이불을 폈어요. 아직도 보따리 속에 밴 풀 향이 나요.","이사 와서 처음으로 물을 끓였어요. 김 오르는 걸 보고 있으니 집이 한결 따뜻해요.","이삿짐을 받으면서 문을 열어 뒀어요. 이웃이 들어올 때마다 집 안이 환해졌어요."]},{"k":"o:warm:usual","lines":["마른 수건을 꺼내 두었어요. 볕 냄새가 빠지기 전에 쓰면 좋겠어요.","국을 덜다가 옆집에도 한 그릇 보냈어요. 김이 식기 전에 건너갔죠.","문 앞에 방석을 펴 뒀어요. 돌이 워낙 차가워서요.","뒤뜰에서 향이 좋은 잎을 조금 땄어요. {이름} 님과 나눠 우릴 만큼은 남겼어요.","바구니 아래에 헝겊을 깔았어요. 과일이 서로 부딪혀 멍들지 않게요.","옆집 창이 떨려서 틈에 천을 덧댔어요. 밤에 그 소리 듣고 있으면 잠 안 오거든요.","손바닥만 한 빵을 구웠어요. 속이 부드러워서 길에서도 잘 넘어갈 거예요.","이웃이 남겨 준 꽃은 물에 꽂았어요. 문을 열 때마다 옅게 향이 나요.","바람 불기 전에 신을 들여놨어요. 모래가 발가락 사이에 들면 성가시잖아요.","어제 받은 무를 삶았어요. 눌러 보니 혀로도 으깨질 만큼 무르네요.","찻잔 데우는 동안 손도 녹였어요. 여분 잔도 같이 올려 놨고요.","낮에 양지에 천을 널었어요. 저녁 손님 무릎에 얹기 좋겠어요."]},{"k":"s:hand","lines":["손을 보태 주신 덕에 힘들던 일이 끝났어요. 끝내고 마신 물이 참 달았어요.","{이름} 님과 일하던 자리에서 아직 새로 쓸어 낸 흙 냄새가 나요.","도와주신 덕에 어둡기 전에 일을 접었어요. 붉은 볕을 보며 느긋하게 들어갔죠.","{이름} 님이 같이 해 주셔서 짐을 수월하게 옮겼어요. 오늘은 저녁에도 손바닥이 덜 얼얼해요."]},{"k":"s:home","lines":["보내 주신 {물품}을(를) 받아 살림을 차렸어요. 집 안이 한결 따뜻해 보여요.","{물품} 덕에 살림살이가 제자리를 찾아요. 밤에도 더듬어 찾느라 달각거릴 일이 줄었어요.","{물품}을(를) 보내 주셔서 밥상이 한결 수월해졌어요. 오늘은 김이 오를 때 앉았죠.","살림에 보탠 {물품} 덕에 손이 덜 가요. 남은 시간에 꽃을 꺾어 방에 향을 들였어요."]},{"k":"s:mat","lines":["집에 보태 주신 {물품} 덕에 지붕을 마쳤어요. 비 오는 소리를 이제 방 안에서 들어요.","{물품}을(를) 집 짓는 데 잘 썼어요. 벽 가까이 가면 새 흙 냄새가 나요.","보내 주신 {물품} 덕에 집에 창을 달았어요. 바닥까지 볕이 깊게 들어요.","{물품}을(를) 보태 주셔서 집을 마쳤어요. 발 디뎌 보니 바닥이 단단하네요."]},{"k":"s:ship","lines":["뱃짐에 보태 주신 {물품}을(를) 잘 받았어요. 짐을 내릴 때 밧줄이 바닥을 쓸며 울었어요.","보내 주신 {물품}이(가) 뱃짐에 실려 왔어요. 짐을 풀 때 젖은 밧줄 냄새가 났죠.","{물품}을(를) 실은 배가 닿았어요. 나루에 짐을 내려놓자 널빤지가 둔하게 울렸어요.","{물품}이(가) 무사히 건너왔어요. 물 묻은 포장은 볕 드는 자리에 널어 뒀어요."]},{"k":"t:bloodmist","lines":["붉은 안개가 창에 들이쳐 종이까지 붉게 물든 것처럼 보여요."]},{"k":"t:clear","lines":["구름 없는 하늘 아래서 종이를 폈더니 흰빛이 눈에 확 들어와요."]},{"k":"t:cloudy","lines":["옅은 구름이 해를 지나갈 때마다 글씨가 보였다 흐려졌다 해요."]},{"k":"t:dawn","lines":["해가 들기 시작하니 종이 가장자리부터 붉어져요.","새벽에 문을 열었더니 차가운 공기 속으로 아침빛이 들어왔어요."]},{"k":"t:drizzle","lines":["가랑비가 창턱에 살살 닿아서 한동안 글 쓰는 손을 멈추고 들었어요."]},{"k":"t:dusk","lines":["저녁빛이 남아서 등잔을 켤까 말까 하며 씁니다.","산도 담도 한 가지 빛으로 어두워지는 걸 보고 있어요."]},{"k":"t:fog","lines":["안개가 짙어서 가까운 벽도 희게 보여요. 봉투는 방 안에서 말립니다."]},{"k":"t:night","lines":["밤이 깊어 종이 접는 소리도 집 안에 크게 들려요.","등잔 곁에 손을 두고 씁니다. 창 밖은 한밤중이라 유난히 서늘해요."]},{"k":"t:noon","lines":["한낮 볕이 종이에 곧게 닿아 먹이 금방 말라요.","바깥 돌이 뜨거워져서 안쪽 그늘에 앉아 씁니다."]},{"k":"t:rain","lines":["오래 내리는 비에 기둥 밑까지 눅눅한 나무 냄새가 배었어요."]},{"k":"t:snow","lines":["눈 쌓인 데서 나는 흰빛이 방 안까지 들어와요. 먹은 찬 기운에 잘 안 갈립니다."]},{"k":"t:wind","lines":["살을 에는 바람에 창 가리개가 떨려요. 붓 쥔 손은 소매 속에 넣었다 뺐다 해요."]},{"k":"v:bamul:0","lines":["마른 물길 바닥에 가루가 쌓였어요. 손끝으로 긁으니 사각거려요.","굴방마다 등잔이 꺼져 있어서 문 너머로 찬 바위 냄새만 나요.","물길 턱에 서니 제 발소리가 멀리 가서 돌아와요. 굴방에서 대답하는 소리는 없었어요."]},{"k":"v:bamul:1","lines":["굴뚝으로 이어지는 구멍에 희미한 연기가 지나가는 게 보여요.","굴방 불을 때기 시작했어요. 굴뚝 가까이에서 마른 가지 냄새를 맡았죠.","바깥으로 난 굴뚝에서 연기가 났어요. 땅 위에 나와 보니 잘 보였어요."]},{"k":"v:bamul:2","lines":["굴방 처마 아래에 등잔을 달았어요. 이제 물길 턱이 어디부터 높은지 보여요.","처마 등에 불이 드니 벽을 타고 들어가는 작은 구멍까지 보여요.","등잔 심지에 불이 붙는 소리가 굴 안에서 유난히 뚜렷했어요."]},{"k":"v:bamul:3","lines":["굴방마다 오가는 사람이 보여요. 손에 든 등이 바위 벽에 그림자를 길게 비춰요.","물길 턱을 따라 이웃의 신 끄는 소리가 들려요. 누가 오는지 곧 알겠어요.","두 이웃이 굴방 사이에서 사발을 건네다 달각 소리를 냈어요. 건너편까지 들렸죠."]},{"k":"v:gureum:0","lines":["빈 돌탑 안에서 바람 소리만 돌아와요. 열린 문이 있어도 안은 비었어요.","망루에서 마을을 보니 처마마다 등잔 고리만 까맣게 남았어요.","새벽 종 아래에 서 봤어요. 줄을 놓은 지 오래라 삼이 손끝에서 바스러져요."]},{"k":"v:gureum:1","lines":["돌탑 굴뚝에서 가느다란 연기가 풀려 나와요. 찬 바람 속에 장작 냄새가 섞였어요.","처음 올라온 연기가 탑 꼭대기에서 옆으로 기울었어요. 멀리서도 불을 땐 게 보였죠.","망루 계단에 고개를 내미니 새로 땐 굴뚝에서 솔가지 타는 향이 났어요."]},{"k":"v:gureum:2","lines":["돌탑 처마 아래에 작은 등이 켜졌어요. 울퉁불퉁한 돌벽의 결이 드러났어요.","저녁에 처마 등불이 돌계단을 비춰요. 낮에 보던 것보다 층이 깊어 보여요.","망루 옆 처마에 단 등잔이 바람에 떨려요. 불빛도 벽 위에서 같이 움직여요."]},{"k":"v:gureum:3","lines":["탑 사이로 이웃이 오가요. 돌 사이를 울리던 게 바람 소리뿐일 때와 달라요.","망루 아래 사람이 지나가며 손을 흔들었어요. 맞은편 돌벽에도 팔 그림자가 올라갔어요.","기도 깃발 줄 밑으로 보따리를 든 이웃이 두런거리며 올라갔어요."]},{"k":"v:neoul:0","lines":["부두 널빤지가 잠겨 있어요. 물결이 닿을 때마다 소금 거품이 희게 떠요.","빈집엔 꺼진 등과 마른 물그릇만 있어요. 바닥에는 모래가 까슬하게 밟혀요.","석호가 흐려서 물에 잠긴 줄도 어디에 걸렸는지 잘 안 보여요."]},{"k":"v:neoul:1","lines":["낮은 지붕 굴뚝에서 연기가 새로 피어요. 짠 바람에 땔감 타는 냄새가 섞였죠.","불 땐 집 위로 연기가 올라가다 파도 쪽으로 납작하게 누워요.","산호 돌담 위로 굴뚝 연기가 넘어가요. 담 가까이 가니 그을음 향이 났어요."]},{"k":"v:neoul:2","lines":["처마 등불이 산호 돌에 비쳐요. 돌 겉의 작은 구멍이 낮보다 선명해요.","바람이 불면 처마 등이 짧게 흔들려요. 석호에도 그 불빛이 일렁이죠.","부두 쪽 집에서 처마 등을 밝히니까 젖은 밧줄이 반들거리며 보여요."]},{"k":"v:neoul:3","lines":["부두 쪽으로 사람들이 오가요. 축축한 모래 위에 짐 지고 간 발자국이 또렷해요.","이웃들이 물가에 서서 얘기해요. 웃음소리가 잔물결 소리에 섞였어요.","집 사이를 지나는 치맛자락이 희끗 보여요. 바람만 다니던 길에 발소리가 따라와요."]},{"k":"v:pulbaram:0","lines":["마른 샘 바닥이 붉은 모래로 덮였어요. 내려다보는데 뺨까지 열기가 올라와요.","대추샘 대상 숙소는 아직 비었어요. 들어가니 제 발걸음만 크게 울려요.","깨진 사당 밑에 문고리 하나가 묻혔어요. 바람이 불 때마다 모래에 쓸리며 울어요."]},{"k":"v:pulbaram:1","lines":["낮게 난 굴뚝에서 첫 연기가 올라왔어요. 모래 냄새에 타는 나뭇가지 냄새가 섞였죠.","숙소 위로 실 같은 연기가 보여요. 모래 벌판 쪽으로 가늘게 퍼집니다.","굴뚝을 타고 올라간 연기가 담 뒤에서 맴돌아요. 가까이 가니 불 땐 냄새가 짙어요."]},{"k":"v:pulbaram:2","lines":["숙소 처마 등에서 기름 냄새가 나요. 옆의 돌바닥도 반들하게 보여요.","붉은 모래 위에 처마 등불이 둥글게 비쳐요. 그 아래에 신발 자국이 보여요.","사당 맞은편 처마에서 켜진 불이 빈 물그릇 안까지 비춰요."]},{"k":"v:pulbaram:3","lines":["숙소 앞에 짐을 내리는 사람들이 보여요. 가죽 끈 푸는 소리가 한동안 났어요.","긴 옷을 입은 이웃이 담을 따라 걸었어요. 붉은 모래 위로 그림자가 길게 끌렸죠.","샘 옆을 지나는 이들이 서로 인사를 해요. 숙소 안에서도 그 소리가 들렸어요."]},{"k":"v:pulbaram:4","lines":["샘에서 맑은 물을 떴어요. 오래 말라 있던 가장자리가 짙게 젖었어요.","대상 숙소에 깃발을 달았어요. 바람이 세지면 붉은 천이 탁 소리를 내요.","사당에서 샘 쪽으로 걸으니 물을 뜨는 소리가 들려요. 새 깃발은 물 위에 거꾸로 비치고요."]},{"k":"w:ask","lines":["부탁 들어주셔서 고마워요. 덕분에 따뜻한 차 한 잔 할 틈이 났어요."]},{"k":"w:bloodmist","lines":["안개 때문에 가까운 등불도 붉게 번져요. 발밑 돌을 보면서 걸어요."]},{"k":"w:clear","lines":["오늘은 구름이 없네요. 멀리 낮은 돌까지 볕이 들어요."]},{"k":"w:cloudy","lines":["구름이 얇아서 그늘도 옅어요. 눈 돌리는 사이에 사라지네요."]},{"k":"w:dawn","lines":["해가 올라오네요. 밤새 식었던 문고리도 곧 따뜻해지겠어요.","동쪽이 밝아 오니 새가 먼저 떠들어요. 한동안 듣고 갈래요?"]},{"k":"w:drizzle","lines":["이 가랑비는 소리보다 먼저 느껴져요. 보세요, 벌써 소매가 촉촉하죠?"]},{"k":"w:dusk","lines":["이제 먼 집 지붕부터 색이 빠져요. 제 얼굴은 아직 보여요?","저녁 공기가 차네요. 볕에 데운 벽 쪽에 서면 조금 나아요."]},{"k":"w:erosion","lines":["얼굴에 그늘이 짙어요. 바람이 차니 모닥불 가까이 앉아요."]},{"k":"w:far","lines":["신발에 묻은 먼지가 발목까지 올라왔네요. 먼 길 오셨으니 물부터 드세요."]},{"k":"w:first","lines":["처음 오셨죠? 발밑이 자갈이라 미끄러우니 여기부터 천천히 걸어요."]},{"k":"w:fog","lines":["앞에 서도 얼굴이 뿌예요. 잠깐만요, 목소리 나는 쪽으로 갈게요."]},{"k":"w:gift","lines":["선물을 풀 때 포장지가 바스락했어요. 그 소리를 들으니 더 기쁘더라고요."]},{"k":"w:long","lines":["한동안 그 발소리가 안 들렸어요. 오늘은 얼굴을 보니 좋네요."]},{"k":"w:moved","lines":["어제 이사 왔는데 밤새 경첩 소리에 귀를 기울였어요. 오늘은 좀 익숙하네요."]},{"k":"w:night","lines":["이 시간엔 바가지 뜨는 소리도 길 건너에서 들려요.","밤이 깊으니 땅이 찬 기운을 올려요. 발을 가만두면 금방 시려요."]},{"k":"w:noon","lines":["한낮 볕이 뺨을 찌르네요. 그늘 쪽으로 오실래요?","여기 볕이 오늘따라 세네요. 돌이 뜨거우니 그늘로 돌아가요."]},{"k":"w:rain","lines":["비가 꽤 오래 오네요. 물 고인 데는 발을 디디기 전에 깊이부터 봐요."]},{"k":"w:snow","lines":["눈 밟는 소리가 뽀드득하죠? 발이 시리면 잠깐 들어왔다 가요."]},{"k":"w:tired","lines":["숨이 가쁘시네요. 서늘한 벽에 기대시면 물을 좀 떠 드릴게요."]},{"k":"w:wind","lines":["바람이 귀를 베겠어요. 담 뒤에 서면 조금 덜해요."]},{"k":"z:blunt","lines":["바구니 손잡이가 까슬해요. 안쪽을 쥐면 됩니다.","불에 덜 마른 장작을 넣었어요. 오늘 연기가 매운 건 그 때문입니다.","발자국이 깊네요. 흙 밑이 아직 젖었어요.","국이 싱거워요. 소금은 저기 있습니다.","돌에 앉으려면 손부터 대 보세요. 볕에 달궜어요.","바늘 끝이 무뎌졌어요. 천을 밀기만 하네요.","뚜껑을 열어 두면 쌀에 재가 앉습니다.","저 새는 밤에도 울어요. 어디 아픈 소리는 아니더군요.","개울 자갈을 뒤집으면 밑이 미끈해요.","주전자가 쉬익거려요. 끓었다는 소립니다.","빈 병은 눕혀 놔요. 세워 두면 바람에 웁니다.","문지방에 못이 솟았어요. 발을 높여 들어오세요.","갓 짠 천은 뻣뻣합니다. 몇 번 빨면 낫죠.","모래가 이 사이에 씹혀요. 빵은 털고 드세요.","나뭇잎 뒷면이 희네요. 뒤집힐 만큼 바람이 셉니다.","벽이 차죠. 등 뒤에 방석을 끼워요.","젖은 가죽 끈은 늘어납니다. 마른 뒤에 매세요.","가루를 빻았더니 손톱 밑까지 하얘졌어요.","뚜껑을 닫아도 생강 냄새가 나네요. 많이 넣었습니다.","쇠솥 가장자리가 거칠어요. 행주가 걸리더군요.","물에 뜬 재는 걷었어요. 바닥에 가라앉은 건 놔두세요.","풀을 밟으니 단내가 나네요. 이름은 모릅니다.","장독이 데워졌어요. 오늘 볕이 꽤 셌군요.","기름이 튀어요. 한 걸음만 물러서요."]},{"k":"z:brag","lines":["이 돌이 뜨겁죠? 제가 잠깐 앉았더니 이렇게 됐어요.","저 장작 쩍 갈라지는 거 들었어요? 도끼가 저를 따라오느라 힘들었을 거예요.","이 국은 제 손맛이 세서 찬 숟가락까지 순식간에 데워 줘요.","저만큼 눈이 좋으면 등잔불에 비친 벽 틈까지 세겠어요.","끈 끝이 풀렸길래 입김으로 꼬았어요. 손 쓸 틈도 없었죠.","볶은 깨 냄새가 멀리까지 가길래 제가 저어 줬다고 했어요. 다들 납득하더군요.","제 빗으로 긁으면 엉킨 털도 사각 소리 내며 길을 비켜요.","바람이 등을 밀었는데 제가 조금 느리게 걸어 줬어요. 따라오라고요.","빵 껍질이 어찌나 단단한지 이가 진 적이 없다는 걸 오늘 다시 알았어요.","찬물이 발목에 닿길래 가만 서 있었어요. 물이 먼저 물러가더군요.","나무 상자가 삐걱이죠? 제가 뚜껑을 열면 꼭 아는 척해요.","소금 맛이 또렷하죠? 한 꼬집 집어도 손이 큰 사람 건 다르다니까요.","제 이불을 펼치면 볕 냄새가 나요. 해님도 제 이불에 누워 가고 싶을걸요.","천을 털었더니 먼지가 반짝였어요. 제가 털면 먼지도 보기 좋다니까요.","이 국은 향만 맡고도 배가 찹니다. 그러니 저부터 한 숟갈 먹어 보죠.","신발을 닦았더니 앞코에 불빛이 비치네요. 오늘 길 안내는 신발이 하겠어요.","어두운 데서도 흰 조개를 찾았어요. 별빛이 제 편이라니까요.","말린 열매를 깨물었는데 이렇게 달아요. 제가 골랐다는 걸 알고 익었겠죠.","제가 재채기하니까 담에 붙은 잎이 우수수 떨어지더군요.","저 솥이 뜨거운 건 불 때문이기도 하지만 제가 쳐다보고 있어서 그래요.","이 물동이는 들자마자 찰랑 소리로 고맙다고 하더군요.","깊은 흙 속에 묻힌 뿌리도 향으로 찾아낼 수 있어요. 방금 캐 온 건 부추고요.","신을 발로 툭 털었더니 모래가 햇빛에 구름처럼 일었어요.","이 돌계단을 내려오면 제 발소리가 박수처럼 들려요."]},{"k":"z:brave","lines":["장작에서 쩍 소리가 났어요. 자, 잘 마른 건 이쪽입니다!","찬물에 손 담가 봐요. 오늘 졸음은 여기 다 두고 갈 만해요.","저기서 물 끓는 소리가 나네요. 제가 얼른 불부터 줄일게요.","풋열매가 얼마나 신지 먹어 봤어요. 덕분에 얼굴 근육은 다 풀었죠.","신발 끈이 살을 파고들어요? 풀고 제가 다시 매 드릴게요.","등불이 흔들려도 든든하죠? 받침을 단단히 괴었어요.","풀 냄새가 진한 걸 보니 아직 덜 마른 풀이에요. 깔고 앉는 건 내일로 미뤄요!","창틀이 바람에 달달 떱니다. 좋아요, 못 하나 더 박으면 되죠.","볕 받은 나무 의자라 따뜻해요. 여기 앉아서 신발 끈부터 다시 매요.","콩이 바삭하게 볶였어요. 씹다가 배고프면 아예 한 그릇 먹고요!","땅이 눅진해졌어요. 먼저 제 발자국을 보고 따라오세요.","솥이 무거워도 손잡이가 매끈해요. 양쪽에서 들면 금방 옮겨요.","새 소리가 머리 위에서 났어요. 이번엔 제가 먼저 쳐다봤죠!","거친 바구니는 이렇게 옆구리에 끼워요. 손바닥은 남겨 둬야죠.","바람이 소매에 꽉 들어차네요. 팔을 움직이기엔 이쪽이 더 편해요.","갓 구운 곡식 냄새가 나요. 제가 먼저 어디인지 알아볼게요.","저 골에 볕이 들기 시작했어요. 그럼 우리도 슬슬 움직일까요?","손끝이 기름 때문에 미끄러워요. 잔 내려놓고 천부터 집어요.","비에 젖은 나무는 부러질 때 소리가 둔해요. 발 디디기 전에 눌러 보고요.","담 위에 빨간 잎 하나가 붙었어요. 제가 뛸 테니 닿는지 봐 주세요.","이 국은 얼얼해요. 추울 때는 여기에 손만 대도 열이 오르죠.","재가 발끝까지 날아왔어요. 툭툭 털면 되니까 그냥 건너와요.","바닥에 단단한 소리가 나요. 이 돌은 흔들리지 않아서 밟아도 돼요.","구겨진 종이는 손에 물기를 묻혀 펴면 쉬워요. 제가 한 귀퉁이 잡을게요."]},{"k":"z:chatty","lines":["빈 통을 두드렸더니 소리가 그럴듯해서 저도 모르게 장단을 맞췄어요.","차에 꿀을 탔는데 너무 달아서 물을 붓다 보니 온 동네 몫이 나왔어요.","신발 끈이 자꾸 풀리죠? 저도 매다 말고 딴 얘기 하면 꼭 그래요.","옆집 부엌에서 파 냄새가 나는데, 제가 배고픈 것도 그 집은 알까요?","눈 감고 이 돌을 만져 보세요. 거북 등처럼 울퉁불퉁하지 않아요?","장터에서 가장 조용한 자리를 찾았어요. 제 목소리가 제일 잘 들리더라고요.","문어처럼 생긴 뿌리를 캤어요. 흙을 털수록 팔이 더 나오더라고요.","새가 떨어뜨린 깃을 주웠는데 간지러워서 재채기만 했어요.","장작 타는 소리가 짧게 끊기죠? 가만 들으면 누가 대답하는 것 같아요.","물병 뚜껑을 바꿨어요. 뽁 하는 소리가 아까워서 자꾸 열게 돼요.","이 끈 색 좀 봐요. 말린 고추보다 더 붉은 건 처음 봐요.","옷소매에 꽃가루가 묻었어요. 덕분에 걸어 다니는 내내 꽃내가 나요.","시큼한 열매 하나 드셔 볼래요? 제 표정이 어땠는지 궁금해서요.","새 돗자리는 눕자마자 등이 따끔해요. 일어나긴 참 좋겠죠?","반질한 조개를 귀에 댔는데 제 숨소리가 너무 커서 아무것도 못 들었어요.","벽에 비친 제 그림자가 엄청 커요. 저 키로는 선반 위도 닦겠어요.","잎에 고인 물을 털었더니 목덜미로 들어왔어요. 잠이 확 깨더라고요.","저는 고소한 냄새가 나면 무슨 얘기 중이었는지 바로 잊어요.","막 헹군 그릇끼리 붙었어요. 떼어 낼 때마다 손에서 미끄러져요.","이 작은 솔이 먼지를 얼마나 잘 터는지 보세요. 제 무릎에 다 모였어요.","곡식 낟알을 까먹다가 바삭한 소리에 저부터 놀랐어요.","말린 꽃빛이 바랬어요. 그래도 물에 담그니까 보랏물이 다시 나와요.","아까 바람이 뒤에서 등을 밀었어요. 가던 데 말고 다른 집에 갈 뻔했어요.","젖은 머리칼 때문에 귀가 간지러워요. 아까부터 누가 부르는 줄만 알았다니까요."]},{"k":"z:easy","lines":["물항아리에 걸린 볕이 점점 내려가네요.","바싹 마른 껍질도 물에 띄우면 천천히 펴져요.","감은 눈으로도 구름이 볕을 가리는 건 알겠어요.","따뜻한 돌 위에 신을 벗어 두면 발도 덜 시려요.","빵 가장자리부터 씹으면 가운데가 더 달게 느껴져요.","초가 작아지니까 벽에 비친 그림자도 낮아졌네요.","물 뜨는 소리 뒤에 항아리 속 울림이 조금 남아요.","가만두면 흙탕물도 맑아져요. 흙이 차차 가라앉거든요.","부드러운 실은 한참 만지다 보면 매듭도 잊게 돼요.","바구니 밑에 깔아 둔 잎이 벌써 마르네요.","마룻바닥이 따뜻해서 이불을 펴고 싶어요.","땅이 마를 때 나는 흙냄새를 맡으면 비가 그친 게 실감 나요.","그늘에서 차를 마시니 혀가 델 일도 없네요.","말린 살구는 천천히 씹어요. 뒤늦게 신맛이 나요.","옷자락에 앉은 벌레가 아직도 안 갔어요. 저도 여기 좀 더 있고요.","물에 발만 담갔는데 무릎까지 시원한 것 같아요.","겉옷에 연기 냄새가 밴 날엔 내내 불가에 있는 기분이에요.","창을 닫으니까 바람 대신 들보 소리가 들리네요.","풀을 엮은 자리에 누우면 바스락 소리가 한참 나죠.","나무를 깎다 쉬었더니 무릎에 얇은 나무 부스러기가 쌓였어요.","한낮에 데운 물이 저녁인데도 미지근해요.","천이 덜 말랐네요. 손끝에만 축축한 기운이 남아요.","저기 날아가는 씨앗도 담 뒤에선 좀 쉬겠죠.","가까운 데서 나는 발소리는 이상하게 잠을 잘 오게 해요."]},{"k":"z:fussy","lines":["사발을 비스듬히 보면 금이 빛나요.","장작을 맞부딪쳐 봐요. 마른 것은 소리가 맑아요.","물기 남은 돌은 색부터 진해요.","실이 보풀 나면 끝을 꼬아도 바늘귀에서 걸립니다.","냄새가 섞이면 찬장 문부터 열어요.","종이 가장자리는 깔끔해도 손이 베일 수 있어요.","소금은 눌러 보고 집어요. 눅눅한 건 덩어리져요.","기름이 오래되면 데우기 전에 벌써 냄새가 달라요.","묵은 빗자루는 쓸수록 바닥에 지푸라기를 남깁니다.","끓는 물이 넘치는데 뚜껑까지 달달 떨게 두지 마세요.","벽을 톡 쳐 보면 속 빈 곳이 둔하게 울려요.","물병은 들기 전에 기울여 봐요. 뚜껑이 헐거우면 방울이 맺혀요.","찬 밥은 따뜻한 국물에 풀어야 덩어리가 안 남아요.","볕에 바랜 쪽을 아래로 두면 천 색이 고르게 빠져요.","옷에 밴 연기 냄새는 펴서 걸어야 빠져요.","굴러다니는 못은 줍고 갑시다. 밟으면 신 밑창까지 뚫겠어요.","숟가락을 솥에 오래 두면 손잡이도 뜨거워져요.","솜을 뭉쳐 넣으면 베개가 한쪽만 딱딱해요.","같은 찻잎이라도 물을 오래 끓이면 맛이 텁텁해져요.","녹 묻은 데를 젖은 천으로 밀면 붉은 자국이 번져요.","벽에 건 바구니가 끽끽거려요. 못이 흔들리는 소리예요.","조개껍데기는 깨진 쪽이 날카로워요. 손바닥에 문지르지 마세요.","낟알을 까서 속이 푸르면 더 말려야 해요.","신을 난롯불에 바짝 붙여 두면 가죽이 먼저 오그라들어요."]},{"k":"z:shy","lines":["풀잎에서 손을 떼는데 물이 차갑더라고요.","저기 벽에 비친 빛이 좋죠? 괜히 붙잡고 싶어서 손을 댔어요.","이 작은 열매에서 배 냄새가 나요. 제 코에만 그런가요?","신발에 모래가 들어갔어요. 사각대는 소리가 들리셨나요?","빗물이 솥 뚜껑에 떨어져요. 멀리서 누가 부르는 줄 알았어요.","이 꽃을 드릴까 했어요. 줄기가 아직 따뜻하네요.","천이 바스락대요. 제가 움직인 게 너무 잘 들리죠?","뜨거운 걸 마셔서 혀를 조금 데었어요. 아까 말이 꼬인 건 그것 때문이에요.","흙에 구운 냄새가 나요. 제가 불을 조금 오래 피웠어요.","작은 벌레가 손목을 지나갔어요. 발이 간지러웠어요.","바람이 세면 잎이 뒤집혀서 은빛이 나요. 한참 볼 만해요.","솜을 너무 많이 넣었나 봐요. 베개가 손으로 눌러도 안 들어가요.","이 구운 콩은 조용히 먹기가 어렵네요.","젖은 종이 냄새가 나서 서랍을 조금 열어 뒀어요.","조개 가장자리가 차가워요. 주머니에 넣어 두면 따뜻해질까요?","새가 커다란 소리로 울었어요. 저도 놀라서 소리를 조금 냈고요.","이 돌은 겉만 반질해요. 뒤집어 보면 거칠어요.","손에 먹이 묻었어요. 악수는 다음에 해도 될까요?","저는 찻잎이 가라앉는 걸 보고 나서야 마셔요.","여기 앉으면 바닥이 서늘해요. 제가 자꾸 옆으로 가는 건 그 때문이에요.","나뭇잎을 비볐더니 향이 꽤 짙어요. 손 닦기 전에 맡아 보세요.","문 앞 발자국이 오늘은 또렷해요. 제가 먼저 지나가서 어지럽혔네요.","물병을 기울이면 작은 소리가 나요. 좀 더 가까이 와 보실래요?","길 끝의 불이 반짝여요. 어둡지만 거기까진 보이네요."]},{"k":"z:warm","lines":["손이 차요? 따뜻한 물을 조금 부어 드릴게요.","바람이 세서 빨랫감이 바삭하게 말랐어요. 덮고 낮잠 자기 좋겠네요.","속이 쓰린 날에는 맹물에 밥을 풀어 먹어요. 뜨거울 때 조금씩요.","볕 때문에 눈을 찡그리고 있네요. 제 쪽으로 한 발만 오면 그늘이에요.","뒤꿈치가 쓸리면 천 조각을 대 드릴까요?","아궁이에서 재가 날려요. 소매를 이리 털면 돼요.","불쏘시개 소리가 요란했죠? 놀랐으면 잠깐 여기 앉아요.","잎을 으깨니까 손끝에 좋은 향이 남아요. 맡아 보실래요?","잘 익은 배를 골랐어요. 베어 물면 즙이 턱까지 흐를걸요.","바구니에 깔린 솜을 빼 드릴게요. 무거운 걸 들 때 손에 감아요.","옷에 흙이 튀었어요. 젖은 데는 마른 다음 털어야 해요.","말하면서 목이 따끔하면 꿀을 조금 녹여 드세요.","비 맞아 찬 귀는 양손으로 감싸면 금방 따뜻해져요.","옆집 화덕 곁은 따뜻해요. 누워 쉴 데를 찾으면 말해요.","국에서 매운 향이 올라오네요. 못 드시면 순한 것도 있어요.","입술이 텄네요. 웃을 때 덜 당기게 기름을 조금 발라 봐요.","따뜻한 자리에 앉으니 바닥이 우둑 소리를 내죠? 오래된 집은 다 그래요.","잠깐 제 걸음에 맞춰 걸어요. 발밑 자갈 소리가 조금 잦아들게요.","찬 이마에는 두꺼운 천을 대면 좀 나아요.","볶은 콩이 바삭해요. 소리 나도 괜찮으니까 한 줌 먹어요.","옷 끝이 축축하네요. 다른 거 내올 동안 불 앞에 있어요.","목이 마르면 차보다 물부터 마셔요. 찻잎이 조금 떫어요.","젖은 문고리는 제 소매로 잡을게요. 손 차게 두지 말아요.","낮에 돌을 데워 뒀어요. 발끝이 차면 신 앞에 붙여 봐요."]}]$J$::jsonb) as x(k text, lines jsonb)
on conflict (k) do update set lines = excluded.lines;

insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired) values
 ('vl_gureum', '구름성의 오랜 벗', 'home', '구름성 망루 아래에 이름을 아는 이웃이 생겼다.', '구름성 주민 한 명과 친밀도 300을 채운다', '{}', true, false, '{"village": "bond", "v": "gureum", "n": 1}'::jsonb, 4101, '마을', 3, false),
 ('vl_pulbaram', '대추샘의 오랜 벗', 'home', '대추샘 안마당에 늘 비워 두는 깔개가 하나 생겼다.', '대추샘 주민 한 명과 친밀도 300을 채운다', '{}', true, false, '{"village": "bond", "v": "pulbaram", "n": 1}'::jsonb, 4102, '마을', 3, false),
 ('vl_bamul', '밤울림골의 오랜 벗', 'home', '밤울림골 종소리 가운데 나를 부르는 소리가 하나 섞였다.', '밤울림골 주민 한 명과 친밀도 300을 채운다', '{}', true, false, '{"village": "bond", "v": "bamul", "n": 1}'::jsonb, 4103, '마을', 3, false),
 ('vl_neoul', '너울끝섬의 오랜 벗', 'home', '너울끝섬 사람이 고향 돌 하나를 쥐여 주었다.', '너울끝섬 주민 한 명과 친밀도 300을 채운다', '{}', true, false, '{"village": "bond", "v": "neoul", "n": 1}'::jsonb, 4104, '마을', 3, false),
 ('vl_all13', '열세 집의 이웃', 'users', '열세 갈래 주민 모두가 이름을 불러 주는 사람.', '열세 갈래 주민과 저마다 친밀도 300을 채운다', '{}', true, false, '{"village": "kinds", "n": 13}'::jsonb, 4105, '마을', 4, false),
 ('vl_first', '첫 상량', 'hammer', '주민의 집 한 채에 힘을 보탰다.', '주민의 집 한 채에 보탠 몫이 목표의 1%를 넘은 채 이사를 맞는다', '{}', true, false, '{"village": "houses", "n": 1}'::jsonb, 4106, '마을', 1, false),
 ('vl_ten', '마을 일꾼', 'hammer', '열 채의 집이 그 손을 거쳐 섰다.', '주민의 집 열 채에 저마다 목표의 1% 넘게 보탠다', '{}', true, false, '{"village": "houses", "n": 10}'::jsonb, 4107, '마을', 3, false)
on conflict (title_key) do nothing;

create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_fix('world_faction_task_count', array[
  $a$       and (not p_task ? 'rank' or ev.payload ->> 'rank' = p_task ->> 'rank')$a$,
  $a$       and (not p_task ? 'rank' or ev.payload ->> 'rank' = p_task ->> 'rank')
       and (not p_task ? 'quiet' or coalesce((ev.payload ->> 'quiet_mode')::boolean, false) = (p_task ->> 'quiet')::boolean)$a$]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$  delete from public.world_mount_last where owner_id = p_uid;$a$,
  $a$  delete from public.world_mount_last where owner_id = p_uid;
  delete from public.world_village_contrib where owner_id = p_uid;
  delete from public.world_village_bonds where owner_id = p_uid;
  delete from public.world_village_me where owner_id = p_uid;$a$]);

select pg_temp.yh_fix('world_field_snapshot', array[
  $a$'regular', public.world_regular_brief(uid), $a$,
  $a$'regular', public.world_regular_brief(uid), 'village', public.world_village_brief(uid), $a$]);

select pg_temp.yh_fix('world_map_me', array[
  $a$'care',care,$a$,
  $a$'care',care,'village',public.world_village_where(),$a$]);
select pg_temp.yh_fix('world_map_snapshot', array[
  $a$'current_region_id',current_region,$a$,
  $a$'current_region_id',current_region,'village',public.world_village_where(),$a$]);

select pg_temp.yh_fix('world_title_rule_ok', array[
  $a$ELSIF p_rule ? 'mentor' THEN RETURN public.world_mentor_rule_count(p_owner, p_rule) >= n;$a$,
  $a$ELSIF p_rule ? 'mentor' THEN RETURN public.world_mentor_rule_count(p_owner, p_rule) >= n;
  ELSIF p_rule ? 'village' THEN RETURN public.world_village_rule_count(p_owner, p_rule) >= n;$a$]);
select pg_temp.yh_fix('world_title_rule_progress', array[
  $a$elsif p_rule ? 'mentor' then v := public.world_mentor_rule_count(p_owner, p_rule);$a$,
  $a$elsif p_rule ? 'mentor' then v := public.world_mentor_rule_count(p_owner, p_rule); elsif p_rule ? 'village' then v := public.world_village_rule_count(p_owner, p_rule);$a$]);
select pg_temp.yh_fix('world_title_award_check', array[
  $a$    IF r ? 'mentor' AND p_event_type IS NOT NULL AND p_event_type <> 'mentor' THEN CONTINUE; END IF;$a$,
  $a$    IF r ? 'mentor' AND p_event_type IS NOT NULL AND p_event_type <> 'mentor' THEN CONTINUE; END IF;
    IF r ? 'village' AND p_event_type IS NOT NULL AND p_event_type <> 'village' THEN CONTINUE; END IF;$a$]);

do $d$ declare a text[] := public.world_sys_chat_names(); begin
  if not ('마을 소식' = any (a)) then
    execute format('create or replace function public.world_sys_chat_names() returns text[] language sql immutable as %L', 'select ' || quote_literal((a || '마을 소식'::text)::text) || '::text[]');
  end if;
end $d$;

insert into public.world_furniture_sources(source, item_id, chance)
select 'village:' || (v ->> 'key'), v ->> 'yard', 1 from jsonb_array_elements(public.world_village_rules() -> 'villages') v
 where exists (select 1 from public.world_item_catalog i where i.item_id = v ->> 'yard')
   and not exists (select 1 from public.world_furniture_sources s where s.source = 'village:' || (v ->> 'key'));
insert into public.world_furniture_sources(source, item_id, chance)
select 'village:all', public.world_village_rules() ->> 'yard_all', 1
 where exists (select 1 from public.world_item_catalog i where i.item_id = public.world_village_rules() ->> 'yard_all')
   and not exists (select 1 from public.world_furniture_sources s where s.source = 'village:all');

do $g$ declare r record; begin
  for r in with f as (select p.proname, o.rolname owner, p.prosrc from pg_proc p join pg_roles o on o.oid = p.proowner where p.prosecdef and p.pronamespace = 'public'::regnamespace and p.prosrc like '%world_village%'),
    c as (select distinct f.owner, m[1] callee from f, regexp_matches(f.prosrc, 'public\.(world_village_[a-z_]+)\(', 'g') m)
    select c.owner, q.oid::regprocedure fn from c join pg_proc q on q.proname = c.callee and q.pronamespace = 'public'::regnamespace
    where c.owner <> 'postgres' and not has_function_privilege(c.owner, q.oid, 'execute')
  loop execute format('grant execute on function %s to %I', r.fn, r.owner); end loop;
end $g$;

select set_config('yh.unit', 'well', true);
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;
create or replace function pg_temp.yh_wl_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_wl_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, case when (select l.lanname from pg_proc f join pg_language l on l.oid = f.prolang where f.oid = p_fn) = 'plpgsql'
    then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;

create or replace function public.world_well_rules()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select x || y || jsonb_build_object('gm', (x -> 'gm') || (y -> 'sig'), 'tools', (x -> 'tools') || (y -> 'tools_add'), 'chest', jsonb_set(jsonb_set(x -> 'chest', '{pool,silver}', (x -> 'chest' -> 'pool' -> 'silver') || (y -> 'pool_add' -> 'silver')), '{pool,gold}', (x -> 'chest' -> 'pool' -> 'gold') || (y -> 'pool_add' -> 'gold'))) from (select (jsonb_build_object('sig', jsonb_build_object('heavy', jsonb_build_object('name', '강타', 'sev', 1, 'from', 1, 'tell', '{who} 몸을 낮추고 한 사람을 노려본다.', 'due', '{who} 몸을 날린다!', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('guard')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 45), 'ok', '노려진 사람이 받아 냈다.', 'fail', '노려진 사람이 고스란히 얻어맞았다.', 'tgt', true), 'sweep', jsonb_build_object('name', '휩쓸기', 'sev', 1, 'from', 1, 'tell', '{who} 꼬리를 크게 뒤로 젖힌다.', 'due', '{who} 꼬리로 바닥을 쓸어 온다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('guard')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 35), 'ok', '모두 버텨 냈다.', 'fail', '버티지 못한 이들이 나뒹굴었다.'), 'ring', jsonb_build_object('name', '물기둥', 'sev', 1, 'from', 1, 'tell', '{who} 발밑의 물이 소용돌이치며 솟구칠 채비를 한다.', 'due', '{who} 주위로 물기둥이 터져 오른다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 35), 'ok', '모두 물러나 있었다.', 'fail', '곁에 남아 있던 이들이 물기둥에 튕겨 났다.'), 'puddle', jsonb_build_object('name', '발밑 웅덩이', 'sev', 1, 'from', 1, 'tell', '한 사람의 발밑에 검은 물이 고이기 시작한다.', 'due', '발밑 물이 끓어오른다!', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 45), 'ok', '발밑을 노린 물이 빈자리를 때렸다.', 'fail', '그 자리에 서 있던 사람 발밑에서 물이 터졌다.', 'tgt', true), 'leech', jsonb_build_object('name', '흡혈', 'sev', 1, 'from', 1, 'tell', '{who} 입을 벌려 물기를 빨아들이기 시작한다.', 'due', '{who} 목을 꿀렁이며 물을 들이켠다.', 'need', jsonb_build_object('t', 'any', 'acts', jsonb_build_array('counter')), 'hit', jsonb_build_object('who', 'none', 'dmg', 0, 'heal', 20), 'ok', '빨아들이던 물줄기가 끊겼다.', 'fail', '물기를 다 빨아들여 상처가 아물었다.'), 'poison', jsonb_build_object('name', '독물', 'sev', 2, 'from', 11, 'tell', '{who} 한 사람에게 검푸른 물을 뱉었다.', 'due', '검푸른 물이 살갗을 파고든다.', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('hold', 'item')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 50), 'ok', '독물이 살갗에 스미지 못했다.', 'fail', '독물이 번져 맞은 사람이 크게 상했다.', 'tgt', true), 'jeer', jsonb_build_object('name', '비웃음', 'sev', 1, 'from', 21, 'tell', '{who} 한 사람을 향해 낄낄거리며 비웃는다.', 'due', '비웃음이 귀에 들러붙는다.', 'need', jsonb_build_object('t', 'call'), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 10, 'curse', 'frail'), 'ok', '이름을 불러 주자 비웃음이 흩어졌다.', 'fail', '비웃음에 맞은 사람의 기가 꺾였다.', 'tgt', true), 'lull', jsonb_build_object('name', '자장가', 'sev', 2, 'from', 61, 'tell', '{who} 낮게 웅얼거리는 노래를 시작한다.', 'due', '노랫소리에 눈꺼풀이 무거워진다.', 'need', jsonb_build_object('t', 'call'), 'hit', jsonb_build_object('who', 'all', 'dmg', 15, 'curse', 'bound'), 'ok', '이름이 불려 모두 정신을 차렸다.', 'fail', '모두 잠결에 손이 풀렸다.'), 'para', jsonb_build_object('name', '저림', 'sev', 2, 'from', 41, 'tell', '{who} 꼬리 끝에서 찌릿한 물빛이 튄다.', 'due', '찌릿한 물이 한 사람에게 날아든다!', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('guard', 'item')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 30, 'curse', 'bound'), 'ok', '몸을 웅크려 저림을 흘려보냈다.', 'fail', '맞은 사람의 손발이 저려 굳었다.', 'tgt', true), 'gaze', jsonb_build_object('name', '물빛 눈', 'sev', 3, 'from', 81, 'tell', '{who} 두 눈을 물빛으로 번쩍이기 시작한다.', 'due', '{who} 번쩍이는 눈으로 방 안을 훑는다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('hold')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 70, 'curse', 'blind'), 'ok', '아무도 눈을 마주치지 않았다.', 'fail', '눈을 마주친 이들이 얼어붙었다.'), 'stun', jsonb_build_object('name', '물보라 떨림', 'sev', 3, 'from', 91, 'tell', '{who} 몸을 부르르 떨며 물방울을 머금는다.', 'due', '{who} 물방울을 사방으로 터뜨린다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('guard', 'item')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 30, 'curse', 'frail'), 'ok', '모두 몸을 웅크려 물보라를 흘려보냈다.', 'fail', '물보라를 맞은 이들이 휘청이며 약해졌다.'), 'burst', jsonb_build_object('name', '부풀어 터짐', 'sev', 2, 'from', 41, 'tell', '{who} 몸이 물을 머금고 둥글게 부풀어 오른다.', 'due', '{who} 금방이라도 터질 듯 부르르 떤다!', 'need', jsonb_build_object('t', 'half', 'acts', jsonb_build_array('counter')), 'hit', jsonb_build_object('who', 'all', 'dmg', 60), 'ok', '부푼 몸을 찔러 바람을 뺐다.', 'fail', '부풀던 몸이 터져 모두를 덮쳤다.'), 'pull', jsonb_build_object('name', '소용돌이', 'sev', 3, 'from', 101, 'tell', '{who} 주위의 물을 소용돌이치게 끌어당긴다.', 'due', '소용돌이 한가운데로 몸이 끌려간다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 70, 'curse', 'heavy'), 'ok', '모두 물살 밖으로 빠져나왔다.', 'fail', '미처 빠져나오지 못한 이들이 소용돌이에 짓눌렸다.'), 'split', jsonb_build_object('name', '갈라 치기', 'sev', 3, 'from', 161, 'tell', '{who} 한 사람을 꼬리로 감아 들어 올린다.', 'due', '물살이 둘로 갈라져 쏟아진다!', 'need', jsonb_build_object('t', 'split', 'tgt', jsonb_build_array('back'), 'rest', jsonb_build_array('guard')), 'hit', jsonb_build_object('who', 'all', 'dmg', 50), 'ok', '갈라진 물살을 저마다 받아 냈다.', 'fail', '갈라진 물살에 모두 휩쓸렸다.', 'tgt', true), 'seq', jsonb_build_object('name', '두 겹 물결', 'sev', 3, 'from', 171, 'tell', '{who} 숨을 두 번에 나눠 깊게 들이쉰다.', 'due', '두 겹 물결이 잇달아 밀려온다!', 'need', jsonb_build_object('t', 'seq', 'first', jsonb_build_array('hold'), 'then', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'all', 'dmg', 50, 'curse', 'heavy'), 'ok', '두 겹 물결을 차례로 넘겼다.', 'fail', '두 겹 물결에 몸이 짓눌렸다.', 'span', 2), 'chorus', jsonb_build_object('name', '엇갈린 노래', 'sev', 3, 'from', 181, 'tell', '{who} 여러 목소리로 한꺼번에 노래하기 시작한다.', 'due', '노랫소리가 한데 겹쳐 울린다!', 'need', jsonb_build_object('t', 'distinct'), 'hit', jsonb_build_object('who', 'all', 'dmg', 45, 'curse', 'frail'), 'ok', '겹친 노래가 서로 엇갈려 흩어졌다.', 'fail', '겹친 노래에 모두 기가 꺾였다.'), 'drag', jsonb_build_object('name', '물밑 끌기', 'sev', 3, 'from', 191, 'tell', '{who} 한 사람의 발목을 물밑에서 움켜쥔다.', 'due', '물밑으로 힘껏 끌어당긴다!', 'need', jsonb_build_object('t', 'pair', 'tgt', jsonb_build_array('hold'), 'rest', jsonb_build_array('call')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 120), 'ok', '끌려가던 사람을 붙잡아 끌어 올렸다.', 'fail', '붙잡힌 사람이 물밑 깊이 끌려갔다.', 'tgt', true), 'death', jsonb_build_object('name', '망자의 호명', 'sev', 3, 'from', 151, 'tell', '{who} 한 사람의 이름을 물밑으로 부르기 시작한다 — 셋을 세면 끌려 들어간다.', 'due', '물밑에서 마지막으로 이름을 부른다!', 'need', jsonb_build_object('t', 'doom'), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 999), 'ok', '불린 이름을 물 위로 되찾았다.', 'fail', '불린 사람이 물밑으로 끌려 들어갔다.', 'tgt', true, 'span', 3), 'adds', jsonb_build_object('name', '새끼 부르기', 'sev', 2, 'from', 1, 'tell', '{who} 물속에서 새끼들을 불러낸다.', 'due', '새끼들이 물 위로 몰려 올라온다!', 'need', jsonb_build_object('t', 'adds'), 'hit', jsonb_build_object('who', 'none', 'dmg', 0), 'ok', '새끼들이 우두머리 곁을 둘러쌌다.', 'fail', '새끼들이 우두머리 곁을 둘러쌌다.', 'boss', true), 'adds_wipe', jsonb_build_object('name', '새끼 떼', 'sev', 3, 'from', 101, 'tell', '{who} 물속에서 새끼 떼를 불러낸다.', 'due', '새끼 떼가 물 위로 몰려 올라온다!', 'need', jsonb_build_object('t', 'adds'), 'hit', jsonb_build_object('who', 'none', 'dmg', 0), 'ok', '새끼 떼가 우두머리 곁을 둘러쌌다.', 'fail', '새끼 떼가 우두머리 곁을 둘러쌌다.', 'boss', true), 'field', jsonb_build_object('name', '끓는 웅덩이', 'sev', 2, 'from', 1, 'tell', '{who} 한 사람의 발밑에 넓은 웅덩이를 편다.', 'due', '웅덩이가 끓는다!', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('back', 'item')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 55), 'ok', '웅덩이를 벗어났다.', 'fail', '웅덩이 위에서 물이 끓어 살을 파고들었다.', 'tgt', true, 'boss', true), 'push', jsonb_build_object('name', '밀쳐 내기', 'sev', 2, 'from', 1, 'tell', '{who} 커다란 물덩이를 모은다.', 'due', '물덩이가 터지며 모두를 밀쳐 낸다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('guard')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 40, 'curse', 'heavy'), 'ok', '모두 발을 디디고 버텼다.', 'fail', '밀려난 이들이 벽에 부딪혔다.', 'boss', true), 'fear', jsonb_build_object('name', '검은 물안개', 'sev', 2, 'from', 1, 'tell', '{who} 배 밑으로 검은 안개가 피어오른다.', 'due', '안개가 방을 덮는다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('hold')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 35, 'curse', 'bound'), 'ok', '안개를 들이마신 사람이 없었다.', 'fail', '안개를 들이마신 이들이 손을 놓았다.', 'boss', true), 'blast', jsonb_build_object('name', '큰 폭발', 'sev', 3, 'from', 1, 'tell', '{who} 온몸의 물을 한 점으로 모으기 시작한다.', 'due', '한 점으로 모인 물이 터지려 한다!', 'need', jsonb_build_object('t', 'call'), 'hit', jsonb_build_object('who', 'all', 'dmg', 60), 'ok', '이름을 불러 기운을 끊었다.', 'fail', '큰 폭발이 모두를 휩쓸었다.', 'boss', true), 'roar', jsonb_build_object('name', '물너울 외침', 'sev', 2, 'from', 1, 'tell', '{who} 방 끝으로 물러나 숨을 크게 들이쉰다.', 'due', '{who} 방을 가로지르는 물너울 외침을 내지른다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 40), 'ok', '모두 외침이 닿지 않는 데로 물러나 있었다.', 'fail', '가까이 있던 이들이 외침에 휩쓸렸다.', 'boss', true)), 'pas', jsonb_build_object('regen', jsonb_build_object('name', '물 먹는 살갗', 'from', 1, 'pct', 5, 'line', '{who} 상처가 물을 머금고 아문다.'), 'charge', jsonb_build_object('name', '돌진', 'from', 1, 'dmg', 30, 'line', '{who} 싸움이 열리자마자 한 사람에게 들이받았다.'), 'thorns', jsonb_build_object('name', '가시 비늘', 'from', 31, 'dmg', 8, 'line', '가시 비늘에 찔렸다.'), 'frog', jsonb_build_object('name', '두꺼비 사냥', 'from', 121, 'line', '{who} 두꺼비가 된 {tgt}을(를) 한입에 삼켰다!'), 'skin', jsonb_build_object('name', '굳은 비늘', 'from', 51, 'every', 3, 'cut', 80, 'line', '{who} 온몸에 굳은 비늘을 세웠다 — 칼이 잘 들지 않는다.'), 'rage', jsonb_build_object('name', '끓어오름', 'from', 61, 'round', 5, 'atk', 50, 'line', '{who} 길게 울부짖는다 — 기세가 끓어오른다.'), 'preb', jsonb_build_object('name', '먹이 삼키기', 'from', 71, 'atk', 40, 'cue', '{who} 무언가를 우물우물 삼키는 중이다.', 'line', '{who} 배를 채운 기운이 넘친다.'), 'evade', jsonb_build_object('name', '몸 사리기', 'from', 91, 'every', 4, 'line', '{who} 몸을 잔뜩 웅크린다 — 칼끝이 미끄러질 것이다.'), 'last', jsonb_build_object('name', '절명의 일격', 'from', 101, 'below', 20, 'dmg', 70, 'guard', 50, 'tell', '{who} 쓰러지기 직전, 남은 힘을 끌어모은다 — 「{move}」이(가) {tgt}을(를) 노린다!', 'hit', '「{move}」이(가) {tgt}에게 꽂혔다!', 'moves', jsonb_build_object('bird', '절명의 날갯짓', 'shell', '절명의 집게질', 'ghost', '절명의 곡소리', 'venom', '절명의 독침', 'wood', '절명의 가시뿌리', 'shadow', '절명의 그림자 칼', 'water', '절명의 물너울', 'swarm', '절명의 떼 몰이', 'ward', '절명의 주문', 'mirror', '절명의 거울빛', 'breaker', '절명의 들이받기', 'sky', '절명의 벼락', 'giant', '절명의 내려찍기')), 'doom', jsonb_build_object('name', '마지막 해일', 'boss', true, 'below', 15, 'every', 3, 'pct', 80, 'line', '{who} 남은 물을 모두 끌어올려 쏟아붓는다!')), 'kits', jsonb_build_object('list', jsonb_build_array(jsonb_build_array('heavy', 'sweep', 'ring', 'puddle', 'poison'), jsonb_build_array('heavy', 'ring', 'puddle', 'adds', 'sweep'), jsonb_build_array('heavy', 'field', 'fear', 'heavy', 'field', 'fear'), jsonb_build_array('puddle', 'adds', 'sweep', 'ring', 'fear'), jsonb_build_array('leech', 'ring', 'jeer', 'fear'), jsonb_build_array('heavy', 'field', 'push', 'heavy', 'field', 'push'), jsonb_build_array('ring', 'para', 'pull', 'heavy'), jsonb_build_array('sweep', 'pull', 'roar', 'sweep'), jsonb_build_array('adds', 'ring', 'heavy', 'blast'), jsonb_build_array('adds', 'heavy', 'ring', 'field', 'death')), 'deep_swap', jsonb_build_object('adds', 'adds_wipe'), 'deep_add', jsonb_build_array('gaze', 'lull', 'stun', 'pull', 'gaze', 'stun', 'lull', 'gaze', 'stun', ''), 'shallow_swap', jsonb_build_object('poison', 'field', 'pull', 'push', 'death', 'blast', 'para', 'fear', 'jeer', 'fear')), 'adds', jsonb_build_object('n_extra', 1, 'hp_pct', 0, 'dmg', 12, 'limit', 4, 'boom', 20, 'lure_min', 2, 'lure_max', 3, 'lure_atk', 50, 'boss_name', '새끼', 'bite', '{n}이(가) 달려들어 {tgt}을(를) 물어뜯었다.', 'boom_line', '남은 {name} {n}마리가 한꺼번에 터졌다!', 'wipe_line', '남은 {name} 떼가 한데 모여 모두를 집어삼켰다!', 'down', '{name} 하나를 쓰러뜨렸다(남은 {n}).', 'block', '공격이 {name}에게 가로막혔다.', 'clear', '곁을 지키던 무리를 모두 쓰러뜨렸다.'), 'sp', jsonb_build_object('call', jsonb_build_object('name', '이름 부르기', 'line', '동료들의 이름을 또렷이 불렀다.', 'tip', '내 차례에 공격·방어 대신 동료들의 이름을 부릅니다.'), 'back', jsonb_build_object('name', '물러서기', 'line', '뒤로 물러서 거리를 벌렸다.', 'tip', '내 차례에 공격·방어 대신 뒤로 물러섭니다.'), 'hold', jsonb_build_object('name', '숨 참기', 'line', '숨을 참고 눈을 질끈 감았다.', 'tip', '내 차례에 공격·방어 대신 숨을 참고 눈을 감습니다.'), 'counter', jsonb_build_object('name', '맞받아치기', 'line', '틈을 노려 맞받아쳤다.', 'cut', 50, 'tip', '내 차례에 틈을 노려 칩니다. 평소 공격보다 약합니다.')), 'roster', jsonb_build_object('n', 10, 'span', 6, 'deep', 101, 'deep_mul', 1.5, 'sigs', jsonb_build_array(jsonb_build_array(1, 1), jsonb_build_array(51, 2), jsonb_build_array(151, 3)), 'pas_pct', 45, 'recent', 60, 'preb_now', 50)) || jsonb_build_object('deep_start', jsonb_build_object('floor', 101, 'need', 100, 'aura', 4, 'tools', 3, 'path', 3), 'temper', jsonb_build_object('max', 99, 'blade', 0.3, 'armor', 0.25, 'cost', 2, 'cost_div', 10, 'chest_pct', 25, 'every', 10),
    'size', jsonb_build_object('2', jsonb_build_object('hp', 1.3, 'atk', 0.6), '3', jsonb_build_object('hp', 2.4, 'atk', 0.8)),
    'faint', jsonb_build_object('floors', 2, 'lv', jsonb_build_array(jsonb_build_object('name', '기가 꺾임', 'dealt', 12, 'taken', 20), jsonb_build_object('name', '넋이 나감', 'dealt', 50, 'taken', 100))), 'mech_from', jsonb_build_object('mimic', 999, 'lock', 1, 'trap', 1, 'bridge', 1, 'slide', 1, 'plates', 11, 'fork', 21, 'dark', 21, 'sluice', 31, 'tablet', 41, 'mirror', 61, 'fast', 21, 'poison', 21, 'tide', 31, 'fog', 41, 'stagnant', 51, 'suffocate', 51, 'drought', 61, 'echo', 71, 'shadow', 81, 'blur', 91, 'revive', 101, 'reverse', 121, 'collapse', 141), 'gm_wipe_lo', 40, 'worst', jsonb_build_object('from', 181, 'to', 190), 'tools_add', jsonb_build_object('incense', jsonb_build_object('off', jsonb_build_array('poison'), 'use', 'floor', 'cure', jsonb_build_array('toad', 'frail', 'grudge'), 'name', '정화 향', 'desc', '그 층의 독기를 지우고, 내 「두꺼비」·「약해짐」·「앙심」을 푼다(두꺼비여도 쓸 수 있음).'), 'haze', jsonb_build_object('name', '요기 흐리기', 'use', 'once', 'pct', 60, 'desc', '싸우는 요괴의 요기를 흐려 체력·공격을 크게 깎고 품은 수법을 흩는다(우두머리 빼고).'), 'ebb', jsonb_build_object('name', '요기 줄이기', 'use', 'once', 'desc', '다음 층으로 올라오는 요기를 잦아들게 해 파수꾼 하나와 수법 하나를 줄인다.')), 'pool_add', jsonb_build_object('silver', jsonb_build_array('ebb'), 'gold', jsonb_build_array('haze')), 'tool_from', jsonb_build_object('haze', 21, 'ebb', 21, 'cake', 1, 'spring', 1, 'bell', 1, 'water', 1, 'thread', 1, 'stake', 1, 'rope', 1, 'mirror', 1, 'incense', 1, 'might', 1, 'steel', 1, 'clearw', 1, 'lamp', 21, 'fan', 21, 'channel', 21, 'echo', 31, 'breath', 51, 'feather', 51, 'morph', 51, 'double', 51), 'fx_from', jsonb_build_object('weakn', 1, 'thin', 1, 'dry', 1, 'swift', 1, 'brim', 1, 'murk', 21, 'mire', 21, 'seal', 51, 'mute', 51, 'gloom', 101, 'nopush', 101))) y) yq, (select jsonb_build_object(
    'region', 'bu_town', 'mon_regions', jsonb_build_array('bu_bend', 'bu_lab', 'bu_ledge'),
    'lv', 55, 'quest', 'hwq_15', 'party_max', 4, 'bottom', 200, 'stone', 10, 'slots', 8, 'carry', 2, 'gather_s', 60,
    'mlv', 55, 'guard', jsonb_build_object('elite', jsonb_build_array(0.55, 0.8), 'boss', jsonb_build_array(0.9, 0.9), 'gate', jsonb_build_array(0.6, 0.9), 'mimic', jsonb_build_array(0.7, 0.9), 'mimic_b', jsonb_build_array(0.4, 0.6), 'join', 0.7),
    'gk', jsonb_build_object(
      'elite', jsonb_build_object('name', '파수꾼', 'pool', jsonb_build_array('brace', 'name', 'still', 'wash'), 'n', 1, 'limit', 4),
      'boss', jsonb_build_object('name', '우두머리', 'pool', jsonb_build_array('brace', 'name', 'still', 'wash'), 'n', 2, 'limit', 6),
      'gate', jsonb_build_object('name', '문지기', 'pool', jsonb_build_array('brace', 'name'), 'n', 1, 'limit', 4),
      'mimic', jsonb_build_object('name', '흉내 상자', 'pool', jsonb_build_array('still', 'wash'), 'n', 1, 'limit', 4)),
    'gm', jsonb_build_object(
      'brace', jsonb_build_object('name', '물벼락', 'do', '한 사람 이상 「방어」', 'when', 'due', 'tell', '{who} 우물물을 한껏 머금는다. 다음 라운드에 쏟아 낸다.', 'due', '물벼락이 쏟아진다 — 누군가 방어로 받아 내야 한다.',
        'solve', '쏟아지는 라운드에 한 사람 이상 「방어」', 'miss', '모두 체력 −40', 'dmg', 40, 'ok', '물벼락을 방패 삼아 받아 냈다 — {who} 휘청인다.', 'fail', '아무도 받아 내지 못해 물벼락이 모두를 덮쳤다.'),
      'name', jsonb_build_object('name', '이름 빼앗기', 'do', '누구든 「이름 부르기」', 'when', 'by', 'tell', '{who} 물속에서 이름을 하나씩 건져 올린다.', 'due', '이름이 물에 잠기기 직전이다 — 누군가 이름을 불러야 한다.',
        'solve', '알린 라운드나 다음 라운드에 누구든 「이름 부르기」', 'miss', '모두 체력 −25 · 한 사람 「두꺼비」', 'dmg', 25, 'ok', '이름을 또렷이 불러 되찾았다 — {whose} 껍질이 벗겨진다.', 'fail', '아무도 이름을 부르지 못해 이름 하나가 물에 잠겼다.'),
      'still', jsonb_build_object('name', '물거울 껍질', 'do', '아무도 치지 않기(방어·물품만)', 'when', 'due', 'tell', '{who} 물거울 같은 껍질을 두르기 시작한다.', 'due', '물거울 껍질이 둘렸다 — 이번 라운드에는 치지 말아야 한다.',
        'solve', '껍질이 둘린 라운드에 아무도 「공격」·「기술」을 하지 않기(방어·물품은 됨)', 'miss', '친 사람마다 체력 −30', 'dmg', 30, 'ok', '아무도 치지 않자 물거울 껍질이 저절로 깨졌다.', 'fail', '물거울 껍질이 친 손을 그대로 되비쳤다.'),
      'wash', jsonb_build_object('name', '검은 물', 'do', '맞은 사람이 「물품」 쓰기 · 누구든 정화 향·바람 부채', 'when', 'by', 'tell', '{who} 한 사람에게 검은 물을 끼얹었다.', 'due', '검은 물이 굳기 직전이다 — 씻어 내야 한다.',
        'solve', '검은 물을 맞은 사람이 알린 라운드나 다음 라운드에 「물품」을 쓰거나, 누구든 정화 향·바람 부채를 쓰기', 'miss', '검은 물을 맞은 사람이 쓰러짐', 'dmg', 999, 'ok', '검은 물을 씻어 냈다 — {who} 힘을 잃는다.', 'fail', '검은 물이 굳어 맞은 사람이 쓰러졌다.')),
    'gm_fog', '{who} 무언가를 꾸민다 — 낌새가 물안개에 가려 다음 라운드에야 보인다.',
    'gm_hold', '수법을 풀기 전에는 {who} 쓰러지지 않는다.', 'gm_wipe', 999,
    'curse_cap', jsonb_build_object('n', 3, 'scope', 'party', 'clear_floor', 1),
    'stance', true,
    'grow', jsonb_build_object('fail', 1, 'rest', 1, 'max', 3),
    'depth', jsonb_build_object('gim_from', 50, 'gim_w', 1,
      'gim_types', jsonb_build_array('charge', 'grapple', 'drain', 'heal', 'shield', 'mirror', 'evade', 'thorns', 'summon')),
    'rest', jsonb_build_object('every', 10, 'at', 5, 'hp', 50, 'sp', 50),
    'boss_max', 4,
    'count', jsonb_build_array(jsonb_build_array(1, 0), jsonb_build_array(20, 1), jsonb_build_array(100, 2)),
    'fight_pct', 50, 'offer', 3, 'week_n', 3, 'week_w', 3,
    'hard', jsonb_build_object('free_below', 50, 'from', 150, 'pct', 10),
    'aura', jsonb_build_object('max', 5, 'dealt', 2, 'taken', 2, 'burn', 3),
    'tokens', $J${"floor":1,"boss":3,"week":1}$J$::jsonb, 'shop', $J$[{"k":"top:well_jacket","kind":"outfit","name":"우물 탐사대 야전 상의","price":60,"set":"마른 우물 탐사대"},{"k":"bottom:well_jodhpur","kind":"outfit","name":"승마 바지와 긴 장화","price":50,"set":"마른 우물 탐사대"},{"k":"acc:well_helmet","kind":"outfit","name":"헤드램프 탐사모","price":40,"set":"마른 우물 탐사대"},{"k":"acc:well_goggles","kind":"outfit","name":"탐사 고글","price":30,"set":"마른 우물 탐사대"},{"k":"top:well_waterseller","kind":"outfit","name":"물장수 수놓은 조끼","price":60,"set":"오아시스 물장수"},{"k":"bottom:well_shalwar","kind":"outfit","name":"샬와르 바지와 붉은 신","price":50,"set":"오아시스 물장수"},{"k":"acc:well_fez","kind":"outfit","name":"술 달린 붉은 모자","price":30,"set":"오아시스 물장수"},{"k":"acc:well_dallah","kind":"outfit","name":"놋 물주전자","price":30,"set":"오아시스 물장수"},{"k":"top:well_dancer","kind":"outfit","name":"물길 무희 수놓은 윗옷","price":80,"set":"밤울림 춤꾼"},{"k":"bottom:well_dancer","kind":"outfit","name":"물길 무희 발목 바지","price":60,"set":"밤울림 춤꾼"},{"k":"acc:well_coinveil","kind":"outfit","name":"동전 머리 장식","price":40,"set":"밤울림 춤꾼"},{"k":"acc:well_faceveil","kind":"outfit","name":"입가리개 베일","price":40,"set":"밤울림 춤꾼"},{"k":"top:well_tile_top","kind":"outfit","name":"얽힘 무늬 윗옷","price":100,"set":"물길 타일 무늬"},{"k":"top:well_tile_cape","kind":"outfit","name":"얽힘 무늬 망토","price":120,"set":"물길 타일 무늬"},{"k":"bottom:well_tile","kind":"outfit","name":"얽힘 무늬 바지","price":80,"set":"물길 타일 무늬"},{"k":"top:well_diver","kind":"outfit","name":"잠수복 윗옷","price":100,"set":"깊은 물빛 잠수꾼"},{"k":"bottom:well_diver","kind":"outfit","name":"잠수복 바지와 납 장화","price":80,"set":"깊은 물빛 잠수꾼"},{"k":"acc:well_divehelm","kind":"outfit","name":"놋 잠수 투구","price":100,"set":"깊은 물빛 잠수꾼"},{"k":"acc:well_diveknife","kind":"outfit","name":"잠수 칼","price":40,"set":"깊은 물빛 잠수꾼"},{"k":"top:well_royal","kind":"outfit","name":"금실 장포","price":200,"set":"바닥 궁 임금의 옷","need":"bottom"},{"k":"bottom:well_royal","kind":"outfit","name":"비단 너른 바지","price":160,"set":"바닥 궁 임금의 옷","need":"bottom"},{"k":"acc:well_turban","kind":"outfit","name":"보석 터번","price":150,"set":"바닥 궁 임금의 옷","need":"bottom"},{"k":"acc:well_jambiya","kind":"outfit","name":"보석 단검","price":80,"set":"바닥 궁 임금의 옷","need":"bottom"},{"k":"acc:well_mask_water","kind":"outfit","name":"물귀 탈","price":60,"set":"우물 문지기 탈"},{"k":"acc:well_mask_mist","kind":"outfit","name":"안개 탈","price":80,"set":"우물 문지기 탈"},{"k":"acc:well_mask_mirror","kind":"outfit","name":"거울 탈","price":100,"set":"우물 문지기 탈"},{"k":"acc:well_mask_venom","kind":"outfit","name":"독기 탈","price":120,"set":"우물 문지기 탈"},{"k":"acc:well_mask_stone","kind":"outfit","name":"바위 탈","price":150,"set":"우물 문지기 탈"},{"k":"acc:well_mask_floor","kind":"outfit","name":"바닥 탈","price":200,"set":"우물 문지기 탈","need":"bottom"},{"k":"acc:well_goggles_ember","kind":"outfit","name":"주홍 고글","price":40,"set":"물길 장터 장신구"},{"k":"acc:well_goggles_sky","kind":"outfit","name":"하늘 고글","price":40,"set":"물길 장터 장신구"},{"k":"acc:well_goggles_peach","kind":"outfit","name":"복숭아 고글","price":40,"set":"물길 장터 장신구"},{"k":"acc:well_goggles_black","kind":"outfit","name":"검은 렌즈 고글","price":40,"set":"물길 장터 장신구"},{"k":"acc:well_goggles_rainbow","kind":"outfit","name":"물무지개 고글","price":60,"set":"물길 장터 장신구"},{"k":"acc:well_upgog_teal","kind":"outfit","name":"이마 고글 · 청록","price":50,"set":"물길 장터 장신구"},{"k":"acc:well_upgog_ember","kind":"outfit","name":"이마 고글 · 주홍","price":50,"set":"물길 장터 장신구"},{"k":"acc:well_upgog_black","kind":"outfit","name":"이마 고글 · 검은 렌즈","price":50,"set":"물길 장터 장신구"},{"k":"acc:well_monocle","kind":"outfit","name":"외알 안경 · 오른눈","price":60,"set":"물길 장터 장신구"},{"k":"acc:well_monocle_l","kind":"outfit","name":"외알 안경 · 왼눈","price":60,"set":"물길 장터 장신구"},{"k":"acc:well_eyepatch","kind":"outfit","name":"외눈 안대 · 왼눈","price":40,"set":"물길 장터 장신구"},{"k":"acc:well_eyepatch_r","kind":"outfit","name":"외눈 안대 · 오른눈","price":40,"set":"물길 장터 장신구"},{"k":"acc:well_masque","kind":"outfit","name":"깃털 반가면","price":120,"set":"물길 장터 장신구"},{"k":"acc:well_side_hahoe","kind":"outfit","name":"옆으로 쓴 하회탈","price":80,"set":"물길 장터 장신구"},{"k":"acc:well_sprout","kind":"outfit","name":"정수리 새싹","price":30,"set":"물길 장터 장신구"},{"k":"hf_y_well_relic","kind":"item","name":"우물 유물 진열장","price":100,"set":"마당 가구"},{"k":"hf_y_my_well","kind":"item","name":"내 마당 우물","price":60,"set":"마당 가구"}]$J$::jsonb, 'dye', $J${"price":25,"colors":[{"k":"water","name":"물빛","c":"#3a8ab8"},{"k":"moss","name":"이끼","c":"#5e7e3c"},{"k":"ink","name":"바닥 먹","c":"#34303c"},{"k":"lamp","name":"등불 금","c":"#d0a040"}],"pieces":["top:well_jacket","bottom:well_jodhpur","acc:well_helmet","acc:well_goggles","top:well_waterseller","bottom:well_shalwar","acc:well_fez","acc:well_dallah","top:well_dancer","bottom:well_dancer","acc:well_coinveil","acc:well_faceveil","top:well_tile_top","top:well_tile_cape","bottom:well_tile","top:well_diver","bottom:well_diver","acc:well_divehelm","acc:well_diveknife","top:well_royal","bottom:well_royal","acc:well_turban","acc:well_jambiya","acc:well_mask_water","acc:well_mask_mist","acc:well_mask_mirror","acc:well_mask_venom","acc:well_mask_stone","acc:well_mask_floor"]}$J$::jsonb, 'first', $J$[{"kind":"frame","id":"fr_well","name":"두레박줄","deep":50},{"kind":"seal","id":"sl_well","name":"낙관 「井」","deep":200},{"kind":"name_style","id":"ns:1053","name":"우물 바닥빛","deep":150},{"kind":"skin","id":"wl_kingfisher","pet":"baby_crow","name":"두레박 물총새","laps":1},{"kind":"skin","id":"wl_olm","pet":"baby_croc","name":"우물 바닥 흰 영원","laps":3},{"kind":"skin","id":"wl_meerkat","pet":"little_ferret","name":"물길 지킴이 미어캣","laps":5},{"kind":"skin","id":"wl_damselfly","pet":"dragonfly","name":"깊은 물빛 실잠자리","laps":10}]$J$::jsonb, 'yard', $J${"relic":"hf_y_well_relic","well":"hf_y_my_well","steps":[0,30,80,150,200]}$J$::jsonb,
    'num', jsonb_build_object('turn_s', 30, 'fast_s', 8, 'fog_fast_s', 6, 'stagnant', 25, 'poison', 5, 'blur', 35, 'shadow', 50, 'shadow_blur', 70,
      'blur_step', 10, 'shadow_every', 3, 'revive_burst', 35, 'revive_hp', 40, 'revive_max', 1, 'revive_dry_hp', 60, 'collapse_r', 6, 'collapse_rv', 3, 'suffocate_s', 180, 'suffocate', 8, 'lock_s', 90, 'dry_cost', 5) || jsonb_build_object('collapse_every', 4, 'collapse_dmg', 50, 'breath_every', 3, 'breath_dmg', 25, 'room_trap', 5, 'mine_dmg', 30, 'boom', 15, 'boom_dmg', 40, 'mimic_gold', 30, 'mon_hp', 100, 'mon_atk', 100, 'fx_lo', 0, 'fx_hi', 1, 'fx_good', 20, 'spring', 12, 'spring_n', 5, 'brim', 25, 'calm', 15, 'murk', 15, 'lure_hp', 50, 'lure_atk', 20) || jsonb_build_object(
      'small', 50, 'toad_rounds', 3, 'gates', 3, 'rise_max', 3, 'listen_cap', 85, 'names', 4, 'read_cap', 85, 'will_cap', 60, 'bridge_base', 40, 'bridge_agi', 1, 'bridge_cap', 95, 'bridge_pull', 30, 'bridge_stake', 30,
      'bridge_heavy', 30, 'bridge_tide', 20, 'bridge_dmg', 20, 'levers', 5, 'feels', 2, 'feel_cap', 85, 'steps', 3, 'steps_deep', 999,
      'trap_cells', 5, 'traps', 2, 'trap_s', 10, 'trap_dmg', 40, 'trap_taken', 10, 'trap_agile', 40, 'keys', 3, 'key_tries', 6, 'key_pct', 40, 'key_per', 1, 'key_dmg', 10, 'gate_atk', 20, 'mimic_guard', 'mimic',
      'mimic', 50, 'peek_pct', 30, 'peek_per', 1, 'bell', 10, 'cake', 35, 'morph', 30, 'feather', 30),
    'boss', jsonb_build_array(jsonb_build_array('fog', 'poison'), jsonb_build_array('tide', 'revive'), jsonb_build_array('stagnant', 'fast', 'blur')),
    'mechs', jsonb_build_object(
      'fog', jsonb_build_object('name', '짙은 안개', 'kind', 'fight', 'hint', '물안개가 짙게 서려 앞이 흐리다.', 'desc', '요괴의 수법 예고가 보이지 않고, 다음 층 낌새도 흐려진다.', 'solve', '등불 가루 · 메아리 돌 · 깨우는 종'),
      'stagnant', jsonb_build_object('name', '고인 물', 'kind', 'fight', 'hint', '발목까지 찬 물이 무겁게 고여 있다.', 'desc', '맞을 때 받는 피해 +25%. 방어로 버티거나 방패 직업이면 늘지 않는다.', 'solve', '마른 숨 · 방어 · 방패 직업'),
      'poison', jsonb_build_object('name', '독기', 'kind', 'fight', 'hint', '매캐한 독기가 바닥에서 피어오른다.', 'desc', '씻지 않으면 내 차례가 끝날 때마다 독이 쌓여 체력 −5·−10·−15…로 커진다. 물품을 한 번 쓰면 그 층 동안 씻긴다. 치유 직업(의무관·진법가)이 현장 기술을 쓰면 모두의 독기가 씻긴다.', 'solve', '정화 향 · 바람 부채 · 물품 쓰기 · 치유 직업 기술'),
      'fast', jsonb_build_object('name', '빠른 물살', 'kind', 'fight', 'hint', '물살이 거세게 휘돈다.', 'desc', '내 차례가 30초에서 8초로 줄어든다. 고르지 못하면 방어로 넘어간다.', 'solve', '물길 돌리기 · 빠른 손'),
      'revive', jsonb_build_object('name', '되살아나는 요괴', 'kind', 'fight', 'hint', '쓰러진 것들이 다시 꿈틀거린다.', 'desc', '마지막 라운드에 체력의 35% 넘게 몰아쳐 끝내지 않으면 쓰러뜨리면 한 번 되살아난다(체력 40%). 묶는 줄로 묶거나 요괴 모습(몸 바꾸기)으로 끝내면 다시 일어나지 못한다.', 'solve', '몸 바꾸기 · 묶는 줄'),
      'reverse', jsonb_build_object('name', '거꾸로 선 물', 'kind', 'fight', 'hint', '물방울이 바닥에서 천장으로 떨어진다.', 'desc', '체력을 채우면 그만큼 도리어 깎인다. 치유 직업(의무관·진법가)이 함께 싸우면 물이 바로 서서 채운 만큼 그대로 든다.', 'solve', '회복 멈추기 · 기운 태우기 · 치유 직업'),
      'drought', jsonb_build_object('name', '메마름', 'kind', 'fight', 'hint', '입안이 바싹 마른다.', 'desc', '싸우는 동안 영력·기력이 차지 않는다.', 'solve', '우물 떡 · 방어로 아끼기'),
      'blur', jsonb_build_object('name', '흐린 이름', 'kind', 'fight', 'hint', '서로 부르는 이름이 물에 번진다.', 'desc', '고른 행동이 35%로 헛돌아 방어가 되고, 라운드마다 헛돌 몫이 10%씩 커진다. 누구든 「이름 부르기」를 하면 그 층 동안 풀린다.', 'solve', '이름 부르기 · 메아리 돌'),
      'shadow', jsonb_build_object('name', '물그림자', 'kind', 'fight', 'hint', '요괴 곁에 똑같은 그림자가 일렁인다.', 'desc', '누구든 「이름 부르기」를 하기 전까지 공격의 절반이 그림자를 쳐 피해가 들지 않고, 셋째 라운드마다 그림자도 한 사람에게 파수꾼만큼 세게 덤빈다. 방패 직업(호위 무사·혈기사)이 함께 싸우면 그림자가 방패에게 덤빈다.', 'solve', '이름 부르기 · 비춰 보는 거울 · 방패 직업 방어'),
      'tide', jsonb_build_object('name', '밀물', 'kind', 'fight', 'hint', '발밑으로 물이 밀려든다.', 'desc', '라운드마다 한 사람(혼자면 한 라운드 걸러)이 밀려 그 차례에는 공격·기술·물품을 하지 못하고 방어가 된다.', 'solve', '쇠말뚝 · 방어를 골라 두기'),
      'collapse', jsonb_build_object('name', '무너지는 바닥', 'kind', 'fight', 'hint', '바닥에 금이 쩍쩍 간다.', 'desc', '넷째 라운드마다 바닥이 꺼진다. 그 라운드에 「방어」를 고른 사람만 버티고, 나머지는 체력 −50.', 'solve', '꺼지는 라운드에 방어'),
      'suffocate', jsonb_build_object('name', '숨 막힘', 'kind', 'fight', 'hint', '숨 쉴 바람이 점점 줄어든다.', 'desc', '셋째 라운드마다 숨이 막힌다. 그 라운드에 「방어」나 「물품」을 고른 사람은 숨을 고르고, 나머지는 체력 −25.', 'solve', '막히는 라운드에 방어·물품 · 바람 부채'),
      'echo', jsonb_build_object('name', '메아리 방', 'kind', 'fight', 'hint', '소리가 몇 겹으로 되울린다.', 'desc', '한 라운드에 누가 이미 고른 행동(방어·이름 부르기·물러서기·숨 참기·맞받아치기 빼고)을 또 고르면 헛것이 된다.', 'solve', '서로 다른 행동 나눠 고르기'),
      'trap', jsonb_build_object('name', '숨은 덫', 'kind', 'room', 'hint', '바닥 돌 몇 개가 미세하게 들떠 있다.', 'desc', '칸 가운데 몇이 덫. 정해진 초 안에 사람마다 한 칸을 고른다. 덫을 밟으면 체력이 깎이고 다음 층 싸움 동안 받는 피해 +10%. 깊을수록 칸·덫이 늘고 고를 시간이 줄고 더 아프다.', 'solve', '길 찾는 실 · 높은 기민(낌새 한 줄) · 여는 물', 'fail', '체력 깎임 · 다음 층 싸움 받는 피해 +10%'),
      'lock', jsonb_build_object('name', '잠긴 문', 'kind', 'room', 'hint', '앞길을 돌문이 막고 있다.', 'desc', '열쇠 조각 셋을 찾아 열거나, 문지기와 싸워 부순다. 헛짚을 때마다 체력 −10, 부수면 깨어난 문지기의 공격 +20%(문지기는 수법을 풀어야 쓰러진다).', 'solve', '여는 물 · 열쇠 찾기(감각) · 부수기'),
      'mimic', jsonb_build_object('name', '흉내 상자', 'kind', 'room', 'hint', '덩그러니 놓인 상자가 숨을 쉬는 것 같다.', 'desc', '열면 도구가 나오거나 상자가 덤빈다(흉내 상자는 수법을 풀어야 쓰러진다). 그냥 지나가도 된다.', 'solve', '비춰 보는 거울 · 살피기(감각)'),
      'fork', jsonb_build_object('name', '갈림길', 'kind', 'stairs', 'hint', '계단 아래 길이 둘로 갈라진다.', 'desc', '어려운 길(수법 하나 더)을 넘기면 우물 기운 한 겹과 상자 한 번을 더 얻는다.', 'solve', '길 고르기'),
      'slide', jsonb_build_object('name', '우물 바닥 물결', 'kind', 'stairs', 'hint', '바닥 아래로 물결이 일렁인다.', 'desc', '상자를 버리고 물결을 타면 한 층을 건너뛴다.', 'solve', '고르기'),
      'sluice', jsonb_build_object('name', '차오르는 물', 'kind', 'room', 'hint', '벽에 수문 여럿이 나란히 박혀 있고 발밑으로 물이 스며든다.', 'desc', '수문 여럿(얕은 층 셋, 깊을수록 늘어남)을 정해진 차례대로 당겨야 물이 빠진다. 틀릴 때마다 물이 한 단 차오르고, 세 단이 차면 떠밀려 넘어가며 모두 무거워지고 다음 층에 수법 하나가 더 걸린다.', 'solve', '귀 기울이기(감각) · 메아리 돌 · 여는 물 · 헤엄쳐 지나가기(모두 우물 기운 한 겹)', 'fail', '모두 「무거워짐」 · 다음 층 수법 하나 더'),
      'tablet', jsonb_build_object('name', '이름 새긴 돌판', 'kind', 'room', 'hint', '이끼 낀 돌판에 이름 몇이 새겨져 있다.', 'desc', '돌판의 이름 가운데 이 우물에 빠진 이의 이름 하나를 불러야 문이 열린다. 틀린 이름을 부른 사람은 두꺼비가 된다(의지로 버틸 수 있음).', 'solve', '살펴 읽기(감각, 사람마다 한 번 · 가짜 하나 지움) · 메아리 돌 · 의지 · 그냥 지나가기(다음 층 수법 하나 더)', 'fail', '부른 사람 「두꺼비」'),
      'plates', jsonb_build_object('name', '무게 발판', 'kind', 'room', 'hint', '바닥 발판 둘에 숫자가 새겨져 있다.', 'desc', '발판 둘에 새긴 무게만큼 사람이 서거나 도구를 올려놓고 누르면 문이 열린다. 사람 한 명·도구 하나가 무게 하나(무거워진 사람과 쇠말뚝은 둘). 무게가 틀린 채 누르면 서 있던 사람이 작아진다.', 'solve', '나눠 서기 · 도구 올려놓기(사라짐) · 쇠말뚝(무게 둘, 남음) · 문 부수기(문지기 싸움)', 'fail', '서 있던 사람 「작아짐」'),
      'bridge', jsonb_build_object('name', '흐르는 다리', 'kind', 'room', 'hint', '거센 물살 위로 미끄러운 디딤돌이 이어진다.', 'desc', '사람마다 한 번 디딤돌을 건넌다. 미끄러지면 떠내려가 체력 −20에 손의 도구 하나를 잃는다. 먼저 건넌 사람이 끌어 주면 뒷사람이 덜 미끄러진다.', 'solve', '기민 · 끌어 주기(먼저 건넌 동료) · 쇠말뚝 · 길 찾는 실(모두 무사) · 묶는 줄(떨어져도 도구를 안 잃음)', 'fail', '체력 −20 · 도구 한 칸 잃음'),
      'dark', jsonb_build_object('name', '어둠 속 손잡이', 'kind', 'room', 'hint', '캄캄한 벽에서 손잡이 몇 개가 손끝에 걸린다.', 'desc', '손잡이 다섯 가운데 하나가 문을 열고 둘은 덫이다. 덫 손잡이를 당긴 사람은 손이 묶이거나 눈이 먼다.', 'solve', '더듬기(감각, 사람마다 두 번 · 덫인지 아닌지) · 등불 가루(모두 비춤) · 나눠 당기기 · 문 밀어젖히기(문지기 싸움)', 'fail', '당긴 사람 「손이 묶임」 또는 「눈멂」'),
      'mirror', jsonb_build_object('name', '되비치는 물거울', 'kind', 'room', 'hint', '바닥의 물이 거울처럼 고요하고, 그 속에서 누군가 걸음을 옮긴다.', 'desc', '물거울 속 그림자의 걸음을 좌우만 뒤바꿔 그대로 디뎌야 한다(둘 이상이면 한 사람이 잇달아 디딜 수 없음). 틀리면 물그림자가 걸어 나와 싸움이 된다.', 'solve', '좌우 바꿔 디디기(차례 맞추기) · 비춰 보는 거울(바른 걸음이 보임) · 돌아가기(길 잃음)', 'fail', '물그림자와 싸움 · 돌아가면 「길 잃음」')),
    'tools', jsonb_build_object(
      'might', jsonb_build_object('name', '힘 돋우는 물', 'use', 'once', 'floors', 3, 'pct', 40, 'desc', '이 층과 다음 두 층 동안 내가 주는 피해 +40%.'),
      'steel', jsonb_build_object('name', '단단한 물', 'use', 'once', 'floors', 3, 'pct', 40, 'desc', '이 층과 다음 두 층 동안 내가 받는 피해 −40%.'),
      'lamp', jsonb_build_object('name', '등불 가루', 'use', 'floor', 'off', jsonb_build_array('fog'), 'cure', jsonb_build_array('blind'), 'desc', '그 층의 짙은 안개를 걷고, 어둠 속 손잡이를 모두 비추고, 내 「눈멂」을 푼다.'),
      'thread', jsonb_build_object('name', '길 찾는 실', 'use', 'floor', 'desc', '숨은 덫 칸을 모두에게 비추고, 흐르는 다리에서는 모두를 무사히 건네준다.'),
      'incense', jsonb_build_object('name', '정화 향', 'use', 'floor', 'off', jsonb_build_array('poison'), 'cure', jsonb_build_array('toad', 'frail'), 'desc', '그 층의 독기를 지우고, 내 「두꺼비」·「약해짐」을 푼다(두꺼비여도 쓸 수 있음).'),
      'bell', jsonb_build_object('name', '깨우는 종', 'use', 'once', 'desc', '파수꾼을 흔들어 체력 −10%, 그 층 동안 수법 예고가 안개에 가리지 않는다.'),
      'water', jsonb_build_object('name', '여는 물', 'use', 'once', 'desc', '싸움이 없는 방(덫·잠긴 문·상자·수문·돌판·발판·다리·손잡이·물거울)에서 쓰면 그 방을 바로 넘긴다(우두머리 층 빼고).'),
      'morph', jsonb_build_object('name', '몸 바꾸기', 'use', 'once', 'desc', '그 층 동안 요괴 모습 — 주는 피해 +30%, 물품을 못 쓴다.'),
      'feather', jsonb_build_object('name', '되살림 깃', 'use', 'once', 'desc', '지니고 쓰면 우물 안에서 다음에 쓰러지는 순간 체력 30으로 다시 일어난다.'),
      'channel', jsonb_build_object('name', '물길 돌리기', 'use', 'floor', 'off', jsonb_build_array('fast'), 'desc', '그 층의 빠른 물살을 돌려 차례를 30초로 되돌린다.'),
      'mirror', jsonb_build_object('name', '비춰 보는 거울', 'use', 'floor', 'off', jsonb_build_array('shadow'), 'desc', '물그림자를 걷고, 그 층 상자의 속을 모두 비추고, 되비치는 물거울의 바른 걸음을 보여 준다.'),
      'rope', jsonb_build_object('name', '묶는 줄', 'use', 'once', 'off', jsonb_build_array('revive'), 'desc', '싸움에서는 이번 라운드 파수꾼의 반격을 묶고 되살아나지 못하게 한다. 흐르는 다리에서는 서로 묶어 떨어져도 도구를 잃지 않는다.'),
      'breath', jsonb_build_object('name', '마른 숨', 'use', 'floor', 'me', true, 'desc', '그 층 동안 나는 고인 물에 피해가 늘지 않는다.'),
      'echo', jsonb_build_object('name', '메아리 돌', 'use', 'floor', 'off', jsonb_build_array('blur'), 'desc', '숨은 수법 이름을 드러내고 흐린 이름을 걷는다. 수문의 차례와 돌판의 바른 이름도 되울려 준다.'),
      'fan', jsonb_build_object('name', '바람 부채', 'use', 'floor', 'off', jsonb_build_array('poison', 'suffocate'), 'cure', jsonb_build_array('heavy'), 'desc', '독기와 막힌 숨을 바람으로 날리고, 내 「무거워짐」을 털어 낸다.'),
      'stake', jsonb_build_object('name', '쇠말뚝', 'use', 'floor', 'me', true, 'desc', '그 층 동안 나는 밀물에 밀리지 않고 흐르는 다리에서 덜 미끄러진다. 무게 발판에 박으면 무게 둘이 된다(사라지지 않음).'),
      'cake', jsonb_build_object('name', '우물 떡', 'use', 'once', 'cure', jsonb_build_array('small'), 'desc', '체력·영력(기력) +35. 메마름에도 든다. 내 「작아짐」을 푼다.'),
      'double', jsonb_build_object('name', '겹쳐 쓰기 부적', 'use', 'once', 'desc', '다음에 쓰는 도구가 사라지지 않고 한 번 더 남는다.'),
      'spring', jsonb_build_object('name', '우물 샘물', 'use', 'once', 'desc', '싸움에서 마시면 다섯 차례 동안 내 차례가 끝날 때마다 체력 +12(마른 샘 층에서는 절반, 거꾸로 선 물에서는 도리어 깎임).'),
      'clearw', jsonb_build_object('name', '맑게 하는 물', 'use', 'once', 'desc', '그 층에 붙은 층 효과를 모두 지운다(이로운 것도 함께).')),
    'tangles', jsonb_build_array(
      jsonb_build_object('k', 'fog_fast', 'a', 'fog', 'b', 'fast', 'name', '예고 없는 급류', 'desc', '예고가 안 보이는 채로 차례가 6초.', 'hard', false),
      jsonb_build_object('k', 'poison_reverse', 'a', 'poison', 'b', 'reverse', 'name', '거꾸로 스민 독', 'desc', '물품으로 독기가 씻기지 않는다. 방어로 버티면 독기 피해가 절반.', 'hard', false),
      jsonb_build_object('k', 'fog_mimic', 'a', 'fog', 'b', 'mimic', 'name', '안개 속 상자', 'desc', '살피기로는 상자를 알아볼 수 없다. 거울이 없으면 반반.', 'hard', true),
      jsonb_build_object('k', 'echo_fast', 'a', 'echo', 'b', 'fast', 'name', '겹메아리 급류', 'desc', '8초 안에 넷이 서로 다른 행동 — 방어도 겹치면 헛것.', 'hard', true),
      jsonb_build_object('k', 'tide_trap', 'a', 'tide', 'b', 'trap', 'name', '밀려드는 덫', 'desc', '칸을 고른 뒤 한 사람이 옆 칸으로 밀린다. 밀린 칸이 덫일 수 있다.', 'hard', true),
      jsonb_build_object('k', 'revive_drought', 'a', 'revive', 'b', 'drought', 'name', '마른 되살이', 'desc', '되살아난 요괴가 체력 60%로 일어난다.', 'hard', false),
      jsonb_build_object('k', 'stagnant_tide', 'a', 'stagnant', 'b', 'tide', 'name', '물먹은 밀물', 'desc', '밀린 사람은 방어해도 고인 물 피해가 는다.', 'hard', false),
      jsonb_build_object('k', 'shadow_blur', 'a', 'shadow', 'b', 'blur', 'name', '흐린 그림자', 'desc', '공격이 그림자를 칠 확률이 70%.', 'hard', true),
      jsonb_build_object('k', 'collapse_revive', 'a', 'collapse', 'b', 'revive', 'name', '무너지는 되살이', 'desc', '파수꾼이 되살아난 뒤에는 셋째 라운드마다 바닥이 꺼진다.', 'hard', false),
      jsonb_build_object('k', 'suffocate_lock', 'a', 'suffocate', 'b', 'lock', 'name', '숨 막힌 문', 'desc', '90초 안에 문을 열지 못하면 문지기와 싸운다.', 'hard', false),
      jsonb_build_object('k', 'poison_suffocate', 'a', 'poison', 'b', 'suffocate', 'name', '짙어지는 독', 'desc', '숨이 막히는 라운드에는 독기 피해가 두 배.', 'hard', false),
      jsonb_build_object('k', 'drought_fast', 'a', 'drought', 'b', 'fast', 'name', '마른 급류', 'desc', '차례를 놓쳐 방어로 넘어가면 영력·기력 −5.', 'hard', false),
      jsonb_build_object('k', 'fog_dark', 'a', 'fog', 'b', 'dark', 'name', '안개 낀 어둠', 'desc', '안개가 걷히지 않으면 손잡이를 더듬어 알 수 없다.', 'hard', true),
      jsonb_build_object('k', 'tide_bridge', 'a', 'tide', 'b', 'bridge', 'name', '밀물 다리', 'desc', '디딤돌을 건널 때 더 미끄럽다.', 'hard', false),
      jsonb_build_object('k', 'echo_sluice', 'a', 'echo', 'b', 'sluice', 'name', '되울리는 수문', 'desc', '귀를 기울이면 절반은 메아리에 섞인 틀린 수문이 들린다.', 'hard', true),
      jsonb_build_object('k', 'shadow_mirror', 'a', 'shadow', 'b', 'mirror', 'name', '그림자 거울', 'desc', '물그림자가 섞여 걸음이 하나 더 길다.', 'hard', true)),
    'shield_jobs', jsonb_build_array('artificer', 'bloodknight'),
    'rooms', jsonb_build_array('sluice', 'tablet', 'plates', 'bridge', 'dark', 'mirror'),
    'tablet_names', jsonb_build_array('두레', '물순', '돌쇠', '바우', '샘이', '우렁', '고무', '방울'),
    'curses', jsonb_build_object(
      'toad', jsonb_build_object('name', '두꺼비', 'floors', 3, 'mate', true, 'desc', '공격·기술·물품과 정화 향 밖의 도구를 못 쓰고(차례는 방어로 넘어감) 방 사물도 누르지 못한다. 싸움에서는 셋째 라운드가 지나면 풀린다.', 'cure', '동료가 풀어 주기 · 정화 향 · 싸움 셋째 라운드 지남 · 쉬는 방 · 3층 지남'),
      'frail', jsonb_build_object('name', '약해짐', 'floors', 2, 'mate', true, 'desc', '주는 피해 −30%, 받는 피해 +30%.', 'cure', '정화 향 · 동료가 풀어 주기 · 쉬는 방 · 2층 지남'),
      'small', jsonb_build_object('name', '작아짐', 'floors', 2, 'mate', false, 'desc', '주는 피해가 절반.', 'cure', '우물 떡 · 쉬는 방 · 2층 지남'),
      'blind', jsonb_build_object('name', '눈멂', 'floors', 2, 'mate', true, 'desc', '수법·예고·방의 낌새가 보이지 않고, 귀 기울이기·살펴 읽기·더듬기를 못 한다.', 'cure', '등불 가루 · 동료가 풀어 주기 · 쉬는 방 · 2층 지남'),
      'heavy', jsonb_build_object('name', '무거워짐', 'floors', 2, 'mate', false, 'desc', '방 사물을 당기거나 누르지 못하고, 발판에서는 무게 둘, 다리에서 잘 미끄러진다.', 'cure', '바람 부채 · 쉬는 방 · 2층 지남'),
      'grudge', jsonb_build_object('name', '앙심', 'floors', 4, 'mate', false, 'desc', '흉내 상자의 앙심 — 체력이 차오르는 모든 것(물품·우물 샘물·넘치는 샘)이 듣지 않는다.', 'cure', '쉬는 방 · 4층 지남'),
      'bound', jsonb_build_object('name', '손이 묶임', 'floors', 2, 'mate', true, 'desc', '물품·도구를 쓰지 못한다.', 'cure', '동료가 풀어 주기 · 쉬는 방 · 2층 지남')),
    'losses', jsonb_build_object('more', '다음 층에 수법 하나 더', 'lost', '길 잃음 · 같은 깊이를 한 번 더 지남', 'lose_tool', '손의 도구 한 칸 잃음', 'lose_aura', '우물 기운 한 겹 잃음'),
    'words', jsonb_build_array('조심해라', '서둘러라', '버텨라', '나눠 골라라', '아껴 둬라', '지나가라'),
    'mark_keep', 20,
    'relics', jsonb_build_array(
      jsonb_build_object('k', 'bell', 'name', '물 먹은 놋종'), jsonb_build_object('k', 'gauge', 'name', '마지막 물금 막대'),
      jsonb_build_object('k', 'bucket', 'name', '바닥 긁은 두레박'), jsonb_build_object('k', 'tile', 'name', '청록 타일 한 장'),
      jsonb_build_object('k', 'lamp', 'name', '꺼지지 않은 기름등'), jsonb_build_object('k', 'rope', 'name', '삭은 두레박 줄'),
      jsonb_build_object('k', 'coin', 'name', '이름 지워진 동전'), jsonb_build_object('k', 'seal', 'name', '수로꾼의 도장'),
      jsonb_build_object('k', 'shell', 'name', '마른 우렁이 껍데기'), jsonb_build_object('k', 'map', 'name', '물길 그린 가죽 지도'),
      jsonb_build_object('k', 'flute', 'name', '물소리 내는 피리'), jsonb_build_object('k', 'stone', 'name', '바닥의 둥근 돌')),
    'titles_at', jsonb_build_array(10, 30, 50, 100, 150, 200),
    'laps_at', jsonb_build_array(1, 3, 5, 10)) || jsonb_build_object('heal_jobs', jsonb_build_array('medic', 'formation'),
    'stack', 3, 'pool', jsonb_build_object('span', 8), 'rare_tools', jsonb_build_array('feather', 'double', 'morph', 'rope', 'water'),
    'floorfx', jsonb_build_object(
      'swift', jsonb_build_object('name', '빠른 물살', 'good', true, 'desc', '싸움에서 주는 피해 +20%.'),
      'brim', jsonb_build_object('name', '넘치는 샘', 'good', true, 'desc', '이 층을 넘기면 모두 체력 +25.'),
      'seal', jsonb_build_object('name', '봉한 물', 'good', false, 'desc', '이 층에서는 물품과 우물 도구를 쓸 수 없다(맑게 하는 물만 됨).'),
      'weakn', jsonb_build_object('name', '무른 손', 'good', false, 'desc', '싸움에서 주는 피해 −25%.'),
      'thin', jsonb_build_object('name', '얕은 숨', 'good', false, 'desc', '싸움에서 받는 피해 +30%.'),
      'dry', jsonb_build_object('name', '마른 샘', 'good', false, 'desc', '체력이 차오르는 모든 것(우물 샘물·물품·넘치는 샘)이 절반만 든다.'),
      'nopush', jsonb_build_object('name', '고인 물', 'good', false, 'desc', '깨우는 종이 파수꾼을 흔들지 못한다.'),
      'murk', jsonb_build_object('name', '흐린 눈', 'good', false, 'desc', '싸움에서 공격이 15% 빗나간다.'),
      'gloom', jsonb_build_object('name', '검은 안개', 'good', false, 'desc', '파수꾼의 공격 +25%, 체력 +20%.'),
      'mire', jsonb_build_object('name', '진창', 'good', false, 'desc', '방에서 귀 기울이기·살펴 읽기·더듬기·열쇠 찾기·다리 건너기가 15만큼 덜 된다.'),
      'mute', jsonb_build_object('name', '잠긴 목', 'good', false, 'desc', '싸움에서 기술을 쓸 수 없다.')),
    'traps', jsonb_build_array(
      jsonb_build_object('k', 'mine', 'name', '지뢰 덫', 'w', 3, 'from', 1, 'desc', '밟은 방의 모두가 체력을 크게 잃는다.'),
      jsonb_build_object('k', 'lure', 'name', '유인 덫', 'w', 3, 'from', 1, 'desc', '물그늘에서 요괴 무리가 몰려나와 그 자리에서 싸움이 벌어진다.'),
      jsonb_build_object('k', 'toad', 'name', '두꺼비 덫', 'w', 2, 'from', 101, 'desc', '밟은 사람이 「두꺼비」가 된다.'),
      jsonb_build_object('k', 'bound', 'name', '침묵 덫', 'w', 2, 'from', 41, 'desc', '밟은 사람의 「손이 묶인다」(도구·물품 못 씀).'),
      jsonb_build_object('k', 'frail', 'name', '약화 덫', 'w', 2, 'from', 61, 'desc', '밟은 사람이 「약해진다」(주는 피해 −30%, 받는 피해 +30%).'),
      jsonb_build_object('k', 'blind', 'name', '먹물 덫', 'w', 1, 'from', 81, 'desc', '밟은 사람의 「눈이 먼다」.'),
      jsonb_build_object('k', 'heavy', 'name', '납 덫', 'w', 1, 'from', 121, 'desc', '밟은 사람이 「무거워진다」.')),
    'pick', jsonb_build_object('dangers', jsonb_build_object(
        'easy', jsonb_build_object('name', '쉬움', 'hp', 80, 'atk', 80, 'gm', false, 'chest', -1),
        'warn', jsonb_build_object('name', '주의', 'hp', 100, 'atk', 100, 'gm', true, 'chest', 0),
        'deadly', jsonb_build_object('name', '매우 위험', 'hp', 135, 'atk', 130, 'gm', true, 'chest', 1)),
      'n', jsonb_build_array(jsonb_build_array(1, 2), jsonb_build_array(50, 3)),
      'w', jsonb_build_array(jsonb_build_array(1, 60, 30, 10), jsonb_build_array(50, 45, 40, 15), jsonb_build_array(100, 30, 45, 25), jsonb_build_array(150, 20, 45, 35))),
    'chest', jsonb_build_object('names', jsonb_build_object('bronze', '동 상자', 'silver', '은 상자', 'gold', '금 상자'),
      'place', jsonb_build_array(30, 45, 20, 5), 'mim', jsonb_build_object('bronze', jsonb_build_array(jsonb_build_array(1, 80, 10)), 'silver', jsonb_build_array(jsonb_build_array(41, 160, 15)), 'gold', jsonb_build_array(jsonb_build_array(121, 999, 20))),
      'w', jsonb_build_array(jsonb_build_array(1, 70, 25, 5), jsonb_build_array(50, 55, 30, 15), jsonb_build_array(100, 45, 33, 22), jsonb_build_array(150, 35, 35, 30)),
      'offer', jsonb_build_object('bronze', 2, 'silver', 3, 'gold', 3), 'aura', jsonb_build_object('gold', 1), 'tk', jsonb_build_object('bronze', 1, 'silver', 2, 'gold', 3),
      'pool', jsonb_build_object('bronze', jsonb_build_array('cake', 'spring'),
        'silver', jsonb_build_array('lamp', 'thread', 'incense', 'mirror', 'fan', 'stake', 'breath', 'echo', 'channel', 'bell', 'water', 'rope', 'spring'),
        'gold', jsonb_build_array('might', 'steel', 'clearw', 'morph', 'feather', 'double', 'might', 'steel', 'clearw'))),
    'room_depth', jsonb_build_array(
      jsonb_build_object('from', 50, 'name', '얕은 바닥 아래', 'num', jsonb_build_object('room_trap', 7, 'mine_dmg', 40, 'boom', 20, 'boom_dmg', 50, 'mimic_gold', 35, 'mon_hp', 115, 'mon_atk', 112, 'fx_lo', 1, 'fx_hi', 1, 'trap_cells', 6, 'traps', 3, 'trap_s', 9, 'trap_dmg', 50, 'key_pct', 35, 'key_dmg', 15, 'gates', 4, 'names', 5, 'read_cap', 75, 'levers', 6, 'feel_cap', 75, 'listen_cap', 75, 'bridge_base', 35, 'bridge_dmg', 25, 'steps', 4, 'mimic', 55)),
      jsonb_build_object('from', 100, 'name', '깊은 물길', 'num', jsonb_build_object('room_trap', 9, 'mine_dmg', 50, 'boom', 25, 'boom_dmg', 60, 'mimic_gold', 40, 'mon_hp', 130, 'mon_atk', 125, 'fx_lo', 1, 'fx_hi', 2, 'trap_cells', 7, 'traps', 3, 'trap_s', 8, 'trap_dmg', 60, 'keys', 4, 'key_pct', 30, 'key_dmg', 20, 'gates', 5, 'names', 6, 'read_cap', 65, 'levers', 7, 'feel_cap', 65, 'listen_cap', 65, 'bridge_base', 30, 'bridge_dmg', 30, 'steps', 5, 'mimic', 60)),
      jsonb_build_object('from', 150, 'name', '바닥 가까이', 'num', jsonb_build_object('room_trap', 11, 'mine_dmg', 60, 'boom', 30, 'boom_dmg', 70, 'mimic_gold', 45, 'mon_hp', 150, 'mon_atk', 140, 'fx_lo', 2, 'fx_hi', 3, 'trap_cells', 7, 'traps', 4, 'trap_s', 7, 'trap_dmg', 70, 'keys', 4, 'key_pct', 25, 'key_dmg', 25, 'gates', 6, 'names', 7, 'read_cap', 55, 'levers', 8, 'feel_cap', 55, 'listen_cap', 55, 'bridge_base', 25, 'bridge_dmg', 35, 'steps', 6, 'mimic', 65)))) x) q);
end $f$;

create or replace function public.world_well_num(p_ru jsonb, p_floor int)
 returns jsonb language sql immutable set search_path to 'pg_catalog', 'public' as $f$
  select (p_ru -> 'num') || coalesce((select d -> 'num' from jsonb_array_elements(p_ru -> 'room_depth') d where (d ->> 'from')::int <= coalesce(p_floor, 1) order by (d ->> 'from')::int desc limit 1), '{}'::jsonb)
$f$;
revoke all on function public.world_well_num(jsonb, int) from public, anon, authenticated;

create or replace function public.world_well_sigs(p_ru jsonb, p_name text, p_floor int, p_boss boolean)
 returns jsonb language plpgsql immutable set search_path to 'pg_catalog', 'public' as $f$
declare ro jsonb := p_ru -> 'roster'; k int; lst text[]; pas text; sev int;
begin
  if p_boss then
    select array_agg(case when p_floor >= (ro ->> 'deep')::int then coalesce(p_ru -> 'kits' -> 'deep_swap' ->> q, q)
        when (p_ru -> 'sig' -> q ->> 'from')::int > p_floor then coalesce(p_ru -> 'kits' -> 'shallow_swap' ->> q, q) else q end order by o) into lst
      from jsonb_array_elements_text(p_ru -> 'kits' -> 'list' -> (((greatest(p_floor, 10) / 10) - 1) % 10)) with ordinality z(q, o);
    if p_floor >= (ro ->> 'deep')::int and coalesce(p_ru -> 'kits' -> 'deep_add' ->> (((greatest(p_floor, 10) / 10) - 1) % 10), '') <> '' then
      lst := lst || (p_ru -> 'kits' -> 'deep_add' ->> (((greatest(p_floor, 10) / 10) - 1) % 10));
    end if;
  else
    select (c ->> 1)::int into k from jsonb_array_elements(ro -> 'sigs') c where (c ->> 0)::int <= p_floor order by (c ->> 0)::int desc limit 1;
    select array_agg(q order by o) into lst from (select q, row_number() over (order by md5(p_name || ':' || q)) o
      from jsonb_object_keys(p_ru -> 'sig') q where (p_ru -> 'sig' -> q ->> 'from')::int <= p_floor and not coalesce((p_ru -> 'sig' -> q ->> 'boss')::boolean, false)
        and (p_ru -> 'sig' -> q ->> 'from')::int > p_floor - (ro ->> 'recent')::int) z where o <= 1;
    lst := coalesce(lst, '{}'::text[]) || array(select q from (select q, row_number() over (order by md5(p_name || ':' || q)) o
      from jsonb_object_keys(p_ru -> 'sig') q where (p_ru -> 'sig' -> q ->> 'from')::int <= p_floor and not coalesce((p_ru -> 'sig' -> q ->> 'boss')::boolean, false)
        and not q = any(coalesce(lst, '{}'::text[]))) z where o <= k - coalesce(array_length(lst, 1), 0) order by o);
  end if;
  if p_boss then pas := case when p_floor >= (ro ->> 'deep')::int then 'doom' end;
  elsif ('x' || substr(md5(p_name || ':pas'), 1, 4))::bit(16)::int % 100 < (ro ->> 'pas_pct')::int or p_floor between (p_ru -> 'worst' ->> 'from')::int and (p_ru -> 'worst' ->> 'to')::int then
    select q into pas from jsonb_object_keys(p_ru -> 'pas') q where not coalesce((p_ru -> 'pas' -> q ->> 'boss')::boolean, false) and (p_ru -> 'pas' -> q ->> 'from')::int <= p_floor order by md5(p_name || ':' || q) limit 1;
  end if;
  select coalesce(max((p_ru -> 'sig' -> q ->> 'sev')::int), 1) into sev from unnest(lst) q;
  if pas in ('rage', 'preb', 'frog') then sev := sev + 1; end if;
  return jsonb_build_object('list', to_jsonb(coalesce(lst, '{}'::text[])), 'pas', pas, 'danger', case when sev <= 1 then 'easy' when sev = 2 then 'warn' else 'deadly' end);
end $f$;
revoke all on function public.world_well_sigs(jsonb, text, int, boolean) from public, anon, authenticated;

create or replace function public.world_well_room_dmg(p_dmg int, p_armor int)
 returns int language sql immutable as $f$
  select greatest(0, round(p_dmg * (1 - least(p_armor, 30) * 0.8 / 100.0)))::int
$f$;

create or replace function public.world_well_faint(p_run uuid, p_uid uuid, p_name text)
 returns void language plpgsql security definer set search_path = public, pg_temp as $f$
declare ru jsonb := public.world_well_rules(); fw jsonb; lv int; nm text;
begin
  select coalesce(well -> 'faint', '{}'::jsonb) into fw from public.world_bijang_members where run_id = p_run and owner_id = p_uid;
  lv := case when coalesce((fw ->> 'left')::int, 0) > 0 then 2 else 1 end;
  nm := ru -> 'faint' -> 'lv' -> (lv - 1) ->> 'name';
  update public.world_bijang_members set well = well || jsonb_build_object('cur', '{}'::jsonb, 'faint', jsonb_build_object('s', lv, 'left', (ru -> 'faint' ->> 'floors')::int))
   where run_id = p_run and owner_id = p_uid;
  perform public.world_bijang_say(p_run, jsonb_build_array(p_name || ' · 쓰러지며 걸려 있던 우물 상태가 씻겨 나갔지만 「' || nm || '」.'));
end $f$;
revoke all on function public.world_well_faint(uuid, uuid, text) from public, anon, authenticated;

alter table public.world_bijang_runs add column if not exists kind text not null default 'bijang';
alter table public.world_bijang_runs add column if not exists well jsonb not null default '{}'::jsonb;
alter table public.world_bijang_runs alter column map_id drop not null;
alter table public.world_bijang_members add column if not exists well jsonb not null default '{}'::jsonb;
create index if not exists world_bijang_runs_well_live on public.world_bijang_runs(party_id) where kind = 'well' and status <> 'end';

create table if not exists public.world_well_state (
  owner_id uuid primary key,
  lap jsonb not null default '{}'::jsonb,
  box jsonb not null default '[]'::jsonb,
  laps int not null default 0,
  deep int not null default 0,
  best jsonb not null default '{}'::jsonb,
  dash int not null default 0,
  relics jsonb not null default '[]'::jsonb,
  tokens int not null default 0,
  aura_next int not null default 0,
  marks jsonb not null default '[]'::jsonb,
  got jsonb not null default '{}'::jsonb,
  bought jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now());
alter table public.world_well_state add column if not exists got jsonb not null default '{}'::jsonb;
alter table public.world_well_state add column if not exists bought jsonb not null default '[]'::jsonb;
alter table public.world_well_state add column if not exists blade int not null default 0;
alter table public.world_well_state add column if not exists armor int not null default 0;
create table if not exists public.world_well_records (
  week date not null, owner_id uuid not null, size smallint not null, floor int not null, at timestamptz not null default now(),
  primary key (week, owner_id, size));
create index if not exists idx_world_well_records_week on public.world_well_records(week, size, floor desc);
create table if not exists public.world_well_marks (
  id bigserial primary key, floor int not null, owner_id uuid not null, name text not null, words text not null,
  at timestamptz not null default now(), vote_day date, votes int not null default 0, voters uuid[] not null default '{}');
create index if not exists idx_world_well_marks_floor on public.world_well_marks(floor, at desc);
create index if not exists idx_world_well_marks_owner on public.world_well_marks(owner_id);
do $d$ declare t text; x text; begin
  foreach t in array array['world_well_state', 'world_well_records', 'world_well_marks'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    for x in select rolname from pg_roles where rolname like 'fn\_owner%' loop
      execute format('grant select, insert, update, delete on public.%I to %I', t, x);
    end loop;
  end loop;
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' loop
    execute format('grant usage on sequence public.world_well_marks_id_seq to %I', x);
  end loop;
end $d$;

create or replace function public.world_well_on(p_w jsonb)
 returns text[] language sql immutable as $f$
  select coalesce(array(select x from jsonb_array_elements_text(coalesce(p_w -> 'mechs', '[]'::jsonb) || coalesce(p_w -> 'fx', '[]'::jsonb)) x
    where not coalesce(p_w -> 'off', '[]'::jsonb) ? x), '{}'::text[])
$f$;

create or replace function public.world_well_fx_roll(p_ru jsonb, p_floor int)
 returns jsonb language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare num jsonb := public.world_well_num(p_ru, p_floor); k int; out text[] := '{}'; x text; good boolean;
begin
  if p_floor % (p_ru -> 'rest' ->> 'every')::int = (p_ru -> 'rest' ->> 'at')::int then return '[]'::jsonb; end if;
  k := (num ->> 'fx_lo')::int + floor(random() * ((num ->> 'fx_hi')::int - (num ->> 'fx_lo')::int + 1))::int;
  if p_floor between (p_ru -> 'worst' ->> 'from')::int and (p_ru -> 'worst' ->> 'to')::int then
    select q into x from jsonb_object_keys(p_ru -> 'floorfx') q where not (p_ru -> 'floorfx' -> q ->> 'good')::boolean and coalesce((p_ru -> 'fx_from' ->> q)::int, 1) <= p_floor order by random() limit 1;
    if x is not null then out := out || x; end if;
  end if;
  for i in 1 .. k loop
    good := random() * 100 < (num ->> 'fx_good')::numeric;
    select q into x from jsonb_object_keys(p_ru -> 'floorfx') q where (p_ru -> 'floorfx' -> q ->> 'good')::boolean = good and not q = any(out) and coalesce((p_ru -> 'fx_from' ->> q)::int, 1) <= p_floor order by random() limit 1;
    if x is not null then out := out || x; end if;
  end loop;
  return to_jsonb(out);
end $f$;
revoke all on function public.world_well_fx_roll(jsonb, int) from public, anon, authenticated;

drop function if exists public.world_well_chest_offer(jsonb, text);
create or replace function public.world_well_chest_offer(p_ru jsonb, p_tier text, p_floor int)
 returns jsonb language sql volatile set search_path to 'pg_catalog', 'public' as $f$
  select coalesce(jsonb_agg(q), '[]'::jsonb) from (select q from (select distinct q from jsonb_array_elements_text(p_ru -> 'chest' -> 'pool' -> p_tier) q
     where coalesce((p_ru -> 'tool_from' ->> q)::int, 1) <= p_floor) c order by random() limit (p_ru -> 'chest' -> 'offer' ->> p_tier)::int) b
$f$;
revoke all on function public.world_well_chest_offer(jsonb, text, int) from public, anon, authenticated;

create or replace function public.world_well_box(p_ru jsonb, p_floor int, p_bump int, p_mim boolean)
 returns jsonb language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare t jsonb; r numeric; i int; x text; mb jsonb;
begin
  select c into t from jsonb_array_elements(p_ru -> 'chest' -> 'w') c where (c ->> 0)::int <= p_floor order by (c ->> 0)::int desc limit 1;
  r := random() * ((t ->> 1)::numeric + (t ->> 2)::numeric + (t ->> 3)::numeric);
  i := case when r < (t ->> 1)::numeric then 1 when r < (t ->> 1)::numeric + (t ->> 2)::numeric then 2 else 3 end + p_bump;
  x := (array['bronze', 'silver', 'gold'])[greatest(1, least(3, i))];
  mb := p_ru -> 'chest' -> 'mim' -> x;
  return jsonb_build_object('t', x, 'open', false, 'lit', false, 'seen', '{}'::jsonb,
    'm', p_mim and coalesce((select random() * 100 < (b ->> 2)::numeric from jsonb_array_elements(coalesce(mb, '[]'::jsonb)) b where p_floor between (b ->> 0)::int and (b ->> 1)::int limit 1), false));
end $f$;
revoke all on function public.world_well_box(jsonb, int, int, boolean) from public, anon, authenticated;

create or replace function public.world_well_box_n(p_ru jsonb)
 returns integer language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare r numeric; acc numeric := 0; i int := 0; v text;
begin
  r := random() * (select sum(x::numeric) from jsonb_array_elements_text(p_ru -> 'chest' -> 'place') x);
  for v in select jsonb_array_elements_text(p_ru -> 'chest' -> 'place') loop
    acc := acc + v::numeric;
    if r < acc then return i; end if;
    i := i + 1;
  end loop;
  return 0;
end $f$;
revoke all on function public.world_well_box_n(jsonb) from public, anon, authenticated;

create or replace function public.world_well_got(p_uid uuid, p_n int, p_boss boolean, p_week boolean)
 returns integer language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare tk jsonb := public.world_well_rules() -> 'tokens'; g jsonb; ev int := (public.world_well_rules() -> 'temper' ->> 'every')::int; mx int := (public.world_well_rules() -> 'temper' ->> 'max')::int; i int;
begin
  insert into public.world_well_state(owner_id) values (p_uid) on conflict do nothing;
  select got into g from public.world_well_state where owner_id = p_uid for update;
  if g ? 'auto' then update public.world_well_state set got = got - 'auto' where owner_id = p_uid; end if;
  for i in 1 .. greatest(0, p_n / ev - coalesce((g ->> 'tbest')::int, 0) / ev) loop
    update public.world_well_state set blade = blade + case when blade <= armor and blade < mx then 1 else 0 end,
        armor = armor + case when (blade > armor or blade >= mx) and armor < mx then 1 else 0 end,
        got = got || jsonb_build_object('auto', jsonb_build_object('n', p_n, 'k', case when blade <= armor and blade < mx then 'blade' when armor < mx then 'armor' end)), updated_at = now()
     where owner_id = p_uid;
  end loop;
  if p_n > coalesce((g ->> 'tbest')::int, 0) then update public.world_well_state set got = got || jsonb_build_object('tbest', p_n) where owner_id = p_uid; end if;
  if p_n <= coalesce((g ->> 'top')::int, 0) then return 0; end if;
  update public.world_well_state set got = got || jsonb_build_object('top', p_n), updated_at = now() where owner_id = p_uid;
  return (tk ->> 'floor')::int + case when p_boss then (tk ->> 'boss')::int else 0 end + case when p_week then (tk ->> 'week')::int else 0 end;
end $f$;

create or replace function public.world_well_award(p_uid uuid)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare e jsonb; dp int;
begin
  select deep into dp from public.world_well_state where owner_id = p_uid;
  for e in select x from jsonb_array_elements(public.world_well_rules() -> 'first') x where x ->> 'kind' = 'name_style' and coalesce(dp, 0) >= (x ->> 'deep')::int loop
    insert into public.world_faction_unlocks(owner_id, unlock_key) select p_uid, e ->> 'id'
     where not exists (select 1 from public.world_faction_unlocks u where u.owner_id = p_uid and u.unlock_key = e ->> 'id');
    if found then
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (p_uid, 'reward', '이름 색 「' || (e ->> 'name') || '」', '깊은 우물 ' || (e ->> 'deep') || '층에 닿아 이름 색 「' || (e ->> 'name') || '」을 받았습니다. 설정 › 프로필 › 채팅 이름 색에서 고릅니다.', jsonb_build_object('name_style', e ->> 'id'));
    end if;
  end loop;
  perform public.world_pet_skin_check(p_uid, 'well');
end $f$;

create or replace function public.world_well_floor(p_run uuid, p_step text, p_arg jsonb default '{}'::jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_well_rules(); r public.world_bijang_runs%rowtype; w jsonb; n int; k int; ms text[]; x text; t jsonb; alt text[]; gfx jsonb;
  wk date := public.world_merit_week(); wkm text[]; hard jsonb; m record; mon public.world_region_monsters%rowtype; lv int; hp int; v_atk int; df int; v_intent text;
  rk text; fid uuid; lead uuid; mates uuid[]; u uuid; nm text; cnt int; mul numeric; lines jsonb := '[]'::jsonb; f public.world_pfights%rowtype; tk int;
  st public.world_well_state%rowtype; rel jsonb; ok boolean; i int; psize int; num jsonb := ru -> 'num'; dep jsonb := ru -> 'depth'; sn jsonb; ch public.world_characters%rowtype; tg_on text[];
  gk text; gkc jsonb; gl jsonb; gr int;
begin
  if p_step = 'stance' then
    select * into r from public.world_bijang_runs where run_id = p_run;
    if not coalesce((ru ->> 'stance')::boolean, false) or (r.run_id is null and p_arg ->> 'uid' is null) then return null; end if;
    t := public.world_hold_rules(); lines := '{}'::jsonb;
    for x in select jsonb_object_keys(t -> 'stances') loop
      select string_agg(distinct public.world_job_name(c.job_key), '·') into nm
        from public.world_characters c
       where (case when r.run_id is null then c.owner_id = (p_arg ->> 'uid')::uuid
           else exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.owner_id = c.owner_id
             and (b.entered or r.well ->> 'phase' = 'gather') and coalesce(b.well ->> 'out', '') <> 'none') end)
         and exists (select 1 from jsonb_array_elements_text(t -> 'stances' -> x -> 'no') g where t -> g ? c.job_key);
      lines := lines || jsonb_build_object(x, ((t -> 'stances' -> x) - 'no') || jsonb_build_object('can', nm is null,
        'why', case when nm is not null then public.world_josa(nm, '이', '가') || ' 함께하면 쓸 수 없습니다.' end));
    end loop;
    return jsonb_build_object('mine', r.well ->> 'stance', 'opts', lines,
      'can_change', r.run_id is null);
  end if;
  perform set_config('yh.well', '1', true);
  select * into r from public.world_bijang_runs where run_id = p_run;
  if r.status = 'end' and p_step not in ('out', 'end', 'gen') then return null; end if;
  w := r.well;
  select array_agg(q.mk order by md5(wk::text || q.mk)) into wkm from (select mk from jsonb_object_keys(ru -> 'mechs') mk where ru -> 'mechs' -> mk ->> 'kind' <> 'stairs' order by md5(wk::text || mk) limit (ru ->> 'week_n')::int) q;

  if p_step = 'gen' then
    n := (p_arg ->> 'floor')::int;
    select (c ->> 1)::int into k from jsonb_array_elements(ru -> 'count') c where (c ->> 0)::int <= n order by (c ->> 0)::int desc limit 1;
    k := k + coalesce((w ->> 'more')::int, 0) + case when n % 10 = 0 then 0 else least((ru -> 'grow' ->> 'max')::int, coalesce((w ->> 'grow')::int, 0)) end
      - case when coalesce((w ->> 'ebb_next')::boolean, false) then 1 else 0 end;
    k := greatest(0, k);
    if n % 10 = 0 then k := least(k, (ru ->> 'boss_max')::int); end if;
    if n % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int then
      return jsonb_build_object('floor', n, 'mechs', '[]'::jsonb, 'rest', true);
    end if;
    if n % 10 = 0 then
      ms := '{}'::text[];
      while coalesce(array_length(ms, 1), 0) < k loop
        select q into x from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and not q = any(ms) and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n order by random() limit 1;
        exit when x is null; ms := ms || x;
      end loop;
      gfx := public.world_well_fx_roll(ru, n);
      if gfx ? 'seal' and 'poison' = any(ms) then
        select q into x from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and not q = any(ms) and q <> 'poison' and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n order by random() limit 1;
        ms := array_remove(ms, 'poison') || case when x is not null then array[x] else '{}'::text[] end;
      end if;
      return jsonb_build_object('floor', n, 'mechs', to_jsonb(ms), 'boss', true, 'fx', gfx, 'ebb', coalesce((w ->> 'ebb_next')::boolean, false));
    end if;
    for i in 1 .. 12 loop
      ms := array(select q from (select q, -ln(greatest(random(), 1e-9)) / (case when q = any(wkm) then (ru ->> 'week_w')::numeric else 1 end) wt
          from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' in ('room', 'stairs') and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n) a order by wt limit 1)
        || array(select q from (select q, -ln(greatest(random(), 1e-9)) / (case when q = any(wkm) then (ru ->> 'week_w')::numeric else 1 end) wt
          from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n) a order by wt limit k);
      if n < (ru -> 'hard' ->> 'free_below')::int and exists (select 1 from jsonb_array_elements(ru -> 'tangles') g
        where (g ->> 'hard')::boolean and g ->> 'a' = any(ms) and g ->> 'b' = any(ms)) then continue; end if;
      exit;
    end loop;
    k := coalesce(array_length(ms, 1), 0);
    if k >= 2 and n >= (ru -> 'hard' ->> 'from')::int and random() * 100 < (ru -> 'hard' ->> 'pct')::numeric then
      select g into hard from jsonb_array_elements(ru -> 'tangles') g where (g ->> 'hard')::boolean order by random() limit 1;
      ms := array[hard ->> 'a', hard ->> 'b'] || array(select q from unnest(ms) q where q not in (hard ->> 'a', hard ->> 'b')
        and not (ru -> 'mechs' -> q ->> 'kind' = 'room' and 'room' in (ru -> 'mechs' -> (hard ->> 'a') ->> 'kind', ru -> 'mechs' -> (hard ->> 'b') ->> 'kind')));
      ms := ms[1:k];
    end if;
    gfx := public.world_well_fx_roll(ru, n);
    if gfx ? 'seal' and 'poison' = any(ms) then
      select q into x from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and not q = any(ms) and q <> 'poison' and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n order by random() limit 1;
      ms := array_remove(ms, 'poison') || case when x is not null then array[x] else '{}'::text[] end;
    end if;
    if 'fork' = any(ms) then
      select q into x from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and not q = any(ms) and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n order by random() limit 1;
      alt := array_remove(ms, 'fork') || x;
    end if;
    return jsonb_build_object('floor', n, 'ebb', coalesce((w ->> 'ebb_next')::boolean, false), 'mechs', to_jsonb(array_remove(ms, 'fork')), 'alt', case when alt is not null then to_jsonb(alt) end, 'fx', gfx,
      'week', (select coalesce(jsonb_agg(q), '[]'::jsonb) from unnest(ms) q where q = any(wkm)));
  end if;

  if p_step = 'enter' then
    perform public.world_well_fallen(p_run, (p_arg ->> 'floor')::int);
    t := p_arg;
    n := (t ->> 'floor')::int;
    w := (w - 'trap' - 'lock' - 'mimic' - 'boxes' - 'mim' - 'next' - 'acts' - 'revived' - 'shown' - 'reveal' - 'called' - 'boss' - 'rest' - 'skip' - 'pz' - 'more' - 'lost' - 'gm' - 'failed'
          - 'fx' - 'fought' - 'lure' - 'danger' - 'chest' - 'pick' - 'traps_off' - 'ebb' - 'ebb_next')
      || jsonb_build_object('ebb', coalesce((t ->> 'ebb')::boolean, false), 'fx', coalesce(t -> 'fx', '[]'::jsonb), 'floor', n, 'mechs', case when coalesce((t ->> 'hard')::boolean, false) then t -> 'alt' else coalesce(t -> 'mechs', '[]'::jsonb) end,
        'hard', coalesce((t ->> 'hard')::boolean, false), 'off', '[]'::jsonb, 'at', now(), 'boss', coalesce((t ->> 'boss')::boolean, false),
        'rest', coalesce((t ->> 'rest')::boolean, false), 'week', coalesce(t -> 'week', '[]'::jsonb));
    update public.world_bijang_members set well = (well - 'used' - 'offer' - 'cured' - 'swapped' - 'cell' - 'hint' - 'trapped' - 'trap_hit' - 'ps' - 'sf' - 'untied' - 'cur')
        || jsonb_build_object('arm', coalesce(well -> 'arm', '{}'::jsonb) - 'morph' - 'breath' - 'stake', 'trapped', coalesce((well ->> 'trap_hit')::boolean, false),
          'faint', case when coalesce((t ->> 'rest')::boolean, false) or coalesce((well -> 'faint' ->> 'left')::int, 0) <= 1 then null else jsonb_set(well -> 'faint', '{left}', to_jsonb((well -> 'faint' ->> 'left')::int - 1)) end,
          'cur', case when coalesce((t ->> 'rest')::boolean, false) then '{}'::jsonb else (select coalesce(jsonb_object_agg(cz.key, cz.value::int - 1), '{}'::jsonb)
            from jsonb_each_text(coalesce(well -> 'cur', '{}'::jsonb)) cz where cz.value::int > 1) end)
     where run_id = p_run and entered and well ->> 'out' is null;
    ms := array(select jsonb_array_elements_text(w -> 'mechs'));
    lines := jsonb_build_array('— ' || n || '층 —' || case when (w ->> 'boss')::boolean then ' 우두머리 방' when (w ->> 'rest')::boolean then ' 쉬는 방' else '' end
      || case when (w ->> 'hard')::boolean then ' · 어려운 길' else '' end);
    if 'fog' = any(ms) then lines := lines || jsonb_build_array('물안개가 짙어 무엇이 도사리는지 알 수 없다.');
    else for x in select unnest(ms) loop lines := lines || jsonb_build_array(ru -> 'mechs' -> x ->> 'hint'); end loop; end if;
    if (w ->> 'rest')::boolean then
      update public.world_characters c set health = least(100, c.health + (ru -> 'rest' ->> 'hp')::int), spiritual_power = least(100, c.spiritual_power + (ru -> 'rest' ->> 'sp')::int), updated_at = now()
        from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and c.owner_id = b.owner_id and c.downed_at is null;
      lines := lines || jsonb_build_array('맑은 물이 고인 쉼터다. 모두 숨을 돌렸다(체력·영력 +' || (ru -> 'rest' ->> 'hp') || ', 걸린 우물 상태가 풀렸다).');
      if coalesce((w ->> 'grow')::int, 0) > 0 then
        w := w || jsonb_build_object('grow', greatest(0, (w ->> 'grow')::int - (ru -> 'grow' ->> 'rest')::int));
        lines := lines || jsonb_build_array('맑은 물에 불어난 물살이 가라앉았다(층마다 더 걸리는 수법 ' || (w ->> 'grow') || ').');
      end if;
      update public.world_bijang_members b set well = b.well || jsonb_build_object('tk', coalesce((b.well ->> 'tk')::int, 0) + public.world_well_got(b.owner_id, n, false, false))
       where b.run_id = p_run and b.entered and b.well ->> 'out' is null;
      update public.world_bijang_members b set well = b.well || jsonb_build_object('blade', s.blade, 'armor', s.armor)
       from public.world_well_state s where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      lines := lines || coalesce((select jsonb_agg(c.character_name || '의 ' || case s.got -> 'auto' ->> 'k' when 'blade' then '우물 날' else '우물 갑' end || '이 한 단계 벼려졌다(' || n || '층 처음 넘김).')
        from public.world_bijang_members b join public.world_well_state s on s.owner_id = b.owner_id join public.world_characters c on c.owner_id = b.owner_id
       where b.run_id = p_run and b.entered and b.well ->> 'out' is null and (s.got -> 'auto' ->> 'n')::int = n and s.got -> 'auto' ->> 'k' is not null), '[]'::jsonb);
      w := w || jsonb_build_object('phase', 'rest');
      update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
      perform public.world_bijang_say(p_run, lines);
      perform public.world_well_floor(p_run, 'stairs');
      return null;
    end if;
    num := public.world_well_num(ru, (w ->> 'floor')::int);
    if not (w ->> 'boss')::boolean and 'trap' = any(ms) then
      w := w || jsonb_build_object('phase', 'trap', 'trap', jsonb_build_object('cells', (select jsonb_agg(c) from (select c from generate_series(1, (num ->> 'trap_cells')::int) c order by random() limit (num ->> 'traps')::int) z),
        'ends', now() + make_interval(secs => (num ->> 'trap_s')::int), 'picks', '{}'::jsonb));
      lines := lines || jsonb_build_array('바닥 돌 ' || (num ->> 'trap_cells') || '칸 · ' || (num ->> 'trap_s') || '초 안에 저마다 한 칸을 고르세요.');
      update public.world_bijang_members b set well = b.well || jsonb_build_object('hint', w -> 'trap' -> 'cells' -> 0)
       where b.run_id = p_run and b.entered and b.well ->> 'out' is null
         and coalesce((public.world_combat_stats(b.owner_id) -> 'stats' ->> 'agility')::numeric, 0) + coalesce((public.world_combat_stats(b.owner_id) -> 'stats' ->> 'perception')::numeric, 0) >= (num ->> 'trap_agile')::numeric;
    elsif not (w ->> 'boss')::boolean and 'lock' = any(ms) then
      w := w || jsonb_build_object('phase', 'lock', 'lock', jsonb_build_object('found', 0, 'tries', 0, 'ends', case when 'suffocate' = any(ms) then now() + make_interval(secs => (num ->> 'lock_s')::int) end));
    elsif not (w ->> 'boss')::boolean and 'mimic' = any(ms) then
      w := w || jsonb_build_object('phase', 'mimic', 'mimic', jsonb_build_object('is', random() * 100 < (num ->> 'mimic')::numeric, 'seen', '{}'::jsonb,
        'tries', case when (select count(*) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) = 2 then 2 else 1 end));
    elsif not (w ->> 'boss')::boolean and exists (select 1 from unnest(ms) q where (ru -> 'rooms') ? q) then
      select q into x from unnest(ms) q where (ru -> 'rooms') ? q limit 1;
      tg_on := array(select g ->> 'k' from jsonb_array_elements(ru -> 'tangles') g where g ->> 'a' = any(ms) and g ->> 'b' = any(ms));
      cnt := (select count(*) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null);
      sn := case x
        when 'sluice' then jsonb_build_object('step', 0, 'rise', 0, 'heard', '{}'::jsonb,
          'sec', jsonb_build_object('order', (select jsonb_agg(g order by random()) from generate_series(1, (num ->> 'gates')::int) g)))
        when 'tablet' then jsonb_build_object('names', (select jsonb_agg(z) from (select z from jsonb_array_elements_text(ru -> 'tablet_names') z order by random() limit (num ->> 'names')::int) q),
          'gone', '[]'::jsonb, 'read', '{}'::jsonb, 'sec', jsonb_build_object('true', 1 + floor(random() * (num ->> 'names')::int)::int))
        when 'plates' then jsonb_build_object('need', (select jsonb_build_array(a, cnt + 1 - a) from (select 1 + floor(random() * cnt)::int a) q), 'on', '{}'::jsonb, 'lay', jsonb_build_array(0, 0), 'laid', '[]'::jsonb)
        when 'bridge' then jsonb_build_object('done', '{}'::jsonb, 'pulled', '{}'::jsonb, 'helped', '{}'::jsonb)
        when 'dark' then (select jsonb_build_object('n', (num ->> 'levers')::int, 'pulled', '[]'::jsonb, 'info', '{}'::jsonb, 'felt', '{}'::jsonb,
            'sec', jsonb_build_object('right', a[1], 'traps', jsonb_build_array(a[2], a[3])))
          from (select array_agg(g order by random()) a from generate_series(1, (num ->> 'levers')::int) g) q)
        when 'mirror' then (select jsonb_build_object('step', 0, 'last', null, 'shown', jsonb_agg(case d when 'left' then 'right' when 'right' then 'left' else d end order by o), 'sec', jsonb_build_object('seq', jsonb_agg(d order by o)))
          from (select o, (array['left', 'right', 'up', 'down'])[1 + floor(random() * 4)::int] d
            from generate_series(1, (num ->> 'steps')::int + case when n >= (num ->> 'steps_deep')::int then 1 else 0 end + case when 'shadow_mirror' = any(tg_on) then 1 else 0 end) o) q)
        end;
      w := w || jsonb_build_object('phase', x, 'pz', sn || jsonb_build_object('k', x, 'tries', case when cnt = 2 then 2 else 1 end));
      lines := lines || jsonb_build_array(case x when 'sluice' then '물이 발목까지 스며든다. 수문을 차례대로 당겨야 한다.' when 'tablet' then '돌판의 이름 가운데 하나를 불러야 길이 열린다.'
        when 'plates' then '발판 둘에 무게를 맞춰 서야 문이 열린다.' when 'bridge' then '저마다 디딤돌을 건너야 한다.' when 'dark' then '어둠 속 손잡이 가운데 문을 여는 것을 찾아야 한다.'
        else '물거울 속 그림자의 걸음을 좌우를 바꿔 따라 디뎌야 한다.' end);
    elsif (w ->> 'boss')::boolean then
      w := w || jsonb_build_object('phase', 'fight');
    else
      w := w || jsonb_build_object('phase', 'pickwait');
    end if;
    if not (w ->> 'boss')::boolean then
      cnt := public.world_well_box_n(ru);
      w := w || jsonb_build_object('boxes', (select coalesce(jsonb_agg(public.world_well_box(ru, n, 0, true)), '[]'::jsonb) from generate_series(1, cnt)));
      if cnt > 0 then lines := lines || jsonb_build_array('방 구석에 상자 ' || cnt || '개가 놓여 있다.'); end if;
    end if;
    lines := lines || coalesce((select jsonb_agg('층 효과 · 「' || (ru -> 'floorfx' -> z ->> 'name') || '」 — ' || (ru -> 'floorfx' -> z ->> 'desc')) from jsonb_array_elements_text(w -> 'fx') z), '[]'::jsonb);
    update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
    perform public.world_bijang_say(p_run, lines);
    if w ->> 'phase' = 'pickwait' then
      perform public.world_well_floor(p_run, 'pick');
      return null;
    end if;
    if w ->> 'phase' = 'fight' then
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('boss', (w ->> 'boss')::boolean));
    end if;
    return null;
  end if;

  if p_step = 'pick' then
    n := (w ->> 'floor')::int;
    select (c ->> 1)::int into k from jsonb_array_elements(ru -> 'pick' -> 'n') c where (c ->> 0)::int <= n order by (c ->> 0)::int desc limit 1;
    if coalesce((w ->> 'ebb')::boolean, false) then k := greatest(1, k - 1); end if;
    select c into t from jsonb_array_elements(ru -> 'pick' -> 'w') c where (c ->> 0)::int <= n order by (c ->> 0)::int desc limit 1;
    gl := '[]'::jsonb;
    for i in 1 .. k loop
      select x.monster_id, x.monster_name, x.kind, x.sg into m from (
          select q.monster_id, q.monster_name, q.kind, public.world_well_sigs(ru, q.monster_name, n, false) sg
            from (select distinct on (y.monster_name) y.* from public.world_region_monsters y
                   where y.role in ('common', 'main') and abs(y.min_level - (1 + 54 * ((((n - 1) % 100) / 10) * 10 + 5) / 100.0)) <= (ru -> 'roster' ->> 'span')::int
                   order by y.monster_name, y.monster_id) q
           order by md5('roster:' || (((n - 1) % 100) / 10) || ':' || q.monster_name) limit (ru -> 'roster' ->> 'n')::int) x
       where not exists (select 1 from jsonb_array_elements(gl) g where g ->> 'name' = x.monster_name)
       order by (i = k and x.sg ->> 'danger' = 'deadly' and not exists (select 1 from jsonb_array_elements(gl) g where g ->> 'danger' <> 'deadly')), -ln(greatest(random(), 1e-9)) / (t ->> case x.sg ->> 'danger' when 'easy' then 1 when 'warn' then 2 else 3 end)::numeric limit 1;
      gl := gl || jsonb_build_array(jsonb_build_object('i', i, 'mon', m.monster_id, 'name', m.monster_name, 'kind', m.kind, 'danger', m.sg ->> 'danger', 'sigd', m.sg,
        'pre', m.sg ->> 'pas' = 'preb' and random() * 100 < (ru -> 'roster' ->> 'preb_now')::numeric));
    end loop;
    w := w || jsonb_build_object('phase', 'pick', 'pick', gl);
    update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array('계단 앞에 파수꾼이 ' || k || '마리 서 있다. 하나를 골라 쓰러뜨리면 계단이 열린다. 누구든 고를 수 있다.'));
    return null;
  end if;

  if p_step = 'spawn' then
    for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null
       and not public.world_pfight_ready(b.owner_id, ru ->> 'region') loop
      perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', case when exists (select 1 from public.world_characters c
        where c.owner_id = m.owner_id and (c.health <= 0 or c.downed_at is not null)) then 'down' else 'gone' end));
    end loop;
    select array_agg(b.owner_id order by b.joined_at) into mates from public.world_bijang_members b
     where b.run_id = p_run and b.entered and b.well ->> 'out' is null and public.world_pfight_ready(b.owner_id, ru ->> 'region');
    if coalesce(array_length(mates, 1), 0) = 0 then
      if exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' = 'down' and (b.well ->> 'down_floor')::int = (w ->> 'floor')::int) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 모두 쓰러져 우물을 빠져나왔다.'));
        return null;
      end if;
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'away', 'line', '싸울 수 있는 사람이 없어 우물을 빠져나왔다.'));
      return null;
    end if;
    lead := case when r.leader_id = any(mates) then r.leader_id else mates[1] end;
    rk := case when coalesce((p_arg ->> 'boss')::boolean, false) then 'guardian' else 'elite' end;
    gk := coalesce(p_arg ->> 'gk', p_arg ->> 'mult', case when rk = 'guardian' then 'boss' else 'elite' end);
    if coalesce((p_arg ->> 'fail')::boolean, false) then w := w || '{"failed": true}'::jsonb; end if;
    n := coalesce((w ->> 'floor')::int, 1);
    select * into mon from public.world_region_monsters x where case when p_arg ? 'mon' then x.monster_id = p_arg ->> 'mon'
       else abs(x.min_level - (1 + 54 * least(n, (ru ->> 'bottom')::int) / (ru ->> 'bottom')::numeric)) <= (ru -> 'pool' ->> 'span')::int and case when rk = 'guardian' then x.role = 'guardian' else x.role in ('common', 'main') end end
     order by case when rk = 'guardian' and not p_arg ? 'mon' then md5('boss:' || (n / 10) || ':' || x.monster_name) end,
       -ln(greatest(random(), 1e-9)) / (1 + case when n >= (dep ->> 'gim_from')::int then (dep ->> 'gim_w')::numeric
       * (select count(*) from public.world_monster_gimmicks g where g.kind_key = x.kind and (dep -> 'gim_types') ? g.gtype) else 0 end) limit 1;
    sn := null;
    if gk in ('elite', 'boss') then
      sn := coalesce(nullif(p_arg -> 'sigd', 'null'::jsonb), public.world_well_sigs(ru, mon.monster_name, n, rk = 'guardian'));
      gl := sn -> 'list';
      gkc := (ru -> 'gk' -> gk) || jsonb_build_object('limit', (select coalesce(sum(1 + coalesce((ru -> 'gm' -> q ->> 'span')::int, 1)), 0)::int from jsonb_array_elements_text(gl) q) + (ru -> 'gk' -> gk ->> 'limit')::int - 2);
    elsif ru -> 'gk' ? gk then
      gkc := ru -> 'gk' -> gk;
      select jsonb_agg(q) into gl from (select q from jsonb_array_elements_text(gkc -> 'pool') q order by random() limit (gkc ->> 'n')::int) z;
    end if;
    if gl is null or jsonb_array_length(gl) = 0 then w := w - 'gm';
    else
      w := w || jsonb_build_object('gm', jsonb_build_object('kind', gk, 'list', gl, 'i', 0, 'at', 1, 'due', 1 + coalesce((ru -> 'gm' -> (gl ->> 0) ->> 'span')::int, 1), 'limit', (gkc ->> 'limit')::int, 'done', 0, 'acts', '{}'::jsonb,
        'pas', sn ->> 'pas', 'tgt', case when gl ->> 0 = 'wash' or coalesce((ru -> 'gm' -> (gl ->> 0) ->> 'tgt')::boolean, false) then mates[1 + floor(random() * array_length(mates, 1))::int] end));
    end if;
    lv := (ru ->> 'mlv')::int;
    t := ru -> 'guard' -> case when ru -> 'guard' ? gk then gk when rk = 'guardian' then 'boss' else 'elite' end;
    hp := round((70 + lv * 14) * (t ->> 0)::numeric);
    v_atk := round((8 + lv * 1.1) * (t ->> 1)::numeric * (100 + coalesce((p_arg ->> 'atk_pct')::numeric, 0)
      + case when sn ->> 'pas' = 'preb' and coalesce((p_arg ->> 'pre')::boolean, false) then (ru -> 'pas' -> 'preb' ->> 'atk')::numeric else 0 end) / 100);
    num := public.world_well_num(ru, n);
    hp := round(hp * (num ->> 'mon_hp')::numeric / 100 * (case when 'gloom' = any(public.world_well_on(w)) then 1.2 else 1 end)
      * (1 + coalesce((w ->> 'lure')::int, 0) * (num ->> 'lure_hp')::numeric / 100) * coalesce((p_arg ->> 'd_hp')::numeric, 100) / 100);
    v_atk := round(v_atk * (num ->> 'mon_atk')::numeric / 100 * (case when 'gloom' = any(public.world_well_on(w)) then 1.25 else 1 end)
      * (1 + coalesce((w ->> 'lure')::int, 0) * (num ->> 'lure_atk')::numeric / 100) * coalesce((p_arg ->> 'd_atk')::numeric, 100) / 100);
    df := round(lv * 0.6 * case when mon.mechanic_key = 'armored' then 2 else 1 end);
    v_intent := case when mon.mechanic_key = 'ambush' then 'strike' else public.world_battle_intent_k(mon.kind, lv, mon.mechanic_key, 1, rk) end;
    cnt := array_length(mates, 1);
    mul := coalesce((ru -> 'size' -> cnt::text ->> 'hp')::numeric, 1 + (ru -> 'guard' ->> 'join')::numeric * (cnt - 1)) * coalesce((p_arg ->> 'hp_pct')::numeric, 100) / 100;
    v_atk := round(v_atk * coalesce((ru -> 'size' -> cnt::text ->> 'atk')::numeric, 1));
    select character_name into nm from public.world_characters where owner_id = lead;
    insert into public.world_pfights(party_id, region_id, leader_id, monster_id, monster_name, rank, mlevel, base_hp, max_hp, hp, intent, fx, gather_ends, log)
    values (r.party_id, ru ->> 'region', lead, mon.monster_id, case when gk like 'mimic%' then ru -> 'gk' -> 'mimic' ->> 'name' else mon.monster_name end, rk, lv, hp, round(hp * (1 + (ru -> 'guard' ->> 'join')::numeric * (cnt - 1))), greatest(1, round(hp * mul)), v_intent, '{}'::jsonb, now(),
      jsonb_build_array(coalesce(w ->> 'floor', '?') || '층 · ' || case when gk like 'mimic%' then '상자가 입을 쩍 벌리고 덤벼들었다.' else mon.monster_name || '이(가) 길을 막았다.' end || case when w ? 'gm' then ' ' || replace(ru ->> 'gm_hold', '{who}', public.world_josa(gkc ->> 'name', '이', '가')) else '' end))
    returning fight_id into fid;
    foreach u in array mates loop
      insert into public.world_active_encounters(owner_id, region_id, monster_id, current_hp, max_hp, defeated, fled, started_at, updated_at,
        turn_count, analysis_turns, guard_until_turn, node_id, mlevel, atk, def, rank, intent, fx, pfx, log, last_action_at, result)
      select u, ru ->> 'region', mon.monster_id, f2.hp, f2.max_hp, false, false, now(), now(), 0, 0, 0, null, lv, v_atk, df, rk, v_intent, '{}', case when gk like 'mimic%' then jsonb_build_object('well', true, 'name', ru -> 'gk' -> 'mimic' ->> 'name') else '{"well": true}'::jsonb end,
        jsonb_build_array('우물 ' || coalesce(w ->> 'floor', '?') || '층 · ' || case when gk like 'mimic%' then '흉내 상자가' else mon.monster_name || '이(가)' end || ' 일어났다.'), now() - interval '1 second', null
        from public.world_pfights f2 where f2.fight_id = fid
      on conflict (owner_id) do update set region_id = excluded.region_id, monster_id = excluded.monster_id, current_hp = excluded.current_hp,
        max_hp = excluded.max_hp, defeated = false, fled = false, started_at = now(), updated_at = now(), turn_count = 0, analysis_turns = 0,
        guard_until_turn = 0, node_id = null, mlevel = excluded.mlevel, atk = excluded.atk, def = excluded.def, rank = excluded.rank,
        intent = excluded.intent, fx = '{}', pfx = excluded.pfx, log = excluded.log, last_action_at = excluded.last_action_at, result = null;
      insert into public.world_pfight_members(fight_id, owner_id, name) select fid, u, c.character_name from public.world_characters c where c.owner_id = u;
    end loop;
    insert into public.world_bijang_fights(fight_id, run_id, room) values (fid, p_run, coalesce((w ->> 'floor')::int, 0));
    if gk = 'lure' then
      k := hp / 2;
      w := w || jsonb_build_object('lured', jsonb_build_object('phase', w -> 'phase', 'fought', coalesce((w ->> 'fought')::boolean, false)),
        'adds', jsonb_build_object('kind', 'lure', 'r', 1, 'age', 0, 'list', (select coalesce(jsonb_agg(jsonb_build_object('name', q.monster_name, 'h', k, 'hp', k, 'dmg', round(v_atk * (ru -> 'adds' ->> 'lure_atk')::numeric / 100))), '[]'::jsonb)
          from (select x.monster_name from public.world_region_monsters x where abs(x.min_level - lv) <= (ru -> 'pool' ->> 'span')::int and x.role in ('common', 'main') and x.monster_id <> mon.monster_id
            order by random() limit greatest(1, round(((ru -> 'adds' ->> 'lure_min')::int + floor(random() * ((ru -> 'adds' ->> 'lure_max')::int - (ru -> 'adds' ->> 'lure_min')::int + 1))) * least(cnt, 4) / 4.0))::int) q)));
    end if;
    update public.world_bijang_runs set status = 'fight', fight_id = fid, well = w || jsonb_build_object('phase', 'fight', 'fought', gk <> 'lure' or coalesce((w ->> 'fought')::boolean, false)) - 'pick', updated_at = now() where run_id = p_run;
    perform public.world_pfight_start(fid, true);
    insert into public.world_notifications(user_id, kind, title, content, payload)
    select b.owner_id, 'well', '깊은 우물 · ' || coalesce(w ->> 'floor', '?') || '층', case when gk like 'mimic%' then '흉내 상자' else mon.monster_name end || '이(가) 길을 막았습니다. 싸움 화면으로 가세요.', jsonb_build_object('run_id', p_run, 'fight_id', fid)
      from public.world_bijang_members b where b.run_id = p_run and b.owner_id = any(mates) and b.owner_id <> lead;
    return jsonb_build_object('fight_id', fid);
  end if;

  if p_step = 'after' then
    if r.status <> 'fight' or r.fight_id is null then return null; end if;
    select * into f from public.world_pfights where fight_id = r.fight_id;
    if not found then perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', '싸움이 사라져 우물을 빠져나왔다.')); return null; end if;
    if f.status in ('gather', 'fight') then return null; end if;
    for m in select pm.owner_id, pm.out_reason from public.world_pfight_members pm where pm.fight_id = f.fight_id and pm.out_reason in ('down', 'fled', 'gone') loop
      perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', m.out_reason));
    end loop;
    for m in select b.owner_id from public.world_bijang_members b join public.world_characters c on c.owner_id = b.owner_id
     where b.run_id = p_run and b.entered and b.well ->> 'out' is null and (c.health <= 0 or c.downed_at is not null) loop
      perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', m.owner_id, 'dmg', 0));
    end loop;
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 모두 쓰러져 우물을 빠져나왔다.'));
      return null;
    end if;
    if f.status <> 'won' then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 모두 쓰러지거나 물러나 우물을 빠져나왔다.'));
      return null;
    end if;
    ms := public.world_well_on(w);
    if 'revive' = any(ms) and f.round_dmg < f.max_hp * (num ->> 'revive_burst')::numeric / 100 and coalesce((w ->> 'revived')::int, 0) < (num ->> 'revive_max')::int
       and not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and coalesce((b.well -> 'arm' ->> 'morph')::boolean, false)) then
      w := w || jsonb_build_object('revived', coalesce((w ->> 'revived')::int, 0) + 1);
      update public.world_bijang_runs set well = w where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array(f.monster_name || '이(가) 물속에서 다시 일어섰다! 마지막에 몰아치지 못했다(' || (w ->> 'revived') || '번째).'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('boss', (w ->> 'boss')::boolean, 'mon', f.monster_id,
        'hp_pct', case when 'drought' = any(ms) then (num ->> 'revive_dry_hp')::int else (num ->> 'revive_hp')::int end));
      return null;
    end if;
    if w ? 'lured' then
      update public.world_bijang_runs set well = (w - 'lured' - 'adds') || jsonb_build_object('phase', w -> 'lured' -> 'phase', 'fought', w -> 'lured' -> 'fought'),
        status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('덫에 몰려든 무리를 모두 물리쳤다.'));
      return null;
    end if;
    if w ? 'mim' then
      x := w -> 'boxes' -> ((w -> 'mim' ->> 'i')::int) ->> 't';
      update public.world_bijang_runs set well = (w - 'mim') || jsonb_build_object('phase', w -> 'mim' -> 'phase', 'fought', w -> 'mim' -> 'fought')
          || case when w -> 'mim' ? 'pick' then jsonb_build_object('pick', w -> 'mim' -> 'pick') else '{}'::jsonb end,
        status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
      update public.world_bijang_members set well = well || jsonb_build_object('offer', public.world_well_chest_offer(ru, x, (w ->> 'floor')::int),
        'tk', coalesce((well ->> 'tk')::int, 0) + coalesce((ru -> 'chest' -> 'tk' ->> x)::int, 0),
        'aura', least((ru -> 'aura' ->> 'max')::int, coalesce((well ->> 'aura')::int, 0) + coalesce((ru -> 'chest' -> 'aura' ->> x)::int, 0)))
       where run_id = p_run and entered and well ->> 'out' is null;
      perform public.world_bijang_say(p_run, jsonb_build_array('흉내 상자를 쓰러뜨렸다. 뱃속에서 ' || (ru -> 'chest' -> 'names' ->> x) || '의 보물이 쏟아졌다(징표 +' || coalesce(ru -> 'chest' -> 'tk' ->> x, '0') || ').'));
      return null;
    end if;
    if coalesce((w -> 'chest' ->> 'mimic')::boolean, false) then
      w := jsonb_set(w, '{chest,mimic}', 'false') || jsonb_build_object('phase', 'chest');
      update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
      update public.world_bijang_members set well = well || jsonb_build_object('offer', public.world_well_chest_offer(ru, 'gold', (w ->> 'floor')::int),
        'tk', coalesce((well ->> 'tk')::int, 0) + coalesce((ru -> 'chest' -> 'tk' ->> 'gold')::int, 0),
        'aura', least((ru -> 'aura' ->> 'max')::int, coalesce((well ->> 'aura')::int, 0) + (ru -> 'chest' -> 'aura' ->> 'gold')::int))
       where run_id = p_run and entered and well ->> 'out' is null;
      perform public.world_bijang_say(p_run, jsonb_build_array('흉내 상자를 쓰러뜨렸다. 뱃속에서 금 상자의 보물이 쏟아졌다.'));
      return null;
    end if;
    perform public.world_well_floor(p_run, 'clear');
    return null;
  end if;

  if p_step = 'clear' and coalesce((p_arg ->> 'lost')::boolean, false) then
    n := (w ->> 'floor')::int;
    gr := least((ru -> 'grow' ->> 'max')::int, coalesce((w ->> 'grow')::int, 0) + (ru -> 'grow' ->> 'fail')::int);
    w := w || jsonb_build_object('phase', 'chest', 'slid', true, 'floor', n - 1, 'grow', gr);
    update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
    update public.world_bijang_members set well = well - 'offer' - 'extra' where run_id = p_run and entered and well ->> 'out' is null;
    gl := public.world_well_floor(p_run, 'cursed', '{"free": true}'::jsonb);
    perform public.world_bijang_say(p_run, jsonb_build_array('물길을 잘못 들어 길을 잃었다. 같은 깊이(' || n || '층)를 한 번 더 지나야 한다.',
      '헤맨 물살이 불어난다 — 이 바퀴 동안 층마다 수법이 ' || gr || '개 더 걸린다.') || (gl -> 'lines'));
    if (gl ->> 'over')::boolean then
      perform public.world_well_floor(p_run, 'end', gl -> 'end');
      return null;
    end if;
    perform public.world_well_floor(p_run, 'stairs');
    return null;
  end if;

  if p_step = 'curse' then
    k := 0;
    for m in select b.owner_id, b.name, b.well from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null
       and (p_arg ->> 'uid' is null or b.owner_id = (p_arg ->> 'uid')::uuid) loop
      x := p_arg ->> 'k';
      if ru -> 'curses' ? x then
        update public.world_bijang_members set well = well || jsonb_build_object('cur', coalesce(well -> 'cur', '{}'::jsonb) || jsonb_build_object(x, (ru -> 'curses' -> x ->> 'floors')::int))
         where run_id = p_run and owner_id = m.owner_id;
        lines := lines || jsonb_build_array(m.name || ' · 「' || (ru -> 'curses' -> x ->> 'name') || '」에 걸렸다.');
      elsif x = 'lose_tool' and jsonb_array_length(coalesce(m.well -> 'hand', '[]'::jsonb)) > 0 then
        select h.x, h.o into nm, i from jsonb_array_elements_text(m.well -> 'hand') with ordinality h(x, o) order by random() limit 1;
        update public.world_bijang_members set well = jsonb_set(well, '{hand}', (select coalesce(jsonb_agg(z.x order by z.o), '[]'::jsonb) from jsonb_array_elements_text(well -> 'hand') with ordinality z(x, o) where z.o <> i))
         where run_id = p_run and owner_id = m.owner_id;
        lines := lines || jsonb_build_array(m.name || ' · 손에 든 ' || (ru -> 'tools' -> nm ->> 'name') || '을(를) 물에 놓쳤다.');
      elsif x = 'lose_aura' then
        update public.world_bijang_members set well = well || jsonb_build_object('aura', greatest(0, coalesce((well ->> 'aura')::int, 0) - 1)) where run_id = p_run and owner_id = m.owner_id;
        lines := lines || jsonb_build_array(m.name || ' · 우물 기운 한 겹이 물에 씻겨 나갔다.');
      end if;
    end loop;
    if p_arg ->> 'k' = 'more' then
      update public.world_bijang_runs set well = well || jsonb_build_object('more', coalesce((well ->> 'more')::int, 0) + 1) where run_id = p_run;
      lines := lines || jsonb_build_array('물이 어지러워져 다음 층에 수법 하나가 더 걸린다.');
    end if;
    if p_arg ->> 'k' in ('more', 'lose_aura') and not coalesce((p_arg ->> 'nofail')::boolean, false) then update public.world_bijang_runs set well = well || '{"failed": true}'::jsonb where run_id = p_run; end if;
    if jsonb_array_length(lines) > 0 then perform public.world_bijang_say(p_run, lines); end if;
    return null;
  end if;

  if p_step = 'cursed' then
    if coalesce((p_arg ->> 'free')::boolean, false) then
      for i in 1 .. coalesce((ru -> 'curse_cap' ->> 'clear_floor')::int, 0) loop
        select z.key into x from public.world_bijang_members b, jsonb_each_text(coalesce(b.well -> 'cur', '{}'::jsonb)) z
         where b.run_id = p_run and b.entered and b.well ->> 'out' is null and ru -> 'curses' ? z.key
         group by z.key order by min(z.value::int), random() limit 1;
        exit when not found;
        update public.world_bijang_members set well = well || jsonb_build_object('cur', (well -> 'cur') - x)
         where run_id = p_run and entered and well ->> 'out' is null and coalesce(well -> 'cur', '{}'::jsonb) ? x;
        lines := lines || jsonb_build_array('가장 오래 걸려 있던 「' || (ru -> 'curses' -> x ->> 'name') || '」이(가) 풀렸다.');
      end loop;
    end if;
    cnt := (select count(distinct z) from public.world_bijang_members b, jsonb_object_keys(coalesce(b.well -> 'cur', '{}'::jsonb)) z
      where b.run_id = p_run and b.entered and b.well ->> 'out' is null and ru -> 'curses' ? z);
    return jsonb_build_object('n', cnt, 'cap', (ru -> 'curse_cap' ->> 'n')::int, 'over', cnt >= (ru -> 'curse_cap' ->> 'n')::int, 'lines', lines,
      'end', jsonb_build_object('result', 'lost', 'line', '우물 상태가 ' || (ru -> 'curse_cap' ->> 'n') || '겹 쌓여 이름이 흐려졌다. 모두 우물 밖으로 떠밀려 나왔다.'));
  end if;

  if p_step = 'clear' then
    n := (w ->> 'floor')::int;
    if not coalesce((w ->> 'boss')::boolean, false) and not coalesce((w ->> 'fought')::boolean, false) and not coalesce((w ->> 'rest')::boolean, false) then
      perform public.world_well_floor(p_run, 'pick');
      return null;
    end if;
    num := public.world_well_num(ru, n);
    i := coalesce((ru -> 'pick' -> 'dangers' -> (w ->> 'danger') ->> 'chest')::int, 0) + case when (w ->> 'boss')::boolean then 1 else 0 end;
    x := null;
    if i > 0 and not coalesce((w ->> 'slid')::boolean, false) and jsonb_array_length(coalesce(w -> 'boxes', '[]'::jsonb)) < jsonb_array_length(ru -> 'chest' -> 'place') - 1 then
      t := public.world_well_box(ru, n, i, false);
      x := t ->> 't';
      w := w || jsonb_build_object('boxes', coalesce(w -> 'boxes', '[]'::jsonb) || jsonb_build_array(t));
    end if;
    lines := jsonb_build_array(n || '층을 넘겼다.');
    if 'brim' = any(public.world_well_on(w)) then
      update public.world_characters c set health = least(100, c.health + round((num ->> 'brim')::numeric * case when 'dry' = any(public.world_well_on(w)) then 0.5 else 1 end)), updated_at = now()
        from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and c.owner_id = b.owner_id and c.downed_at is null and c.health > 0 and not coalesce(b.well -> 'cur', '{}'::jsonb) ? 'grudge';
      lines := lines || jsonb_build_array('넘치는 샘물에 모두 숨을 돌렸다.');
    end if;
    if x is not null then lines := lines || jsonb_build_array('계단 곁에 ' || (ru -> 'chest' -> 'names' ->> x) || '가 놓여 있다.'); end if;
    if coalesce((w ->> 'failed')::boolean, false) then
      gr := least((ru -> 'grow' ->> 'max')::int, coalesce((w ->> 'grow')::int, 0) + (ru -> 'grow' ->> 'fail')::int);
      w := w || jsonb_build_object('grow', gr);
      lines := lines || jsonb_build_array('실수로 흐트러진 물살이 불어난다 — 이 바퀴 동안 층마다 수법이 ' || gr || '개 더 걸린다(쉬는 방에서 가라앉음).');
    end if;
    gl := public.world_well_floor(p_run, 'cursed', '{"free": true}'::jsonb);
    lines := lines || (gl -> 'lines');
    for m in select b.* from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
      t := m.well;
      tk := public.world_well_got(m.owner_id, n, coalesce((w ->> 'boss')::boolean, false), jsonb_array_length(coalesce(w -> 'week', '[]'::jsonb)) > 0);
      t := t || (select jsonb_build_object('blade', s.blade, 'armor', s.armor) from public.world_well_state s where s.owner_id = m.owner_id);
      if (w ->> 'boss')::boolean then
        t := t || jsonb_build_object('aura', least((ru -> 'aura' ->> 'max')::int, coalesce((t ->> 'aura')::int, 0) + 1));
        update public.world_well_state set lap = lap || jsonb_build_object('stone', greatest(coalesce((lap ->> 'stone')::int, 0), n)), updated_at = now() where owner_id = m.owner_id;
      end if;
      if (w ->> 'hard')::boolean then t := t || jsonb_build_object('aura', least((ru -> 'aura' ->> 'max')::int, coalesce((t ->> 'aura')::int, 0) + 1)); end if;
      t := t || jsonb_build_object('tk', coalesce((t ->> 'tk')::int, 0) + tk, 'deep', n,
        'extra', case when (w ->> 'hard')::boolean then 1 else 0 end);
      update public.world_bijang_members set well = t where run_id = p_run and owner_id = m.owner_id;
      psize := (select count(*) from public.world_bijang_members b2 where b2.run_id = p_run and b2.entered);
      insert into public.world_well_records(week, owner_id, size, floor) values (wk, m.owner_id, psize, n)
        on conflict (week, owner_id, size) do update set floor = greatest(public.world_well_records.floor, excluded.floor), at = case when excluded.floor > public.world_well_records.floor then now() else public.world_well_records.at end;
      update public.world_well_state set deep = greatest(deep, n), best = best || jsonb_build_object(psize::text, greatest(coalesce((best ->> psize::text)::int, 0), n)), updated_at = now()
       where owner_id = m.owner_id;
    end loop;
    if (w ->> 'boss')::boolean then lines := lines || jsonb_build_array('우두머리를 쓰러뜨렸다 · 우물 기운 한 겹 · ' || n || '층 쉼돌에 이름을 새겼다.'); end if;
    if (w ->> 'hard')::boolean then lines := lines || jsonb_build_array('어려운 길을 넘겨 우물 기운 한 겹을 얻었다.'); end if;
    lines := lines || coalesce((select jsonb_agg(c.character_name || '의 ' || case s.got -> 'auto' ->> 'k' when 'blade' then '우물 날' else '우물 갑' end || '이 한 단계 벼려졌다(' || n || '층 처음 넘김).')
      from public.world_bijang_members b join public.world_well_state s on s.owner_id = b.owner_id join public.world_characters c on c.owner_id = b.owner_id
     where b.run_id = p_run and b.entered and b.well ->> 'out' is null and (s.got -> 'auto' ->> 'n')::int = n and s.got -> 'auto' ->> 'k' is not null), '[]'::jsonb);
    perform public.world_bijang_say(p_run, lines);
    perform public.world_title_award_check(b.owner_id, 'well'), public.world_well_award(b.owner_id) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null;
    if n >= (ru ->> 'bottom')::int then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'bottom', 'line', '우물 바닥에 닿았다!'));
      return null;
    end if;
    if (gl ->> 'over')::boolean then
      perform public.world_well_floor(p_run, 'end', gl -> 'end');
      return null;
    end if;
    w := w || jsonb_build_object('phase', 'chest', 'slid', false);
    update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
    perform public.world_well_floor(p_run, 'stairs');
    return null;
  end if;

  if p_step = 'stairs' then
    select * into r from public.world_bijang_runs where run_id = p_run;
    w := r.well;
    t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (w ->> 'floor')::int + 1));
    update public.world_bijang_runs set well = w || jsonb_build_object('next', t), updated_at = now() where run_id = p_run;
    return t;
  end if;

  if p_step = 'out' then
    u := (p_arg ->> 'uid')::uuid;
    select * into m from public.world_bijang_members where run_id = p_run and owner_id = u;
    if not found or m.well ->> 'out' is not null then return null; end if;
    t := m.well;
    tk := coalesce((t ->> 'tk')::int, 0);
    update public.world_bijang_members set well = t || jsonb_build_object('out', coalesce(p_arg ->> 'why', 'exit'), 'paid', tk,
        'down_floor', case when p_arg ->> 'why' = 'down' then (w ->> 'floor')::int end) where run_id = p_run and owner_id = u;
    update public.world_well_state set tokens = tokens + tk,
      lap = case when p_arg ->> 'why' = 'bottom' then lap when p_arg ->> 'why' = 'down' then '{}'::jsonb
        else lap || jsonb_build_object('hand', coalesce(t -> 'hand', '[]'::jsonb), 'aura', coalesce((t ->> 'aura')::int, 0)) end,
      updated_at = now() where owner_id = u;
    if r.fight_id is not null then
      update public.world_pfight_members set out_reason = case when p_arg ->> 'why' = 'down' then 'down' else 'gone' end
       where fight_id = r.fight_id and owner_id = u and out_reason is null;
      update public.world_active_encounters set fled = true, result = coalesce(result, jsonb_build_object('outcome', 'defeat'))
       where owner_id = u and not defeated and not coalesce(fled, false) and coalesce((pfx ->> 'well')::boolean, false);
    end if;
    sn := t -> 'snap';
    if sn is not null and jsonb_typeof(sn) = 'object' then
      update public.world_characters set health = (sn ->> 'hp')::int, mental = (sn ->> 'mn')::int, spiritual_power = (sn ->> 'sp')::int, erosion = (sn ->> 'er')::int,
        erosion_stage = case when (sn ->> 'er')::int >= 80 then 4 when (sn ->> 'er')::int >= 55 then 3 when (sn ->> 'er')::int >= 30 then 2 when (sn ->> 'er')::int >= 10 then 1 else 0 end,
        downed_at = (sn ->> 'down')::timestamptz, updated_at = now() where owner_id = u;
      delete from public.world_character_statuses s where s.owner_id = u and not (public.world_status_rules() -> 'outside') ? s.status_key;
      insert into public.world_character_statuses(status_id, owner_id, status_key, stacks, potency, source_activity, applied_at, expires_at, metadata)
      select x.status_id, u, x.status_key, x.stacks, x.potency, x.source_activity, x.applied_at, x.expires_at, coalesce(x.metadata, '{}'::jsonb)
        from jsonb_populate_recordset(null::public.world_character_statuses, coalesce(sn -> 'st', '[]'::jsonb)) x
       where x.expires_at > now() and not (public.world_status_rules() -> 'outside') ? x.status_key
      on conflict (status_id) do nothing;
    end if;
    perform public.world_bijang_say(p_run, jsonb_build_array(m.name || case p_arg ->> 'why' when 'down' then '이(가) 쓰러져 우물에서 빠졌다. 이 바퀴의 쉼돌·도구·기운이 흩어졌다.' when 'fled' then '이(가) 물러나 우물에서 빠졌다.'
      when 'gone' then '이(가) 자리를 비워 우물에서 빠졌다.' when 'bottom' then ' ·' else '이(가) 우물을 나섰다.' end || case when tk > 0 then ' 우물 징표 ' || tk || '개.' else '' end));
    if coalesce((p_arg ->> 'last')::boolean, true) and not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', case p_arg ->> 'why'
        when 'down' then jsonb_build_object('result', 'lost', 'line', coalesce(w ->> 'floor', '?') || '층에서 모두 쓰러져 우물을 빠져나왔다.')
        when 'fled' then jsonb_build_object('result', 'lost', 'line', coalesce(w ->> 'floor', '?') || '층에서 모두 물러나 우물을 빠져나왔다.')
        when 'gone' then jsonb_build_object('result', 'away', 'line', '모두 자리를 비워 우물 길이 닫혔다.')
        else jsonb_build_object('result', 'exit', 'line', '모두 우물을 나섰다.') end);
    end if;
    return null;
  end if;

  if p_step = 'hurt' then
    u := (p_arg ->> 'uid')::uuid;
    select * into m from public.world_bijang_members where run_id = p_run and owner_id = u;
    if not found or m.well ->> 'out' is not null then return jsonb_build_object('alive', false); end if;
    select * into ch from public.world_characters where owner_id = u;
    hp := least(100, ch.health) - case when coalesce((p_arg ->> 'room')::boolean, false) then public.world_well_room_dmg(coalesce((p_arg ->> 'dmg')::int, 0), coalesce((m.well ->> 'armor')::int, 0)) else coalesce((p_arg ->> 'dmg')::int, 0) end;
    if hp > 0 and ch.downed_at is null then
      if hp is distinct from ch.health then update public.world_characters set health = hp, updated_at = now() where owner_id = u; end if;
      return jsonb_build_object('alive', true);
    end if;
    if coalesce((m.well -> 'arm' ->> 'feather')::boolean, false) and not coalesce((p_arg ->> 'sure')::boolean, false) then
      update public.world_characters set health = (num ->> 'feather')::int, downed_at = null, updated_at = now() where owner_id = u;
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', (well -> 'arm') - 'feather') where run_id = p_run and owner_id = u;
      perform public.world_bijang_say(p_run, jsonb_build_array(m.name || ' · 되살림 깃이 타올라 다시 일어섰다.'));
      perform public.world_well_faint(p_run, u, m.name);
      return jsonb_build_object('alive', true, 'feather', true);
    end if;
    if public.world_well_lie(p_run, u) then return jsonb_build_object('alive', false, 'fallen', true); end if;
    perform public.world_well_fallen(p_run, null);
    perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', u, 'why', 'down'));
    return jsonb_build_object('alive', false);
  end if;

  if p_step = 'end' then
    if r.status = 'end' then return null; end if;
    perform public.world_well_fallen(p_run, null);
    if p_arg ->> 'result' = 'bottom' then
      for m in select b.* from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
        select * into st from public.world_well_state where owner_id = m.owner_id for update;
        select z into rel from jsonb_array_elements(ru -> 'relics') z where not exists (select 1 from jsonb_array_elements(st.relics) y where y ->> 'k' = z ->> 'k') order by random() limit 1;
        ok := coalesce((w ->> 'start')::int, 1) = 1;
        update public.world_well_state set laps = laps + 1, lap = '{}'::jsonb, box = '[]'::jsonb, got = jsonb_strip_nulls(jsonb_build_object('tbest', got -> 'tbest')),
          relics = case when rel is null then relics else relics || jsonb_build_array(jsonb_build_object('k', rel ->> 'k', 'lap', laps + 1, 'at', now())) end,
          dash = dash + case when ok then 1 else 0 end,
          marks = (select coalesce(jsonb_agg(distinct q), '[]'::jsonb) from (select jsonb_array_elements_text(marks) q
            union all select 'dash' where ok union all select 'dash_solo' where ok and (w ->> 'size')::int = 1
            union all select 'dash0' where ok and coalesce((m.well ->> 'aura0')::boolean, false)) z),
          updated_at = now() where owner_id = m.owner_id;
        perform public.world_bijang_say(p_run, jsonb_build_array(m.name || ' · 바닥에서 ' || coalesce(rel ->> 'name', '아무것도') || '을(를) 건졌다. 우물이 처음으로 돌아간다.'));
        perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', 'bottom', 'last', false));
        perform public.world_title_award_check(m.owner_id, 'well');
        perform public.world_well_award(m.owner_id);
      end loop;
    end if;
    for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
      perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', case when p_arg ->> 'result' = 'lost' then 'down' else 'exit' end, 'last', false));
    end loop;
    update public.world_bijang_runs set status = 'end', result = p_arg ->> 'result', fight_id = null, ended_at = now(), updated_at = now(),
      well = well || jsonb_build_object('phase', 'end') where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(p_arg ->> 'line'));
    insert into public.world_notifications(user_id, kind, title, content, payload)
    select b.owner_id, 'well', '깊은 우물', (p_arg ->> 'line') || ' 우물 징표 ' || coalesce((b.well ->> 'paid')::int, 0) || '개를 받았습니다.', jsonb_build_object('run_id', p_run, 'result', p_arg ->> 'result')
      from public.world_bijang_members b where b.run_id = p_run and b.entered and b.owner_id is distinct from public.fn_owner_auth_uid();
    return null;
  end if;
  return null;
end $f$;

create or replace function public.world_well_fallen(p_run uuid, p_floor int)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare m record;
begin
  for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.well ->> 'out' = 'fallen'
      and (p_floor is null or coalesce((b.well ->> 'fell')::int, 0) < p_floor) loop
    update public.world_bijang_members set well = (well - 'out') - 'fell' where run_id = p_run and owner_id = m.owner_id;
    perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', 'down', 'last', false));
  end loop;
end $f$;

create or replace function public.world_well_lie(p_run uuid, p_uid uuid)
 returns boolean language plpgsql security definer set search_path = public, pg_temp as $f$
declare r record; m record;
begin
  select * into r from public.world_bijang_runs where run_id = p_run;
  select * into m from public.world_bijang_members where run_id = p_run and owner_id = p_uid;
  if not found or m.well ->> 'out' is not null or coalesce(current_setting('yh.well_wipe', true), '') = '1' then return false; end if;
  if not exists (select 1 from public.world_bijang_members b join public.world_characters c on c.owner_id = b.owner_id
    where b.run_id = p_run and b.entered and b.well ->> 'out' is null and b.owner_id <> p_uid and c.health > 0 and c.downed_at is null) then return false; end if;
  update public.world_bijang_members set well = well || jsonb_build_object('out', 'fallen', 'fell', (r.well ->> 'floor')::int) where run_id = p_run and owner_id = p_uid;
  update public.world_characters set health = 1, downed_at = null, updated_at = now() where owner_id = p_uid;
  if r.fight_id is not null then
    update public.world_pfight_members set out_reason = 'down' where fight_id = r.fight_id and owner_id = p_uid and out_reason is null;
    update public.world_active_encounters set fled = true, result = coalesce(result, jsonb_build_object('outcome', 'defeat'))
     where owner_id = p_uid and not defeated and not coalesce(fled, false) and coalesce((pfx ->> 'well')::boolean, false);
  end if;
  perform public.world_bijang_say(p_run, jsonb_build_array(m.name || '이(가) 쓰러져 물가에 누웠다. 싸움이 끝난 뒤 이 층을 넘기기 전에 일으켜야 한다.'));
  perform public.world_well_faint(p_run, p_uid, m.name);
  return true;
end $f$;
revoke all on function public.world_well_lie(uuid, uuid) from public, anon, authenticated;

create or replace function public.world_well_hook(p_fight uuid, p_uid uuid, p_stage text, p_ctx jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare rid uuid; w jsonb; mw jsonb; ru jsonb; num jsonb; mon text[]; a text; lines jsonb := '[]'::jsonb; nm text; f public.world_pfights%rowtype;
  rr jsonb; hb int; sb int; hp int; sp int; mh int; mb int; dm int; tk int; aura int; job text; push uuid; arm jsonb; d int; tg jsonb; tools jsonb; shown boolean;
  tg_on text[]; xd int := 0; cur jsonb; ps int; sf int; st jsonb; sx int; atk int; tgt uuid; hasd boolean; hash boolean;
  g jsonb; gk2 text; gp jsonb; gacts jsonb; gok boolean; gd int; ga int; gself int := 0; gdm int; glast uuid; jr jsonb; gmv jsonb; see boolean; pm2 record; ad jsonb; ai int; spk text; gfog boolean; gh boolean := false; hs jsonb; gwn text;
begin
  select b.run_id into rid from public.world_bijang_fights b join public.world_bijang_runs r on r.run_id = b.run_id where b.fight_id = p_fight and r.kind = 'well';
  if rid is null then return case when p_stage = 'view' then p_ctx end; end if;
  ru := public.world_well_rules(); num := ru -> 'num';
  select r.well into w from public.world_bijang_runs r where r.run_id = rid; num := public.world_well_num(ru, (w ->> 'floor')::int);
  mon := public.world_well_on(w);
  tg_on := array(select x ->> 'k' from jsonb_array_elements(ru -> 'tangles') x where x ->> 'a' = any(mon) and x ->> 'b' = any(mon));
  g := case when jsonb_typeof(w -> 'gm') = 'object' then w -> 'gm' end;
  if g is not null then
    gwn := coalesce(ru -> 'gk' -> (g ->> 'kind') ->> 'name', '파수꾼');
    ru := ru || jsonb_build_object('gm', replace(replace((ru -> 'gm')::text, '{whose}', gwn || '의'), '{who}', public.world_josa(gwn, '이', '가'))::jsonb,
      'gm_fog', replace(ru ->> 'gm_fog', '{who}', public.world_josa(gwn, '이', '가')), 'gm_hold', replace(ru ->> 'gm_hold', '{who}', public.world_josa(gwn, '이', '가')));
  end if;
  gfog := 'fog' = any(mon) and not coalesce((w ->> 'shown')::boolean, false) and not coalesce((w ->> 'reveal')::boolean, false);
  hs := case when w ? 'stance' then public.world_hold_rules() -> 'stances' -> (w ->> 'stance') end;
  if p_stage = 'pres' then return jsonb_build_object('p', coalesce((hs ->> 'presence')::int, 0)); end if;
  if p_stage = 'secs' then
    return jsonb_build_object('s', case when 'fog_fast' = any(tg_on) then (num ->> 'fog_fast_s')::int when 'fast' = any(mon) then (num ->> 'fast_s')::int else (num ->> 'turn_s')::int end);
  end if;
  if p_stage = 'view' then
    select coalesce(m.well, '{}'::jsonb) into mw from public.world_bijang_members m where m.run_id = rid and m.owner_id = p_uid;
    shown := (not ('fog' = any(mon)) or coalesce((w ->> 'shown')::boolean, false)) and not coalesce(mw -> 'cur', '{}'::jsonb) ? 'blind';
    tools := ru -> 'tools';
    if g is not null then
      select * into f from public.world_pfights where fight_id = p_fight;
      gk2 := g -> 'list' ->> (g ->> 'i')::int; gp := ru -> 'gm' -> gk2;
      see := not coalesce(mw -> 'cur', '{}'::jsonb) ? 'blind' and (not gfog or f.round >= ((g ->> 'due')::int - case when ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) -> 'need' ->> 't' = 'seq' then 1 else 0 end));
      gmv := jsonb_build_object('kind', g ->> 'kind', 'kname', ru -> 'gk' -> (g ->> 'kind') ->> 'name', 'n', jsonb_array_length(g -> 'list'), 'done', coalesce((g ->> 'done')::int, 0),
        'clear', coalesce((g ->> 'clear')::boolean, false), 'limit', (g ->> 'limit')::int, 'round', f.round, 'at', (g ->> 'at')::int, 'due', (g ->> 'due')::int, 'hold', ru ->> 'gm_hold',
        'list', (select jsonb_agg(jsonb_build_object('name', case when o - 1 < (g ->> 'i')::int or (o - 1 = (g ->> 'i')::int and see) then ru -> 'gm' -> x ->> 'name' else '???' end,
            'state', case when o - 1 < (g ->> 'i')::int then 'done' when o - 1 = (g ->> 'i')::int and not coalesce((g ->> 'clear')::boolean, false) then 'now' else 'next' end) order by o)
          from jsonb_array_elements_text(g -> 'list') with ordinality z(x, o)),
        'cur', case when not coalesce((g ->> 'clear')::boolean, false) then jsonb_build_object('k', case when see then gk2 end, 'name', case when see then gp ->> 'name' else '???' end,
          'tell', case when not see then ru ->> 'gm_fog' when f.round >= (g ->> 'due')::int then gp ->> 'due' else gp ->> 'tell' end,
          'now', f.round >= (g ->> 'due')::int,
          'tgt', case when see and g ->> 'tgt' is not null then (select pm.name from public.world_pfight_members pm where pm.fight_id = p_fight and pm.owner_id = (g ->> 'tgt')::uuid) end,
          'tgt_me', see and g ->> 'tgt' = p_uid::text,
          'called', coalesce((g ->> 'called')::int, 0) >= (g ->> 'at')::int, 'washed', coalesce((g ->> 'washed')::int, 0) >= (g ->> 'at')::int) end);
    end if;
    return (p_ctx - 'bijang') || case when shown then '{}'::jsonb else jsonb_build_object('intent', null,
        'battle', case when p_ctx -> 'battle' is null or jsonb_typeof(p_ctx -> 'battle') = 'null' then p_ctx -> 'battle' else (p_ctx -> 'battle') || jsonb_build_object('intent', null, 'gimmick', null) end) end
      || jsonb_build_object('well', jsonb_build_object('run', rid, 'floor', (w ->> 'floor')::int, 'boss', coalesce((w ->> 'boss')::boolean, false),
        'mechs', (select coalesce(jsonb_agg(jsonb_build_object('k', case when shown or x = 'fog' or coalesce((w ->> 'reveal')::boolean, false) then x end, 'name', case when shown or x = 'fog' or coalesce((w ->> 'reveal')::boolean, false) then ru -> 'mechs' -> x ->> 'name' else '???' end,
            'desc', case when shown or x = 'fog' or coalesce((w ->> 'reveal')::boolean, false) then ru -> 'mechs' -> x ->> 'desc' end, 'off', coalesce(w -> 'off', '[]'::jsonb) ? x)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(w -> 'mechs', '[]'::jsonb)) x),
        'tangles', (select coalesce(jsonb_agg(jsonb_build_object('k', gx ->> 'k', 'name', gx ->> 'name', 'desc', gx ->> 'desc')), '[]'::jsonb) from jsonb_array_elements(ru -> 'tangles') gx where gx ->> 'k' = any(tg_on) and shown),
        'hand', (select coalesce(jsonb_agg(jsonb_build_object('k', h, 'name', tools -> h ->> 'name', 'use', tools -> h ->> 'use', 'desc', tools -> h ->> 'desc',
            'used', coalesce(mw -> 'used', '[]'::jsonb) ? h)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(mw -> 'hand', '[]'::jsonb)) h),
        'aura', coalesce((mw ->> 'aura')::int, 0), 'arm', coalesce(mw -> 'arm', '{}'::jsonb), 'buf', coalesce(mw -> 'buf', '{}'::jsonb), 'blade', coalesce((mw ->> 'blade')::int, 0), 'armor', coalesce((mw ->> 'armor')::int, 0), 'faint', mw -> 'faint', 'called', coalesce((w ->> 'called')::boolean, false),
        'cur', (select coalesce(jsonb_agg(jsonb_build_object('k', cz.key, 'name', ru -> 'curses' -> cz.key ->> 'name', 'desc', ru -> 'curses' -> cz.key ->> 'desc', 'left', cz.value::int)), '[]'::jsonb)
          from jsonb_each_text(coalesce(mw -> 'cur', '{}'::jsonb)) cz),
        'due', (select coalesce(jsonb_agg(jsonb_build_object('k', d.k, 'text', d.t)), '[]'::jsonb) from (select 'collapse' k, '이번 라운드에 바닥이 꺼진다 — 「방어」로 버텨야 한다.' t, (num ->> 'collapse_every')::int e union all select 'suffocate', '이번 라운드에 숨이 막힌다 — 「방어」나 「물품」으로 숨을 골라야 한다.', (num ->> 'breath_every')::int) d
          where d.k = any(mon) and coalesce((select x.round from public.world_pfights x where x.fight_id = p_fight), 0) % d.e = 0),
        'can_call', true, 'adds', (select jsonb_agg(jsonb_build_object('name', x ->> 'name', 'h', greatest(0, (x ->> 'h')::int), 'hp', (x ->> 'hp')::int)) from jsonb_array_elements(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) x),
        'sp', (select jsonb_agg(jsonb_build_object('k', z.key, 'name', z.value ->> 'name', 'tip', z.value ->> 'tip')) from jsonb_each(ru -> 'sp') z),
        'at', w -> 'at', 'gm', gmv, 'grow', coalesce((w ->> 'grow')::int, 0), 'stance', case when hs is not null then (hs - 'no') || jsonb_build_object('k', w ->> 'stance') end,
        'cursed', (select count(distinct z) from public.world_bijang_members b, jsonb_object_keys(coalesce(b.well -> 'cur', '{}'::jsonb)) z where b.run_id = rid and b.entered and b.well ->> 'out' is null),
        'curse_cap', (ru -> 'curse_cap' ->> 'n')::int,
        'mates', (select coalesce(jsonb_object_agg(b.owner_id, jsonb_build_object('cur', (select coalesce(jsonb_agg(jsonb_build_object('k', cz.key, 'left', cz.value::int)), '[]'::jsonb) from jsonb_each_text(coalesce(b.well -> 'cur', '{}'::jsonb)) cz),
            'buf', coalesce(b.well -> 'buf', '{}'::jsonb), 'arm', coalesce(b.well -> 'arm', '{}'::jsonb), 'blade', coalesce((b.well ->> 'blade')::int, 0), 'armor', coalesce((b.well ->> 'armor')::int, 0), 'faint', b.well -> 'faint')), '{}'::jsonb)
          from public.world_bijang_members b where b.run_id = rid and b.entered),
        'next_fight', (select r.fight_id from public.world_bijang_runs r where r.run_id = rid and r.fight_id is distinct from p_fight and r.well ->> 'phase' = 'fight'),
        'revived', coalesce((w ->> 'revived')::int, 0),
        'fx', (select coalesce(jsonb_agg(jsonb_build_object('k', x, 'name', ru -> 'floorfx' -> x ->> 'name', 'desc', ru -> 'floorfx' -> x ->> 'desc', 'good', (ru -> 'floorfx' -> x ->> 'good')::boolean,
            'off', coalesce(w -> 'off', '[]'::jsonb) ? x)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(w -> 'fx', '[]'::jsonb)) x),
        'lure', coalesce((w ->> 'lure')::int, 0)));
  end if;
  select * into f from public.world_pfights where fight_id = p_fight;
  select coalesce(m.well, '{}'::jsonb), m.name into mw, nm from public.world_bijang_members m where m.run_id = rid and m.owner_id = p_uid;
  arm := coalesce(mw -> 'arm', '{}'::jsonb); cur := coalesce(mw -> 'cur', '{}'::jsonb);
  if p_stage = 'judge' then
    if g is null or coalesce((g ->> 'clear')::boolean, false) then return jsonb_build_object('self', 0, 'lines', '[]'::jsonb); end if;
    gk2 := g -> 'list' ->> (g ->> 'i')::int; gp := ru -> 'gm' -> gk2; gd := (g ->> 'due')::int; ga := (g ->> 'at')::int;
    gacts := coalesce(g -> 'acts' -> gd::text, '{}'::jsonb);
    gok := case gk2
      when 'brace' then exists (select 1 from jsonb_each_text(gacts) v where v.value = 'guard')
      when 'still' then not exists (select 1 from jsonb_each_text(gacts) v where v.value in ('attack', 'skill'))
      when 'name' then coalesce((g ->> 'called')::int, 0) between ga and gd
      when 'wash' then coalesce((g ->> 'washed')::int, 0) between ga and gd
        or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
        or exists (select 1 from jsonb_each(coalesce(g -> 'acts', '{}'::jsonb)) ra, jsonb_each_text(ra.value) v where ra.key::int between ga and gd and v.key = g ->> 'tgt' and v.value = 'item')
      else case gp -> 'need' ->> 't'
        when 'any' then exists (select 1 from jsonb_each_text(gacts) v where (gp -> 'need' -> 'acts') ? v.value)
        when 'none' then not exists (select 1 from jsonb_each_text(gacts) v where (gp -> 'need' -> 'acts') ? v.value)
        when 'all' then not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and not (gp -> 'need' -> 'acts') ? coalesce(gacts ->> pm.owner_id::text, 'guard'))
        when 'tgt' then g ->> 'tgt' is null or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
          or exists (select 1 from jsonb_each(coalesce(g -> 'acts', '{}'::jsonb)) ra, jsonb_each_text(ra.value) v where ra.key::int between ga and gd and v.key = g ->> 'tgt' and (gp -> 'need' -> 'acts') ? v.value)
        when 'call' then coalesce((g ->> 'called')::int, 0) between ga and gd
        when 'adds' then true
        when 'split' then not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and not case when pm.owner_id::text = g ->> 'tgt' then gp -> 'need' -> 'tgt' else gp -> 'need' -> 'rest' end ? coalesce(gacts ->> pm.owner_id::text, 'guard'))
        when 'seq' then not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and (not (gp -> 'need' -> 'first') ? coalesce(g -> 'acts' -> (gd - 1)::text ->> pm.owner_id::text, 'guard') or not (gp -> 'need' -> 'then') ? coalesce(gacts ->> pm.owner_id::text, 'guard')))
        when 'distinct' then (select count(distinct coalesce(gacts ->> pm.owner_id::text, 'guard')) = count(*) from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null)
        when 'pair' then g ->> 'tgt' is null or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
          or ((gp -> 'need' -> 'tgt') ? coalesce(gacts ->> (g ->> 'tgt'), 'guard')
            and ((select count(*) from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null) = 1 or exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text <> g ->> 'tgt' and (gp -> 'need' -> 'rest') ? coalesce(gacts ->> pm.owner_id::text, 'guard'))))
        when 'doom' then coalesce((g ->> 'called')::int, 0) between ga and gd or g ->> 'tgt' is null
          or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
          or coalesce((select c.health from public.world_characters c where c.owner_id::text = g ->> 'tgt'), 0) >= 100
        when 'half' then (select count(*) from jsonb_each_text(gacts) v where (gp -> 'need' -> 'acts') ? v.value) * 2
          >= (select count(*) from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null)
        when 'tgt_not' then g ->> 'tgt' is null or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
          or not (gp -> 'need' -> 'acts') ? coalesce(gacts ->> (g ->> 'tgt'), 'guard')
        else true end end;
    if gok then
      lines := lines || jsonb_build_array('「' || (gp ->> 'name') || '」 · ' || (gp ->> 'ok'));
      g := g || jsonb_build_object('done', coalesce((g ->> 'done')::int, 0) + 1, 'i', (g ->> 'i')::int + 1);
      if (g ->> 'i')::int >= jsonb_array_length(g -> 'list') then
        g := g || '{"clear": true}'::jsonb;
        lines := lines || jsonb_build_array('파수꾼의 수법을 모두 풀었다 — 이제 쓰러뜨릴 수 있다.');
      end if;
    else
      lines := lines || jsonb_build_array('「' || (gp ->> 'name') || '」 · ' || (gp ->> 'fail'));
      for pm2 in select pm.owner_id from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by pm.joined_at loop
        gdm := case when gp ? 'hit' then case gp -> 'hit' ->> 'who'
            when 'all' then (gp -> 'hit' ->> 'dmg')::int
            when 'tgt' then case when pm2.owner_id::text = g ->> 'tgt' then (gp -> 'hit' ->> 'dmg')::int else 0 end
            when 'idle' then case when not (gp -> 'need' -> 'acts') ? coalesce(gacts ->> pm2.owner_id::text, 'guard') then (gp -> 'hit' ->> 'dmg')::int else 0 end
            when 'bad' then case when (gp -> 'need' ->> 't' = 'none' and (gp -> 'need' -> 'acts') ? coalesce(gacts ->> pm2.owner_id::text, 'guard'))
              or (gp -> 'need' ->> 't' = 'all' and not (gp -> 'need' -> 'acts') ? coalesce(gacts ->> pm2.owner_id::text, 'guard')) then (gp -> 'hit' ->> 'dmg')::int else 0 end
            else 0 end * case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int and (gp -> 'hit' ->> 'dmg')::int < 999 then (ru -> 'roster' ->> 'deep_mul')::numeric else 1 end
          when gk2 in ('brace', 'name') then (gp ->> 'dmg')::int
          when gk2 = 'still' and gacts ->> pm2.owner_id::text in ('attack', 'skill') then (gp ->> 'dmg')::int
          when gk2 = 'wash' and pm2.owner_id::text = g ->> 'tgt' then (gp ->> 'dmg')::int else 0 end;
        if gdm > 0 and gp -> 'hit' ? 'curse' then perform public.world_well_floor(rid, 'curse', jsonb_build_object('uid', pm2.owner_id, 'k', gp -> 'hit' ->> 'curse', 'nofail', true)); end if;
        if gdm > 0 then
          if pm2.owner_id::text = p_ctx ->> 'who' then gself := gself + gdm;
          else perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', gdm)); end if;
        end if;
      end loop;
      if (gp -> 'hit' ->> 'heal')::int > 0 then
        update public.world_pfights pf set hp = least(pf.max_hp, pf.hp + round(max_hp * (gp -> 'hit' ->> 'heal')::numeric / 100)) where fight_id = p_fight;
        update public.world_active_encounters e set current_hp = x.hp from public.world_pfights x where x.fight_id = p_fight and e.owner_id in (select owner_id from public.world_pfight_members where fight_id = p_fight and out_reason is null);
      end if;
      if gk2 = 'name' then
        select pm.owner_id into tgt from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1;
        if tgt is not null then perform public.world_well_floor(rid, 'curse', jsonb_build_object('uid', tgt, 'k', case when (w ->> 'floor')::int >= 101 then 'toad' else 'frail' end, 'nofail', true)); end if;
      end if;
    end if;
    g := g || jsonb_build_object('judged', gd);
    if not coalesce((g ->> 'clear')::boolean, false) then
      g := (g - 'called' - 'washed' - 'said') || jsonb_build_object('at', gd + 1, 'due', gd + 1 + coalesce((ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) ->> 'span')::int, 1), 'acts', '{}'::jsonb,
        'tgt', case when g -> 'list' ->> (g ->> 'i')::int = 'wash' or coalesce((ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) ->> 'tgt')::boolean, false) then (select pm.owner_id::text from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1) end);
      if gd + 2 > (g ->> 'limit')::int then
        lines := lines || jsonb_build_array(case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then '물이 우물 목까지 차올랐다 — 수법을 다 풀지 못해 파수꾼의 물이 모두를 삼켰다.' else '물이 가슴까지 차올랐다 — 수법을 다 풀지 못해 거센 물살이 모두를 덮쳤다.' end);
        for pm2 in select pm.owner_id from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null loop
          if pm2.owner_id::text = p_ctx ->> 'who' then gself := gself + (case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then (ru ->> 'gm_wipe')::int else (ru ->> 'gm_wipe_lo')::int end); if (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then perform set_config('yh.well_wipe', '1', true); end if;
          else perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', (case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then (ru ->> 'gm_wipe')::int else (ru ->> 'gm_wipe_lo')::int end), 'sure', true)); end if;
        end loop;
      end if;
    end if;
    if exists (select 1 from public.world_bijang_runs x where x.run_id = rid and x.status <> 'end') then
      update public.world_bijang_runs set well = jsonb_set(well, '{gm}', g) where run_id = rid;
    end if;
    return jsonb_build_object('self', gself, 'lines', lines);
  end if;
  if 'tide' = any(mon) and ((select count(*) from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null) > 1 or f.round % 2 = 1) then
    select pm.owner_id into push from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by md5(rid::text || f.round || pm.owner_id::text) limit 1;
  end if;
  if p_stage = 'pre' then
    perform set_config('yh.well', '1', true);
    perform set_config('yh.well_sb', coalesce((select spiritual_power from public.world_characters where owner_id = p_uid), 0)::text, true);
    perform set_config('yh.well_hold', '', true); perform set_config('yh.well_wipe', '', true);
    perform set_config('yh.well_guard', coalesce(hs ->> 'guard', ''), true);
    a := p_ctx ->> 'act';
    if a = 'item' and 'seal' = any(mon) then raise exception '봉한 물 — 이 층에서는 물품을 쓸 수 없습니다.'; end if;
    if a = 'skill' and 'mute' = any(mon) then raise exception '잠긴 목 — 이 층에서는 기술을 쓸 수 없습니다.'; end if;
    if g is not null and not coalesce((g ->> 'clear')::boolean, false) and (g ->> 'due')::int < f.round and coalesce((g ->> 'judged')::int, 0) < (g ->> 'due')::int then
      jr := public.world_well_hook(p_fight, p_uid, 'judge', '{}'::jsonb);
      lines := lines || coalesce(jr -> 'lines', '[]'::jsonb);
      select r.well into w from public.world_bijang_runs r where r.run_id = rid;
      g := case when jsonb_typeof(w -> 'gm') = 'object' then w -> 'gm' end;
      if exists (select 1 from public.world_bijang_runs x where x.run_id = rid and x.status = 'end')
         or exists (select 1 from public.world_bijang_members b where b.run_id = rid and b.owner_id = p_uid and b.well ->> 'out' is not null) then
        return jsonb_build_object('act', 'guard', 'lines', lines);
      end if;
    end if;
    if g is not null and g ->> 'pas' is not null and coalesce((g ->> 'pr')::int, 0) < f.round then
      gp := ru -> 'pas' -> (g ->> 'pas');
      g := g || jsonb_build_object('pr', f.round);
      update public.world_bijang_runs set well = jsonb_set(well, '{gm,pr}', to_jsonb(f.round)) where run_id = rid;
      if g ->> 'pas' = 'regen' and f.hp < f.max_hp and f.round > 1 then
        update public.world_pfights pf set hp = least(pf.max_hp, pf.hp + round(max_hp * (gp ->> 'pct')::numeric / 100)) where fight_id = p_fight;
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', f.monster_name || '의'));
      elsif g ->> 'pas' = 'charge' and f.round = 1 then
        select pm.owner_id into tgt from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1;
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')));
        perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', tgt, 'dmg', (gp ->> 'dmg')::int));
      elsif g ->> 'pas' = 'last' and g -> 'last' is null and f.hp * 100 < f.max_hp * (gp ->> 'below')::int then
        select pm.owner_id, pm.name into pm2 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1;
        gwn := coalesce(gp -> 'moves' ->> (select x.kind from public.world_region_monsters x where x.monster_id = f.monster_id limit 1), gp ->> 'name');
        g := g || jsonb_build_object('last', jsonb_build_object('tgt', pm2.owner_id, 'r', f.round, 'mv', gwn));
        update public.world_bijang_runs set well = jsonb_set(well, '{gm,last}', g -> 'last') where run_id = rid;
        lines := lines || jsonb_build_array(replace(replace(replace(gp ->> 'tell', '{who}', public.world_josa(f.monster_name, '이', '가')), '{move}', gwn), '{tgt}', pm2.name));
      elsif g ->> 'pas' in ('skin', 'evade') and f.round % (gp ->> 'every')::int = 0 then
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')));
      elsif g ->> 'pas' = 'rage' and f.round = (gp ->> 'round')::int then
        update public.world_active_encounters e set atk = round(e.atk * (1 + (gp ->> 'atk')::numeric / 100)) where owner_id in (select owner_id from public.world_pfight_members where fight_id = p_fight);
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')));
      elsif g ->> 'pas' = 'frog' and not coalesce((g ->> 'ate')::boolean, false) then
        for pm2 in select b.owner_id, b.name from public.world_bijang_members b join public.world_pfight_members pm on pm.owner_id = b.owner_id and pm.fight_id = p_fight and pm.out_reason is null
           where b.run_id = rid and coalesce(b.well -> 'cur', '{}'::jsonb) ? 'toad' limit 1 loop
          lines := lines || jsonb_build_array(replace(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')), '{tgt}', pm2.name));
          update public.world_bijang_runs set well = jsonb_set(well, '{gm,ate}', 'true') where run_id = rid;
          perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', 999, 'sure', true));
        end loop;
      elsif g ->> 'pas' = 'doom' and f.hp * 100 < f.max_hp * (gp ->> 'below')::int and f.round % (gp ->> 'every')::int = 0 then
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')));
        for pm2 in select pm.owner_id, c.health from public.world_pfight_members pm join public.world_characters c on c.owner_id = pm.owner_id where pm.fight_id = p_fight and pm.out_reason is null loop
          if pm2.health > 1 then perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', least((gp ->> 'pct')::int, pm2.health - 1))); end if;
        end loop;
      end if;
    end if;
    if g is not null and g -> 'last' ->> 'tgt' = p_uid::text and f.round > (g -> 'last' ->> 'r')::int and not coalesce((g -> 'last' ->> 'done')::boolean, false) then
      gp := ru -> 'pas' -> 'last';
      update public.world_bijang_runs set well = jsonb_set(well, '{gm,last,done}', 'true') where run_id = rid;
      g := jsonb_set(g, '{last,done}', 'true');
      lines := lines || jsonb_build_array(replace(replace(gp ->> 'hit', '{move}', g -> 'last' ->> 'mv'), '{tgt}', nm) || case when a = 'guard' then ' 받아 내 덜 다쳤다.' else '' end);
      perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', round((gp ->> 'dmg')::numeric * case when a = 'guard' then (gp ->> 'guard')::numeric / 100 else 1 end
        * case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then (ru -> 'roster' ->> 'deep_mul')::numeric else 1 end)));
    end if;
    if g is not null and not coalesce((g ->> 'clear')::boolean, false) and f.round in ((g ->> 'at')::int, ((g ->> 'due')::int - case when ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) -> 'need' ->> 't' = 'seq' then 1 else 0 end), (g ->> 'due')::int) and coalesce((g ->> 'said')::int, 0) < f.round then
      gk2 := g -> 'list' ->> (g ->> 'i')::int; gp := ru -> 'gm' -> gk2;
      lines := lines || jsonb_build_array(case when gfog and f.round < ((g ->> 'due')::int - case when ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) -> 'need' ->> 't' = 'seq' then 1 else 0 end) then ru ->> 'gm_fog'
        else '【' || (gp ->> 'name') || '】 ' || case when f.round >= (g ->> 'due')::int then gp ->> 'due' else gp ->> 'tell' end
          || case when gk2 = 'wash' then ' (' || coalesce((select pm.name from public.world_pfight_members pm where pm.fight_id = p_fight and pm.owner_id::text = g ->> 'tgt'), '?') || ')' else '' end end);
      g := g || jsonb_build_object('said', f.round);
      if gp -> 'need' ->> 't' = 'adds' and f.round = (g ->> 'at')::int and not w ? 'adds' then
        ad := jsonb_build_object('kind', gk2, 'r', f.round, 'age', 0, 'list', (select jsonb_agg(jsonb_build_object('name', ru -> 'adds' ->> 'boss_name',
            'h', greatest(1, round(f.max_hp * (ru -> 'adds' ->> 'hp_pct')::numeric / 100)), 'hp', greatest(1, round(f.max_hp * (ru -> 'adds' ->> 'hp_pct')::numeric / 100)), 'dmg', (ru -> 'adds' ->> 'dmg')::int))
          from generate_series(1, (select count(*)::int from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null) + (ru -> 'adds' ->> 'n_extra')::int)));
        w := w || jsonb_build_object('adds', ad);
        update public.world_bijang_runs set well = well || jsonb_build_object('adds', ad) where run_id = rid;
      end if;
    end if;
    if w ? 'adds' and (w -> 'adds' ->> 'r')::int < f.round then
      ad := w -> 'adds'; ai := coalesce((ad ->> 'age')::int, 0) + 1;
      if ad ->> 'kind' <> 'lure' and ai >= (ru -> 'adds' ->> 'limit')::int then
        lines := lines || jsonb_build_array(replace(replace(ru -> 'adds' ->> case when ad ->> 'kind' = 'adds_wipe' then 'wipe_line' else 'boom_line' end,
          '{name}', ru -> 'adds' ->> 'boss_name'), '{n}', jsonb_array_length(ad -> 'list')::text));
        for pm2 in select pm.owner_id from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null loop
          perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', case when ad ->> 'kind' = 'adds_wipe' then 999
            else round(jsonb_array_length(ad -> 'list') * (ru -> 'adds' ->> 'boom')::numeric * case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then (ru -> 'roster' ->> 'deep_mul')::numeric else 1 end) end));
        end loop;
        w := w - 'adds';
        update public.world_bijang_runs set well = well - 'adds' where run_id = rid;
      else
        for gmv in select x from jsonb_array_elements(ad -> 'list') x loop
          select pm.owner_id, pm.name into pm2 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1;
          exit when pm2.owner_id is null;
          lines := lines || jsonb_build_array(replace(replace(ru -> 'adds' ->> 'bite', '{n}', gmv ->> 'name'), '{tgt}', pm2.name));
          perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', round((gmv ->> 'dmg')::numeric
            * case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int and ad ->> 'kind' <> 'lure' then (ru -> 'roster' ->> 'deep_mul')::numeric else 1 end)));
        end loop;
        ad := ad || jsonb_build_object('r', f.round, 'age', ai);
        w := w || jsonb_build_object('adds', ad);
        update public.world_bijang_runs set well = well || jsonb_build_object('adds', ad) where run_id = rid;
      end if;
    end if;
    if coalesce((arm ->> 'morph')::boolean, false) and a = 'item' then a := 'attack'; lines := lines || jsonb_build_array(nm || ' · 요괴 모습이라 물품을 쥘 수 없다 — 대신 덤벼들었다.'); end if;
    if cur ? 'toad' and f.round > (num ->> 'toad_rounds')::int then
      update public.world_bijang_members set well = well || jsonb_build_object('cur', (well -> 'cur') - 'toad') where run_id = rid and owner_id = p_uid;
      lines := lines || jsonb_build_array(nm || ' · 싸움 열기에 두꺼비 껍질이 벗겨져 제 몸으로 돌아왔다.'); cur := cur - 'toad';
    end if;
    perform set_config('yh.well_ctr', '', true);
    if (w -> 'callq' -> p_uid::text ->> 'r')::int = f.round and not cur ? 'toad' then
      spk := w -> 'callq' -> p_uid::text ->> 'k';
      a := spk; lines := lines || jsonb_build_array(nm || ' · ' || (ru -> 'sp' -> spk ->> 'line'));
      update public.world_bijang_runs set well = (well #- array['callq', p_uid::text]) || case when spk = 'call' and ('blur' = any(mon) or 'shadow' = any(mon)) then '{"called": true}'::jsonb else '{}'::jsonb end where run_id = rid;
      if spk = 'call' and ('blur' = any(mon) or 'shadow' = any(mon)) then w := w || '{"called": true}'::jsonb; end if;
      if spk = 'call' and g is not null and not coalesce((g ->> 'clear')::boolean, false) and f.round between (g ->> 'at')::int and (g ->> 'due')::int then g := g || jsonb_build_object('called', f.round); end if;
      if spk = 'counter' then perform set_config('yh.well_ctr', '1', true); end if;
    end if;
    if cur ? 'toad' and a in ('attack', 'skill', 'item') then a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 두꺼비 몸이라 개굴거릴 뿐 — 버티기만 했다.');
    elsif cur ? 'bound' and a = 'item' then a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 손이 묶여 물품을 쥘 수 없다 — 버티기만 했다.'); end if;
    if push = p_uid and not coalesce((arm ->> 'stake')::boolean, false) and a in ('attack', 'skill', 'item') then
      a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 밀물에 밀려 자리를 놓쳤다 — 버티기만 했다.');
    end if;
    if 'blur' = any(mon) and not coalesce((w ->> 'called')::boolean, false) and a <> 'guard'
       and random() * 100 < (num ->> 'blur')::numeric + (num ->> 'blur_step')::numeric * greatest(0, f.round - 1) then
      a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 이름이 물에 번져 손이 헛돌았다.');
    end if;
    if 'echo' = any(mon) then
      if a not in ('call', 'back', 'hold', 'counter') and (a <> 'guard' or 'echo_fast' = any(tg_on)) and coalesce(w -> 'acts' -> f.round::text, '[]'::jsonb) ? a then
        lines := lines || jsonb_build_array(nm || ' · 같은 행동이 메아리에 겹쳐 흩어졌다.'); a := 'guard';
        update public.world_bijang_runs set well = jsonb_set(well, '{echoed}', to_jsonb(true)) where run_id = rid;
      else
        update public.world_bijang_runs set well = jsonb_set(well, '{acts}', jsonb_build_object(f.round::text, coalesce(well -> 'acts' -> f.round::text, '[]'::jsonb) || to_jsonb(p_ctx ->> 'act'))) where run_id = rid;
      end if;
    end if;
    if g is not null and not coalesce((g ->> 'clear')::boolean, false) then
      g := jsonb_set(g, array['acts', f.round::text], coalesce(g -> 'acts' -> f.round::text, '{}'::jsonb) || jsonb_build_object(p_uid::text, a));
      update public.world_bijang_runs set well = jsonb_set(well, '{gm}', g) where run_id = rid;
      perform set_config('yh.well_hold', '1', true);
    end if;
    return jsonb_build_object('act', case when a in ('call', 'back', 'hold') then 'guard' when a = 'counter' then 'attack' else a end, 'lines', lines);
  end if;
  if p_stage = 'post' then
    rr := p_ctx -> 'r';
    perform set_config('yh.well_guard', '', true);
    if current_setting('yh.well_hold', true) = '1' then
      perform set_config('yh.well_hold', '', true); gh := true;
      if coalesce((p_ctx ->> 'mb')::int, 0) > 1 and (select current_hp from public.world_active_encounters where owner_id = p_uid) = 1 then
        lines := lines || jsonb_build_array(f.monster_name || '이(가) 쓰러질 듯하다가 버텼다 — ' || (ru ->> 'gm_hold'));
      end if;
    end if;
    hb := coalesce(nullif(current_setting('yh.pf_hb', true), '')::int, 0); sb := coalesce(nullif(current_setting('yh.well_sb', true), '')::int, 0);
    select health, spiritual_power, job_key into hp, sp, job from public.world_characters where owner_id = p_uid;
    select current_hp into mh from public.world_active_encounters where owner_id = p_uid;
    mb := coalesce((p_ctx ->> 'mb')::int, mh); a := p_ctx ->> 'act'; aura := coalesce((mw ->> 'aura')::int, 0);
    if rr ->> 'ended' = 'defeat' and coalesce((arm ->> 'feather')::boolean, false) then
      update public.world_characters set health = (num ->> 'feather')::int, downed_at = null, updated_at = now() where owner_id = p_uid;
      update public.world_active_encounters set fled = false, defeated = false, result = null where owner_id = p_uid;
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', arm - 'feather') where run_id = rid and owner_id = p_uid;
      return jsonb_build_object('r', rr - 'ended', 'lines', jsonb_build_array(nm || ' · 되살림 깃이 타올라 다시 일어섰다.'));
    end if;
    if rr ->> 'ended' = 'defeat' then
      if not public.world_well_lie(rid, p_uid) then perform public.world_well_floor(rid, 'out', jsonb_build_object('uid', p_uid, 'why', 'down')); end if;
      perform set_config('yh.pf_hb', (hb + coalesce((select health from public.world_characters where owner_id = p_uid), 0))::text, true);
      return jsonb_build_object('r', rr, 'lines', lines);
    end if;
    if rr ->> 'ended' is not null or rr is null or jsonb_typeof(rr) = 'null' then return jsonb_build_object('r', rr, 'lines', lines); end if;
    dm := greatest(0, mb - mh);
    select coalesce(bool_or(c.job_key = any(array(select jsonb_array_elements_text(ru -> 'shield_jobs')))), false), coalesce(bool_or(c.job_key = any(array(select jsonb_array_elements_text(ru -> 'heal_jobs')))), false) into hasd, hash
      from public.world_pfight_members pm join public.world_characters c on c.owner_id = pm.owner_id where pm.fight_id = p_fight and pm.out_reason is null;
    if dm > 0 and 'shadow' = any(mon) and not coalesce((w ->> 'called')::boolean, false) and a in ('attack', 'skill') and random() * 100 < (case when 'shadow_blur' = any(tg_on) then (num ->> 'shadow_blur')::numeric else (num ->> 'shadow')::numeric end) then
      mh := mb; dm := 0; lines := lines || jsonb_build_array(nm || ' · 물그림자를 베었다 — 진짜는 멀쩡하다.');
    end if;
    if dm > 0 and g ->> 'pas' = 'evade' and f.round % (ru -> 'pas' -> 'evade' ->> 'every')::int = 0 then
      mh := mb; dm := 0; lines := lines || jsonb_build_array(nm || ' · 웅크린 몸에 칼끝이 미끄러졌다.');
    end if;
    if dm > 0 and g ->> 'pas' = 'skin' and f.round % (ru -> 'pas' -> 'skin' ->> 'every')::int = 0 then
      d := round(dm * (ru -> 'pas' -> 'skin' ->> 'cut')::numeric / 100); mh := least(f.max_hp, mh + d); dm := dm - d;
    end if;
    if a in ('attack', 'skill') and g ->> 'pas' = 'thorns' then xd := xd + (ru -> 'pas' -> 'thorns' ->> 'dmg')::int; end if;
    if dm > 0 and 'murk' = any(mon) and a in ('attack', 'skill') and random() * 100 < (num ->> 'murk')::numeric then
      mh := mb; dm := 0; lines := lines || jsonb_build_array(nm || ' · 흐린 눈에 공격이 빗나갔다.');
    end if;
    if dm > 0 and ('weakn' = any(mon) or cur ? 'frail' or coalesce((mw -> 'faint' ->> 'left')::int, 0) > 0 or 'swift' = any(mon) or coalesce((mw -> 'buf' ->> 'might')::int, 0) >= (w ->> 'floor')::int) then
      d := round(dm * ((case when 'weakn' = any(mon) then 0.25 else 0 end) + (case when cur ? 'frail' then 0.3 else 0 end) + (case when coalesce((mw -> 'faint' ->> 'left')::int, 0) > 0 then (ru -> 'faint' -> 'lv' -> ((mw -> 'faint' ->> 's')::int - 1) ->> 'dealt')::numeric / 100 else 0 end) - (case when 'swift' = any(mon) then 0.2 else 0 end)
        - (case when coalesce((mw -> 'buf' ->> 'might')::int, 0) >= (w ->> 'floor')::int then (ru -> 'tools' -> 'might' ->> 'pct')::numeric / 100 else 0 end))); mh := greatest(case when gh then 1 else 0 end, least(f.max_hp, mh + d)); dm := dm - d;
    end if;
    if dm > 0 and current_setting('yh.well_ctr', true) = '1' then
      perform set_config('yh.well_ctr', '', true);
      d := round(dm * (ru -> 'sp' -> 'counter' ->> 'cut')::numeric / 100); mh := least(f.max_hp, mh + d); dm := dm - d;
    end if;
    select r2.well into w from public.world_bijang_runs r2 where r2.run_id = rid;
    if greatest(dm, coalesce((rr ->> 'damage')::int, 0)) > 0 and a in ('attack', 'skill') and jsonb_array_length(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) > 0 then
      ad := w -> 'adds'; gmv := ad -> 'list' -> 0; mh := mb;
      gmv := gmv || jsonb_build_object('h', (gmv ->> 'h')::int - greatest(dm, coalesce((rr ->> 'damage')::int, 0))); dm := 0;
      if (gmv ->> 'h')::int <= 0 then
        ad := jsonb_set(ad, '{list}', (ad -> 'list') - 0);
        lines := lines || jsonb_build_array(nm || ' · ' || replace(replace(ru -> 'adds' ->> 'down', '{name}', gmv ->> 'name'), '{n}', jsonb_array_length(ad -> 'list')::text));
      else
        ad := jsonb_set(ad, '{list,0}', gmv);
        lines := lines || jsonb_build_array(nm || ' · ' || replace(ru -> 'adds' ->> 'block', '{name}', gmv ->> 'name'));
      end if;
      if jsonb_array_length(ad -> 'list') = 0 then
        lines := lines || jsonb_build_array(ru -> 'adds' ->> 'clear');
        update public.world_bijang_runs set well = well - 'adds' where run_id = rid;
      else
        update public.world_bijang_runs set well = well || jsonb_build_object('adds', ad) where run_id = rid;
      end if;
    end if;
    if dm > 0 and cur ? 'small' then
      d := round(dm * (num ->> 'small')::numeric / 100); mh := least(f.max_hp, mh + d); dm := dm - d;
      lines := lines || jsonb_build_array(nm || ' · 작아진 몸이라 힘이 반밖에 안 들었다.');
    end if;
    if dm > 0 then
      d := round(dm * aura * (ru -> 'aura' ->> 'dealt')::numeric / 100) + round(dm * coalesce((mw ->> 'blade')::int, 0) * (ru -> 'temper' ->> 'blade')::numeric / 100) + case when coalesce((arm ->> 'morph')::boolean, false) then round(dm * (num ->> 'morph')::numeric / 100) else 0 end
        + round(dm * coalesce((hs ->> 'dmg')::numeric, 0) / 100);
      if d <> 0 then mh := greatest(case when gh then 1 else 0 end, least(mb, mh - d)); end if;
    end if;
    if hp > hb and a = 'item' and 'dry' = any(mon) then hp := hb + (hp - hb) / 2; end if;
    if hp > hb and a = 'item' and cur ? 'grudge' then hp := hb; lines := lines || jsonb_build_array(nm || ' · 앙심이 들러붙어 물품이 듣지 않았다.'); end if;
    if hb > hp then
      d := hb - hp;
      if 'thin' = any(mon) then xd := xd + round(d * 0.3); end if;
      if coalesce((mw -> 'buf' ->> 'steel')::int, 0) >= (w ->> 'floor')::int then hp := hp + round(d * (ru -> 'tools' -> 'steel' ->> 'pct')::numeric / 100); end if;
      if cur ? 'frail' then xd := xd + round(d * 0.3); end if;
      if coalesce((mw -> 'faint' ->> 'left')::int, 0) > 0 then xd := xd + round(d * (ru -> 'faint' -> 'lv' -> ((mw -> 'faint' ->> 's')::int - 1) ->> 'taken')::numeric / 100); end if;
      if 'stagnant' = any(mon) and not coalesce((arm ->> 'breath')::boolean, false) and not job = any(array(select jsonb_array_elements_text(ru -> 'shield_jobs')))
         and (a <> 'guard' or (push = p_uid and 'stagnant_tide' = any(tg_on))) then
        xd := xd + round(d * (num ->> 'stagnant')::numeric / 100);
      end if;
      if coalesce((mw ->> 'trapped')::boolean, false) then xd := xd + round(d * (num ->> 'trap_taken')::numeric / 100); end if;
      if aura > 0 then hp := hp + round(d * aura * (ru -> 'aura' ->> 'taken')::numeric / 100); end if;
      if coalesce((mw ->> 'armor')::int, 0) > 0 then hp := hp + round(d * (mw ->> 'armor')::int * (ru -> 'temper' ->> 'armor')::numeric / 100); end if;
    elsif hp > hb and 'reverse' = any(mon) and hash then
      lines := lines || jsonb_build_array(nm || ' · 치유하는 손이 거꾸로 선 물을 바로 세워, 채운 체력이 그대로 들었다.');
    elsif hp > hb and 'reverse' = any(mon) then
      hp := hb - (hp - hb); lines := lines || jsonb_build_array(nm || ' · 거꾸로 선 물에 채운 체력이 도리어 깎였다.');
    end if;
    if 'drought' = any(mon) and sp > sb then sp := sb; lines := lines || jsonb_build_array(nm || ' · 메마른 바람에 영력이 차지 않는다.'); end if;
    if 'drought_fast' = any(tg_on) and coalesce((p_ctx ->> 'auto')::boolean, false) then sp := greatest(0, sp - (num ->> 'dry_cost')::int); end if;
    ps := coalesce((mw ->> 'ps')::int, 0); sf := coalesce((mw ->> 'sf')::int, 0);
    if 'poison' = any(mon) and not coalesce((mw ->> 'cured')::boolean, false) and a = 'skill' and job = any(array(select jsonb_array_elements_text(ru -> 'heal_jobs'))) then
      update public.world_bijang_members set well = well || '{"cured": true, "ps": 0}'::jsonb where run_id = rid and entered and well ->> 'out' is null;
      lines := lines || jsonb_build_array(nm || ' · 치유의 손길로 모두의 독기를 씻어 냈다.'); ps := 0; mw := mw || '{"cured": true}'::jsonb;
    end if;
    if 'poison' = any(mon) and not coalesce((mw ->> 'cured')::boolean, false) then
      if a = 'item' and not 'poison_reverse' = any(tg_on) then
        update public.world_bijang_members set well = well || '{"cured": true}'::jsonb where run_id = rid and owner_id = p_uid;
        lines := lines || jsonb_build_array(nm || ' · 물품으로 독기를 씻어 냈다.'); ps := 0;
      else
        ps := ps + 1;
        d := (num ->> 'poison')::int * ps * case when 'poison_suffocate' = any(tg_on) and f.round % (num ->> 'breath_every')::int = 0 then 2 else 1 end;
        if 'poison_reverse' = any(tg_on) and a = 'guard' then d := d / 2; end if;
        xd := xd + d;
      end if;
    end if;
    if 'suffocate' = any(mon) and f.round % (num ->> 'breath_every')::int = 0 and a not in ('guard', 'item') then
      xd := xd + public.world_well_room_dmg((num ->> 'breath_dmg')::int, coalesce((mw ->> 'armor')::int, 0)); lines := lines || jsonb_build_array(nm || ' · 숨이 막혀 숨을 고르지 못했다(체력 −' || public.world_well_room_dmg((num ->> 'breath_dmg')::int, coalesce((mw ->> 'armor')::int, 0)) || ').');
    end if;
    if 'shadow' = any(mon) and f.round % (num ->> 'shadow_every')::int = 0 then
      select pm.owner_id into tgt from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null
       order by not (hasd and (select c.job_key from public.world_characters c where c.owner_id = pm.owner_id) = any(array(select jsonb_array_elements_text(ru -> 'shield_jobs')))), (pm.owner_id = f.target_id and (select count(*) from public.world_pfight_members q where q.fight_id = p_fight and q.out_reason is null) > 1), md5(rid::text || f.round || pm.owner_id::text) limit 1;
      if tgt = p_uid then
        select e.atk into atk from public.world_active_encounters e where e.owner_id = p_uid;
        st := public.world_combat_stats(p_uid);
        sx := round(coalesce(atk, 0) * (0.9 + random() * 0.2) * 100.0 / (100 + coalesce((st ->> 'defense')::numeric, 0) * 3) * (1 + greatest(-60, coalesce((st ->> 'incoming_pct')::numeric, 0) - coalesce((hs ->> 'guard')::numeric, 0)) / 100.0)
          * case when a = 'guard' then 0.35 else 1 end);
        hp := hp - sx; lines := lines || jsonb_build_array(nm || ' · 물그림자가 덤벼들었다(체력 −' || sx || ').');
      end if;
    end if;
    if 'collapse' = any(mon) and f.round % (case when 'collapse_revive' = any(tg_on) and coalesce((w ->> 'revived')::int, 0) > 0 then (num ->> 'collapse_rv')::int else (num ->> 'collapse_every')::int end) = 0 and a <> 'guard' then
      xd := xd + public.world_well_room_dmg((num ->> 'collapse_dmg')::int, coalesce((mw ->> 'armor')::int, 0)); lines := lines || jsonb_build_array(nm || ' · 바닥이 쩍 갈라져 꺼졌다 — 버티지 못했다(체력 −' || public.world_well_room_dmg((num ->> 'collapse_dmg')::int, coalesce((mw ->> 'armor')::int, 0)) || ').');
    end if;
    if g is not null and not coalesce((g ->> 'clear')::boolean, false) and f.round = (g ->> 'due')::int and coalesce((g ->> 'judged')::int, 0) < f.round then
      select (o.v ->> 'id')::uuid into glast from jsonb_array_elements(f.turn_order) with ordinality o(v, i)
        join public.world_pfight_members pm on pm.fight_id = p_fight and pm.owner_id = (o.v ->> 'id')::uuid and pm.out_reason is null order by o.i desc limit 1;
      if glast = p_uid then
        jr := public.world_well_hook(p_fight, p_uid, 'judge', jsonb_build_object('who', p_uid));
        xd := xd + coalesce((jr ->> 'self')::int, 0); lines := lines || coalesce(jr -> 'lines', '[]'::jsonb);
        if exists (select 1 from public.world_bijang_runs x where x.run_id = rid and x.status = 'end') then
          return jsonb_build_object('r', rr || jsonb_build_object('ended', 'defeat'), 'lines', lines);
        end if;
      end if;
    end if;
    if ps <> coalesce((mw ->> 'ps')::int, 0) or sf <> coalesce((mw ->> 'sf')::int, 0) then
      update public.world_bijang_members set well = well || jsonb_build_object('ps', ps, 'sf', sf) where run_id = rid and owner_id = p_uid;
    end if;
    if coalesce((arm ->> 'spring')::int, 0) > 0 and cur ? 'grudge' then
      lines := lines || jsonb_build_array(nm || ' · 앙심이 샘물을 막았다.');
      update public.world_bijang_members set well = jsonb_set(well, '{arm,spring}', to_jsonb((arm ->> 'spring')::int - 1)) where run_id = rid and owner_id = p_uid;
    elsif coalesce((arm ->> 'spring')::int, 0) > 0 then
      d := round((num ->> 'spring')::numeric * case when 'dry' = any(mon) then 0.5 else 1 end);
      if 'reverse' = any(mon) and not hash then xd := xd + d; lines := lines || jsonb_build_array(nm || ' · 거꾸로 선 물에 샘물이 도리어 몸을 깎았다.');
      else hp := hp + d; lines := lines || jsonb_build_array(nm || ' · 우물 샘물이 스며 체력 +' || d || '.'); end if;
      update public.world_bijang_members set well = jsonb_set(well, '{arm,spring}', to_jsonb((arm ->> 'spring')::int - 1)) where run_id = rid and owner_id = p_uid;
    end if;
    if xd > 0 then lines := lines || jsonb_build_array(nm || ' · 우물의 수법에 체력 −' || least(xd, greatest(hp, 0))); hp := hp - xd; end if;
    hp := least(hp, 100);
    if hp <= 0 and coalesce((arm ->> 'feather')::boolean, false) and coalesce(current_setting('yh.well_wipe', true), '') <> '1' then
      hp := (num ->> 'feather')::int;
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', arm - 'feather') where run_id = rid and owner_id = p_uid;
      lines := lines || jsonb_build_array(nm || ' · 되살림 깃이 타올라 다시 일어섰다.');
    elsif hp <= 0 then
      if mh is distinct from (select current_hp from public.world_active_encounters where owner_id = p_uid) then
        update public.world_active_encounters set current_hp = mh where owner_id = p_uid;
      end if;
      if not public.world_well_lie(rid, p_uid) then perform public.world_well_floor(rid, 'out', jsonb_build_object('uid', p_uid, 'why', 'down')); end if;
      perform set_config('yh.pf_hb', (hb + coalesce((select health from public.world_characters where owner_id = p_uid), 0))::text, true);
      return jsonb_build_object('r', rr || jsonb_build_object('ended', 'defeat'), 'lines', lines || jsonb_build_array(nm || ' · 우물의 수법을 견디지 못하고 쓰러졌다.'));
    end if;
    update public.world_characters set health = hp, spiritual_power = sp, updated_at = now()
     where owner_id = p_uid and (health is distinct from hp or spiritual_power is distinct from sp) and health > 0;
    if mh is distinct from (select current_hp from public.world_active_encounters where owner_id = p_uid) then
      update public.world_active_encounters set current_hp = mh where owner_id = p_uid;
    end if;
    return jsonb_build_object('r', rr, 'lines', lines);
  end if;
  return null;
end $f$;


create or replace function public.world_well_rule_count(p_owner uuid, p_rule jsonb)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return coalesce((select case p_rule ->> 'well'
    when 'deep' then s.deep when 'laps' then s.laps when 'dash' then s.dash
    else case when s.marks ? (p_rule ->> 'well') then 1 else 0 end end
    from public.world_well_state s where s.owner_id = p_owner), 0);
end $f$;

create or replace function public.world_well_view(p_run uuid default null)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_well_rules(); r public.world_bijang_runs%rowtype; f public.world_pfights%rowtype;
  me public.world_bijang_members%rowtype; st public.world_well_state%rowtype; w jsonb; mon text[]; shown boolean; tools jsonb := ru -> 'tools'; mechs jsonb := ru -> 'mechs';
  c public.world_characters%rowtype; wk date := public.world_merit_week(); wkj jsonb; why text; nx jsonb; nshown boolean;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_run is null then
    select x.run_id into p_run from public.world_bijang_runs x join public.world_bijang_members y on y.run_id = x.run_id and y.owner_id = uid
     where x.kind = 'well' and x.status <> 'end' and (y.well ->> 'out' is null or y.well ->> 'out' = 'fallen')
     order by x.created_at desc limit 1;
  end if;
  if p_run is not null then
    select * into r from public.world_bijang_runs where run_id = p_run and kind = 'well';
    if not found then raise exception '없는 우물 길입니다.'; end if;
    if not exists (select 1 from public.world_bijang_members where run_id = p_run and owner_id = uid)
       and not exists (select 1 from public.world_party_members where party_id = r.party_id and owner_id = uid) then
      raise exception '함께 내려간 사람만 볼 수 있습니다.'; end if;
    if r.status = 'fight' and r.fight_id is not null then perform public.world_pfight_resolve(r.fight_id); end if;
    if r.status <> 'end' then
      select * into r from public.world_bijang_runs where run_id = p_run for update;
      perform public.world_well_act_in(p_run, uid, 'tick', '{}'::jsonb);
      select * into r from public.world_bijang_runs where run_id = p_run;
    end if;
  end if;
  select * into st from public.world_well_state where owner_id = uid;
  select array_agg(q.k order by md5(wk::text || q.k)) into mon from (select k from jsonb_object_keys(mechs) k where mechs -> k ->> 'kind' <> 'stairs' order by md5(wk::text || k) limit (ru ->> 'week_n')::int) q;
  wkj := (select coalesce(jsonb_agg(jsonb_build_object('k', x, 'name', mechs -> x ->> 'name')), '[]'::jsonb) from unnest(mon) x);
  select * into c from public.world_characters where owner_id = uid;
  why := case when c.level < (ru ->> 'lv')::int then 'Lv.' || (ru ->> 'lv') || '부터 들어갈 수 있습니다.'
    when not public.world_quest_done(uid, ru ->> 'quest') then '도해록 15장을 마친 뒤 들어갈 수 있습니다.'
    when not public.world_bijang_here(uid, ru ->> 'region') then (select region_name from public.world_map_regions where region_id = ru ->> 'region') || '에 있어야 들어갈 수 있습니다.' end;
  if r.run_id is null then
    return jsonb_build_object('lobby', true, 'now', now(), 'week', wkj, 'stance', public.world_well_floor(null, 'stance', jsonb_build_object('uid', uid)),
      'can_enter', why is null, 'why', why,
      'state', jsonb_build_object('stone', coalesce((st.lap ->> 'stone')::int, 0), 'hand', coalesce(st.lap -> 'hand', '[]'::jsonb), 'aura', coalesce((st.lap ->> 'aura')::int, 0),
        'saved', st.lap is not null and st.lap <> '{}'::jsonb, 'box', coalesce(st.box, '[]'::jsonb), 'laps', coalesce(st.laps, 0), 'deep', coalesce(st.deep, 0), 'best', coalesce(st.best, '{}'::jsonb),
        'dash', coalesce(st.dash, 0), 'relics', coalesce(st.relics, '[]'::jsonb), 'tokens', coalesce(st.tokens, 0), 'aura_next', coalesce(st.aura_next, 0),
        'top', coalesce((st.got ->> 'top')::int, 0), 'bought', coalesce(st.bought, '[]'::jsonb), 'blade', coalesce(st.blade, 0), 'armor', coalesce(st.armor, 0),
        'owned', (select coalesce(jsonb_agg(o.look_key), '[]'::jsonb) from public.world_wardrobe o where o.owner_id = uid and o.look_key like '%:well\_%')),
      'shop_here', public.world_bijang_here(uid, ru ->> 'region'),
      'party_run', (select jsonb_build_object('run_id', x.run_id, 'leader', (select character_name from public.world_characters where owner_id = x.leader_id), 'ends', x.well -> 'ends')
         from public.world_bijang_runs x join public.world_party_members pm on pm.party_id = x.party_id and pm.owner_id = uid
        where x.kind = 'well' and x.status <> 'end' and x.well ->> 'phase' = 'gather' order by x.created_at desc limit 1),
      'marks', (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'floor', k.floor, 'words', k.words, 'votes', k.votes, 'at', k.at) order by k.at desc), '[]'::jsonb)
         from (select * from public.world_well_marks where owner_id = uid order by at desc limit 10) k),
      'board', jsonb_build_object('week', (select coalesce(jsonb_object_agg(z.size, z.list), '{}'::jsonb) from (select q.size, jsonb_agg(jsonb_build_object('name', q.name, 'floor', q.floor, 'me', q.owner_id = uid) order by q.floor desc, q.at) list
           from (select rc.size, rc.floor, rc.at, rc.owner_id, ch.character_name name, row_number() over (partition by rc.size order by rc.floor desc, rc.at) rn
                   from public.world_well_records rc join public.world_characters ch on ch.owner_id = rc.owner_id where rc.week = wk) q where q.rn <= 10 group by q.size) z),
        'all', (select coalesce(jsonb_object_agg(z.size, z.list), '{}'::jsonb) from (select q.size, jsonb_agg(jsonb_build_object('name', q.name, 'floor', q.floor, 'laps', q.laps, 'me', q.owner_id = uid) order by q.floor desc) list
           from (select b.key size, b.value::int floor, s.owner_id, s.laps, ch.character_name name, row_number() over (partition by b.key order by b.value::int desc) rn
                   from public.world_well_state s cross join lateral jsonb_each_text(s.best) b join public.world_characters ch on ch.owner_id = s.owner_id) q where q.rn <= 10 group by q.size) z)));
  end if;
  w := r.well;
  mon := public.world_well_on(w);
  select * into me from public.world_bijang_members where run_id = r.run_id and owner_id = uid;
  shown := (not ('fog' = any(mon)) or coalesce((w ->> 'shown')::boolean, false) or coalesce((w ->> 'reveal')::boolean, false)) and not coalesce(me.well -> 'cur', '{}'::jsonb) ? 'blind';
  nx := w -> 'next';
  nshown := (nx is null or not coalesce(nx -> 'mechs', '[]'::jsonb) ? 'fog') and not coalesce(me.well -> 'cur', '{}'::jsonb) ? 'blind';
  select * into f from public.world_pfights where fight_id = r.fight_id;
  return jsonb_build_object('run_id', r.run_id, 'status', r.status, 'result', r.result, 'phase', w ->> 'phase', 'floor', (w ->> 'floor')::int, 'start', (w ->> 'start')::int,
    'bottom', (ru ->> 'bottom')::int, 'boss', coalesce((w ->> 'boss')::boolean, false), 'rest', coalesce((w ->> 'rest')::boolean, false), 'hard', coalesce((w ->> 'hard')::boolean, false),
    'ends', w -> 'ends', 'leader_id', r.leader_id, 'now', now(), 'week', wkj, 'size', (w ->> 'size')::int,
    'stance', public.world_well_floor(r.run_id, 'stance'),
    'grow', coalesce((w ->> 'grow')::int, 0), 'grow_max', (ru -> 'grow' ->> 'max')::int, 'more', coalesce((w ->> 'more')::int, 0), 'curse_cap', (ru -> 'curse_cap' ->> 'n')::int,
    'cursed', (select count(distinct z) from public.world_bijang_members b, jsonb_object_keys(coalesce(b.well -> 'cur', '{}'::jsonb)) z where b.run_id = r.run_id and b.entered and b.well ->> 'out' is null),
    'mechs', (select coalesce(jsonb_agg(jsonb_build_object('k', case when shown or x = 'fog' then x end, 'name', case when shown or x = 'fog' then mechs -> x ->> 'name' else '???' end,
        'desc', case when shown or x = 'fog' then mechs -> x ->> 'desc' end,
        'off', coalesce(w -> 'off', '[]'::jsonb) ? x, 'week', coalesce(w -> 'week', '[]'::jsonb) ? x)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(w -> 'mechs', '[]'::jsonb)) x),
    'tangles', (select coalesce(jsonb_agg(jsonb_build_object('k', g ->> 'k', 'name', g ->> 'name', 'desc', g ->> 'desc')), '[]'::jsonb) from jsonb_array_elements(ru -> 'tangles') g
       where shown and g ->> 'a' = any(mon) and g ->> 'b' = any(mon)),
    'next', case when nx is not null then jsonb_build_object('floor', (nx ->> 'floor')::int, 'boss', coalesce((nx ->> 'boss')::boolean, false), 'rest', coalesce((nx ->> 'rest')::boolean, false),
       'mechs', (select coalesce(jsonb_agg(case when nshown or x = 'fog' then mechs -> x ->> 'name' else '???' end), '[]'::jsonb) from jsonb_array_elements_text(coalesce(nx -> 'mechs', '[]'::jsonb)) x),
       'alt', case when nx -> 'alt' is not null and jsonb_typeof(nx -> 'alt') = 'array' then (select jsonb_agg(case when nshown or x = 'fog' then mechs -> x ->> 'name' else '???' end) from jsonb_array_elements_text(nx -> 'alt') x) end,
       'slide', 'slide' = any(mon)) end,
    'num', public.world_well_num(ru, (w ->> 'floor')::int),
    'fx', (select coalesce(jsonb_agg(jsonb_build_object('k', x, 'name', ru -> 'floorfx' -> x ->> 'name', 'desc', ru -> 'floorfx' -> x ->> 'desc', 'good', (ru -> 'floorfx' -> x ->> 'good')::boolean,
        'off', coalesce(w -> 'off', '[]'::jsonb) ? x)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(w -> 'fx', '[]'::jsonb)) x),
    'pick', case when w ->> 'phase' = 'pick' then (select jsonb_agg((g - 'danger' - 'sigd' - 'pre') || jsonb_build_object('cue', case when coalesce((g ->> 'pre')::boolean, false) then replace(ru -> 'pas' -> 'preb' ->> 'cue', '{who}', public.world_josa(g ->> 'name', '이', '가')) end,
        'kname', coalesce((select k.kind_name from public.world_monster_kinds k where k.kind_key = g ->> 'kind'), g ->> 'kind')) order by (g ->> 'i')::int) from jsonb_array_elements(w -> 'pick') g) end,
    'lure', coalesce((w ->> 'lure')::int, 0), 'traps_off', coalesce((w ->> 'traps_off')::boolean, false),
    'chest', case when jsonb_typeof(w -> 'chest') = 'object' then jsonb_build_object('tier', w -> 'chest' ->> 'tier', 'name', ru -> 'chest' -> 'names' ->> (w -> 'chest' ->> 'tier'),
        'open', coalesce((w -> 'chest' ->> 'open')::boolean, false)) end,
    'boxes', (select coalesce(jsonb_agg(jsonb_build_object('i', o - 1, 't', x ->> 't', 'name', ru -> 'chest' -> 'names' ->> (x ->> 't'), 'open', coalesce((x ->> 'open')::boolean, false),
        'known', case when coalesce((x ->> 'lit')::boolean, false) then (x ->> 'm')::boolean end, 'peeked', coalesce(x -> 'seen', '{}'::jsonb) ? uid::text) order by o), '[]'::jsonb)
      from jsonb_array_elements(coalesce(w -> 'boxes', '[]'::jsonb)) with ordinality z(x, o)),
    'box_on', w ->> 'phase' in ('pick', 'chest') and not w ? 'mim' and r.status = 'room', 'peek_fog', 'fog' = any(mon),
    'stack', (ru ->> 'stack')::int,
    'trap', case when w -> 'trap' is not null then jsonb_build_object('ends', w -> 'trap' -> 'ends', 'n', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'trap_cells')::int, 'mine', w -> 'trap' -> 'picks' -> uid::text,
       'lit', case when coalesce((w -> 'trap' ->> 'lit')::boolean, false) or w ->> 'phase' <> 'trap' then w -> 'trap' -> 'cells' end,
       'hint', case when w ->> 'phase' = 'trap' then me.well -> 'hint' end, 'picked', (select count(*) from jsonb_object_keys(coalesce(w -> 'trap' -> 'picks', '{}'::jsonb)))) end,
    'lock', case when w -> 'lock' is not null then (w -> 'lock') || jsonb_build_object('need', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'keys')::int, 'max', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'key_tries')::int) end,
    'pz', case when w -> 'pz' is not null then ((w -> 'pz') - 'sec' - 'heard' - 'read' - 'felt' - 'helped')
       || jsonb_build_object('heard', (select h.value ->> 'gate' from jsonb_each(coalesce(w -> 'pz' -> 'heard', '{}'::jsonb)) h where split_part(h.key, '#', 1) = uid::text and (h.value ->> 'step')::int = (w -> 'pz' ->> 'step')::int and h.value ->> 'gate' is not null limit 1),
         'listened', (select count(*) from jsonb_object_keys(coalesce(w -> 'pz' -> 'heard', '{}'::jsonb)) q where split_part(q, '#', 1) = uid::text) >= coalesce((w -> 'pz' ->> 'tries')::int, 1),
         'read_me', (select count(*) from jsonb_object_keys(coalesce(w -> 'pz' -> 'read', '{}'::jsonb)) q where split_part(q, '#', 1) = uid::text) >= coalesce((w -> 'pz' ->> 'tries')::int, 1),
         'felt_me', coalesce((w -> 'pz' -> 'felt' ->> uid::text)::int, 0), 'helped_me', coalesce(w -> 'pz' -> 'helped', '{}'::jsonb) ? uid::text,
         'order', case when coalesce((w -> 'pz' ->> 'lit')::boolean, false) then w -> 'pz' -> 'sec' -> 'order' end,
         'true', case when coalesce((w -> 'pz' ->> 'lit')::boolean, false) then w -> 'pz' -> 'sec' -> 'true' end,
         'ans', case when coalesce((w -> 'pz' ->> 'lit')::boolean, false) then w -> 'pz' -> 'sec' -> 'seq' end,
         'gates', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'gates')::int, 'rise_max', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'rise_max')::int, 'feels', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'feels')::int * coalesce((w -> 'pz' ->> 'tries')::int, 1)) end,
    'mimic', case when w -> 'mimic' is not null then jsonb_build_object('known', case when coalesce((w -> 'mimic' ->> 'lit')::boolean, false) then (w -> 'mimic' ->> 'is')::boolean end,
       'peeked', (select count(*) from jsonb_object_keys(coalesce(w -> 'mimic' -> 'seen', '{}'::jsonb)) q where split_part(q, '#', 1) = uid::text) >= coalesce((w -> 'mimic' ->> 'tries')::int, 1), 'peek_ok', not ('fog' = any(mon) and 'mimic' = any(mon))) end,
    'fight', case when f.fight_id is not null then jsonb_build_object('id', f.fight_id, 'status', f.status, 'monster', f.monster_name, 'rank', f.rank, 'kname', ru -> 'gk' -> (w -> 'gm' ->> 'kind') ->> 'name', 'hp', f.hp, 'max_hp', f.max_hp,
       'mine', exists (select 1 from public.world_pfight_members pm where pm.fight_id = f.fight_id and pm.owner_id = uid and pm.out_reason is null)) end,
    'me', jsonb_build_object('id', uid, 'member', me.owner_id is not null, 'entered', coalesce(me.entered, false), 'out', me.well ->> 'out',
       'hand', (select coalesce(jsonb_agg(jsonb_build_object('k', h, 'name', tools -> h ->> 'name', 'use', tools -> h ->> 'use', 'desc', tools -> h ->> 'desc', 'used', coalesce(me.well -> 'used', '[]'::jsonb) ? h)), '[]'::jsonb)
         from jsonb_array_elements_text(coalesce(me.well -> 'hand', '[]'::jsonb)) h),
       'offer', (select jsonb_agg(jsonb_build_object('k', h, 'name', tools -> h ->> 'name', 'use', tools -> h ->> 'use', 'desc', tools -> h ->> 'desc')) from jsonb_array_elements_text(case when jsonb_typeof(me.well -> 'offer') = 'array' then me.well -> 'offer' else '[]'::jsonb end) h),
       'aura', coalesce((me.well ->> 'aura')::int, 0), 'arm', coalesce(me.well -> 'arm', '{}'::jsonb), 'buf', coalesce(me.well -> 'buf', '{}'::jsonb), 'blade', coalesce((me.well ->> 'blade')::int, 0), 'armor', coalesce((me.well ->> 'armor')::int, 0), 'untied', coalesce((me.well ->> 'untied')::boolean, false),
       'cur', (select coalesce(jsonb_agg(jsonb_build_object('k', cz.key, 'left', cz.value::int)), '[]'::jsonb) from jsonb_each_text(coalesce(me.well -> 'cur', '{}'::jsonb)) cz), 'tk', coalesce((me.well ->> 'tk')::int, 0), 'paid', (me.well ->> 'paid')::int,
       'down_floor', (me.well ->> 'down_floor')::int, 'marked', coalesce((me.well ->> 'marked')::boolean, false), 'swapped', coalesce((me.well ->> 'swapped')::boolean, false),
       'box', coalesce(st.box, '[]'::jsonb), 'can_burn', coalesce((me.well ->> 'aura')::int, 0) >= (ru -> 'aura' ->> 'burn')::int and not coalesce((w ->> 'boss')::boolean, false)
         and coalesce((w ->> 'burn_seg')::int, -1) <> coalesce((w ->> 'floor')::int, 0) / 10 and w ->> 'phase' not in ('end', 'gather', 'rest')),
    'members', (select coalesce(jsonb_agg(jsonb_build_object('id', m.owner_id, 'name', m.name, 'job', ch.job_key, 'hp', ch.health, 'sp', ch.spiritual_power, 'leader', m.owner_id = r.leader_id,
        'entered', m.entered, 'out', m.well ->> 'out', 'aura', coalesce((m.well ->> 'aura')::int, 0),
        'cur', (select coalesce(jsonb_agg(jsonb_build_object('k', cz.key, 'left', cz.value::int)), '[]'::jsonb) from jsonb_each_text(coalesce(m.well -> 'cur', '{}'::jsonb)) cz), 'tools', jsonb_array_length(coalesce(m.well -> 'hand', '[]'::jsonb)),
        'buf', coalesce(m.well -> 'buf', '{}'::jsonb), 'arm', coalesce(m.well -> 'arm', '{}'::jsonb), 'blade', coalesce((m.well ->> 'blade')::int, 0), 'armor', coalesce((m.well ->> 'armor')::int, 0), 'faint', m.well -> 'faint',
        'picked', jsonb_typeof(m.well -> 'offer') is distinct from 'array', 'here', public.world_bijang_here(m.owner_id, r.region_id)) order by m.joined_at), '[]'::jsonb)
      from public.world_bijang_members m join public.world_characters ch on ch.owner_id = m.owner_id where m.run_id = r.run_id),
    'marks', case when w ->> 'phase' not in ('end', 'gather') then (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'name', k.name, 'words', k.words, 'votes', k.votes,
        'voted', uid = any(k.voters), 'mine', k.owner_id = uid) order by k.at desc), '[]'::jsonb)
      from (select * from public.world_well_marks where floor = (w ->> 'floor')::int order by at desc limit 3) k) end,
    'log', r.log, 'state', jsonb_build_object('tokens', coalesce(st.tokens, 0), 'stone', coalesce((st.lap ->> 'stone')::int, 0)));
end $f$;

create or replace function public.world_well_act_in(p_run uuid, p_uid uuid, p_act text, p_arg jsonb)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_well_rules(); num jsonb; tools jsonb; r public.world_bijang_runs%rowtype; w jsonb; me public.world_bijang_members%rowtype; mw jsonb;
  m record; mon text[]; tg text[]; k text; pz jsonb; cu jsonb; v numeric; j int; tu uuid; t jsonb; n int; lo int; hp int; lines jsonb := '[]'::jsonb; stone int; st public.world_well_state%rowtype; aura int;
  today date := (now() at time zone 'Asia/Seoul')::date; cnt int; cell int; push uuid; per numeric; ok boolean; hand jsonb; tl jsonb; seg int; i int;
begin
  num := ru -> 'num'; tools := ru -> 'tools';
  select * into r from public.world_bijang_runs where run_id = p_run;
  w := r.well; num := public.world_well_num(ru, (w ->> 'floor')::int);
  mon := public.world_well_on(w);
  tg := array(select g ->> 'k' from jsonb_array_elements(ru -> 'tangles') g where g ->> 'a' = any(mon) and g ->> 'b' = any(mon));
  select * into me from public.world_bijang_members where run_id = p_run and owner_id = p_uid;
  mw := coalesce(me.well, '{}'::jsonb); cu := coalesce(mw -> 'cur', '{}'::jsonb); pz := w -> 'pz';
  if 'mire' = any(mon) then
    num := num || jsonb_build_object('listen_cap', (num ->> 'listen_cap')::int - (num ->> 'calm')::int, 'read_cap', (num ->> 'read_cap')::int - (num ->> 'calm')::int,
      'feel_cap', (num ->> 'feel_cap')::int - (num ->> 'calm')::int, 'key_pct', (num ->> 'key_pct')::int - (num ->> 'calm')::int, 'bridge_base', (num ->> 'bridge_base')::int - (num ->> 'calm')::int);
  end if;
  if r.status = 'room' and (p_act = 'key' or (p_act = 'pz' and p_arg ->> 'do' in ('pull', 'press', 'feel', 'step', 'listen', 'read', 'call')))
     and not coalesce((w ->> 'traps_off')::boolean, false) and not coalesce((w ->> 'boss')::boolean, false) and random() * 100 < (num ->> 'room_trap')::numeric then
    select g into t from jsonb_array_elements(ru -> 'traps') g where (g ->> 'from')::int <= (w ->> 'floor')::int order by -ln(greatest(random(), 1e-9)) / (g ->> 'w')::numeric limit 1;
    k := t ->> 'k';
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 발밑에서 딸깍 소리가 났다 — 「' || (t ->> 'name') || '」을(를) 밟았다! 이번 손길은 덫에 빼앗겼다.'));
    if k = 'mine' then
      perform public.world_bijang_say(p_run, jsonb_build_array('쾅! 바닥이 터져 ' || me.name || '의 체력 −' || public.world_well_room_dmg((num ->> 'mine_dmg')::int, coalesce((mw ->> 'armor')::int, 0)) || '.'));
      perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', (num ->> 'mine_dmg')::int, 'room', true));
      if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 덫에 모두 쓰러져 우물을 빠져나왔다.'));
      end if;
    elsif k = 'lure' then
      perform public.world_bijang_say(p_run, jsonb_build_array('사방의 물그늘에서 무언가가 우르르 몰려나왔다!'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('gk', 'lure'));
    else
      perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', k));
    end if;
    return;
  end if;

  if p_act = 'tick' then
    if r.status = 'end' then return; end if;
    if w ->> 'phase' = 'gather' then
      if now() >= (w ->> 'ends')::timestamptz then perform public.world_well_act_in(p_run, r.leader_id, 'go', '{}'::jsonb); end if;
      return;
    end if;
    if r.status = 'fight' then perform public.world_well_floor(p_run, 'after'); return; end if;
    for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
      if not public.world_bijang_here(m.owner_id, r.region_id) then perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', 'gone')); end if;
    end loop;
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'away', 'line', '모두 자리를 비워 우물 길이 닫혔다.')); return;
    end if;
    if r.leader_id not in (select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      update public.world_bijang_runs set leader_id = (select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null order by b.joined_at limit 1) where run_id = p_run;
    end if;
    if w ->> 'phase' = 'trap' and now() >= (w -> 'trap' ->> 'ends')::timestamptz then perform public.world_well_act_in(p_run, p_uid, 'trap_go', '{}'::jsonb); end if;
    if w ->> 'phase' = 'lock' and w -> 'lock' ->> 'ends' is not null and now() >= (w -> 'lock' ->> 'ends')::timestamptz then
      perform public.world_bijang_say(p_run, jsonb_build_array('숨이 막혀 더는 열쇠를 찾을 수 없다 — 문지기가 깨어났다.'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int, 'gk', 'gate'));
    end if;
    return;
  end if;

  if p_act = 'join' then
    if w ->> 'phase' <> 'gather' or now() >= (w ->> 'ends')::timestamptz then raise exception '이미 내려가기 시작한 우물 길입니다.'; end if;
    if me.owner_id is not null then raise exception '이미 함께하고 있습니다.'; end if;
    if not exists (select 1 from public.world_party_members pm where pm.party_id = r.party_id and pm.owner_id = p_uid) then raise exception '같은 파티원만 함께 내려갈 수 있습니다.'; end if;
    if (select count(*) from public.world_bijang_members where run_id = p_run) >= (ru ->> 'party_max')::int then raise exception '이미 % 명이 함께합니다.', ru ->> 'party_max'; end if;
    perform public.world_well_act_in(p_run, p_uid, 'ready', p_arg);
    insert into public.world_bijang_members(run_id, owner_id, name, is_owner, well)
    select p_run, p_uid, c.character_name, false, public.world_well_act_hand(p_uid, p_arg) from public.world_characters c where c.owner_id = p_uid;
    perform public.world_bijang_say(p_run, jsonb_build_array((select character_name from public.world_characters where owner_id = p_uid) || '이(가) 함께 내려가기로 했다.'));
    return;
  end if;

  if p_act = 'ready' then
    if (select level from public.world_characters where owner_id = p_uid) < (ru ->> 'lv')::int then raise exception 'Lv.%부터 우물에 들어갈 수 있습니다.', ru ->> 'lv'; end if;
    if not public.world_quest_done(p_uid, ru ->> 'quest') then raise exception '도해록 15장을 마친 뒤 우물에 들어갈 수 있습니다.'; end if;
    if not public.world_pfight_ready(p_uid, ru ->> 'region') then raise exception '우물 어귀(%)에 있어야 하고, 싸움·원정·이동·자율 중이거나 쓰러져 있으면 안 됩니다.', (select region_name from public.world_map_regions where region_id = ru ->> 'region'); end if;
    if exists (select 1 from public.world_bijang_members b join public.world_bijang_runs x on x.run_id = b.run_id
       where b.owner_id = p_uid and x.kind = 'well' and x.status <> 'end' and coalesce(b.well ->> 'out', 'fallen') = 'fallen' and x.run_id is distinct from p_run) then raise exception '이미 우물 길에 있습니다.'; end if;
    return;
  end if;

  if me.owner_id is null then raise exception '이 우물 길에 함께하지 않았습니다.'; end if;
  if r.status = 'end' then raise exception '이미 끝난 우물 길입니다.'; end if;

  if p_act = 'go' then
    if w ->> 'phase' <> 'gather' then return; end if;
    if p_uid <> r.leader_id then raise exception '함께 내려가기는 길잡이가 정합니다.'; end if;
    for m in select b.owner_id, b.well from public.world_bijang_members b where b.run_id = p_run order by b.joined_at loop
      perform pg_advisory_xact_lock(hashtext('yh-well-entry'), hashtext(m.owner_id::text));
      ok := true;
      begin perform public.world_well_act_in(p_run, m.owner_id, 'ready', '{}'::jsonb); exception when others then ok := false; end;
      if ok then
        update public.world_bijang_members set entered = true, day = today where run_id = p_run and owner_id = m.owner_id;
      else
        update public.world_bijang_members set well = well || '{"out": "none"}'::jsonb where run_id = p_run and owner_id = m.owner_id;
      end if;
    end loop;
    cnt := (select count(*) from public.world_bijang_members where run_id = p_run and entered);
    if cnt = 0 then
      update public.world_bijang_runs set status = 'end', result = 'none', ended_at = now(), well = well || '{"phase": "end"}'::jsonb where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('들어갈 수 있는 사람이 없어 우물 길이 닫혔다.'));
      return;
    end if;
    select min(coalesce((s.lap ->> 'stone')::int, 0)) into stone from public.world_bijang_members b left join public.world_well_state s on s.owner_id = b.owner_id
     where b.run_id = p_run and b.entered;
    stone := least(coalesce(stone, 0), greatest(0, coalesce((w ->> 'from')::int, stone)));
    stone := stone - stone % (ru ->> 'stone')::int;
    if coalesce((w ->> 'deep_go')::boolean, false) then
      if exists (select 1 from public.world_bijang_members b left join public.world_well_state s on s.owner_id = b.owner_id
         where b.run_id = p_run and b.entered and coalesce(s.deep, 0) < (ru -> 'deep_start' ->> 'need')::int) then
        w := w - 'deep_go';
        perform public.world_bijang_say(p_run, jsonb_build_array('아직 ' || (ru -> 'deep_start' ->> 'need') || '층 우두머리를 넘기지 못한 사람이 있어 ' || (ru -> 'deep_start' ->> 'floor') || '층부터 내려갈 수 없다.'));
      else
        stone := greatest(stone, (ru -> 'deep_start' ->> 'floor')::int - 1);
      end if;
    end if;
    for m in select b.owner_id, b.well from public.world_bijang_members b where b.run_id = p_run and b.entered loop
      insert into public.world_well_state(owner_id) values (m.owner_id) on conflict do nothing;
      select * into st from public.world_well_state where owner_id = m.owner_id for update;
      aura := least((ru -> 'aura' ->> 'max')::int, coalesce((m.well ->> 'aura')::int, 0) + st.aura_next);
      if coalesce((w ->> 'deep_go')::boolean, false) then
        aura := least((ru -> 'aura' ->> 'max')::int, (ru -> 'deep_start' ->> 'aura')::int + st.aura_next);
        m.well := m.well || jsonb_build_object('hand', coalesce(m.well -> 'hand', '[]'::jsonb) || (select coalesce(jsonb_agg(z.tk), '[]'::jsonb) from (
          (select q.tk from (select distinct p.tk from jsonb_array_elements_text(ru -> 'chest' -> 'pool' -> 'silver') p(tk)) q
            where coalesce((ru -> 'tool_from' ->> q.tk)::int, 1) <= stone + 1 and not coalesce(m.well -> 'hand', '[]'::jsonb) ? q.tk
            order by random() limit coalesce((ru -> 'deep_start' ->> 'path')::int, 0))
          union all
          (select q.tk from jsonb_object_keys(ru -> 'tools') q(tk) where coalesce((ru -> 'tool_from' ->> q.tk)::int, 1) <= stone + 1 and not coalesce(m.well -> 'hand', '[]'::jsonb) ? q.tk
            and not (ru -> 'chest' -> 'pool' -> 'silver') ? q.tk
           order by random() limit (ru -> 'deep_start' ->> 'tools')::int)) z));
        update public.world_bijang_members set well = well || jsonb_build_object('hand', m.well -> 'hand') where run_id = p_run and owner_id = m.owner_id;
      end if;
      update public.world_well_state set aura_next = 0, lap = lap || jsonb_build_object('stone', stone, 'hand', coalesce(m.well -> 'hand', '[]'::jsonb), 'aura', aura), updated_at = now() where owner_id = m.owner_id;
      update public.world_bijang_members set well = well || jsonb_build_object('aura', aura, 'aura0', aura = 0, 'blade', st.blade, 'armor', st.armor,
          'snap', (select jsonb_build_object('hp', c.health, 'mn', c.mental, 'sp', c.spiritual_power, 'er', c.erosion, 'down', c.downed_at,
            'st', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from public.world_character_statuses x where x.owner_id = c.owner_id))
            from public.world_characters c where c.owner_id = m.owner_id))
       where run_id = p_run and owner_id = m.owner_id;
    end loop;
    w := (w - 'ends') || jsonb_build_object('start', stone + 1, 'size', cnt);
    update public.world_bijang_runs set well = w where run_id = p_run;
    if w ? 'stance' and not coalesce((public.world_well_floor(p_run, 'stance') -> 'opts' -> (w ->> 'stance') ->> 'can')::boolean, false) then
      w := w - 'stance';
      update public.world_bijang_runs set well = w where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('함께 내려가는 직업으로는 고른 태세를 쓸 수 없어 풀었다.'));
    end if;
    perform public.world_bijang_say(p_run, jsonb_build_array(cnt || '명이 ' || (stone + 1) || '층부터 우물로 내려간다.'));
    perform public.world_well_floor(p_run, 'enter', public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', stone + 1)));
    return;
  end if;

  if p_act = 'stance' then
    raise exception '태세는 우물에 내려가기 전 어귀에서만 고를 수 있습니다.' using hint = 'stance_lobby';
  end if;

  if not me.entered or mw ->> 'out' is not null then raise exception '이 우물 길에서 이미 빠졌습니다.'; end if;

  if p_act = 'raise' then
    tu := (p_arg ->> 'uid')::uuid;
    select b.* into m from public.world_bijang_members b where b.run_id = p_run and b.owner_id = tu;
    if not found or m.well ->> 'out' is distinct from 'fallen' then raise exception '일으킬 동료가 아닙니다.'; end if;
    if r.status = 'fight' or r.fight_id is not null then raise exception '싸우는 동안에는 쓰러진 동료를 일으킬 수 없습니다. 싸움이 끝난 뒤 이 층을 넘기기 전에 일으키세요.' using hint = 'raise_fight'; end if;
    if (select job_key from public.world_characters where owner_id = p_uid) = any(array(select jsonb_array_elements_text(ru -> 'heal_jobs'))) and coalesce((mw ->> 'raised')::int, 0) <> (w ->> 'floor')::int then
      update public.world_bijang_members set well = well || jsonb_build_object('raised', (w ->> 'floor')::int) where run_id = p_run and owner_id = p_uid;
      t := jsonb_build_object('how', 'skill');
    else
      hand := coalesce(mw -> 'hand', '[]'::jsonb);
      if not hand ? 'feather' then raise exception '되살림 깃이 있어야 일으킬 수 있습니다(의무관·진법가는 층마다 한 번 깃 없이 일으킴).' using hint = 'raise_need'; end if;
      if cu ? 'bound' then raise exception '손이 묶여 깃을 쓸 수 없습니다.'; end if;
      if 'seal' = any(mon) then raise exception '봉한 물 — 이 층에서는 깃을 쓸 수 없습니다.'; end if;
      hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where o <> (select min(o2) from jsonb_array_elements_text(hand) with ordinality z2(x2, o2) where x2 = 'feather'));
      update public.world_bijang_members set well = well || jsonb_build_object('hand', hand) where run_id = p_run and owner_id = p_uid;
      t := jsonb_build_object('how', 'feather');
    end if;
    update public.world_bijang_members set well = (well - 'out') - 'fell' where run_id = p_run and owner_id = tu;
    update public.world_characters set health = (num ->> 'feather')::int, downed_at = null, updated_at = now() where owner_id = tu;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || case when t ->> 'how' = 'skill' then '손을 써서' else '되살림 깃을 태워' end || ' 쓰러진 ' || m.name || '을(를) 일으켰다(체력 ' || (num ->> 'feather') || ').'));
    return;
  end if;

  if p_act = 'trap_go' then
    if w ->> 'phase' <> 'trap' then return; end if;
    if 'tide_trap' = any(tg) then
      select b.owner_id into push from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null
        and not coalesce((b.well -> 'arm' ->> 'stake')::boolean, false) order by random() limit 1;
    end if;
    for m in select b.owner_id, b.name, b.well from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
      cell := coalesce((w -> 'trap' -> 'picks' ->> m.owner_id::text)::int, 1 + floor(random() * (num ->> 'trap_cells')::int)::int);
      if m.owner_id = push then
        cell := greatest(1, least((num ->> 'trap_cells')::int, cell + case when random() < 0.5 then -1 else 1 end));
        lines := lines || jsonb_build_array(m.name || ' · 밀물에 밀려 ' || cell || '번 칸으로 미끄러졌다.');
      end if;
      if (w -> 'trap' -> 'cells') @> to_jsonb(cell) then
        lines := lines || jsonb_build_array(m.name || ' · ' || cell || '번 칸 · 덫이 튀어 올랐다(체력 −' || public.world_well_room_dmg((num ->> 'trap_dmg')::int, coalesce((m.well ->> 'armor')::int, 0)) || ', 다음 층 싸움에서 받는 피해 +' || (num ->> 'trap_taken') || '%).');
        perform public.world_bijang_say(p_run, lines); lines := '[]'::jsonb;
        if (public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', m.owner_id, 'dmg', (num ->> 'trap_dmg')::int, 'room', true)) ->> 'alive')::boolean then
          update public.world_bijang_members set well = well || '{"trap_hit": true}'::jsonb where run_id = p_run and owner_id = m.owner_id;
        end if;
      else
        lines := lines || jsonb_build_array(m.name || ' · ' || cell || '번 칸 · 무사히 건넜다.');
      end if;
    end loop;
    update public.world_bijang_runs set well = jsonb_set(well, '{phase}', '"done"') where run_id = p_run;
    perform public.world_bijang_say(p_run, lines || jsonb_build_array('덫 칸은 ' || (select string_agg(x, '·') from jsonb_array_elements_text(w -> 'trap' -> 'cells') x) || '번이었다.'));
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층의 덫에 모두 쓰러져 우물을 빠져나왔다.'));
      return;
    end if;
    perform public.world_well_floor(p_run, 'clear');
    return;
  end if;

  if p_act = 'cell' then
    n := (p_arg ->> 'n')::int;
    if w ->> 'phase' <> 'trap' then raise exception '지금은 칸을 고를 때가 아닙니다.'; end if;
    if n is null or n not between 1 and (num ->> 'trap_cells')::int then raise exception '칸 번호가 맞지 않습니다.'; end if;
    if w -> 'trap' -> 'picks' ? p_uid::text then raise exception '이미 칸을 골랐습니다.'; end if;
    update public.world_bijang_runs set well = jsonb_set(well, array['trap', 'picks', p_uid::text], to_jsonb(n)) where run_id = p_run;
    if not exists (select 1 from public.world_bijang_members b, public.world_bijang_runs x where x.run_id = p_run and b.run_id = p_run and b.entered and b.well ->> 'out' is null
         and not (x.well -> 'trap' -> 'picks' ? b.owner_id::text)) then
      perform public.world_well_act_in(p_run, p_uid, 'trap_go', '{}'::jsonb);
    end if;
    return;
  end if;

  if p_act = 'key' then
    if w ->> 'phase' <> 'lock' then raise exception '지금은 열쇠를 찾을 때가 아닙니다.'; end if;
    if (w -> 'lock' ->> 'tries')::int >= (num ->> 'key_tries')::int then raise exception '더 찾을 곳이 없습니다. 문을 부수세요.'; end if;
    per := coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0);
    ok := random() * 100 < (num ->> 'key_pct')::numeric + per * (num ->> 'key_per')::numeric;
    w := jsonb_set(w, '{lock,tries}', to_jsonb((w -> 'lock' ->> 'tries')::int + 1));
    if ok then w := jsonb_set(w, '{lock,found}', to_jsonb((w -> 'lock' ->> 'found')::int + 1)); end if;
    update public.world_bijang_runs set well = w where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when ok then ' · 벽 틈에서 열쇠 조각을 찾았다(' || (w -> 'lock' ->> 'found') || '/' || (num ->> 'keys') || ').'
      else ' · 더듬던 벽 틈에서 날 선 돌이 튀었다(체력 −' || public.world_well_room_dmg((num ->> 'key_dmg')::int, coalesce((mw ->> 'armor')::int, 0)) || ').' end));
    if not ok then
      perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', (num ->> 'key_dmg')::int, 'room', true));
      if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층 잠긴 문 앞에서 모두 쓰러져 우물을 빠져나왔다.'));
      end if;
      return;
    end if;
    if (w -> 'lock' ->> 'found')::int >= (num ->> 'keys')::int then
      perform public.world_bijang_say(p_run, jsonb_build_array('조각을 맞추자 돌문이 열렸다.'));
      perform public.world_well_floor(p_run, 'clear');
    end if;
    return;
  end if;

  if p_act = 'force' then
    if w ->> 'phase' <> 'lock' then raise exception '지금은 문을 부술 때가 아닙니다.'; end if;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 돌문을 두드리자 문지기가 성나 깨어났다.'));
    perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int, 'gk', 'gate'));
    return;
  end if;

  if p_act = 'peek' then
    if w ->> 'phase' <> 'mimic' then raise exception '살필 상자가 없습니다.'; end if;
    i := (select count(*) from jsonb_object_keys(coalesce(w -> 'mimic' -> 'seen', '{}'::jsonb)) q where split_part(q, '#', 1) = p_uid::text);
    if i >= coalesce((w -> 'mimic' ->> 'tries')::int, 1) then raise exception '이미 살펴보았습니다.'; end if;
    if 'fog_mimic' = any(tg) then raise exception '안개가 짙어 살펴서는 알 수 없습니다. 거울이 있어야 합니다.'; end if;
    per := coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0);
    ok := random() * 100 < (num ->> 'peek_pct')::numeric + per * (num ->> 'peek_per')::numeric;
    w := jsonb_set(w, array['mimic', 'seen', p_uid::text || case when i > 0 then '#' || (i + 1) else '' end], 'true');
    if ok then w := jsonb_set(w, '{mimic,lit}', 'true'); end if;
    update public.world_bijang_runs set well = w where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when not ok then ' · 상자를 살폈지만 알 수 없었다.'
      when (w -> 'mimic' ->> 'is')::boolean then ' · 상자 뚜껑 틈으로 이빨이 보인다 — 흉내 상자다!' else ' · 상자는 그냥 상자다.' end));
    return;
  end if;

  if p_act in ('open', 'skip') then
    if w ->> 'phase' <> 'mimic' then raise exception '열 상자가 없습니다.'; end if;
    if p_act = 'skip' then
      update public.world_bijang_runs set well = well || '{"slid": true}'::jsonb where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('상자를 그대로 두고 지나갔다.'));
      perform public.world_well_floor(p_run, 'clear');
    elsif (w -> 'mimic' ->> 'is')::boolean then
      perform public.world_bijang_say(p_run, jsonb_build_array('상자가 입을 쩍 벌렸다 — 흉내 상자다!'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('mult', num ->> 'mimic_guard'));
    else
      perform public.world_bijang_say(p_run, jsonb_build_array('상자 안에 우물 도구가 들어 있었다.'));
      perform public.world_well_floor(p_run, 'clear');
      update public.world_bijang_members set well = well || '{"extra": 1}'::jsonb where run_id = p_run and entered and well ->> 'out' is null;
    end if;
    return;
  end if;

  if p_act = 'call' then
    if cu ? 'toad' then raise exception '두꺼비 몸으로는 할 수 없습니다.'; end if;
    if (r.status <> 'fight' or r.fight_id is null) and ('blur' = any(mon) or 'shadow' = any(mon)) and not coalesce((w ->> 'called')::boolean, false) then
      update public.world_bijang_runs set well = well || '{"called": true}'::jsonb where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 동료들의 이름을 또렷이 불렀다. 번진 이름이 다시 맺히고 물그림자가 걷혔다.'));
      return;
    end if;
    if r.status <> 'fight' or r.fight_id is null then raise exception '싸움 중에만 할 수 있습니다.'; end if;
    if not exists (select 1 from public.world_pfights f where f.fight_id = r.fight_id and f.status = 'fight' and f.turn_id = p_uid) then
      raise exception '내 차례에만 할 수 있습니다.'; end if;
    if not (ru -> 'sp') ? coalesce(p_arg ->> 'k', 'call') then raise exception '알 수 없는 행동입니다.'; end if;
    update public.world_bijang_runs set well = jsonb_set(well, '{callq}', coalesce(well -> 'callq', '{}'::jsonb) || jsonb_build_object(p_uid::text,
      jsonb_build_object('r', (select f.round from public.world_pfights f where f.fight_id = r.fight_id), 'k', coalesce(p_arg ->> 'k', 'call')))) where run_id = p_run;
    perform public.world_pfight_act(r.fight_id, case when coalesce(p_arg ->> 'k', 'call') = 'counter' then 'attack' else 'guard' end);
    return;
  end if;

  if p_act = 'untie' then
    tu := (p_arg ->> 'target')::uuid; k := p_arg ->> 'k';
    if tu is null or tu = p_uid then raise exception '내 몸의 상태는 동료가 풀어 줘야 합니다.'; end if;
    if cu ? 'toad' or cu ? 'bound' then raise exception '두꺼비거나 손이 묶여서는 남을 풀어 줄 수 없습니다.'; end if;
    if coalesce((mw ->> 'untied')::boolean, false) then raise exception '이 층에서는 이미 한 사람을 풀어 주었습니다.'; end if;
    if not coalesce((ru -> 'curses' -> k ->> 'mate')::boolean, false) then raise exception '동료가 풀어 줄 수 없는 상태입니다.'; end if;
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.owner_id = tu and b.entered and b.well ->> 'out' is null and coalesce(b.well -> 'cur', '{}'::jsonb) ? k) then
      raise exception '그 동료에게 걸린 상태가 아닙니다.'; end if;
    update public.world_bijang_members set well = well || jsonb_build_object('cur', (well -> 'cur') - k) where run_id = p_run and owner_id = tu;
    update public.world_bijang_members set well = well || '{"untied": true}'::jsonb where run_id = p_run and owner_id = p_uid;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || (select name from public.world_bijang_members where run_id = p_run and owner_id = tu) || '의 「' || (ru -> 'curses' -> k ->> 'name') || '」을(를) 풀어 주었다.'));
    return;
  end if;

  if p_act = 'pz' then
    if pz is null or w ->> 'phase' <> pz ->> 'k' then raise exception '지금 풀 방이 없습니다.'; end if;
    k := p_arg ->> 'do'; n := (p_arg ->> 'n')::int;
    if k in ('pull', 'press', 'feel', 'step', 'listen', 'read', 'call') and (cu ? 'toad' or cu ? 'heavy') then
      raise exception '%', case when cu ? 'toad' then '두꺼비 몸으로는 방 사물을 다룰 수 없습니다.' else '몸이 무거워 방 사물을 당기거나 누를 수 없습니다.' end; end if;
    if k in ('listen', 'read', 'feel') and cu ? 'blind' then raise exception '눈이 멀어 낌새를 살필 수 없습니다.'; end if;
    if pz ->> 'k' = 'sluice' then
      if k = 'listen' then
        i := (select count(*) from jsonb_object_keys(coalesce(pz -> 'heard', '{}'::jsonb)) q where split_part(q, '#', 1) = p_uid::text);
        if i >= coalesce((pz ->> 'tries')::int, 1) then raise exception '이미 귀를 기울였습니다.'; end if;
        ok := random() * 100 < least((num ->> 'listen_cap')::numeric, coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0));
        j := (pz -> 'sec' -> 'order' ->> (pz ->> 'step')::int)::int;
        if ok and 'echo_sluice' = any(tg) and random() < 0.5 then j := 1 + (j + floor(random() * 2)::int) % (num ->> 'gates')::int; end if;
        pz := jsonb_set(pz, array['heard', p_uid::text || case when i > 0 then '#' || (i + 1) else '' end], jsonb_build_object('step', (pz ->> 'step')::int, 'gate', case when ok then j end));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when ok then ' · 물소리에 귀를 기울였다. 어느 수문 뒤에서 물이 우는지 들렸다.' else ' · 귀를 기울였지만 물소리가 뒤섞여 알 수 없었다.' end));
      elsif k = 'pull' then
        if n is null or n not between 1 and (num ->> 'gates')::int then raise exception '수문 번호가 맞지 않습니다.'; end if;
        if n = (pz -> 'sec' -> 'order' ->> (pz ->> 'step')::int)::int then
          pz := jsonb_set(pz, '{step}', to_jsonb((pz ->> 'step')::int + 1));
          update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 수문이 덜컹 열려 물이 한 단 빠졌다(' || (pz ->> 'step') || '/' || (num ->> 'gates') || ').'));
          if (pz ->> 'step')::int >= (num ->> 'gates')::int then
            perform public.world_bijang_say(p_run, jsonb_build_array('수문이 차례로 열려 물이 모두 빠졌다.'));
            perform public.world_well_floor(p_run, 'clear');
          end if;
        else
          pz := jsonb_set(pz, '{rise}', to_jsonb((pz ->> 'rise')::int + 1));
          update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 수문은 틀렸다. 물이 한 단 차올랐다(' || (pz ->> 'rise') || '/' || (num ->> 'rise_max') || ').'));
          if (pz ->> 'rise')::int >= (num ->> 'rise_max')::int then
            perform public.world_bijang_say(p_run, jsonb_build_array('물이 가득 차 모두 떠밀려 넘어갔다.'));
            perform public.world_well_floor(p_run, 'curse', jsonb_build_object('k', 'heavy'));
            perform public.world_well_floor(p_run, 'curse', jsonb_build_object('k', 'more'));
            perform public.world_well_floor(p_run, 'clear');
          end if;
        end if;
      elsif k = 'force' then
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 앞장서 모두 차오르는 물을 헤엄쳐 건넜다.'));
        perform public.world_well_floor(p_run, 'curse', jsonb_build_object('k', 'lose_aura'));
        perform public.world_well_floor(p_run, 'clear');
      else raise exception '수문 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'tablet' then
      if k = 'read' then
        i := (select count(*) from jsonb_object_keys(coalesce(pz -> 'read', '{}'::jsonb)) q where split_part(q, '#', 1) = p_uid::text);
        if i >= coalesce((pz ->> 'tries')::int, 1) then raise exception '이미 살펴 읽었습니다.'; end if;
        ok := random() * 100 < least((num ->> 'read_cap')::numeric, coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0));
        select g into j from generate_series(1, jsonb_array_length(pz -> 'names')) g where g <> (pz -> 'sec' ->> 'true')::int and not (pz -> 'gone') @> to_jsonb(g) order by random() limit 1;
        pz := jsonb_set(pz, array['read', p_uid::text || case when i > 0 then '#' || (i + 1) else '' end], 'true');
        if ok and j is not null then pz := jsonb_set(pz, '{gone}', (pz -> 'gone') || to_jsonb(j)); end if;
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when ok and j is not null then ' · 이끼를 걷어 보니 「' || (pz -> 'names' ->> (j - 1)) || '」은(는) 나중에 덧새긴 가짜였다.' else ' · 돌판을 살폈지만 알아낸 것이 없다.' end));
      elsif k = 'call' then
        if n is null or n not between 1 and jsonb_array_length(pz -> 'names') or (pz -> 'gone') @> to_jsonb(n) then raise exception '부를 수 없는 이름입니다.'; end if;
        if n = (pz -> 'sec' ->> 'true')::int then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 「' || (pz -> 'names' ->> (n - 1)) || '」을(를) 부르자 돌판이 물러나며 길이 열렸다.'));
          perform public.world_well_floor(p_run, 'clear');
        else
          pz := jsonb_set(pz, '{gone}', (pz -> 'gone') || to_jsonb(n));
          update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
          v := least((num ->> 'will_cap')::numeric, coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'willpower')::numeric, 0));
          if random() * 100 < v then
            perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 「' || (pz -> 'names' ->> (n - 1)) || '」은(는) 틀린 이름이었다. 몸이 오그라들려 했지만 제 이름을 붙잡고 버텼다.'));
          else
            perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 「' || (pz -> 'names' ->> (n - 1)) || '」은(는) 틀린 이름이었다.'));
            perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', case when (w ->> 'floor')::int >= 101 then 'toad' else 'frail' end));
          end if;
        end if;
      elsif k = 'skip' then
        perform public.world_bijang_say(p_run, jsonb_build_array('돌판을 두고 옆 물길로 돌아 지나갔다.'));
        perform public.world_well_floor(p_run, 'curse', jsonb_build_object('k', 'more'));
        perform public.world_well_floor(p_run, 'clear');
      else raise exception '돌판 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'plates' then
      if k = 'stand' then
        if n is null or n not between 0 and 2 then raise exception '발판 번호가 맞지 않습니다.'; end if;
        pz := jsonb_set(pz, '{on}', case when n = 0 then (pz -> 'on') - p_uid::text else (pz -> 'on') || jsonb_build_object(p_uid::text, n) end);
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
      elsif k = 'lay' then
        if n is null or n not between 1 and 2 then raise exception '발판 번호가 맞지 않습니다.'; end if;
        k := p_arg ->> 'tool'; hand := coalesce(mw -> 'hand', '[]'::jsonb);
        if not hand ? k then raise exception '손에 없는 도구입니다.'; end if;
        if cu ? 'toad' or cu ? 'bound' then raise exception '지금은 도구를 내려놓을 수 없습니다.'; end if;
        if k = 'stake' and coalesce(mw -> 'used', '[]'::jsonb) ? 'stake' then raise exception '쇠말뚝은 이 층에서 이미 썼습니다.'; end if;
        pz := jsonb_set(pz, '{lay}', jsonb_set(pz -> 'lay', array[(n - 1)::text], to_jsonb((pz -> 'lay' ->> (n - 1))::int + case when k = 'stake' then 2 else 1 end)));
        pz := jsonb_set(pz, '{laid}', (pz -> 'laid') || jsonb_build_object('k', k, 'n', n, 'by', me.name));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        if k = 'stake' then
          update public.world_bijang_members set well = jsonb_set(well, '{used}', coalesce(well -> 'used', '[]'::jsonb) || '"stake"'::jsonb) where run_id = p_run and owner_id = p_uid;
        else
          update public.world_bijang_members set well = jsonb_set(well, '{hand}', (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(well -> 'hand') with ordinality z(x, o)
            where o <> (select min(o2) from jsonb_array_elements_text(well -> 'hand') with ordinality z2(x2, o2) where x2 = k))) where run_id = p_run and owner_id = p_uid;
        end if;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 발판에 ' || (tools -> k ->> 'name') || '을(를) ' || case when k = 'stake' then '박았다.' else '올려놓았다.' end));
      elsif k = 'press' then
        if (select count(*) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and pz -> 'on' ? b.owner_id::text) = 0
           and (pz -> 'lay' ->> 0)::int + (pz -> 'lay' ->> 1)::int = 0 then raise exception '아무도 발판에 서지 않았습니다.'; end if;
        select coalesce(sum(case when (pz -> 'on' ->> b.owner_id::text)::int = 1 then case when coalesce(b.well -> 'cur', '{}'::jsonb) ? 'heavy' then 2 else 1 end else 0 end), 0),
               coalesce(sum(case when (pz -> 'on' ->> b.owner_id::text)::int = 2 then case when coalesce(b.well -> 'cur', '{}'::jsonb) ? 'heavy' then 2 else 1 end else 0 end), 0)
          into n, j from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null;
        n := n + (pz -> 'lay' ->> 0)::int; j := j + (pz -> 'lay' ->> 1)::int;
        if n = (pz -> 'need' ->> 0)::int and j = (pz -> 'need' ->> 1)::int then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 단추를 누르자 발판 둘이 나란히 가라앉으며 문이 열렸다.'));
          perform public.world_well_floor(p_run, 'clear');
        else
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 단추를 눌렀지만 무게가 맞지 않았다(' || n || '·' || j || ' / ' || (pz -> 'need' ->> 0) || '·' || (pz -> 'need' ->> 1) || ').'));
          for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and pz -> 'on' ? b.owner_id::text loop
            perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', m.owner_id, 'k', 'small'));
          end loop;
        end if;
      elsif k = 'force' then
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 돌문을 두드리자 문지기가 성나 깨어났다.'));
        perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int, 'gk', 'gate'));
      else raise exception '발판 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'bridge' then
      if k = 'cross' then
        if pz -> 'done' ? p_uid::text then raise exception '이미 건넜습니다.'; end if;
        v := (num ->> 'bridge_base')::numeric + coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'agility')::numeric, 0) * (num ->> 'bridge_agi')::numeric
          + coalesce((pz -> 'pulled' ->> p_uid::text)::int, 0) * (num ->> 'bridge_pull')::numeric
          + case when coalesce((mw -> 'arm' ->> 'stake')::boolean, false) then (num ->> 'bridge_stake')::numeric else 0 end
          - case when cu ? 'heavy' then (num ->> 'bridge_heavy')::numeric else 0 end - case when 'tide_bridge' = any(tg) then (num ->> 'bridge_tide')::numeric else 0 end;
        ok := coalesce((pz ->> 'lit')::boolean, false) or random() * 100 < least((num ->> 'bridge_cap')::numeric, v);
        pz := jsonb_set(pz, array['done', p_uid::text], to_jsonb(case when ok then 'ok' else 'fell' end));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        if ok then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 디딤돌을 사뿐히 건넜다.'));
        else
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 발이 미끄러져 물살에 떠내려갔다가 겨우 건너편 기슭을 붙잡았다' || case when coalesce((pz ->> 'tied')::boolean, false) then '(묶은 줄 덕에 도구는 지켰다).' else '.' end));
          if not coalesce((pz ->> 'tied')::boolean, false) then perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', 'lose_tool')); end if;
          perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', (num ->> 'bridge_dmg')::int, 'room', true));
        end if;
        select well -> 'pz' into pz from public.world_bijang_runs where run_id = p_run;
        if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and not pz -> 'done' ? b.owner_id::text) then
          if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
            perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층 다리에서 모두 쓰러져 우물을 빠져나왔다.'));
          else
            perform public.world_bijang_say(p_run, jsonb_build_array('모두 다리를 건넜다.'));
            perform public.world_well_floor(p_run, 'clear');
          end if;
        end if;
      elsif k = 'help' then
        tu := (p_arg ->> 'target')::uuid;
        if pz -> 'done' ->> p_uid::text is distinct from 'ok' then raise exception '먼저 무사히 건너야 끌어 줄 수 있습니다.'; end if;
        if pz -> 'helped' ? p_uid::text then raise exception '이미 한 사람을 끌어 주었습니다.'; end if;
        if tu is null or pz -> 'done' ? tu::text or not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.owner_id = tu and b.entered and b.well ->> 'out' is null) then
          raise exception '끌어 줄 사람이 아닙니다.'; end if;
        pz := jsonb_set(jsonb_set(pz, array['helped', p_uid::text], 'true'), array['pulled', tu::text], to_jsonb(coalesce((pz -> 'pulled' ->> tu::text)::int, 0) + 1));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 건너편에서 손을 뻗어 ' || (select name from public.world_bijang_members where run_id = p_run and owner_id = tu) || '을(를) 끌어 줄 채비를 했다.'));
      else raise exception '다리 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'dark' and k = 'force' then
      perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 어둠 속 벽을 더듬다 문을 밀어젖히자 문지기가 깨어났다.'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int, 'gk', 'gate'));
    elsif pz ->> 'k' = 'dark' then
      if n is null or n not between 1 and (pz ->> 'n')::int then raise exception '손잡이 번호가 맞지 않습니다.'; end if;
      if (pz -> 'pulled') @> to_jsonb(n) then raise exception '이미 당긴 손잡이입니다.'; end if;
      if k = 'feel' then
        if 'fog_dark' = any(tg) then raise exception '안개가 짙어 손끝으로는 알 수 없습니다.'; end if;
        if coalesce((pz -> 'felt' ->> p_uid::text)::int, 0) >= (num ->> 'feels')::int * coalesce((pz ->> 'tries')::int, 1) then raise exception '더 더듬을 수 없습니다(사람마다 %번).', (num ->> 'feels')::int * coalesce((pz ->> 'tries')::int, 1); end if;
        ok := random() * 100 < least((num ->> 'feel_cap')::numeric, coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0));
        pz := jsonb_set(pz, array['felt', p_uid::text], to_jsonb(coalesce((pz -> 'felt' ->> p_uid::text)::int, 0) + 1));
        if ok then pz := jsonb_set(pz, array['info', n::text], to_jsonb(case when (pz -> 'sec' -> 'traps') @> to_jsonb(n) then 'trap' else 'safe' end)); end if;
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 손잡이를 더듬었다' || case when not ok then '. 알 수 없었다.' when (pz -> 'sec' -> 'traps') @> to_jsonb(n) then '. 뒤에서 무언가 숨어 기다리는 느낌이다 — 덫이다.' else '. 덫은 아닌 것 같다.' end));
      elsif k = 'pull' then
        pz := jsonb_set(pz, '{pulled}', (pz -> 'pulled') || to_jsonb(n));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        if n = (pz -> 'sec' ->> 'right')::int then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || n || '번 손잡이를 당기자 어둠 저편에서 문이 열렸다.'));
          perform public.world_well_floor(p_run, 'clear');
        elsif (pz -> 'sec' -> 'traps' ->> 0)::int = n or (pz -> 'sec' -> 'traps' ->> 1)::int = n then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 손잡이는 덫이었다!'));
          perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', case when (pz -> 'sec' -> 'traps' ->> 0)::int = n then 'bound' else 'blind' end));
        else
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 손잡이는 헛것이었다.'));
        end if;
      else raise exception '손잡이 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'mirror' then
      if k = 'step' then
        if p_arg ->> 'dir' not in ('left', 'right', 'up', 'down') then raise exception '디딜 곳이 맞지 않습니다.'; end if;
        if pz ->> 'last' = p_uid::text and (select count(*) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) > 1 then
          raise exception '한 사람이 잇달아 디딜 수 없습니다. 동료와 번갈아 디디세요.'; end if;
        if p_arg ->> 'dir' = pz -> 'sec' -> 'seq' ->> (pz ->> 'step')::int then
          pz := jsonb_set(jsonb_set(pz, '{step}', to_jsonb((pz ->> 'step')::int + 1)), '{last}', to_jsonb(p_uid::text));
          update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 물거울 위를 바르게 디뎠다(' || (pz ->> 'step') || '/' || jsonb_array_length(pz -> 'sec' -> 'seq') || ').'));
          if (pz ->> 'step')::int >= jsonb_array_length(pz -> 'sec' -> 'seq') then
            perform public.world_bijang_say(p_run, jsonb_build_array('물거울이 잔잔해지며 길이 드러났다.'));
            perform public.world_well_floor(p_run, 'clear');
          end if;
        else
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 그림자를 그대로 따라 디뎠다 — 물그림자가 거울 밖으로 걸어 나왔다!'));
          perform public.world_well_floor(p_run, 'spawn', '{"fail": true}'::jsonb);
        end if;
      elsif k = 'skip' then
        perform public.world_well_floor(p_run, 'clear', jsonb_build_object('lost', true));
      else raise exception '물거울 방에서 할 수 없는 일입니다.'; end if;
    end if;
    return;
  end if;

  if p_act = 'guard' then
    if w ->> 'phase' <> 'pick' then raise exception '지금은 파수꾼을 고를 때가 아닙니다.'; end if;
    select g into t from jsonb_array_elements(w -> 'pick') g where (g ->> 'i')::int = (p_arg ->> 'i')::int;
    if t is null then raise exception '없는 파수꾼입니다.'; end if;
    tl := ru -> 'pick' -> 'dangers' -> (t ->> 'danger');
    update public.world_bijang_runs set well = well || jsonb_build_object('danger', t ->> 'danger') where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || (t ->> 'name') || '에게 다가섰다.'));
    perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('mon', t ->> 'mon', 'gk', 'elite', 'sigd', t -> 'sigd', 'pre', t -> 'pre', 'd_hp', tl ->> 'hp', 'd_atk', tl ->> 'atk'));
    return;
  end if;

  if p_act in ('box_peek', 'box_open') then
    i := (p_arg ->> 'i')::int;
    t := w -> 'boxes' -> i;
    if r.status <> 'room' or w ->> 'phase' not in ('pick', 'chest') or w ? 'mim' then raise exception '지금은 상자를 다룰 때가 아닙니다.'; end if;
    if t is null or coalesce((t ->> 'open')::boolean, false) then raise exception '열 상자가 없습니다.'; end if;
    k := t ->> 't';
    if p_act = 'box_peek' then
      if t -> 'seen' ? p_uid::text then raise exception '이미 살펴보았습니다.'; end if;
      if coalesce((t ->> 'lit')::boolean, false) then raise exception '이미 속을 알아낸 상자입니다.'; end if;
      if 'fog' = any(mon) then raise exception '안개가 짙어 살펴서는 알 수 없습니다. 거울이 있어야 합니다.'; end if;
      per := coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0);
      ok := random() * 100 < (num ->> 'peek_pct')::numeric + per * (num ->> 'peek_per')::numeric;
      t := jsonb_set(t, array['seen', p_uid::text], 'true');
      if ok then t := t || '{"lit": true}'::jsonb; end if;
      update public.world_bijang_runs set well = jsonb_set(well, array['boxes', i::text], t) where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || (ru -> 'chest' -> 'names' ->> k) || case when not ok then '를 살폈지만 알 수 없었다.'
        when (t ->> 'm')::boolean then ' 뚜껑 틈으로 이빨이 보인다 — 흉내 상자다!' else '는 그냥 상자다.' end));
      return;
    end if;
    if exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and jsonb_typeof(b.well -> 'offer') = 'array') then
      raise exception '먼저 열어 둔 상자에서 챙길 것을 고르세요.';
    end if;
    w := jsonb_set(w, array['boxes', i::text, 'open'], 'true');
    if (t ->> 'm')::boolean then
      w := w || jsonb_build_object('mim', jsonb_build_object('i', i, 'phase', w -> 'phase', 'fought', coalesce((w ->> 'fought')::boolean, false))
        || case when w ? 'pick' then jsonb_build_object('pick', w -> 'pick') else '{}'::jsonb end);
      update public.world_bijang_runs set well = w where run_id = p_run;
      if k = 'gold' then
        perform public.world_bijang_say(p_run, jsonb_build_array('금 상자가 입을 쩍 벌렸다 — 흉내 상자다! 앙심 어린 소리가 상자를 연 ' || me.name || '에게 들러붙는다.'));
        perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', 'grudge', 'nofail', true));
      else
        perform public.world_bijang_say(p_run, jsonb_build_array((ru -> 'chest' -> 'names' ->> k) || '가 입을 쩍 벌렸다 — 흉내 상자다!'));
      end if;
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('gk', case when k = 'bronze' then 'mimic_b' else 'mimic' end));
      return;
    end if;
    update public.world_bijang_runs set well = w where run_id = p_run;
    if k = 'silver' and random() * 100 < (num ->> 'boom')::numeric then
      perform public.world_bijang_say(p_run, jsonb_build_array('은 상자가 열리자마자 터졌다! 모두 체력 −' || (num ->> 'boom_dmg') || '(우물 갑만큼 덜).'));
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
        perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', m.owner_id, 'dmg', (num ->> 'boom_dmg')::int, 'room', true));
      end loop;
      if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 터진 상자에 모두 쓰러져 우물을 빠져나왔다.'));
      end if;
      return;
    end if;
    update public.world_bijang_members set well = well || jsonb_build_object('offer', public.world_well_chest_offer(ru, k, (w ->> 'floor')::int),
        'tk', coalesce((well ->> 'tk')::int, 0) + coalesce((ru -> 'chest' -> 'tk' ->> k)::int, 0),
      'aura', least((ru -> 'aura' ->> 'max')::int, coalesce((well ->> 'aura')::int, 0) + coalesce((ru -> 'chest' -> 'aura' ->> k)::int, 0)))
     where run_id = p_run and entered and well ->> 'out' is null;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || (ru -> 'chest' -> 'names' ->> k) || '를 열었다. 저마다 하나씩 챙길 수 있다(징표 +' || coalesce(ru -> 'chest' -> 'tk' ->> k, '0') || ').'));
    if k = 'silver' and random() * 100 < (ru -> 'temper' ->> 'chest_pct')::numeric then
      j := case when random() < 0.5 then 0 else 1 end;
      update public.world_well_state s set blade = least((ru -> 'temper' ->> 'max')::int, blade + case when j = 0 then 1 else 0 end),
          armor = least((ru -> 'temper' ->> 'max')::int, armor + case when j = 1 then 1 else 0 end), updated_at = now()
       from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      update public.world_bijang_members b set well = b.well || jsonb_build_object('blade', s.blade, 'armor', s.armor)
       from public.world_well_state s where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      perform public.world_bijang_say(p_run, jsonb_build_array('상자 바닥에 우물 물이 고여 있었다 — 모두의 ' || case when j = 0 then '우물 날' else '우물 갑' end || '이 한 단계 벼려졌다.'));
    end if;
    return;
  end if;

  if p_act in ('chest_open', 'chest_skip') then
    if w ->> 'phase' <> 'chest' or jsonb_typeof(w -> 'chest') <> 'object' or coalesce((w -> 'chest' ->> 'open')::boolean, false) then raise exception '열 상자가 없습니다.'; end if;
    k := w -> 'chest' ->> 'tier';
    update public.world_bijang_runs set well = jsonb_set(well, '{chest,open}', 'true') where run_id = p_run;
    if p_act = 'chest_skip' then
      perform public.world_bijang_say(p_run, jsonb_build_array((ru -> 'chest' -> 'names' ->> k) || '를 열지 않고 두기로 했다.'));
      return;
    end if;
    if k = 'silver' and random() * 100 < (num ->> 'boom')::numeric then
      perform public.world_bijang_say(p_run, jsonb_build_array('은 상자가 열리자마자 터졌다! 모두 체력 −' || (num ->> 'boom_dmg') || '(우물 갑만큼 덜).'));
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
        perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', m.owner_id, 'dmg', (num ->> 'boom_dmg')::int, 'room', true));
      end loop;
      if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 터진 상자에 모두 쓰러져 우물을 빠져나왔다.'));
      end if;
      return;
    end if;
    if k = 'gold' and random() * 100 < (num ->> 'mimic_gold')::numeric then
      update public.world_bijang_runs set well = jsonb_set(well, '{chest,mimic}', 'true') where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('금 상자가 입을 쩍 벌렸다 — 흉내 상자다! 앙심 어린 소리가 상자를 연 ' || me.name || '에게 들러붙는다.'));
      perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', 'grudge', 'nofail', true));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('mult', num ->> 'mimic_guard'));
      return;
    end if;
    update public.world_bijang_members set well = well || jsonb_build_object('offer', public.world_well_chest_offer(ru, k, (w ->> 'floor')::int),
        'tk', coalesce((well ->> 'tk')::int, 0) + coalesce((ru -> 'chest' -> 'tk' ->> k)::int, 0),
      'aura', least((ru -> 'aura' ->> 'max')::int, coalesce((well ->> 'aura')::int, 0) + coalesce((ru -> 'chest' -> 'aura' ->> k)::int, 0)))
     where run_id = p_run and entered and well ->> 'out' is null;
    perform public.world_bijang_say(p_run, jsonb_build_array((ru -> 'chest' -> 'names' ->> k) || '를 열었다. 저마다 하나씩 챙길 수 있다.'));
    if k = 'silver' and random() * 100 < (ru -> 'temper' ->> 'chest_pct')::numeric then
      j := case when random() < 0.5 then 0 else 1 end;
      update public.world_well_state s set blade = least((ru -> 'temper' ->> 'max')::int, blade + case when j = 0 then 1 else 0 end),
          armor = least((ru -> 'temper' ->> 'max')::int, armor + case when j = 1 then 1 else 0 end), updated_at = now()
       from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      update public.world_bijang_members b set well = b.well || jsonb_build_object('blade', s.blade, 'armor', s.armor)
       from public.world_well_state s where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      perform public.world_bijang_say(p_run, jsonb_build_array('상자 바닥에 우물 물이 고여 있었다 — 모두의 ' || case when j = 0 then '우물 날' else '우물 갑' end || '이 한 단계 벼려졌다.'));
    end if;
    return;
  end if;

  if p_act = 'pick' or p_act = 'pass' then
    if jsonb_typeof(mw -> 'offer') is distinct from 'array' then raise exception '고를 상자가 없습니다.'; end if;
    hand := coalesce(mw -> 'hand', '[]'::jsonb);
    if p_act = 'pick' then
      k := p_arg ->> 'tool';
      if not (mw -> 'offer') ? k then raise exception '상자에 없는 도구입니다.'; end if;
      if p_arg ->> 'drop' is not null then
        if not hand ? (p_arg ->> 'drop') then raise exception '버릴 도구가 손에 없습니다.'; end if;
        hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where o <> (select min(o2) from jsonb_array_elements_text(hand) with ordinality z2(x2, o2) where x2 = p_arg ->> 'drop'));
      end if;
      if jsonb_array_length(hand) >= (ru ->> 'slots')::int then raise exception '도구 칸 %개가 찼습니다. 버릴 도구를 고르세요.', ru ->> 'slots'; end if;
      if (select count(*) from jsonb_array_elements_text(hand) h where h = k) >= (ru ->> 'stack')::int then raise exception '같은 도구는 %개까지 들 수 있습니다. 하나를 버리거나 다른 도구를 고르세요.', ru ->> 'stack'; end if;
      hand := hand || to_jsonb(k);
      insert into public.world_well_state(owner_id) values (p_uid) on conflict do nothing;
      update public.world_well_state set box = case when box ? k then box else box || to_jsonb(k) end, updated_at = now() where owner_id = p_uid;
      perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 상자에서 ' || (tools -> k ->> 'name') || '을(를) 챙겼다.'));
    end if;
    update public.world_bijang_members set well = well || jsonb_build_object('hand', hand,
      'offer', case when coalesce((well ->> 'extra')::int, 0) > 0 then (select jsonb_agg(q) from (select q from jsonb_object_keys(tools) q order by random() limit (ru ->> 'offer')::int) z) end,
      'extra', greatest(0, coalesce((well ->> 'extra')::int, 0) - 1)) where run_id = p_run and owner_id = p_uid;
    return;
  end if;

  if p_act = 'swap' then
    if w ->> 'phase' <> 'rest' then raise exception '쉬는 방에서만 도구를 바꿀 수 있습니다.'; end if;
    if coalesce((mw ->> 'swapped')::boolean, false) then raise exception '이 쉬는 방에서는 이미 바꾸었습니다.'; end if;
    hand := coalesce(mw -> 'hand', '[]'::jsonb);
    select coalesce(box, '[]'::jsonb) into tl from public.world_well_state where owner_id = p_uid;
    if not coalesce(tl, '[]'::jsonb) ? (p_arg ->> 'take') then raise exception '도구함에 없는 도구입니다.'; end if;
    if p_arg ->> 'drop' is not null then
      if not hand ? (p_arg ->> 'drop') then raise exception '버릴 도구가 손에 없습니다.'; end if;
      hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where o <> (select min(o2) from jsonb_array_elements_text(hand) with ordinality z2(x2, o2) where x2 = p_arg ->> 'drop'));
    end if;
    if jsonb_array_length(hand) >= (ru ->> 'slots')::int then raise exception '도구 칸이 찼습니다. 버릴 도구를 고르세요.'; end if;
    if (select count(*) from jsonb_array_elements_text(hand) h where h = p_arg ->> 'take') >= (ru ->> 'stack')::int then raise exception '같은 도구는 %개까지 들 수 있습니다.', ru ->> 'stack'; end if;
    update public.world_bijang_members set well = well || jsonb_build_object('hand', hand || to_jsonb(p_arg ->> 'take'), 'swapped', true) where run_id = p_run and owner_id = p_uid;
    return;
  end if;

  if p_act = 'burn' then
    k := p_arg ->> 'mech';
    if coalesce((w ->> 'boss')::boolean, false) then raise exception '우두머리 방에서는 기운을 태울 수 없습니다.'; end if;
    if not k = any(mon) or not (ru -> 'mechs') ? k then raise exception '지금 걸린 수법이 아닙니다.'; end if;
    seg := (w ->> 'floor')::int / 10;
    if coalesce((w ->> 'burn_seg')::int, -1) = seg then raise exception '이 쉼돌 구간에서는 이미 기운을 태웠습니다.'; end if;
    if coalesce((mw ->> 'aura')::int, 0) < (ru -> 'aura' ->> 'burn')::int then raise exception '우물 기운이 % 겹 있어야 합니다.', ru -> 'aura' ->> 'burn'; end if;
    update public.world_bijang_runs set well = well || jsonb_build_object('off', coalesce(well -> 'off', '[]'::jsonb) || to_jsonb(k), 'burn_seg', seg) where run_id = p_run;
    update public.world_bijang_members set well = well || jsonb_build_object('aura', (well ->> 'aura')::int - (ru -> 'aura' ->> 'burn')::int) where run_id = p_run and owner_id = p_uid;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 우물 기운 ' || (ru -> 'aura' ->> 'burn') || '겹을 태워 「' || (ru -> 'mechs' -> k ->> 'name') || '」을(를) 껐다.'));
    return;
  end if;

  if p_act = 'use' then
    k := p_arg ->> 'tool';
    hand := coalesce(mw -> 'hand', '[]'::jsonb);
    if not hand ? k then raise exception '손에 없는 도구입니다.'; end if;
    if cu ? 'toad' and k <> 'incense' then raise exception '두꺼비 몸으로는 정화 향 밖의 도구를 쥘 수 없습니다.'; end if;
    if cu ? 'bound' then raise exception '손이 묶여 도구를 쓸 수 없습니다.'; end if;
    if 'seal' = any(mon) and k <> 'clearw' then raise exception '봉한 물 — 이 층에서는 맑게 하는 물 말고는 물품·도구를 쓸 수 없습니다.'; end if;
    if k = 'spring' and r.status <> 'fight' then raise exception '우물 샘물은 싸움에서 마십니다.'; end if;
    tl := tools -> k;
    if tl ->> 'use' = 'floor' and coalesce(mw -> 'used', '[]'::jsonb) ? k then raise exception '이 층에서는 이미 썼습니다(층마다 한 번).'; end if;
    if w ->> 'phase' in ('gather', 'end') then raise exception '우물에 들어선 뒤에 쓸 수 있습니다.'; end if;
    if k = 'bell' and r.status <> 'fight' then raise exception '파수꾼과 싸울 때 쓰는 도구입니다.'; end if;
    if k = 'bell' and 'nopush' = any(mon) then raise exception '고인 물 — 종소리가 물에 먹혀 파수꾼이 흔들리지 않습니다.'; end if;
    if k = 'rope' and r.status <> 'fight' and w ->> 'phase' <> 'bridge' then raise exception '싸움이나 흐르는 다리에서 쓰는 도구입니다.'; end if;
    if k = 'water' and (r.status = 'fight' or coalesce((w ->> 'boss')::boolean, false) or not (w ->> 'phase' in ('trap', 'lock', 'mimic') or (ru -> 'rooms') ? (w ->> 'phase'))) then
      raise exception '여는 물은 싸움이 없는 방에서 씁니다.'; end if;
    if k = 'thread' and r.status = 'fight' then raise exception '길 찾는 실은 싸움 밖에서 씁니다.'; end if;
    if k = 'haze' and (r.status <> 'fight' or coalesce((w ->> 'boss')::boolean, false)) then raise exception '요기 흐리기는 우두머리가 아닌 요괴와 싸울 때 씁니다.'; end if;
    if k = 'ebb' and r.status = 'fight' then raise exception '요기 줄이기는 싸움 밖에서 씁니다.'; end if;
    if tl ? 'off' then
      update public.world_bijang_runs set well = well || jsonb_build_object('off', coalesce(well -> 'off', '[]'::jsonb) || (tl -> 'off'),
        'shown', coalesce((well ->> 'shown')::boolean, false) or k = 'lamp', 'reveal', coalesce((well ->> 'reveal')::boolean, false) or k = 'echo') where run_id = p_run;
    end if;
    if k in ('incense', 'fan') and r.status = 'fight' and jsonb_typeof(w -> 'gm') = 'object' and not coalesce((w -> 'gm' ->> 'clear')::boolean, false)
       and w -> 'gm' -> 'list' ->> (w -> 'gm' ->> 'i')::int = 'wash' then
      j := (select f.round from public.world_pfights f where f.fight_id = r.fight_id);
      if j between (w -> 'gm' ->> 'at')::int and (w -> 'gm' ->> 'due')::int then
        update public.world_bijang_runs set well = jsonb_set(well, '{gm,washed}', to_jsonb(j)) where run_id = p_run;
        lines := lines || jsonb_build_array('정화하는 바람에 검은 물이 씻겨 나갔다.');
      end if;
    end if;
    if k = 'mirror' and w ? 'mimic' then update public.world_bijang_runs set well = jsonb_set(well, '{mimic,lit}', 'true') where run_id = p_run; end if;
    if k = 'mirror' and jsonb_typeof(w -> 'boxes') = 'array' then update public.world_bijang_runs set well = jsonb_set(well, '{boxes}', (select coalesce(jsonb_agg(x || '{"lit": true}'::jsonb order by o), '[]'::jsonb) from jsonb_array_elements(well -> 'boxes') with ordinality z(x, o))) where run_id = p_run; end if;
    if k = 'thread' and w ->> 'phase' = 'trap' then update public.world_bijang_runs set well = jsonb_set(well, '{trap,lit}', 'true') where run_id = p_run; end if;
    if pz is not null and w ->> 'phase' = pz ->> 'k' then
      if (k = 'thread' and pz ->> 'k' = 'bridge') or (k = 'echo' and pz ->> 'k' in ('sluice', 'tablet')) or (k = 'mirror' and pz ->> 'k' = 'mirror') then
        update public.world_bijang_runs set well = jsonb_set(well, '{pz,lit}', 'true') where run_id = p_run;
      elsif k = 'rope' and pz ->> 'k' = 'bridge' then
        update public.world_bijang_runs set well = jsonb_set(well, '{pz,tied}', 'true') where run_id = p_run;
      elsif k = 'lamp' and pz ->> 'k' = 'dark' then
        update public.world_bijang_runs set well = jsonb_set(well, '{pz,info}', (select jsonb_object_agg(g::text, case when g = (pz -> 'sec' ->> 'right')::int then 'right' when (pz -> 'sec' -> 'traps') @> to_jsonb(g) then 'trap' else 'safe' end)
          from generate_series(1, (pz ->> 'n')::int) g)) where run_id = p_run;
      end if;
    end if;
    if tl ? 'cure' and coalesce(mw -> 'cur', '{}'::jsonb) ?| array(select jsonb_array_elements_text(tl -> 'cure')) then
      update public.world_bijang_members set well = well || jsonb_build_object('cur', (well -> 'cur') - array(select jsonb_array_elements_text(tl -> 'cure'))) where run_id = p_run and owner_id = p_uid;
      lines := lines || jsonb_build_array(me.name || ' · 걸려 있던 우물 상태가 풀렸다.');
    end if;
    if k = 'spring' then
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', coalesce(well -> 'arm', '{}'::jsonb) || jsonb_build_object('spring', (num ->> 'spring_n')::int)) where run_id = p_run and owner_id = p_uid;
    end if;
    if k in ('might', 'steel') then
      update public.world_bijang_members set well = well || jsonb_build_object('buf', coalesce(well -> 'buf', '{}'::jsonb) || jsonb_build_object(k, (w ->> 'floor')::int + (tl ->> 'floors')::int - 1)) where run_id = p_run and owner_id = p_uid;
      lines := lines || jsonb_build_array(me.name || ' · ' || (tl ->> 'desc'));
    end if;
    if k = 'clearw' then
      update public.world_bijang_runs set well = well || jsonb_build_object('off', coalesce(well -> 'off', '[]'::jsonb) || coalesce(well -> 'fx', '[]'::jsonb)) where run_id = p_run;
      lines := lines || jsonb_build_array('맑은 물이 번져 이 층의 층 효과가 모두 걷혔다.');
    end if;
    if k in ('thread', 'lamp') then
      update public.world_bijang_runs set well = well || '{"traps_off": true}'::jsonb where run_id = p_run;
      lines := lines || jsonb_build_array('숨은 덫 자리가 드러나 이 층에서는 덫을 밟지 않는다.');
    end if;
    if k in ('breath', 'stake', 'morph', 'feather', 'double') then
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', coalesce(well -> 'arm', '{}'::jsonb) || jsonb_build_object(k, true)) where run_id = p_run and owner_id = p_uid;
    end if;
    if k = 'bell' then
      update public.world_pfights pf set hp = greatest(1, pf.hp - round(pf.max_hp * (num ->> 'bell')::numeric / 100)), updated_at = now() where pf.fight_id = r.fight_id;
      update public.world_bijang_runs set well = well || '{"shown": true}'::jsonb where run_id = p_run;
    end if;
    if k = 'rope' and r.status = 'fight' then update public.world_pfights set mon_done = true, updated_at = now() where fight_id = r.fight_id; end if;
    if k = 'haze' then
      update public.world_pfights pf set hp = greatest(1, round(pf.hp * (tl ->> 'pct')::numeric / 100)), max_hp = greatest(1, round(pf.max_hp * (tl ->> 'pct')::numeric / 100)), updated_at = now() where pf.fight_id = r.fight_id;
      update public.world_active_encounters e set current_hp = x.hp, max_hp = x.max_hp, atk = round(e.atk * (tl ->> 'pct')::numeric / 100)
        from public.world_pfights x where x.fight_id = r.fight_id and e.owner_id in (select owner_id from public.world_pfight_members where fight_id = r.fight_id and out_reason is null);
      update public.world_bijang_runs set well = case when jsonb_typeof(well -> 'gm') = 'object' then jsonb_set(well, '{gm,clear}', 'true') else well end - 'adds' where run_id = p_run;
      lines := lines || jsonb_build_array('요기가 흐려지자 파수꾼이 쪼그라들었다 — 품고 있던 수법도 흩어졌다.');
    end if;
    if k = 'ebb' then
      update public.world_bijang_runs set well = well || '{"ebb_next": true}'::jsonb
        || case when well ? 'next' then jsonb_build_object('next', (well -> 'next') || jsonb_build_object('ebb', true, 'mechs', coalesce((well -> 'next' -> 'mechs') - (jsonb_array_length(coalesce(well -> 'next' -> 'mechs', '[]'::jsonb)) - 1), '[]'::jsonb))) else '{}'::jsonb end
       where run_id = p_run;
      lines := lines || jsonb_build_array('아래층에서 올라오던 요기가 잦아들었다 — 다음 층은 조금 덜 붐빌 것이다.');
    end if;
    if k = 'cake' then
      update public.world_characters set health = case when 'reverse' = any(mon) then health else least(100, health + (num ->> 'cake')::int) end,
        spiritual_power = least(100, spiritual_power + (num ->> 'cake')::int), updated_at = now() where owner_id = p_uid and health > 0;
      if 'reverse' = any(mon) then perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', (num ->> 'cake')::int)); end if;
    end if;
    select well into mw from public.world_bijang_members where run_id = p_run and owner_id = p_uid;
    if k <> 'double' and coalesce((mw -> 'arm' ->> 'double')::boolean, false) then
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', (well -> 'arm') - 'double') where run_id = p_run and owner_id = p_uid;
      lines := lines || jsonb_build_array(me.name || ' · 겹쳐 쓰기 부적이 타며 ' || (tl ->> 'name') || '이(가) 손에 그대로 남았다.');
    elsif tl ->> 'use' = 'once' then
      update public.world_bijang_members set well = jsonb_set(well, '{hand}', (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(well -> 'hand') with ordinality z(x, o)
          where o <> (select min(o2) from jsonb_array_elements_text(well -> 'hand') with ordinality z2(x2, o2) where x2 = k))) where run_id = p_run and owner_id = p_uid;
    else
      update public.world_bijang_members set well = jsonb_set(well, '{used}', coalesce(well -> 'used', '[]'::jsonb) || to_jsonb(k)) where run_id = p_run and owner_id = p_uid;
    end if;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || (tl ->> 'name') || '을(를) 썼다.') || lines);
    if k = 'water' then
      perform public.world_bijang_say(p_run, jsonb_build_array('맑은 물이 스며들자 길이 저절로 열렸다.'));
      perform public.world_well_floor(p_run, 'clear');
    end if;
    return;
  end if;

  if p_act in ('descend', 'slide') then
    if w ->> 'phase' not in ('chest', 'rest') then raise exception '아직 다음 층으로 내려갈 때가 아닙니다.'; end if;
    t := w -> 'next';
    if p_act = 'slide' then
      if not 'slide' = any(mon) then raise exception '이 층에는 우물 바닥 물결이 없습니다.'; end if;
      if (t ->> 'floor')::int + 1 > (ru ->> 'bottom')::int or ((t ->> 'floor')::int + 1) % 10 = 0 or (t ->> 'floor')::int % 10 = 0 then raise exception '쉼돌·우두머리 층은 건너뛸 수 없습니다.'; end if;
      update public.world_bijang_members set well = well - 'offer' - 'extra' where run_id = p_run and entered and well ->> 'out' is null;
      perform public.world_bijang_say(p_run, jsonb_build_array('상자를 버리고 물결에 몸을 맡겨 한 층 아래로 미끄러졌다.'));
      t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (t ->> 'floor')::int + 1));
    elsif coalesce((p_arg ->> 'hard')::boolean, false) then
      if t -> 'alt' is null or jsonb_typeof(t -> 'alt') <> 'array' then raise exception '이 계단에는 갈림길이 없습니다.'; end if;
      t := t || '{"hard": true}'::jsonb;
    end if;
    update public.world_bijang_members set well = well - 'offer' - 'extra' where run_id = p_run and entered and well ->> 'out' is null;
    perform public.world_well_floor(p_run, 'enter', t);
    return;
  end if;

  if p_act = 'exit' then
    if r.status = 'fight' and exists (select 1 from public.world_pfight_members pm where pm.fight_id = r.fight_id and pm.owner_id = p_uid and pm.out_reason is null) then
      raise exception '싸우는 중에는 나갈 수 없습니다. 싸움 화면에서 달아나면 우물에서도 빠집니다.'; end if;
    perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', p_uid, 'why', 'exit'));
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'exit', 'line', '모두 우물을 나섰다.'));
    elsif r.leader_id = p_uid then
      update public.world_bijang_runs set leader_id = (select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null order by b.joined_at limit 1) where run_id = p_run;
    end if;
    return;
  end if;
  raise exception '알 수 없는 행동입니다.';
end $f$;

create or replace function public.world_well_act_hand(p_uid uuid, p_arg jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_well_rules(); st public.world_well_state%rowtype; h jsonb;
begin
  insert into public.world_well_state(owner_id) values (p_uid) on conflict do nothing;
  if coalesce((p_arg ->> 'fresh')::boolean, false) then
    update public.world_well_state set lap = '{}'::jsonb, updated_at = now() where owner_id = p_uid;
  end if;
  select * into st from public.world_well_state where owner_id = p_uid;
  if st.lap <> '{}'::jsonb and (coalesce((st.lap ->> 'stone')::int, 0) > 0 or jsonb_array_length(coalesce(st.lap -> 'hand', '[]'::jsonb)) > 0) then
    return jsonb_build_object('hand', coalesce(st.lap -> 'hand', '[]'::jsonb), 'aura', coalesce((st.lap ->> 'aura')::int, 0), 'saved', true);
  end if;
  h := (select coalesce(jsonb_agg(x), '[]'::jsonb) from (select distinct x from jsonb_array_elements_text(case when jsonb_typeof(p_arg -> 'tools') = 'array' then p_arg -> 'tools' else '[]'::jsonb end) x
    where st.box ? x limit (ru ->> 'carry')::int) z);
  return jsonb_build_object('hand', h, 'aura', 0, 'saved', false);
end $f$;

create or replace function public.world_well_act(p_act text, p_arg jsonb default '{}'::jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_well_rules(); rid uuid; fid uuid; pid uuid; r public.world_bijang_runs%rowtype; nm text; mk public.world_well_marks%rowtype;
  me public.world_bijang_members%rowtype; words text; n int; today date := (now() at time zone 'Asia/Seoul')::date;
  chr public.world_characters%rowtype; wst public.world_well_state%rowtype; sx jsonb; cost int; dk text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  p_arg := coalesce(p_arg, '{}'::jsonb);
  if p_act not in ('mark', 'vote', 'reset') then perform public.world_travel_guard('깊은 우물'); end if;
  perform public.world_seal_guard();
  if p_act = 'enter' then
    perform 1 from public.world_characters where owner_id = uid for update;
    perform public.world_well_act_in(null, uid, 'ready', p_arg);
    select party_id into pid from public.world_party_members where owner_id = uid;
    if pid is not null and exists (select 1 from public.world_bijang_runs x where x.kind = 'well' and x.party_id = pid and x.status <> 'end' and x.well ->> 'phase' = 'gather') then
      raise exception '파티원이 이미 우물 길을 모으고 있습니다. 그 길에 함께하세요.'; end if;
    insert into public.world_bijang_runs(map_id, leader_id, party_id, tier, region_id, status, kind, well)
    values (null, uid, coalesce(pid, uid), 0, ru ->> 'region', 'room', 'well',
      jsonb_build_object('phase', 'gather', 'from', (p_arg ->> 'from')::int, 'deep_go', coalesce((p_arg ->> 'deep')::boolean, false), 'ends', now() + make_interval(secs => (ru ->> 'gather_s')::int))
      || case when public.world_hold_rules() -> 'stances' ? (p_arg ->> 'stance') then jsonb_build_object('stance', p_arg ->> 'stance') else '{}'::jsonb end) returning run_id into rid;
    insert into public.world_bijang_members(run_id, owner_id, name, is_owner, well)
    select rid, uid, c.character_name, true, public.world_well_act_hand(uid, p_arg) from public.world_characters c where c.owner_id = uid;
    select character_name into nm from public.world_characters where owner_id = uid;
    perform public.world_bijang_say(rid, jsonb_build_array(nm || '이(가) 마른 우물 어귀에 섰다.'));
    insert into public.world_notifications(user_id, kind, title, content, payload)
    select pm.owner_id, 'well', '깊은 우물', nm || '이(가) 깊은 우물로 내려가려 합니다. 60초 안에 함께하면 같이 내려갑니다.', jsonb_build_object('run_id', rid, 'join', true)
      from public.world_party_members pm where pm.party_id = pid and pm.owner_id <> uid and public.world_bijang_here(pm.owner_id, ru ->> 'region');
    if not found or pid is null or coalesce((p_arg ->> 'solo')::boolean, false) then
      perform public.world_well_act_in(rid, uid, 'go', '{}'::jsonb);
    end if;
    return public.world_well_view(rid);
  end if;
  if p_act = 'temper' then
    if p_arg ->> 'k' not in ('blade', 'armor') then raise exception '고를 수 없는 강화입니다.'; end if;
    insert into public.world_well_state(owner_id) values (uid) on conflict do nothing;
    select * into wst from public.world_well_state where owner_id = uid for update;
    n := case p_arg ->> 'k' when 'blade' then wst.blade else wst.armor end;
    if n >= (ru -> 'temper' ->> 'max')::int then raise exception '이미 끝까지 벼렸습니다.'; end if;
    cost := (ru -> 'temper' ->> 'cost')::int + n / (ru -> 'temper' ->> 'cost_div')::int;
    if wst.tokens < cost then raise exception '우물 징표가 모자랍니다(% 필요, 지금 %).', cost, wst.tokens; end if;
    if p_arg ->> 'k' = 'blade' then update public.world_well_state set blade = blade + 1, tokens = tokens - cost, updated_at = now() where owner_id = uid;
    else update public.world_well_state set armor = armor + 1, tokens = tokens - cost, updated_at = now() where owner_id = uid; end if;
    return public.world_well_view(null);
  end if;
  if p_act = 'reset' then
    if exists (select 1 from public.world_bijang_members b join public.world_bijang_runs x on x.run_id = b.run_id where b.owner_id = uid and x.kind = 'well' and x.status <> 'end' and coalesce(b.well ->> 'out', 'fallen') = 'fallen') then
      raise exception '우물 길에 있는 동안에는 저장을 지울 수 없습니다.'; end if;
    update public.world_well_state set lap = '{}'::jsonb, updated_at = now() where owner_id = uid;
    return public.world_well_view(null);
  end if;
  if p_act in ('buy', 'dye') then
    select * into chr from public.world_characters where owner_id = uid for update;
    if chr.health <= 0 or chr.downed_at is not null then raise exception '전투불능 상태에서는 바꿀 수 없습니다.'; end if;
    if not public.world_bijang_here(uid, ru ->> 'region') then
      raise exception '우물 징표 교환은 %에서만 할 수 있습니다.', (select region_name from public.world_map_regions where region_id = ru ->> 'region'); end if;
    insert into public.world_well_state(owner_id) values (uid) on conflict do nothing;
    select * into wst from public.world_well_state where owner_id = uid for update;
    if p_act = 'buy' then
      select x into sx from jsonb_array_elements(ru -> 'shop') x where x ->> 'k' = p_arg ->> 'k';
      if sx is null then raise exception '바꿀 수 없는 것입니다.'; end if;
      if wst.bought ? (sx ->> 'k') then raise exception '이미 바꾼 것입니다. 같은 것은 한 번만 바꿀 수 있습니다.'; end if;
      if sx ->> 'need' = 'bottom' and wst.laps < 1 then raise exception '우물 바닥을 본 조사원만 바꿀 수 있습니다.'; end if;
      cost := (sx ->> 'price')::int;
      if sx ->> 'kind' = 'outfit' and exists (select 1 from public.world_wardrobe o where o.owner_id = uid and o.look_key = sx ->> 'k') then
        raise exception '이미 옷장에 있는 옷입니다.'; end if;
    else
      if not (ru -> 'dye' -> 'pieces') ? (p_arg ->> 'k') then raise exception '물빛을 들일 수 없는 옷입니다.'; end if;
      if not exists (select 1 from jsonb_array_elements(ru -> 'dye' -> 'colors') x where x ->> 'k' = p_arg ->> 'color') then raise exception '고를 수 없는 물빛입니다.'; end if;
      if not exists (select 1 from public.world_wardrobe o where o.owner_id = uid and o.look_key = p_arg ->> 'k') then raise exception '옷장에 있는 우물 옷에만 물빛을 들일 수 있습니다.'; end if;
      dk := (p_arg ->> 'k') || '_dy_' || (p_arg ->> 'color');
      if exists (select 1 from public.world_wardrobe o where o.owner_id = uid and o.look_key = dk) then raise exception '이미 그 물빛으로 들인 옷이 있습니다.'; end if;
      cost := (ru -> 'dye' ->> 'price')::int;
    end if;
    if wst.tokens < cost then raise exception '우물 징표가 모자랍니다(% 필요, 지금 %).', cost, wst.tokens; end if;
    if p_act = 'buy' and sx ->> 'kind' = 'item' then
      if public.world_bag_room(chr.inventory, sx ->> 'k', public.world_bag_limit(uid), uid) < 1 then raise exception '가방 자리가 모자랍니다.'; end if;
      update public.world_characters set inventory = public.world_inv_add(inventory, sx ->> 'k', 1), updated_at = now() where owner_id = uid;
    elsif p_act = 'buy' then
      perform public.world_outfit_give(uid, sx ->> 'k', '우물 징표로');
    else
      perform public.world_outfit_give(uid, dk, '물빛을 들여');
    end if;
    update public.world_well_state set tokens = tokens - cost, bought = case when p_act = 'buy' then bought || to_jsonb(sx ->> 'k') else bought end, updated_at = now() where owner_id = uid;
    return public.world_well_view(null);
  end if;
  if p_act = 'mark' then
    select b.* into me from public.world_bijang_members b join public.world_bijang_runs x on x.run_id = b.run_id
     where b.owner_id = uid and x.kind = 'well' and b.well ->> 'down_floor' is not null and not coalesce((b.well ->> 'marked')::boolean, false) order by x.created_at desc limit 1;
    if me.owner_id is null then raise exception '표시를 남길 쓰러진 자리가 없습니다.'; end if;
    if not (ru -> 'words') ? (p_arg ->> 'lead') then raise exception '낱말을 골라 주세요.'; end if;
    words := (p_arg ->> 'lead')
      || case when ru -> 'mechs' ? (p_arg ->> 'mech') then ' · ' || (ru -> 'mechs' -> (p_arg ->> 'mech') ->> 'name') else '' end
      || case when ru -> 'tools' ? (p_arg ->> 'tool') then ' · ' || public.world_josa(ru -> 'tools' -> (p_arg ->> 'tool') ->> 'name', '을', '를') || ' 써라' else '' end;
    n := (me.well ->> 'down_floor')::int;
    insert into public.world_well_marks(floor, owner_id, name, words) values (n, uid, me.name, words);
    delete from public.world_well_marks where floor = n and id not in (select id from public.world_well_marks where floor = n order by at desc limit (ru ->> 'mark_keep')::int);
    update public.world_bijang_members set well = well || '{"marked": true}'::jsonb where run_id = me.run_id and owner_id = uid;
    return public.world_well_view(null);
  end if;
  if p_act = 'vote' then
    select * into mk from public.world_well_marks where id = (p_arg ->> 'id')::bigint for update;
    if not found then raise exception '사라진 표시입니다.'; end if;
    if mk.owner_id = uid then raise exception '내가 남긴 표시입니다.'; end if;
    if uid = any(mk.voters) then raise exception '이미 「도움이 됐다」를 눌렀습니다.'; end if;
    update public.world_well_marks set votes = votes + 1, voters = voters || uid, vote_day = today where id = mk.id;
    if mk.vote_day is distinct from today then
      insert into public.world_well_state(owner_id) values (mk.owner_id) on conflict do nothing;
      update public.world_well_state set aura_next = least((ru -> 'aura' ->> 'max')::int, aura_next + 1), updated_at = now() where owner_id = mk.owner_id;
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (mk.owner_id, 'well', '깊은 우물 · 쓰러진 자리', mk.floor || '층에 남긴 표시가 누군가에게 도움이 됐습니다. 다음 도전에 우물 기운 한 겹을 안고 들어갑니다.', jsonb_build_object('mark', mk.id));
    end if;
    return public.world_well_view(nullif(p_arg ->> 'run', '')::uuid);
  end if;
  rid := nullif(p_arg ->> 'run', '')::uuid;
  if rid is null then
    select x.run_id into rid from public.world_bijang_runs x join public.world_bijang_members b on b.run_id = x.run_id and b.owner_id = uid
     where x.kind = 'well' and x.status <> 'end' and b.well ->> 'out' is null order by x.created_at desc limit 1;
  end if;
  if rid is null then raise exception '지금 내려가는 우물 길이 없습니다.'; end if;
  select x.fight_id into fid from public.world_bijang_runs x where x.run_id = rid and x.kind = 'well';
  if fid is not null then perform 1 from public.world_pfights where fight_id = fid for update; end if;
  select * into r from public.world_bijang_runs where run_id = rid and kind = 'well' for update;
  if not found then raise exception '없는 우물 길입니다.'; end if;
  if r.status <> 'end' and r.status = 'fight' then perform public.world_well_floor(rid, 'after'); end if;
  perform public.world_well_act_in(rid, uid, p_act, p_arg);
  return public.world_well_view(rid);
end $f$;

select pg_temp.yh_fix('world_pfight_resolve(uuid)', array[
  $a$won boolean := false; before int; act text;$a$,
  $a$won boolean := false; before int; act text; wx jsonb; wxl jsonb := '[]'::jsonb;$a$,
  $a$        lines := lines || jsonb_build_array(mm.name || ' · ' || sqlerrm || ' — 대신 방어했다.');$a$,
  $a$        lines := lines || jsonb_build_array(mm.name || ' · ' || sqlerrm || ' — 대신 방어했다.'); act := 'guard';$a$,
  $a$        begin
        r := public.world_battle_action(act, mm.item);$a$,
  $a$        wx := public.world_well_hook(p_fight, mm.owner_id, 'pre', jsonb_build_object('act', act));
        if wx is not null then act := coalesce(wx ->> 'act', act); lines := lines || coalesce(wx -> 'lines', '[]'::jsonb); end if;
        begin
        r := public.world_battle_action(act, mm.item);$a$,
  $a$        select * into e from public.world_active_encounters where owner_id = mm.owner_id;
        if r is not null then$a$,
  $a$        wx := public.world_well_hook(p_fight, mm.owner_id, 'post', jsonb_build_object('act', act, 'r', r, 'mb', before, 'auto', auto));
        wxl := '[]'::jsonb; if wx is not null then r := case when jsonb_typeof(wx -> 'r') = 'object' then wx -> 'r' end; wxl := coalesce(wx -> 'lines', '[]'::jsonb); end if;
        select * into e from public.world_active_encounters where owner_id = mm.owner_id;
        if r is not null then$a$,
  $a$        for ln in select jsonb_array_elements_text(coalesce(r -> 'lines', '[]'::jsonb)) loop lines := lines || jsonb_build_array(mm.name || ' · ' || ln); end loop;$a$,
  $a$        for ln in select jsonb_array_elements_text(coalesce(r -> 'lines', '[]'::jsonb)) loop lines := lines || jsonb_build_array(mm.name || ' · ' || ln); end loop;
        lines := lines || wxl;$a$,
  $a$      update public.world_pfights set status = 'won', hp = 0, fx = f.fx,$a$,
  $a$      update public.world_pfights set status = 'won', hp = 0, round_dmg = f.round_dmg, fx = f.fx,$a$,
  $a$      turn_id = nxt, round_ends = now() + interval '30 seconds', log = log || lines where fight_id = p_fight;$a$,
  $a$      turn_id = nxt, round_ends = now() + make_interval(secs => coalesce((public.world_well_hook(p_fight, null, 'secs', null) ->> 's')::int, 30)), log = log || lines where fight_id = p_fight;$a$]);

select pg_temp.yh_fix('world_pfight_round(uuid,integer)', array[
  $a$    round_ends = now() + interval '30 seconds', round_dmg = 0,$a$,
  $a$    round_ends = now() + make_interval(secs => coalesce((public.world_well_hook(p_fight, null, 'secs', null) ->> 's')::int, 30)), round_dmg = 0,$a$]);

select pg_temp.yh_fix('world_pfight_snapshot(uuid)', array[
  $a$  return jsonb_build_object('fight_id', f.fight_id,$a$,
  $a$  return public.world_well_hook(p_fight, uid, 'view', jsonb_build_object('fight_id', f.fight_id,$a$,
  $a$where pm.fight_id = p_fight));
end$a$,
  $a$where pm.fight_id = p_fight)));
end$a$]);

select pg_temp.yh_fix('world_my_fight(uuid)', array[
  $a$       from public.world_bijang_runs x
      where x.status <> 'end' and (x.leader_id = p_uid$a$,
  $a$       from public.world_bijang_runs x
      where x.kind = 'bijang' and x.status <> 'end' and (x.leader_id = p_uid$a$,
  $a$      order by x.created_at desc limit 1)));$a$,
  $a$      order by x.created_at desc limit 1),
    (select jsonb_build_object('kind', 'well', 'id', x.run_id, 'name', coalesce((x.well ->> 'floor') || '층', '어귀'), 'status', x.status)
       from public.world_bijang_runs x join public.world_bijang_members m on m.run_id = x.run_id and m.owner_id = p_uid
      where x.kind = 'well' and x.status <> 'end' and m.well ->> 'out' is null order by x.created_at desc limit 1)));$a$]);

select pg_temp.yh_fix('world_bijang_entries_left(uuid)', array[
  $a$    where m.owner_id = p_uid and m.entered and m.day = (now() at time zone 'Asia/Seoul')::date)$a$,
  $a$    where m.owner_id = p_uid and m.entered and m.day = (now() at time zone 'Asia/Seoul')::date
      and exists (select 1 from public.world_bijang_runs x where x.run_id = m.run_id and x.kind = 'bijang'))$a$]);

select pg_temp.yh_fix('world_bijang_brief(uuid)', array[
  $a$where y.owner_id = p_uid and r.status <> 'end')$a$,
  $a$where y.owner_id = p_uid and r.status <> 'end' and r.kind = 'bijang')$a$]);

select pg_temp.yh_fix('world_bijang_snapshot(uuid)', array[
  $a$     where (x.leader_id = uid or exists$a$,
  $a$     where x.kind = 'bijang' and (x.leader_id = uid or exists$a$]);

select pg_temp.yh_fix('world_bijang_advance(uuid)', array[
  $a$  if not found or r.status <> 'fight' or r.fight_id is null then return; end if;$a$,
  $a$  if not found or r.status <> 'fight' or r.fight_id is null or r.kind <> 'bijang' then return; end if;$a$]);

select pg_temp.yh_fix('world_guard_action_context', array[
  $a$AND k IN ('encounter', 'combat') AND NOT public.world_trade_raid_on(new.actor_id) THEN$a$,
  $a$AND k IN ('encounter', 'combat') AND NOT public.world_trade_raid_on(new.actor_id) AND coalesce(current_setting('yh.well', true), '') <> '1' THEN$a$]);

select pg_temp.yh_fix('world_notify_downed', array[
  $a$declare rec record; n integer:=0;
begin$a$,
  $a$declare rec record; n integer:=0;
begin
 if coalesce(current_setting('yh.well', true), '') = '1' then return new; end if;$a$]);

select pg_temp.yh_fix('world_yohwa_onset()', array[
  $a$declare hit boolean := false;
begin$a$,
  $a$declare hit boolean := false;
begin
  if coalesce(current_setting('yh.well', true), '') = '1' then return null; end if;$a$]);
select pg_temp.yh_fix('world_yohwa_overflow(uuid,numeric)', array[
  $a$  if p_uid is null or coalesce(p_over, 0) <= 0 then return false; end if;$a$,
  $a$  if p_uid is null or coalesce(p_over, 0) <= 0 or coalesce(current_setting('yh.well', true), '') = '1' then return false; end if;$a$]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$  delete from public.world_beast_rides where owner_id = p_uid;$a$,
  $a$  delete from public.world_beast_rides where owner_id = p_uid;
  delete from public.world_well_state where owner_id = p_uid;
  delete from public.world_well_records where owner_id = p_uid;
  delete from public.world_well_marks where owner_id = p_uid;$a$]);

select pg_temp.yh_fix('world_notify_group', array[
  $a$'party_exp_departed', 'party_exp_result', 'bijang',$a$,
  $a$'party_exp_departed', 'party_exp_result', 'bijang', 'well',$a$]);

select pg_temp.yh_fix('world_title_rule_ok', array[
  $a$  ELSIF p_rule ? 'beast' THEN RETURN public.world_beast_rule_count(p_owner, p_rule) >= n;$a$,
  $a$  ELSIF p_rule ? 'beast' THEN RETURN public.world_beast_rule_count(p_owner, p_rule) >= n;
  ELSIF p_rule ? 'well' THEN RETURN public.world_well_rule_count(p_owner, p_rule) >= n;$a$]);
select pg_temp.yh_fix('world_title_rule_progress', array[
  $a$elsif p_rule ? 'beast' then v := public.world_beast_rule_count(p_owner, p_rule);$a$,
  $a$elsif p_rule ? 'beast' then v := public.world_beast_rule_count(p_owner, p_rule); elsif p_rule ? 'well' then v := public.world_well_rule_count(p_owner, p_rule);$a$]);
select pg_temp.yh_fix('world_title_award_check', array[
  $a$    IF r ? 'beast' AND p_event_type IS NOT NULL AND p_event_type <> 'beast' THEN CONTINUE; END IF;$a$,
  $a$    IF r ? 'beast' AND p_event_type IS NOT NULL AND p_event_type <> 'beast' THEN CONTINUE; END IF;
    IF r ? 'well' AND p_event_type IS NOT NULL AND p_event_type <> 'well' THEN CONTINUE; END IF;$a$]);

select pg_temp.yh_fix('world_battle_action(text,text)', array[
  $a$mt := CASE WHEN coalesce((a.pfx ->> 'borrowed')::boolean, false) THEN$a$,
  $a$mt := CASE WHEN coalesce((a.pfx ->> 'borrowed')::boolean, false) OR coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1' THEN$a$,
  $a$IF coalesce((inv ->> 'revival_charm')::int, 0) > 0 AND NOT coalesce((v_pfx ->> 'revived')::boolean, false) THEN$a$,
  $a$IF coalesce((inv ->> 'revival_charm')::int, 0) > 0 AND NOT coalesce((v_pfx ->> 'revived')::boolean, false) AND NOT coalesce((a.pfx ->> 'well')::boolean, false) THEN$a$,
  $a$    VALUES (uid, c.character_name, 'battle_lost', m.monster_name || '에게 쓰러졌습니다.', jsonb_build_object('region_id', a.region_id, 'monster_id', m.monster_id));$a$,
  $a$    SELECT uid, c.character_name, 'battle_lost', m.monster_name || '에게 쓰러졌습니다.', jsonb_build_object('region_id', a.region_id, 'monster_id', m.monster_id) WHERE NOT coalesce((a.pfx ->> 'well')::boolean, false);$a$,
  $a$  v_pfx := v_pfx - 'bound'; v_fx := v_fx - 'evade' - 'thorns' - 'mirror';
  IF a.current_hp <= 0 THEN$a$,
  $a$  v_pfx := v_pfx - 'bound'; v_fx := v_fx - 'evade' - 'thorns' - 'mirror';
  IF a.current_hp <= 0 AND coalesce(current_setting('yh.well_hold', true), '') = '1' THEN a.current_hp := 1; END IF;
  IF a.current_hp <= 0 THEN$a$,
  $a$sig := public.world_gear_roll(m.mechanic_key, a.mlevel, a.rank, rare);$a$,
  $a$sig := CASE WHEN coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1' THEN NULL ELSE public.world_gear_roll(m.mechanic_key, a.mlevel, a.rank, rare) END;$a$,
  $a$lines := lines || jsonb_build_array('이야기를 따라 흘러든 요괴라 거둘 것이 남지 않았다.');$a$,
  $a$lines := lines || jsonb_build_array('이야기를 따라 흘러든 요괴라 거둘 것이 남지 않았다.');
    ELSIF coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1' THEN
      loot := '{}'::jsonb; xp := -12; gil_gain := 0;
      lines := lines || jsonb_build_array('우물 속 파수꾼은 물에 풀려 거둘 것이 남지 않았다.');$a$,
  $a$'first_aid', coalesce((v_pfx ->> 'u_fa')::int, 0))));$a$,
  $a$'first_aid', coalesce((v_pfx ->> 'u_fa')::int, 0))) || CASE WHEN coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1' THEN '{"well": true}'::jsonb ELSE '{}'::jsonb END);$a$]);

select pg_temp.yh_fix('world_event_char_apply', array[
  $a$when 'supply' then 3 when 'craft_refine' then 18 when 'rest' then 2 else 0 end;$a$,
  $a$when 'supply' then 3 when 'craft_refine' then 18 when 'rest' then 2 else 0 end;
  if k = 'combat' and coalesce((p ->> 'well')::boolean, false) then award := 0; end if;$a$]);
select pg_temp.yh_fix('world_housing_event_trg', array[
  $a$if new.actor_id is null or coalesce((p ->> 'borrowed')::boolean, false) then return new; end if;$a$,
  $a$if new.actor_id is null or coalesce((p ->> 'borrowed')::boolean, false) or coalesce((p ->> 'well')::boolean, false) then return new; end if;$a$]);
select pg_temp.yh_fix('world_gwiryeong_roll', array[
  $a$if new.actor_id is null or coalesce((new.payload ->> 'borrowed')::boolean, false) then return new; end if;$a$,
  $a$if new.actor_id is null or coalesce((new.payload ->> 'borrowed')::boolean, false) or coalesce((new.payload ->> 'well')::boolean, false) then return new; end if;$a$]);

select pg_temp.yh_fix('world_pet_skin_prog', array[
  $a$  elsif by_ = 'craft' then$a$,
  $a$  elsif by_ = 'well' then
    select coalesce(max(s.laps), 0) into v from public.world_well_state s where s.owner_id = p_uid;
  elsif by_ = 'craft' then$a$]);

select pg_temp.yh_fix('world_housing_snapshot', array[
  $a$'drawings', public.world_drawing_room(uid, h.wall),$a$,
  $a$'drawings', public.world_drawing_room(uid, h.wall), 'well', (select jsonb_build_object('deep', s.deep, 'relics', (select coalesce(jsonb_agg(r ->> 'k'), '[]'::jsonb) from jsonb_array_elements(s.relics) r)) from public.world_well_state s where s.owner_id = own),$a$]);

select pg_temp.yh_fix('world_hud_snapshot', array[
  $a$'bijang', public.world_bijang_brief(uid),$a$,
  $a$'bijang', public.world_bijang_brief(uid), 'pouch', (select jsonb_build_object('well', s.tokens, 'relics', jsonb_array_length(s.relics)) from public.world_well_state s where s.owner_id = uid),$a$]);

select pg_temp.yh_fix('world_battle_action(text,text)', array[
  $a$  defv := (st ->> 'defense')::numeric; inc := (st ->> 'incoming_pct')::numeric;$a$,
  $a$  defv := (st ->> 'defense')::numeric; inc := (st ->> 'incoming_pct')::numeric;
  IF coalesce((a.pfx ->> 'well')::boolean, false) AND coalesce(current_setting('yh.well_guard', true), '') <> '' THEN inc := greatest(-60, inc - current_setting('yh.well_guard', true)::numeric); END IF;$a$]);

select pg_temp.yh_fix('world_pfight_round(uuid,integer)', array[
  $a$   order by public.world_cb_pick_key((public.world_combat_stats(pm.owner_id) ->> 'presence')::numeric) limit 1;$a$,
  $a$   order by public.world_cb_pick_key((public.world_combat_stats(pm.owner_id) ->> 'presence')::numeric + coalesce((public.world_well_hook(p_fight, pm.owner_id, 'pres', null) ->> 'p')::numeric, 0)) limit 1;$a$]);
select pg_temp.yh_fix('world_battle_action(text,text)', array[
  $a$  SELECT * INTO m FROM public.world_region_monsters WHERE monster_id = a.monster_id;$a$,
  $a$  SELECT * INTO m FROM public.world_region_monsters WHERE monster_id = a.monster_id;
  IF coalesce(a.pfx ->> 'name', '') <> '' THEN m.monster_name := a.pfx ->> 'name'; END IF;$a$]);

insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired) values
 ('wl_f10', '우물 문턱', 'spiral', '마른 우물의 첫 쉼돌에 이름을 새겼다.', '깊은 우물 10층에 닿는다', '{}', true, false, '{"well":"deep","n":10}', 4101, '깊은 우물', 1, false),
 ('wl_f30', '서른 길 아래', 'spiral', '두레박줄이 닿지 않는 곳까지 내려갔다.', '깊은 우물 30층에 닿는다', '{}', true, false, '{"well":"deep","n":30}', 4102, '깊은 우물', 2, false),
 ('wl_f50', '물금 아래', 'spiral', '벽에 새긴 가장 낮은 물금보다 더 내려갔다.', '깊은 우물 50층에 닿는다', '{}', true, false, '{"well":"deep","n":50}', 4103, '깊은 우물', 2, false),
 ('wl_f100', '백 층의 숨', 'spiral', '숨이 물처럼 무거운 곳에서도 발을 옮겼다.', '깊은 우물 100층에 닿는다', '{}', true, false, '{"well":"deep","n":100}', 4104, '깊은 우물', 3, false),
 ('wl_f150', '얽힘을 읽는 이', 'spiral', '겹친 수법을 하나씩 풀며 내려갔다.', '깊은 우물 150층에 닿는다', '{}', true, false, '{"well":"deep","n":150}', 4105, '깊은 우물', 4, false),
 ('wl_f200', '우물 바닥', 'spiral', '끝없다던 우물의 바닥에 손을 짚었다.', '깊은 우물 바닥(200층)에 닿는다', '{}', true, false, '{"well":"deep","n":200}', 4106, '깊은 우물', 5, false),
 ('wl_lap1', '한 바퀴 두레박', 'spiral', '바닥을 찍고 다시 우물 어귀로 올라왔다.', '깊은 우물을 한 바퀴 돈다', '{}', true, false, '{"well":"laps","n":1}', 4107, '깊은 우물', 3, false),
 ('wl_lap3', '세 바퀴 두레박', 'spiral', '세 번 바닥을 보고도 또 내려간다.', '깊은 우물을 세 바퀴 돈다', '{}', true, false, '{"well":"laps","n":3}', 4108, '깊은 우물', 4, false),
 ('wl_lap5', '우물지기', 'spiral', '우물 어귀 사람들이 그 이름을 기억한다.', '깊은 우물을 다섯 바퀴 돈다', '{}', true, false, '{"well":"laps","n":5}', 4109, '깊은 우물', 4, false),
 ('wl_lap10', '마르지 않는 두레박', 'spiral', '열 바퀴를 돌아도 두레박은 비지 않았다.', '깊은 우물을 열 바퀴 돈다', '{}', true, false, '{"well":"laps","n":10}', 4110, '깊은 우물', 5, false),
 ('wl_dash', '단숨에', 'spiral', '쉼돌에 기대지 않고 1층부터 바닥까지 한 번에 내려갔다.', '쉼돌 없이 1층부터 바닥까지 한 번에 내려간다', '{}', true, true, '{"well":"dash","n":1}', 4111, '깊은 우물', 5, false),
 ('wl_dash_solo', '혼자 단숨에', 'spiral', '아무도 없이, 쉬지도 않고 바닥까지.', '혼자 쉼돌 없이 1층부터 바닥까지 한 번에 내려간다', '{}', true, true, '{"well":"dash_solo","n":1}', 4112, '깊은 우물', 5, false),
 ('wl_dash0', '맨손 단숨에', 'spiral', '우물 기운 한 겹 없이 시작해 바닥까지 단숨에.', '우물 기운 0으로 시작한 바퀴에서 단숨에 바닥까지 내려간다', '{}', true, true, '{"well":"dash0","n":1}', 4113, '깊은 우물', 5, false)
on conflict (title_key) do nothing;

do $g$ declare r record; begin
  for r in select p.oid::regprocedure fn from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'world\_well\_%' loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    execute format('grant execute on function %s to service_role', r.fn);
  end loop;
  grant execute on function public.world_well_view(uuid) to authenticated;
  grant execute on function public.world_well_act(text, jsonb) to authenticated;
  for r in with f as (select p.proname, o.rolname owner, p.prosrc from pg_proc p join pg_roles o on o.oid = p.proowner where p.prosecdef and p.pronamespace = 'public'::regnamespace and p.prosrc like '%world_well%'),
    c as (select distinct f.owner, m[1] callee from f, regexp_matches(f.prosrc, 'public\.(world_well_[a-z_]+)\(', 'g') m)
    select c.owner, q.oid::regprocedure fn from c join pg_proc q on q.proname = c.callee and q.pronamespace = 'public'::regnamespace
    where c.owner <> 'postgres' and not has_function_privilege(c.owner, q.oid, 'execute')
  loop execute format('grant execute on function %s to %I', r.fn, r.owner); end loop;
end $g$;

create or replace function public.world_well_rt()
 returns trigger language plpgsql security definer set search_path to ''
as $function$
declare r uuid;
begin
  if tg_table_name = 'world_bijang_runs' then
    r := new.run_id;
  else
    r := coalesce(new.run_id, old.run_id);
  end if;
  if current_setting('yh.well_rt_' || replace(r::text, '-', ''), true) = '1' then return null; end if;
  perform set_config('yh.well_rt_' || replace(r::text, '-', ''), '1', true);
  perform realtime.send(jsonb_build_object('run', r, 'who', public.fn_owner_auth_uid()), 'change', 'well:' || r::text, true);
  return null;
end $function$;
revoke all on function public.world_well_rt() from public, anon, authenticated;
drop trigger if exists trg_world_well_rt on public.world_bijang_runs;
create constraint trigger trg_world_well_rt after update on public.world_bijang_runs deferrable initially deferred for each row
  when ((new.status, new.updated_at, new.room, new.picks, new.fight_id, new.well) is distinct from (old.status, old.updated_at, old.room, old.picks, old.fight_id, old.well))
  execute function public.world_well_rt();
drop trigger if exists trg_world_well_rt_m on public.world_bijang_members;
create constraint trigger trg_world_well_rt_m after insert or delete or update on public.world_bijang_members deferrable initially deferred for each row execute function public.world_well_rt();
select pg_temp.yh_fix('world_rt_can', array[
  $a$  if k = 'gw' then$a$,
  $a$  if k = 'well' then
    if v !~ '^[0-9a-f-]{36}$' then return false; end if;
    return exists (select 1 from public.world_bijang_members m where m.run_id = v::uuid and m.owner_id = uid)
      or exists (select 1 from public.world_bijang_runs x join public.world_party_members a on a.owner_id = x.leader_id join public.world_party_members b on b.party_id = a.party_id
                 where x.run_id = v::uuid and b.owner_id = uid);
  end if;
  if k = 'gw' then$a$]);
create or replace function public.world_pfight_rt()
 returns trigger language plpgsql security definer set search_path to ''
as $function$
declare f uuid := coalesce(new.fight_id, old.fight_id);
begin
  if current_setting('yh.pf_rt_' || replace(f::text, '-', ''), true) = '1' then return null; end if;
  perform set_config('yh.pf_rt_' || replace(f::text, '-', ''), '1', true);
  perform realtime.send(jsonb_build_object('fight', f, 'who', public.fn_owner_auth_uid()), 'change', 'pfight:' || f::text, true);
  return null;
end $function$;
revoke all on function public.world_pfight_rt() from public, anon, authenticated;
drop trigger if exists trg_world_pfight_rt on public.world_pfights;
create constraint trigger trg_world_pfight_rt after update on public.world_pfights deferrable initially deferred for each row
  when ((new.status, new.round, new.turn_id, new.hp, new.mon_done, new.target_id) is distinct from (old.status, old.round, old.turn_id, old.hp, old.mon_done, old.target_id))
  execute function public.world_pfight_rt();
drop trigger if exists trg_world_pfight_rt_m on public.world_pfight_members;
create constraint trigger trg_world_pfight_rt_m after insert or delete on public.world_pfight_members deferrable initially deferred for each row execute function public.world_pfight_rt();
select pg_temp.yh_fix('world_rt_can', array[
  $a$  if k = 'gw' then$a$,
  $a$  if k = 'pfight' then
    if v !~ '^[0-9a-f-]{36}$' then return false; end if;
    return exists (select 1 from public.world_pfight_members m where m.fight_id = v::uuid and m.owner_id = uid)
      or exists (select 1 from public.world_pfights x join public.world_party_members b on b.party_id = x.party_id where x.fight_id = v::uuid and b.owner_id = uid);
  end if;
  if k = 'gw' then$a$]);

create or replace function public.world_event_rt()
 returns trigger language plpgsql security definer set search_path to ''
as $function$
declare k text := tg_argv[0]; id text;
begin
  id := case k when 'feast' then coalesce(to_jsonb(new) ->> 'feast_id', to_jsonb(old) ->> 'feast_id') else coalesce(to_jsonb(new) ->> 'wed_id', to_jsonb(old) ->> 'wed_id') end;
  if id is null then return null; end if;
  if current_setting('yh.ev_rt_' || k || replace(id, '-', ''), true) = '1' then return null; end if;
  perform set_config('yh.ev_rt_' || k || replace(id, '-', ''), '1', true);
  perform realtime.send(jsonb_build_object('id', id, 'who', public.fn_owner_auth_uid()), 'change', k || ':' || id, true);
  return null;
end $function$;
revoke all on function public.world_event_rt() from public, anon, authenticated;
do $t$ declare r record; begin
  for r in select * from (values ('world_feasts', 'feast'), ('world_feast_members', 'feast'), ('world_feast_lines', 'feast'),
                                 ('world_weddings', 'wed'), ('world_wedding_guests', 'wed'), ('world_wedding_lines', 'wed')) x(t, k) loop
    execute format('drop trigger if exists trg_world_event_rt on public.%I', r.t);
    execute format('create constraint trigger trg_world_event_rt after insert or update on public.%I deferrable initially deferred for each row execute function public.world_event_rt(%L)', r.t, r.k);
  end loop;
end $t$;
select pg_temp.yh_fix('world_rt_can', array[
  $a$  if k = 'gw' then$a$,
  $a$  if k in ('feast', 'wed') then return v ~ '^[0-9a-zA-Z_-]{1,40}$'; end if;
  if k = 'gw' then$a$]);
select pg_temp.yh_fix('world_feast_view', array[
  $a$return t || jsonb_build_object('now', now(), 'status', st,$a$,
  $a$return t || jsonb_build_object('now', now(), 'feast_id', f.feast_id, 'status', st,$a$]);

do $c$
begin
  if exists (select 1 from public.world_item_catalog where item_name = any (array['우물 유물 진열장', '내 마당 우물']) and item_id not in ('hf_y_well_relic', 'hf_y_my_well')) then
    raise exception '물품 이름 겹침: 깊은 우물 마당 가구'; end if;
  if exists (select 1 from public.world_cosmetic_catalog where cosmetic_name = any (array['두레박줄', '낙관 「井」']) and cosmetic_key not in ('fr_well', 'sl_well')) then
    raise exception '꾸미기 이름 겹침: 깊은 우물'; end if;
  if exists (select 1 from jsonb_each(public.world_avatar_parts() -> 'outfits') o where o.value ->> 'name' = any (array['놋 잠수 투구', '바닥 탈', '보석 단검', '이마 고글 · 주홍', '정수리 새싹', '이마 고글 · 검은 렌즈', '잠수복 바지와 납 장화', '탐사 고글', '술 달린 붉은 모자', '안개 탈', '외알 안경 · 왼눈', '복숭아 고글', '외눈 안대 · 오른눈', '잠수복 윗옷', '얽힘 무늬 바지', '승마 바지와 긴 장화', '입가리개 베일', '하늘 고글', '물귀 탈', '동전 머리 장식', '샬와르 바지와 붉은 신', '물길 무희 수놓은 윗옷', '얽힘 무늬 윗옷', '금실 장포', '잠수 칼', '물길 무희 발목 바지', '옆으로 쓴 하회탈', '주홍 고글', '물장수 수놓은 조끼', '물무지개 고글', '얽힘 무늬 망토', '외알 안경 · 오른눈', '외눈 안대 · 왼눈', '검은 렌즈 고글', '헤드램프 탐사모', '우물 탐사대 야전 상의', '이마 고글 · 청록', '깃털 반가면', '독기 탈', '보석 터번', '바위 탈', '놋 물주전자', '비단 너른 바지', '거울 탈', '우물 탐사대 야전 상의 · 물빛', '우물 탐사대 야전 상의 · 이끼', '우물 탐사대 야전 상의 · 바닥 먹', '우물 탐사대 야전 상의 · 등불 금', '승마 바지와 긴 장화 · 물빛', '승마 바지와 긴 장화 · 이끼', '승마 바지와 긴 장화 · 바닥 먹', '승마 바지와 긴 장화 · 등불 금', '헤드램프 탐사모 · 물빛', '헤드램프 탐사모 · 이끼', '헤드램프 탐사모 · 바닥 먹', '헤드램프 탐사모 · 등불 금', '탐사 고글 · 물빛', '탐사 고글 · 이끼', '탐사 고글 · 바닥 먹', '탐사 고글 · 등불 금', '물장수 수놓은 조끼 · 물빛', '물장수 수놓은 조끼 · 이끼', '물장수 수놓은 조끼 · 바닥 먹', '물장수 수놓은 조끼 · 등불 금', '샬와르 바지와 붉은 신 · 물빛', '샬와르 바지와 붉은 신 · 이끼', '샬와르 바지와 붉은 신 · 바닥 먹', '샬와르 바지와 붉은 신 · 등불 금', '술 달린 붉은 모자 · 물빛', '술 달린 붉은 모자 · 이끼', '술 달린 붉은 모자 · 바닥 먹', '술 달린 붉은 모자 · 등불 금', '놋 물주전자 · 물빛', '놋 물주전자 · 이끼', '놋 물주전자 · 바닥 먹', '놋 물주전자 · 등불 금', '물길 무희 수놓은 윗옷 · 물빛', '물길 무희 수놓은 윗옷 · 이끼', '물길 무희 수놓은 윗옷 · 바닥 먹', '물길 무희 수놓은 윗옷 · 등불 금', '물길 무희 발목 바지 · 물빛', '물길 무희 발목 바지 · 이끼', '물길 무희 발목 바지 · 바닥 먹', '물길 무희 발목 바지 · 등불 금', '동전 머리 장식 · 물빛', '동전 머리 장식 · 이끼', '동전 머리 장식 · 바닥 먹', '동전 머리 장식 · 등불 금', '입가리개 베일 · 물빛', '입가리개 베일 · 이끼', '입가리개 베일 · 바닥 먹', '입가리개 베일 · 등불 금', '얽힘 무늬 윗옷 · 물빛', '얽힘 무늬 윗옷 · 이끼', '얽힘 무늬 윗옷 · 바닥 먹', '얽힘 무늬 윗옷 · 등불 금', '얽힘 무늬 망토 · 물빛', '얽힘 무늬 망토 · 이끼', '얽힘 무늬 망토 · 바닥 먹', '얽힘 무늬 망토 · 등불 금', '얽힘 무늬 바지 · 물빛', '얽힘 무늬 바지 · 이끼', '얽힘 무늬 바지 · 바닥 먹', '얽힘 무늬 바지 · 등불 금', '잠수복 윗옷 · 물빛', '잠수복 윗옷 · 이끼', '잠수복 윗옷 · 바닥 먹', '잠수복 윗옷 · 등불 금', '잠수복 바지와 납 장화 · 물빛', '잠수복 바지와 납 장화 · 이끼', '잠수복 바지와 납 장화 · 바닥 먹', '잠수복 바지와 납 장화 · 등불 금', '놋 잠수 투구 · 물빛', '놋 잠수 투구 · 이끼', '놋 잠수 투구 · 바닥 먹', '놋 잠수 투구 · 등불 금', '잠수 칼 · 물빛', '잠수 칼 · 이끼', '잠수 칼 · 바닥 먹', '잠수 칼 · 등불 금', '금실 장포 · 물빛', '금실 장포 · 이끼', '금실 장포 · 바닥 먹', '금실 장포 · 등불 금', '비단 너른 바지 · 물빛', '비단 너른 바지 · 이끼', '비단 너른 바지 · 바닥 먹', '비단 너른 바지 · 등불 금', '보석 터번 · 물빛', '보석 터번 · 이끼', '보석 터번 · 바닥 먹', '보석 터번 · 등불 금', '보석 단검 · 물빛', '보석 단검 · 이끼', '보석 단검 · 바닥 먹', '보석 단검 · 등불 금', '물귀 탈 · 물빛', '물귀 탈 · 이끼', '물귀 탈 · 바닥 먹', '물귀 탈 · 등불 금', '안개 탈 · 물빛', '안개 탈 · 이끼', '안개 탈 · 바닥 먹', '안개 탈 · 등불 금', '거울 탈 · 물빛', '거울 탈 · 이끼', '거울 탈 · 바닥 먹', '거울 탈 · 등불 금', '독기 탈 · 물빛', '독기 탈 · 이끼', '독기 탈 · 바닥 먹', '독기 탈 · 등불 금', '바위 탈 · 물빛', '바위 탈 · 이끼', '바위 탈 · 바닥 먹', '바위 탈 · 등불 금', '바닥 탈 · 물빛', '바닥 탈 · 이끼', '바닥 탈 · 바닥 먹', '바닥 탈 · 등불 금']) and o.key not in ('acc:well_divehelm', 'acc:well_mask_floor', 'acc:well_jambiya', 'acc:well_upgog_ember', 'acc:well_sprout', 'acc:well_upgog_black', 'bottom:well_diver', 'acc:well_goggles', 'acc:well_fez', 'acc:well_mask_mist', 'acc:well_monocle_l', 'acc:well_goggles_peach', 'acc:well_eyepatch_r', 'top:well_diver', 'bottom:well_tile', 'bottom:well_jodhpur', 'acc:well_faceveil', 'acc:well_goggles_sky', 'acc:well_mask_water', 'acc:well_coinveil', 'bottom:well_shalwar', 'top:well_dancer', 'top:well_tile_top', 'top:well_royal', 'acc:well_diveknife', 'bottom:well_dancer', 'acc:well_side_hahoe', 'acc:well_goggles_ember', 'top:well_waterseller', 'acc:well_goggles_rainbow', 'top:well_tile_cape', 'acc:well_monocle', 'acc:well_eyepatch', 'acc:well_goggles_black', 'acc:well_helmet', 'top:well_jacket', 'acc:well_upgog_teal', 'acc:well_masque', 'acc:well_mask_venom', 'acc:well_turban', 'acc:well_mask_stone', 'acc:well_dallah', 'bottom:well_royal', 'acc:well_mask_mirror', 'top:well_jacket_dy_water', 'top:well_jacket_dy_moss', 'top:well_jacket_dy_ink', 'top:well_jacket_dy_lamp', 'bottom:well_jodhpur_dy_water', 'bottom:well_jodhpur_dy_moss', 'bottom:well_jodhpur_dy_ink', 'bottom:well_jodhpur_dy_lamp', 'acc:well_helmet_dy_water', 'acc:well_helmet_dy_moss', 'acc:well_helmet_dy_ink', 'acc:well_helmet_dy_lamp', 'acc:well_goggles_dy_water', 'acc:well_goggles_dy_moss', 'acc:well_goggles_dy_ink', 'acc:well_goggles_dy_lamp', 'top:well_waterseller_dy_water', 'top:well_waterseller_dy_moss', 'top:well_waterseller_dy_ink', 'top:well_waterseller_dy_lamp', 'bottom:well_shalwar_dy_water', 'bottom:well_shalwar_dy_moss', 'bottom:well_shalwar_dy_ink', 'bottom:well_shalwar_dy_lamp', 'acc:well_fez_dy_water', 'acc:well_fez_dy_moss', 'acc:well_fez_dy_ink', 'acc:well_fez_dy_lamp', 'acc:well_dallah_dy_water', 'acc:well_dallah_dy_moss', 'acc:well_dallah_dy_ink', 'acc:well_dallah_dy_lamp', 'top:well_dancer_dy_water', 'top:well_dancer_dy_moss', 'top:well_dancer_dy_ink', 'top:well_dancer_dy_lamp', 'bottom:well_dancer_dy_water', 'bottom:well_dancer_dy_moss', 'bottom:well_dancer_dy_ink', 'bottom:well_dancer_dy_lamp', 'acc:well_coinveil_dy_water', 'acc:well_coinveil_dy_moss', 'acc:well_coinveil_dy_ink', 'acc:well_coinveil_dy_lamp', 'acc:well_faceveil_dy_water', 'acc:well_faceveil_dy_moss', 'acc:well_faceveil_dy_ink', 'acc:well_faceveil_dy_lamp', 'top:well_tile_top_dy_water', 'top:well_tile_top_dy_moss', 'top:well_tile_top_dy_ink', 'top:well_tile_top_dy_lamp', 'top:well_tile_cape_dy_water', 'top:well_tile_cape_dy_moss', 'top:well_tile_cape_dy_ink', 'top:well_tile_cape_dy_lamp', 'bottom:well_tile_dy_water', 'bottom:well_tile_dy_moss', 'bottom:well_tile_dy_ink', 'bottom:well_tile_dy_lamp', 'top:well_diver_dy_water', 'top:well_diver_dy_moss', 'top:well_diver_dy_ink', 'top:well_diver_dy_lamp', 'bottom:well_diver_dy_water', 'bottom:well_diver_dy_moss', 'bottom:well_diver_dy_ink', 'bottom:well_diver_dy_lamp', 'acc:well_divehelm_dy_water', 'acc:well_divehelm_dy_moss', 'acc:well_divehelm_dy_ink', 'acc:well_divehelm_dy_lamp', 'acc:well_diveknife_dy_water', 'acc:well_diveknife_dy_moss', 'acc:well_diveknife_dy_ink', 'acc:well_diveknife_dy_lamp', 'top:well_royal_dy_water', 'top:well_royal_dy_moss', 'top:well_royal_dy_ink', 'top:well_royal_dy_lamp', 'bottom:well_royal_dy_water', 'bottom:well_royal_dy_moss', 'bottom:well_royal_dy_ink', 'bottom:well_royal_dy_lamp', 'acc:well_turban_dy_water', 'acc:well_turban_dy_moss', 'acc:well_turban_dy_ink', 'acc:well_turban_dy_lamp', 'acc:well_jambiya_dy_water', 'acc:well_jambiya_dy_moss', 'acc:well_jambiya_dy_ink', 'acc:well_jambiya_dy_lamp', 'acc:well_mask_water_dy_water', 'acc:well_mask_water_dy_moss', 'acc:well_mask_water_dy_ink', 'acc:well_mask_water_dy_lamp', 'acc:well_mask_mist_dy_water', 'acc:well_mask_mist_dy_moss', 'acc:well_mask_mist_dy_ink', 'acc:well_mask_mist_dy_lamp', 'acc:well_mask_mirror_dy_water', 'acc:well_mask_mirror_dy_moss', 'acc:well_mask_mirror_dy_ink', 'acc:well_mask_mirror_dy_lamp', 'acc:well_mask_venom_dy_water', 'acc:well_mask_venom_dy_moss', 'acc:well_mask_venom_dy_ink', 'acc:well_mask_venom_dy_lamp', 'acc:well_mask_stone_dy_water', 'acc:well_mask_stone_dy_moss', 'acc:well_mask_stone_dy_ink', 'acc:well_mask_stone_dy_lamp', 'acc:well_mask_floor_dy_water', 'acc:well_mask_floor_dy_moss', 'acc:well_mask_floor_dy_ink', 'acc:well_mask_floor_dy_lamp')) then
    raise exception '옷 이름 겹침: 깊은 우물'; end if;
end $c$;
insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select x.item_id, x.item_name, 'furniture', x.tier, x.description, false, '{}'::jsonb, 1, x.equipment_traits, false, x.reference_price, 1, 0, false
  from jsonb_to_recordset($J$[{"item_id":"hf_y_well_relic","item_name":"우물 유물 진열장","tier":4,"reference_price":0,"description":"마당 가구 · 깊은 우물. 깊은 우물 바닥에서 건진 유물을 늘어놓는 마당 진열장입니다. 놓아 두면 집주인이 건진 유물이 저절로 자리를 찾아 들고, 열두 점이 다 모이면 진열장이 은은하게 빛납니다. 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","equipment_traits":{"hk":"y_well_relic","kind":"floor","w":2,"d":1,"top":0,"cat":"마당","grade":4,"yard":"only"}},{"item_id":"hf_y_my_well","item_name":"내 마당 우물","tier":4,"reference_price":0,"description":"마당 가구 · 깊은 우물. 마른 우물을 닮은 작은 마당 우물입니다. 집주인이 깊은 우물에서 내려간 만큼 물빛이 차오르고 두레박 등불이 밝아집니다(다섯 단계). 별채 마당에만 놓을 수 있습니다. 놓으면 가방에서 빠지고, 거두면 곳간으로 갑니다.","equipment_traits":{"hk":"y_my_well","kind":"floor","w":2,"d":2,"top":0,"cat":"마당","grade":4,"yard":"only"}}]$J$::jsonb) as x(item_id text, item_name text, tier int, description text, equipment_traits jsonb, reference_price bigint)
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, equipment_traits = excluded.equipment_traits, tradeable = false, reference_price = excluded.reference_price;
select pg_temp.yh_wl_setjson('public.world_avatar_parts()'::regprocedure, public.world_avatar_parts()
  || jsonb_build_object('outfits', (public.world_avatar_parts() -> 'outfits') || $J${"acc:well_divehelm":{"slot":"acc","name":"놋 잠수 투구","grade":1},"acc:well_mask_floor":{"slot":"acc","name":"바닥 탈","grade":1},"acc:well_jambiya":{"slot":"acc","name":"보석 단검","grade":1},"acc:well_upgog_ember":{"slot":"acc","name":"이마 고글 · 주홍","grade":1},"acc:well_sprout":{"slot":"acc","name":"정수리 새싹","grade":1},"acc:well_upgog_black":{"slot":"acc","name":"이마 고글 · 검은 렌즈","grade":1},"bottom:well_diver":{"slot":"bottom","name":"잠수복 바지와 납 장화","grade":1},"acc:well_goggles":{"slot":"acc","name":"탐사 고글","grade":1},"acc:well_fez":{"slot":"acc","name":"술 달린 붉은 모자","grade":1},"acc:well_mask_mist":{"slot":"acc","name":"안개 탈","grade":1},"acc:well_monocle_l":{"slot":"acc","name":"외알 안경 · 왼눈","grade":1},"acc:well_goggles_peach":{"slot":"acc","name":"복숭아 고글","grade":1},"acc:well_eyepatch_r":{"slot":"acc","name":"외눈 안대 · 오른눈","grade":1},"top:well_diver":{"slot":"top","name":"잠수복 윗옷","grade":1},"bottom:well_tile":{"slot":"bottom","name":"얽힘 무늬 바지","grade":1},"bottom:well_jodhpur":{"slot":"bottom","name":"승마 바지와 긴 장화","grade":1},"acc:well_faceveil":{"slot":"acc","name":"입가리개 베일","grade":1},"acc:well_goggles_sky":{"slot":"acc","name":"하늘 고글","grade":1},"acc:well_mask_water":{"slot":"acc","name":"물귀 탈","grade":1},"acc:well_coinveil":{"slot":"acc","name":"동전 머리 장식","grade":1},"bottom:well_shalwar":{"slot":"bottom","name":"샬와르 바지와 붉은 신","grade":1},"top:well_dancer":{"slot":"top","name":"물길 무희 수놓은 윗옷","grade":1},"top:well_tile_top":{"slot":"top","name":"얽힘 무늬 윗옷","grade":1},"top:well_royal":{"slot":"top","name":"금실 장포","grade":1},"acc:well_diveknife":{"slot":"acc","name":"잠수 칼","grade":1},"bottom:well_dancer":{"slot":"bottom","name":"물길 무희 발목 바지","grade":1},"acc:well_side_hahoe":{"slot":"acc","name":"옆으로 쓴 하회탈","grade":1},"acc:well_goggles_ember":{"slot":"acc","name":"주홍 고글","grade":1},"top:well_waterseller":{"slot":"top","name":"물장수 수놓은 조끼","grade":1},"acc:well_goggles_rainbow":{"slot":"acc","name":"물무지개 고글","grade":1},"top:well_tile_cape":{"slot":"top","name":"얽힘 무늬 망토","grade":1},"acc:well_monocle":{"slot":"acc","name":"외알 안경 · 오른눈","grade":1},"acc:well_eyepatch":{"slot":"acc","name":"외눈 안대 · 왼눈","grade":1},"acc:well_goggles_black":{"slot":"acc","name":"검은 렌즈 고글","grade":1},"acc:well_helmet":{"slot":"acc","name":"헤드램프 탐사모","grade":1},"top:well_jacket":{"slot":"top","name":"우물 탐사대 야전 상의","grade":1},"acc:well_upgog_teal":{"slot":"acc","name":"이마 고글 · 청록","grade":1},"acc:well_masque":{"slot":"acc","name":"깃털 반가면","grade":1},"acc:well_mask_venom":{"slot":"acc","name":"독기 탈","grade":1},"acc:well_turban":{"slot":"acc","name":"보석 터번","grade":1},"acc:well_mask_stone":{"slot":"acc","name":"바위 탈","grade":1},"acc:well_dallah":{"slot":"acc","name":"놋 물주전자","grade":1},"bottom:well_royal":{"slot":"bottom","name":"비단 너른 바지","grade":1},"acc:well_mask_mirror":{"slot":"acc","name":"거울 탈","grade":1},"top:well_jacket_dy_water":{"slot":"top","name":"우물 탐사대 야전 상의 · 물빛","grade":1,"of":"top:well_jacket","dye":"water"},"top:well_jacket_dy_moss":{"slot":"top","name":"우물 탐사대 야전 상의 · 이끼","grade":1,"of":"top:well_jacket","dye":"moss"},"top:well_jacket_dy_ink":{"slot":"top","name":"우물 탐사대 야전 상의 · 바닥 먹","grade":1,"of":"top:well_jacket","dye":"ink"},"top:well_jacket_dy_lamp":{"slot":"top","name":"우물 탐사대 야전 상의 · 등불 금","grade":1,"of":"top:well_jacket","dye":"lamp"},"bottom:well_jodhpur_dy_water":{"slot":"bottom","name":"승마 바지와 긴 장화 · 물빛","grade":1,"of":"bottom:well_jodhpur","dye":"water"},"bottom:well_jodhpur_dy_moss":{"slot":"bottom","name":"승마 바지와 긴 장화 · 이끼","grade":1,"of":"bottom:well_jodhpur","dye":"moss"},"bottom:well_jodhpur_dy_ink":{"slot":"bottom","name":"승마 바지와 긴 장화 · 바닥 먹","grade":1,"of":"bottom:well_jodhpur","dye":"ink"},"bottom:well_jodhpur_dy_lamp":{"slot":"bottom","name":"승마 바지와 긴 장화 · 등불 금","grade":1,"of":"bottom:well_jodhpur","dye":"lamp"},"acc:well_helmet_dy_water":{"slot":"acc","name":"헤드램프 탐사모 · 물빛","grade":1,"of":"acc:well_helmet","dye":"water"},"acc:well_helmet_dy_moss":{"slot":"acc","name":"헤드램프 탐사모 · 이끼","grade":1,"of":"acc:well_helmet","dye":"moss"},"acc:well_helmet_dy_ink":{"slot":"acc","name":"헤드램프 탐사모 · 바닥 먹","grade":1,"of":"acc:well_helmet","dye":"ink"},"acc:well_helmet_dy_lamp":{"slot":"acc","name":"헤드램프 탐사모 · 등불 금","grade":1,"of":"acc:well_helmet","dye":"lamp"},"acc:well_goggles_dy_water":{"slot":"acc","name":"탐사 고글 · 물빛","grade":1,"of":"acc:well_goggles","dye":"water"},"acc:well_goggles_dy_moss":{"slot":"acc","name":"탐사 고글 · 이끼","grade":1,"of":"acc:well_goggles","dye":"moss"},"acc:well_goggles_dy_ink":{"slot":"acc","name":"탐사 고글 · 바닥 먹","grade":1,"of":"acc:well_goggles","dye":"ink"},"acc:well_goggles_dy_lamp":{"slot":"acc","name":"탐사 고글 · 등불 금","grade":1,"of":"acc:well_goggles","dye":"lamp"},"top:well_waterseller_dy_water":{"slot":"top","name":"물장수 수놓은 조끼 · 물빛","grade":1,"of":"top:well_waterseller","dye":"water"},"top:well_waterseller_dy_moss":{"slot":"top","name":"물장수 수놓은 조끼 · 이끼","grade":1,"of":"top:well_waterseller","dye":"moss"},"top:well_waterseller_dy_ink":{"slot":"top","name":"물장수 수놓은 조끼 · 바닥 먹","grade":1,"of":"top:well_waterseller","dye":"ink"},"top:well_waterseller_dy_lamp":{"slot":"top","name":"물장수 수놓은 조끼 · 등불 금","grade":1,"of":"top:well_waterseller","dye":"lamp"},"bottom:well_shalwar_dy_water":{"slot":"bottom","name":"샬와르 바지와 붉은 신 · 물빛","grade":1,"of":"bottom:well_shalwar","dye":"water"},"bottom:well_shalwar_dy_moss":{"slot":"bottom","name":"샬와르 바지와 붉은 신 · 이끼","grade":1,"of":"bottom:well_shalwar","dye":"moss"},"bottom:well_shalwar_dy_ink":{"slot":"bottom","name":"샬와르 바지와 붉은 신 · 바닥 먹","grade":1,"of":"bottom:well_shalwar","dye":"ink"},"bottom:well_shalwar_dy_lamp":{"slot":"bottom","name":"샬와르 바지와 붉은 신 · 등불 금","grade":1,"of":"bottom:well_shalwar","dye":"lamp"},"acc:well_fez_dy_water":{"slot":"acc","name":"술 달린 붉은 모자 · 물빛","grade":1,"of":"acc:well_fez","dye":"water"},"acc:well_fez_dy_moss":{"slot":"acc","name":"술 달린 붉은 모자 · 이끼","grade":1,"of":"acc:well_fez","dye":"moss"},"acc:well_fez_dy_ink":{"slot":"acc","name":"술 달린 붉은 모자 · 바닥 먹","grade":1,"of":"acc:well_fez","dye":"ink"},"acc:well_fez_dy_lamp":{"slot":"acc","name":"술 달린 붉은 모자 · 등불 금","grade":1,"of":"acc:well_fez","dye":"lamp"},"acc:well_dallah_dy_water":{"slot":"acc","name":"놋 물주전자 · 물빛","grade":1,"of":"acc:well_dallah","dye":"water"},"acc:well_dallah_dy_moss":{"slot":"acc","name":"놋 물주전자 · 이끼","grade":1,"of":"acc:well_dallah","dye":"moss"},"acc:well_dallah_dy_ink":{"slot":"acc","name":"놋 물주전자 · 바닥 먹","grade":1,"of":"acc:well_dallah","dye":"ink"},"acc:well_dallah_dy_lamp":{"slot":"acc","name":"놋 물주전자 · 등불 금","grade":1,"of":"acc:well_dallah","dye":"lamp"},"top:well_dancer_dy_water":{"slot":"top","name":"물길 무희 수놓은 윗옷 · 물빛","grade":1,"of":"top:well_dancer","dye":"water"},"top:well_dancer_dy_moss":{"slot":"top","name":"물길 무희 수놓은 윗옷 · 이끼","grade":1,"of":"top:well_dancer","dye":"moss"},"top:well_dancer_dy_ink":{"slot":"top","name":"물길 무희 수놓은 윗옷 · 바닥 먹","grade":1,"of":"top:well_dancer","dye":"ink"},"top:well_dancer_dy_lamp":{"slot":"top","name":"물길 무희 수놓은 윗옷 · 등불 금","grade":1,"of":"top:well_dancer","dye":"lamp"},"bottom:well_dancer_dy_water":{"slot":"bottom","name":"물길 무희 발목 바지 · 물빛","grade":1,"of":"bottom:well_dancer","dye":"water"},"bottom:well_dancer_dy_moss":{"slot":"bottom","name":"물길 무희 발목 바지 · 이끼","grade":1,"of":"bottom:well_dancer","dye":"moss"},"bottom:well_dancer_dy_ink":{"slot":"bottom","name":"물길 무희 발목 바지 · 바닥 먹","grade":1,"of":"bottom:well_dancer","dye":"ink"},"bottom:well_dancer_dy_lamp":{"slot":"bottom","name":"물길 무희 발목 바지 · 등불 금","grade":1,"of":"bottom:well_dancer","dye":"lamp"},"acc:well_coinveil_dy_water":{"slot":"acc","name":"동전 머리 장식 · 물빛","grade":1,"of":"acc:well_coinveil","dye":"water"},"acc:well_coinveil_dy_moss":{"slot":"acc","name":"동전 머리 장식 · 이끼","grade":1,"of":"acc:well_coinveil","dye":"moss"},"acc:well_coinveil_dy_ink":{"slot":"acc","name":"동전 머리 장식 · 바닥 먹","grade":1,"of":"acc:well_coinveil","dye":"ink"},"acc:well_coinveil_dy_lamp":{"slot":"acc","name":"동전 머리 장식 · 등불 금","grade":1,"of":"acc:well_coinveil","dye":"lamp"},"acc:well_faceveil_dy_water":{"slot":"acc","name":"입가리개 베일 · 물빛","grade":1,"of":"acc:well_faceveil","dye":"water"},"acc:well_faceveil_dy_moss":{"slot":"acc","name":"입가리개 베일 · 이끼","grade":1,"of":"acc:well_faceveil","dye":"moss"},"acc:well_faceveil_dy_ink":{"slot":"acc","name":"입가리개 베일 · 바닥 먹","grade":1,"of":"acc:well_faceveil","dye":"ink"},"acc:well_faceveil_dy_lamp":{"slot":"acc","name":"입가리개 베일 · 등불 금","grade":1,"of":"acc:well_faceveil","dye":"lamp"},"top:well_tile_top_dy_water":{"slot":"top","name":"얽힘 무늬 윗옷 · 물빛","grade":1,"of":"top:well_tile_top","dye":"water"},"top:well_tile_top_dy_moss":{"slot":"top","name":"얽힘 무늬 윗옷 · 이끼","grade":1,"of":"top:well_tile_top","dye":"moss"},"top:well_tile_top_dy_ink":{"slot":"top","name":"얽힘 무늬 윗옷 · 바닥 먹","grade":1,"of":"top:well_tile_top","dye":"ink"},"top:well_tile_top_dy_lamp":{"slot":"top","name":"얽힘 무늬 윗옷 · 등불 금","grade":1,"of":"top:well_tile_top","dye":"lamp"},"top:well_tile_cape_dy_water":{"slot":"top","name":"얽힘 무늬 망토 · 물빛","grade":1,"of":"top:well_tile_cape","dye":"water"},"top:well_tile_cape_dy_moss":{"slot":"top","name":"얽힘 무늬 망토 · 이끼","grade":1,"of":"top:well_tile_cape","dye":"moss"},"top:well_tile_cape_dy_ink":{"slot":"top","name":"얽힘 무늬 망토 · 바닥 먹","grade":1,"of":"top:well_tile_cape","dye":"ink"},"top:well_tile_cape_dy_lamp":{"slot":"top","name":"얽힘 무늬 망토 · 등불 금","grade":1,"of":"top:well_tile_cape","dye":"lamp"},"bottom:well_tile_dy_water":{"slot":"bottom","name":"얽힘 무늬 바지 · 물빛","grade":1,"of":"bottom:well_tile","dye":"water"},"bottom:well_tile_dy_moss":{"slot":"bottom","name":"얽힘 무늬 바지 · 이끼","grade":1,"of":"bottom:well_tile","dye":"moss"},"bottom:well_tile_dy_ink":{"slot":"bottom","name":"얽힘 무늬 바지 · 바닥 먹","grade":1,"of":"bottom:well_tile","dye":"ink"},"bottom:well_tile_dy_lamp":{"slot":"bottom","name":"얽힘 무늬 바지 · 등불 금","grade":1,"of":"bottom:well_tile","dye":"lamp"},"top:well_diver_dy_water":{"slot":"top","name":"잠수복 윗옷 · 물빛","grade":1,"of":"top:well_diver","dye":"water"},"top:well_diver_dy_moss":{"slot":"top","name":"잠수복 윗옷 · 이끼","grade":1,"of":"top:well_diver","dye":"moss"},"top:well_diver_dy_ink":{"slot":"top","name":"잠수복 윗옷 · 바닥 먹","grade":1,"of":"top:well_diver","dye":"ink"},"top:well_diver_dy_lamp":{"slot":"top","name":"잠수복 윗옷 · 등불 금","grade":1,"of":"top:well_diver","dye":"lamp"},"bottom:well_diver_dy_water":{"slot":"bottom","name":"잠수복 바지와 납 장화 · 물빛","grade":1,"of":"bottom:well_diver","dye":"water"},"bottom:well_diver_dy_moss":{"slot":"bottom","name":"잠수복 바지와 납 장화 · 이끼","grade":1,"of":"bottom:well_diver","dye":"moss"},"bottom:well_diver_dy_ink":{"slot":"bottom","name":"잠수복 바지와 납 장화 · 바닥 먹","grade":1,"of":"bottom:well_diver","dye":"ink"},"bottom:well_diver_dy_lamp":{"slot":"bottom","name":"잠수복 바지와 납 장화 · 등불 금","grade":1,"of":"bottom:well_diver","dye":"lamp"},"acc:well_divehelm_dy_water":{"slot":"acc","name":"놋 잠수 투구 · 물빛","grade":1,"of":"acc:well_divehelm","dye":"water"},"acc:well_divehelm_dy_moss":{"slot":"acc","name":"놋 잠수 투구 · 이끼","grade":1,"of":"acc:well_divehelm","dye":"moss"},"acc:well_divehelm_dy_ink":{"slot":"acc","name":"놋 잠수 투구 · 바닥 먹","grade":1,"of":"acc:well_divehelm","dye":"ink"},"acc:well_divehelm_dy_lamp":{"slot":"acc","name":"놋 잠수 투구 · 등불 금","grade":1,"of":"acc:well_divehelm","dye":"lamp"},"acc:well_diveknife_dy_water":{"slot":"acc","name":"잠수 칼 · 물빛","grade":1,"of":"acc:well_diveknife","dye":"water"},"acc:well_diveknife_dy_moss":{"slot":"acc","name":"잠수 칼 · 이끼","grade":1,"of":"acc:well_diveknife","dye":"moss"},"acc:well_diveknife_dy_ink":{"slot":"acc","name":"잠수 칼 · 바닥 먹","grade":1,"of":"acc:well_diveknife","dye":"ink"},"acc:well_diveknife_dy_lamp":{"slot":"acc","name":"잠수 칼 · 등불 금","grade":1,"of":"acc:well_diveknife","dye":"lamp"},"top:well_royal_dy_water":{"slot":"top","name":"금실 장포 · 물빛","grade":1,"of":"top:well_royal","dye":"water"},"top:well_royal_dy_moss":{"slot":"top","name":"금실 장포 · 이끼","grade":1,"of":"top:well_royal","dye":"moss"},"top:well_royal_dy_ink":{"slot":"top","name":"금실 장포 · 바닥 먹","grade":1,"of":"top:well_royal","dye":"ink"},"top:well_royal_dy_lamp":{"slot":"top","name":"금실 장포 · 등불 금","grade":1,"of":"top:well_royal","dye":"lamp"},"bottom:well_royal_dy_water":{"slot":"bottom","name":"비단 너른 바지 · 물빛","grade":1,"of":"bottom:well_royal","dye":"water"},"bottom:well_royal_dy_moss":{"slot":"bottom","name":"비단 너른 바지 · 이끼","grade":1,"of":"bottom:well_royal","dye":"moss"},"bottom:well_royal_dy_ink":{"slot":"bottom","name":"비단 너른 바지 · 바닥 먹","grade":1,"of":"bottom:well_royal","dye":"ink"},"bottom:well_royal_dy_lamp":{"slot":"bottom","name":"비단 너른 바지 · 등불 금","grade":1,"of":"bottom:well_royal","dye":"lamp"},"acc:well_turban_dy_water":{"slot":"acc","name":"보석 터번 · 물빛","grade":1,"of":"acc:well_turban","dye":"water"},"acc:well_turban_dy_moss":{"slot":"acc","name":"보석 터번 · 이끼","grade":1,"of":"acc:well_turban","dye":"moss"},"acc:well_turban_dy_ink":{"slot":"acc","name":"보석 터번 · 바닥 먹","grade":1,"of":"acc:well_turban","dye":"ink"},"acc:well_turban_dy_lamp":{"slot":"acc","name":"보석 터번 · 등불 금","grade":1,"of":"acc:well_turban","dye":"lamp"},"acc:well_jambiya_dy_water":{"slot":"acc","name":"보석 단검 · 물빛","grade":1,"of":"acc:well_jambiya","dye":"water"},"acc:well_jambiya_dy_moss":{"slot":"acc","name":"보석 단검 · 이끼","grade":1,"of":"acc:well_jambiya","dye":"moss"},"acc:well_jambiya_dy_ink":{"slot":"acc","name":"보석 단검 · 바닥 먹","grade":1,"of":"acc:well_jambiya","dye":"ink"},"acc:well_jambiya_dy_lamp":{"slot":"acc","name":"보석 단검 · 등불 금","grade":1,"of":"acc:well_jambiya","dye":"lamp"},"acc:well_mask_water_dy_water":{"slot":"acc","name":"물귀 탈 · 물빛","grade":1,"of":"acc:well_mask_water","dye":"water"},"acc:well_mask_water_dy_moss":{"slot":"acc","name":"물귀 탈 · 이끼","grade":1,"of":"acc:well_mask_water","dye":"moss"},"acc:well_mask_water_dy_ink":{"slot":"acc","name":"물귀 탈 · 바닥 먹","grade":1,"of":"acc:well_mask_water","dye":"ink"},"acc:well_mask_water_dy_lamp":{"slot":"acc","name":"물귀 탈 · 등불 금","grade":1,"of":"acc:well_mask_water","dye":"lamp"},"acc:well_mask_mist_dy_water":{"slot":"acc","name":"안개 탈 · 물빛","grade":1,"of":"acc:well_mask_mist","dye":"water"},"acc:well_mask_mist_dy_moss":{"slot":"acc","name":"안개 탈 · 이끼","grade":1,"of":"acc:well_mask_mist","dye":"moss"},"acc:well_mask_mist_dy_ink":{"slot":"acc","name":"안개 탈 · 바닥 먹","grade":1,"of":"acc:well_mask_mist","dye":"ink"},"acc:well_mask_mist_dy_lamp":{"slot":"acc","name":"안개 탈 · 등불 금","grade":1,"of":"acc:well_mask_mist","dye":"lamp"},"acc:well_mask_mirror_dy_water":{"slot":"acc","name":"거울 탈 · 물빛","grade":1,"of":"acc:well_mask_mirror","dye":"water"},"acc:well_mask_mirror_dy_moss":{"slot":"acc","name":"거울 탈 · 이끼","grade":1,"of":"acc:well_mask_mirror","dye":"moss"},"acc:well_mask_mirror_dy_ink":{"slot":"acc","name":"거울 탈 · 바닥 먹","grade":1,"of":"acc:well_mask_mirror","dye":"ink"},"acc:well_mask_mirror_dy_lamp":{"slot":"acc","name":"거울 탈 · 등불 금","grade":1,"of":"acc:well_mask_mirror","dye":"lamp"},"acc:well_mask_venom_dy_water":{"slot":"acc","name":"독기 탈 · 물빛","grade":1,"of":"acc:well_mask_venom","dye":"water"},"acc:well_mask_venom_dy_moss":{"slot":"acc","name":"독기 탈 · 이끼","grade":1,"of":"acc:well_mask_venom","dye":"moss"},"acc:well_mask_venom_dy_ink":{"slot":"acc","name":"독기 탈 · 바닥 먹","grade":1,"of":"acc:well_mask_venom","dye":"ink"},"acc:well_mask_venom_dy_lamp":{"slot":"acc","name":"독기 탈 · 등불 금","grade":1,"of":"acc:well_mask_venom","dye":"lamp"},"acc:well_mask_stone_dy_water":{"slot":"acc","name":"바위 탈 · 물빛","grade":1,"of":"acc:well_mask_stone","dye":"water"},"acc:well_mask_stone_dy_moss":{"slot":"acc","name":"바위 탈 · 이끼","grade":1,"of":"acc:well_mask_stone","dye":"moss"},"acc:well_mask_stone_dy_ink":{"slot":"acc","name":"바위 탈 · 바닥 먹","grade":1,"of":"acc:well_mask_stone","dye":"ink"},"acc:well_mask_stone_dy_lamp":{"slot":"acc","name":"바위 탈 · 등불 금","grade":1,"of":"acc:well_mask_stone","dye":"lamp"},"acc:well_mask_floor_dy_water":{"slot":"acc","name":"바닥 탈 · 물빛","grade":1,"of":"acc:well_mask_floor","dye":"water"},"acc:well_mask_floor_dy_moss":{"slot":"acc","name":"바닥 탈 · 이끼","grade":1,"of":"acc:well_mask_floor","dye":"moss"},"acc:well_mask_floor_dy_ink":{"slot":"acc","name":"바닥 탈 · 바닥 먹","grade":1,"of":"acc:well_mask_floor","dye":"ink"},"acc:well_mask_floor_dy_lamp":{"slot":"acc","name":"바닥 탈 · 등불 금","grade":1,"of":"acc:well_mask_floor","dye":"lamp"}}$J$::jsonb, 'masks', (public.world_avatar_parts() -> 'masks') || $J${"bottom:well_diver":{"n":20,"deco":1},"top:well_diver":{"n":54,"deco":3},"bottom:well_tile":{"n":24,"deco":2},"bottom:well_jodhpur":{"n":20,"deco":1},"bottom:well_shalwar":{"n":30,"deco":2},"top:well_dancer":{"n":26,"deco":3},"top:well_tile_top":{"n":37,"deco":3},"top:well_royal":{"n":62,"deco":2},"bottom:well_dancer":{"n":31,"deco":2},"top:well_waterseller":{"n":42,"deco":3},"top:well_tile_cape":{"n":51,"deco":3},"top:well_jacket":{"n":60,"deco":3},"bottom:well_royal":{"n":45,"deco":1}}$J$::jsonb));
select pg_temp.yh_wl_setjson('public.world_outfit_rules()'::regprocedure, jsonb_set(public.world_outfit_rules(), '{src}', coalesce(public.world_outfit_rules() -> 'src', '{}'::jsonb) || $J${"acc:well_divehelm":"깊은 우물 징표 교환","acc:well_mask_floor":"깊은 우물 징표 교환","acc:well_jambiya":"깊은 우물 징표 교환","acc:well_upgog_ember":"깊은 우물 징표 교환","acc:well_sprout":"깊은 우물 징표 교환","acc:well_upgog_black":"깊은 우물 징표 교환","bottom:well_diver":"깊은 우물 징표 교환","acc:well_goggles":"깊은 우물 징표 교환","acc:well_fez":"깊은 우물 징표 교환","acc:well_mask_mist":"깊은 우물 징표 교환","acc:well_monocle_l":"깊은 우물 징표 교환","acc:well_goggles_peach":"깊은 우물 징표 교환","acc:well_eyepatch_r":"깊은 우물 징표 교환","top:well_diver":"깊은 우물 징표 교환","bottom:well_tile":"깊은 우물 징표 교환","bottom:well_jodhpur":"깊은 우물 징표 교환","acc:well_faceveil":"깊은 우물 징표 교환","acc:well_goggles_sky":"깊은 우물 징표 교환","acc:well_mask_water":"깊은 우물 징표 교환","acc:well_coinveil":"깊은 우물 징표 교환","bottom:well_shalwar":"깊은 우물 징표 교환","top:well_dancer":"깊은 우물 징표 교환","top:well_tile_top":"깊은 우물 징표 교환","top:well_royal":"깊은 우물 징표 교환","acc:well_diveknife":"깊은 우물 징표 교환","bottom:well_dancer":"깊은 우물 징표 교환","acc:well_side_hahoe":"깊은 우물 징표 교환","acc:well_goggles_ember":"깊은 우물 징표 교환","top:well_waterseller":"깊은 우물 징표 교환","acc:well_goggles_rainbow":"깊은 우물 징표 교환","top:well_tile_cape":"깊은 우물 징표 교환","acc:well_monocle":"깊은 우물 징표 교환","acc:well_eyepatch":"깊은 우물 징표 교환","acc:well_goggles_black":"깊은 우물 징표 교환","acc:well_helmet":"깊은 우물 징표 교환","top:well_jacket":"깊은 우물 징표 교환","acc:well_upgog_teal":"깊은 우물 징표 교환","acc:well_masque":"깊은 우물 징표 교환","acc:well_mask_venom":"깊은 우물 징표 교환","acc:well_turban":"깊은 우물 징표 교환","acc:well_mask_stone":"깊은 우물 징표 교환","acc:well_dallah":"깊은 우물 징표 교환","bottom:well_royal":"깊은 우물 징표 교환","acc:well_mask_mirror":"깊은 우물 징표 교환","top:well_jacket_dy_water":"깊은 우물 「물빛 들이기」","top:well_jacket_dy_moss":"깊은 우물 「물빛 들이기」","top:well_jacket_dy_ink":"깊은 우물 「물빛 들이기」","top:well_jacket_dy_lamp":"깊은 우물 「물빛 들이기」","bottom:well_jodhpur_dy_water":"깊은 우물 「물빛 들이기」","bottom:well_jodhpur_dy_moss":"깊은 우물 「물빛 들이기」","bottom:well_jodhpur_dy_ink":"깊은 우물 「물빛 들이기」","bottom:well_jodhpur_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_helmet_dy_water":"깊은 우물 「물빛 들이기」","acc:well_helmet_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_helmet_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_helmet_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_goggles_dy_water":"깊은 우물 「물빛 들이기」","acc:well_goggles_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_goggles_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_goggles_dy_lamp":"깊은 우물 「물빛 들이기」","top:well_waterseller_dy_water":"깊은 우물 「물빛 들이기」","top:well_waterseller_dy_moss":"깊은 우물 「물빛 들이기」","top:well_waterseller_dy_ink":"깊은 우물 「물빛 들이기」","top:well_waterseller_dy_lamp":"깊은 우물 「물빛 들이기」","bottom:well_shalwar_dy_water":"깊은 우물 「물빛 들이기」","bottom:well_shalwar_dy_moss":"깊은 우물 「물빛 들이기」","bottom:well_shalwar_dy_ink":"깊은 우물 「물빛 들이기」","bottom:well_shalwar_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_fez_dy_water":"깊은 우물 「물빛 들이기」","acc:well_fez_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_fez_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_fez_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_dallah_dy_water":"깊은 우물 「물빛 들이기」","acc:well_dallah_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_dallah_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_dallah_dy_lamp":"깊은 우물 「물빛 들이기」","top:well_dancer_dy_water":"깊은 우물 「물빛 들이기」","top:well_dancer_dy_moss":"깊은 우물 「물빛 들이기」","top:well_dancer_dy_ink":"깊은 우물 「물빛 들이기」","top:well_dancer_dy_lamp":"깊은 우물 「물빛 들이기」","bottom:well_dancer_dy_water":"깊은 우물 「물빛 들이기」","bottom:well_dancer_dy_moss":"깊은 우물 「물빛 들이기」","bottom:well_dancer_dy_ink":"깊은 우물 「물빛 들이기」","bottom:well_dancer_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_coinveil_dy_water":"깊은 우물 「물빛 들이기」","acc:well_coinveil_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_coinveil_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_coinveil_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_faceveil_dy_water":"깊은 우물 「물빛 들이기」","acc:well_faceveil_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_faceveil_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_faceveil_dy_lamp":"깊은 우물 「물빛 들이기」","top:well_tile_top_dy_water":"깊은 우물 「물빛 들이기」","top:well_tile_top_dy_moss":"깊은 우물 「물빛 들이기」","top:well_tile_top_dy_ink":"깊은 우물 「물빛 들이기」","top:well_tile_top_dy_lamp":"깊은 우물 「물빛 들이기」","top:well_tile_cape_dy_water":"깊은 우물 「물빛 들이기」","top:well_tile_cape_dy_moss":"깊은 우물 「물빛 들이기」","top:well_tile_cape_dy_ink":"깊은 우물 「물빛 들이기」","top:well_tile_cape_dy_lamp":"깊은 우물 「물빛 들이기」","bottom:well_tile_dy_water":"깊은 우물 「물빛 들이기」","bottom:well_tile_dy_moss":"깊은 우물 「물빛 들이기」","bottom:well_tile_dy_ink":"깊은 우물 「물빛 들이기」","bottom:well_tile_dy_lamp":"깊은 우물 「물빛 들이기」","top:well_diver_dy_water":"깊은 우물 「물빛 들이기」","top:well_diver_dy_moss":"깊은 우물 「물빛 들이기」","top:well_diver_dy_ink":"깊은 우물 「물빛 들이기」","top:well_diver_dy_lamp":"깊은 우물 「물빛 들이기」","bottom:well_diver_dy_water":"깊은 우물 「물빛 들이기」","bottom:well_diver_dy_moss":"깊은 우물 「물빛 들이기」","bottom:well_diver_dy_ink":"깊은 우물 「물빛 들이기」","bottom:well_diver_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_divehelm_dy_water":"깊은 우물 「물빛 들이기」","acc:well_divehelm_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_divehelm_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_divehelm_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_diveknife_dy_water":"깊은 우물 「물빛 들이기」","acc:well_diveknife_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_diveknife_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_diveknife_dy_lamp":"깊은 우물 「물빛 들이기」","top:well_royal_dy_water":"깊은 우물 「물빛 들이기」","top:well_royal_dy_moss":"깊은 우물 「물빛 들이기」","top:well_royal_dy_ink":"깊은 우물 「물빛 들이기」","top:well_royal_dy_lamp":"깊은 우물 「물빛 들이기」","bottom:well_royal_dy_water":"깊은 우물 「물빛 들이기」","bottom:well_royal_dy_moss":"깊은 우물 「물빛 들이기」","bottom:well_royal_dy_ink":"깊은 우물 「물빛 들이기」","bottom:well_royal_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_turban_dy_water":"깊은 우물 「물빛 들이기」","acc:well_turban_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_turban_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_turban_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_jambiya_dy_water":"깊은 우물 「물빛 들이기」","acc:well_jambiya_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_jambiya_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_jambiya_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_mask_water_dy_water":"깊은 우물 「물빛 들이기」","acc:well_mask_water_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_mask_water_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_mask_water_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_mask_mist_dy_water":"깊은 우물 「물빛 들이기」","acc:well_mask_mist_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_mask_mist_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_mask_mist_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_mask_mirror_dy_water":"깊은 우물 「물빛 들이기」","acc:well_mask_mirror_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_mask_mirror_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_mask_mirror_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_mask_venom_dy_water":"깊은 우물 「물빛 들이기」","acc:well_mask_venom_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_mask_venom_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_mask_venom_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_mask_stone_dy_water":"깊은 우물 「물빛 들이기」","acc:well_mask_stone_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_mask_stone_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_mask_stone_dy_lamp":"깊은 우물 「물빛 들이기」","acc:well_mask_floor_dy_water":"깊은 우물 「물빛 들이기」","acc:well_mask_floor_dy_moss":"깊은 우물 「물빛 들이기」","acc:well_mask_floor_dy_ink":"깊은 우물 「물빛 들이기」","acc:well_mask_floor_dy_lamp":"깊은 우물 「물빛 들이기」"}$J$::jsonb));
select pg_temp.yh_wl_setjson('public.world_pet_skin_rules()'::regprocedure, jsonb_set(public.world_pet_skin_rules(), '{skins}', (public.world_pet_skin_rules() -> 'skins') || $J${"wl_kingfisher":{"pet":"baby_crow","name":"두레박 물총새","how":"earn","by":"well","n":1,"src":"깊은 우물을 1바퀴 돌기","reveal":"hwq_15"},"wl_olm":{"pet":"baby_croc","name":"우물 바닥 흰 영원","how":"earn","by":"well","n":3,"src":"깊은 우물을 3바퀴 돌기","reveal":"hwq_15"},"wl_meerkat":{"pet":"little_ferret","name":"물길 지킴이 미어캣","how":"earn","by":"well","n":5,"src":"깊은 우물을 5바퀴 돌기","reveal":"hwq_15"},"wl_damselfly":{"pet":"dragonfly","name":"깊은 물빛 실잠자리","how":"earn","by":"well","n":10,"src":"깊은 우물을 10바퀴 돌기","reveal":"hwq_15"}}$J$::jsonb));
insert into public.world_cosmetic_catalog(cosmetic_key, kind, tier, cosmetic_name, condition_text, category, rule, hidden, active, sort)
select x.k, x.kind, x.tier, x.nm, x.c, '깊은 우물', x.r, false, true, x.s from jsonb_to_recordset($J$[{"k":"fr_well","kind":"frame","tier":"legend","nm":"두레박줄","c":"깊은 우물 50층에 닿는다","r":{"well":"deep","n":50},"s":1160},{"k":"sl_well","kind":"seal","tier":"legend","nm":"낙관 「井」","c":"깊은 우물 바닥(200층)에 닿는다","r":{"well":"deep","n":200},"s":1161}]$J$::jsonb) as x(k text, kind text, tier text, nm text, c text, r jsonb, s int)
on conflict (cosmetic_key) do update set cosmetic_name = excluded.cosmetic_name, condition_text = excluded.condition_text, rule = excluded.rule, tier = excluded.tier, category = excluded.category;

select public.world_title_counts_sync();

select pg_temp.yh_wl_setjson('public.world_well_rules()'::regprocedure, public.world_well_rules());
