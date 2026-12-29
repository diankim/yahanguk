update world_exploration_nodes set hierarchy_level = case node_id::text when '00000000-0000-0000-0000-000000000001' then 1 when '00000000-0000-0000-0000-000000000002' then 2 when '00000000-0000-0000-0000-000000000003' then 3 else 4 end;
\echo == 섬 숙련: 일반 토벌 400번
do $$ declare i int; u uuid := '00000000-0000-0000-0000-000000000101'; begin
  for i in 1..400 loop perform world_isle_on_event(u, 'combat', jsonb_build_object('monster_id','isle_m_crow','region_id','isle_pine','rank','normal','node_id','00000000-0000-0000-0000-000000000001'), true, '맏섬 솔둔덕'); end loop; end $$;
select xp, world_isle_lvl(owner_id,false) lvl, hunt ->> 's' hunt from world_isle_marks;
select boss_key, boss_name, status from world_raids;
select count(*) notes, string_agg(distinct kind, ',') from world_notifications;
\echo == 숨바꼭질: 지기 셋 → 숨김 → 들킴(보는 확률 1로 고정)
update world_isle_marks set hunt = jsonb_build_object('s','guard','region','isle_pine','n',0,'until',now()+interval '3 min');
do $$ declare i int; u uuid := '00000000-0000-0000-0000-000000000101'; begin
  for i in 1..3 loop perform world_isle_on_event(u, 'combat', jsonb_build_object('monster_id','isle_m_crow','region_id','isle_pine','rank','normal'), true, '맏섬 솔둔덕'); end loop; end $$;
select hunt from world_isle_marks;
do $$ declare u uuid := '00000000-0000-0000-0000-000000000101'; nd uuid; begin
  select (hunt->>'node')::uuid into nd from world_isle_marks where owner_id = u;
  perform world_isle_on_event(u, 'explore', jsonb_build_object('region_id','isle_pine','node_id', nd, 'quiet_mode', 0), true, '맏섬 솔둔덕');
end $$;
select hunt ->> 's' s, hunt ->> 'fight' fight, hunt ->> 'grade' g from world_isle_marks;
select monster_id, rank, max_hp, atk from world_active_encounters;
\echo == 상자 지기를 이김 → 상자 한 등급 낮음·남음
do $$ declare u uuid := '00000000-0000-0000-0000-000000000101'; begin
  perform world_isle_on_event(u, 'combat', jsonb_build_object('monster_id','isle_eye_owl','region_id','isle_pine','rank','elite'), true, '맏섬 솔둔덕'); end $$;
select hunt ->> 's' s, hunt ->> 'fight' fight, hunt ->> 'grade' g, hunt ->> 'seen' seen from world_isle_marks;
\echo == 꺼내기
update world_isle_marks set hunt = hunt || '{"s":"found"}';
update world_characters set current_exploration_node_id = (select (hunt->>'node')::uuid from world_isle_marks) where owner_id = '00000000-0000-0000-0000-000000000101';
set yh.uid = '00000000-0000-0000-0000-000000000101';
select world_isle_act('dig');
select gil, inventory from world_characters where owner_id = '00000000-0000-0000-0000-000000000101';
\echo == 섬 일 바꾸기(나루가 아니면 거절)
select world_isle_act('job','guide');
