create or replace function pg_temp.yh_sub(d text, o text, n text, c int) returns text language plpgsql as $$
begin
  if (length(d) - length(replace(d, o, ''))) / length(o) <> c then raise exception 'anchor % x% : %', c, (length(d) - length(replace(d, o, ''))) / length(o), left(o, 80); end if;
  return replace(d, o, n);
end $$;

create or replace function public.world_masil_rules()
 returns jsonb language plpgsql immutable set search_path to '' as $function$
begin
  return '{"pat": 1, "feed": 1, "food": "pet_food", "gift": {"max": 5, "deny": ["gwiryeong_cho"], "deny_like": ["bj_map_%"]}, "show": 5, "hours": 4, "notes": {"fed": ["든든히 얻어먹고 왔는지, 돌아오자마자 꾸벅꾸벅 졸기 시작합니다.", "무언가 맛있는 걸 얻어먹었는지, 곁을 맴돌며 자꾸만 들썩입니다.", "남의 집 밥도 맛있었지만, 제 밥그릇을 보자 반가운 기색입니다.", "배불리 먹고 온 듯, 오늘은 유난히 느긋하게 움직입니다."], "met": ["다른 손님 동무와 어울리고 왔는지, 할 이야기가 많은 듯 곁을 떠나지 않습니다.", "낯선 동무와 실컷 어울렸는지, 들뜬 기색이 한참 가시지 않습니다.", "새 벗을 사귀고 왔는지, 혼자 있는데도 누군가를 부르듯 소리를 냅니다.", "다른 동무와 자리다툼이라도 했는지, 조금 뿌루퉁하지만 곧 풀립니다."], "pat": ["그 집 주인이 쓰다듬어 주었는지, 돌아와서는 내 손길도 기다리는 눈치입니다.", "누군가 한참 쓰다듬어 주었는지, 온몸이 반질반질 윤이 납니다.", "귀여움을 듬뿍 받고 왔는지, 의기양양한 기색이 가득합니다.", "남의 손길도 좋았지만 역시 내 손이 편한지, 돌아오자마자 곁에 붙습니다."], "furn": ["「{가구}」 곁에서 한참을 놀다 왔는지, 낯선 집 냄새를 잔뜩 묻혀 왔습니다.", "「{가구}」 곁에서 실컷 놀았다는 듯, 돌아오자마자 신이 나서 곁을 맴돕니다.", "「{가구}」 둘레를 몇 바퀴나 돌았는지, 제자리에 돌아와서야 털썩 쉽니다.", "「{가구}」 구경을 실컷 하고 왔는지, 제집 가구 사이를 오가며 하나하나 확인합니다."], "head": "{집}님 {곳}에 다녀왔습니다.", "none": ["낯선 집을 한 바퀴 돌고 왔는지, 몸에 흙이 조금 묻어 있습니다.", "남의 집 볕을 조용히 쬐다 왔는지, 볕 기운이 아직 남아 있습니다.", "낯선 별채 구석구석을 살피고 왔는지, 제집에 와서야 마음이 놓이는 눈치입니다.", "조용히 한숨 자고 왔는지, 아직 잠기운이 덜 가셨습니다."], "place": {"yard": "마당", "house": "별채"}}, "guests": 3, "titles": [5, 15, 30], "per_day": 1, "affinity": 3, "active_days": 2, "react": {"pat": ["손에 몸을 기댄 채 가만히 있습니다.", "손길이 싫지 않은지 살며시 곁으로 붙어 옵니다.", "처음엔 머뭇거리다가 이내 편안한 기색이 됩니다."], "feed": ["먹이를 맛있게 먹고 기분 좋은 기색입니다.", "먹이를 남김없이 먹고 한 번 더 달라는 듯 곁을 맴돕니다.", "낯선 집 먹이인데도 아주 맛있게 먹습니다."]}}'::jsonb;
end $function$;

do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_pet_masil(text, text, uuid)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$' 눈을 가늘게 뜨고 손에 머리를 비빕니다.'$q$, $q$' ' || (ru -> 'react' -> 'pat' ->> floor(random() * jsonb_array_length(ru -> 'react' -> 'pat'))::int)$q$, 1);
  d := pg_temp.yh_sub(d, $q$' 먹이를 맛있게 먹고 꼬리를 흔듭니다.'$q$, $q$' ' || (ru -> 'react' -> 'feed' ->> floor(random() * jsonb_array_length(ru -> 'react' -> 'feed'))::int)$q$, 1);
  execute d;
end $m$;
