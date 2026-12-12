update public.world_map_regions r set travel_from = array(select distinct x from unnest(r.travel_from || l.bs) x order by x)
  from (select v.a, array_agg(v.b) bs from (values ('bs_geo', 'dm_field'), ('dm_field', 'bs_geo'), ('dm_field', 'pd_shore'), ('pd_shore', 'dm_field'), ('dm_bamboo', 'dm_gate'), ('dm_gate', 'dm_bamboo'), ('dm_archive', 'dm_field'), ('dm_field', 'dm_archive'), ('nm_snow', 'nm_gorge'), ('nm_gorge', 'nm_snow'), ('dm_bamboo', 'nm_snow'), ('nm_snow', 'dm_bamboo'), ('dm_field', 'gr_pavilion'), ('gr_pavilion', 'dm_field'), ('dm_archive', 'dm_bamboo'), ('dm_bamboo', 'dm_archive')) v(a, b) group by v.a) l
 where r.region_id = l.a and not (l.bs <@ r.travel_from);

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 9일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 9일' || E' 업데이트\n' else '' end
  || $n$- [건넛누리] 본토와 이어짐이 같도록 끊겨 있던 길 여덟을 이었습니다: 김 오르는 비탈 ↔ 달맞이 들녘, 달맞이 들녘 ↔ 밀물 둑길·왕실 장부 서고·바람 재는 누각, 달그늘 대숲 ↔ 재 덮인 옛 관문·깃발 설원·왕실 장부 서고, 깃발 설원 ↔ 서리꽃 골짜기. 화덕골에서 달맞이성까지 크게 돌아가던 길 등이 짧아집니다.
$n$ where note_id = '4.0.0' and position('[건넛누리] 본토와 이어짐이 같도록' in body) = 0;
