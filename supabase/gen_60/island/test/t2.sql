delete from world_active_encounters;
\echo == 들킴 굴림 200번(들킨 뒤엔 숨긴 자리로 다시 돌림)
do $$ declare u uuid := '00000000-0000-0000-0000-000000000101'; i int; caught int := 0; sneak int := 0; found int := 0; s text; begin
  for i in 1..200 loop
    delete from world_active_encounters;
    update world_isle_marks set hunt = jsonb_build_object('s','hide','region','isle_pine','gid','isle_eye_owl','node','00000000-0000-0000-0000-000000000003','grade','gold','flee',0,'seen',false,'fight',false,'until',now()+interval '20 min','zone',1) where owner_id = u;
    perform world_isle_on_event(u, 'move', jsonb_build_object('region_id','isle_pine','node_id','00000000-0000-0000-0000-000000000002'), true, '맏섬 솔둔덕');
    select hunt ->> 's' || ':' || (hunt ->> 'fight') into s from world_isle_marks where owner_id = u;
    if s = 'hide:true' then caught := caught + 1; end if;
  end loop;
  raise notice '이웃 칸 200번 중 들킴(싸움) % · 그대로 %', caught, 200 - caught;
end $$;
\echo == 들킨 싸움에서 짐 → 상자 달아남
do $$ declare u uuid := '00000000-0000-0000-0000-000000000101'; begin
  update world_isle_marks set hunt = hunt || '{"fight": true}' where owner_id = u;
  perform world_isle_on_event(u, 'combat', jsonb_build_object('monster_id','isle_eye_owl','region_id','isle_pine','rank','elite'), false, '맏섬 솔둔덕'); end $$;
select hunt ->> 'node' node, hunt ->> 'flee' flee, hunt ->> 'fight' fight from world_isle_marks;
select content from world_notifications order by id desc limit 2;
