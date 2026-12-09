update public.world_map_regions r set travel_from = array_append(r.travel_from, l.b)
  from (values ('bs_geo', 'dm_field'), ('dm_field', 'bs_geo'), ('dm_field', 'pd_shore'), ('pd_shore', 'dm_field'), ('dm_city', 'dm_gate'), ('dm_gate', 'dm_city')) l(a, b)
 where r.region_id = l.a and not (l.b = any (r.travel_from));

update public.world_patch_notes set body = body
  || case when position('## ' || to_char(now() at time zone 'Asia/Seoul', 'FMMM"월" FMDD"일"') || ' 업데이트' in body) = 0
       then E'\n## ' || to_char(now() at time zone 'Asia/Seoul', 'FMMM"월" FMDD"일"') || E' 업데이트\n' else '' end
  || $n$- [건넛누리] 끊겨 있던 길 셋을 이었습니다: 김 오르는 비탈 ↔ 달맞이 들녘, 달맞이 들녘 ↔ 밀물 둑길, 달맞이성 ↔ 재 덮인 옛 관문. 화덕골에서 달맞이성까지 크게 돌아가던 길이 짧아집니다.
$n$ where note_id = '4.0.0' and position('[건넛누리] 끊겨 있던 길 셋을' in body) = 0;
