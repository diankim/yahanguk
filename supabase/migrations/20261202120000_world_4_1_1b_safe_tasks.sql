lock table public.world_quest_steps in share row exclusive mode;

do $$
declare x record; n int;
begin
  for x in select * from (values
      ('hwq_1', 4, 'clue', 'river_ferry', 'mirror_pavilion', '구름나루에 도착한 뒤, 이웃한 수경루를 탐색하며 물가로 간 사람의 실마리 2개를 찾는다', null::text),
      ('hwq_12', 6, 'gather', 'dm_city', 'dm_field', '달맞이성에 도착한 뒤, 달맞이 들녘에서 붉은 향신 꼬투리 2개를 모은다', null),
      ('hws_nm_ownfuneral', 3, 'gather', 'nm_village', 'nm_lake', '얼어붙은 하늘못에서 얼음 결정 소금을 구해 넘긴다', null),
      ('hws_dm_haggle', 2, 'search', 'dm_city', 'dm_bridge', '장터 상인들이 드나드는 일곱 아치 돌다리를 돌아보고 돌아온다', null),
      ('hws_dm_wellqueue', 2, 'clue', 'dm_city', 'dm_bridge', '물 긷는 사람들이 오가는 일곱 아치 돌다리에서 물어 순번을 맞춘다', null),
      ('hws_ho_faceless', 2, 'clue', 'ho_city', 'ho_outer', '성 밖 연밥 둑에서 옛이야기를 모은다', null),
      ('hws_pd_tidecard', 2, 'clue', 'pd_city', 'pd_shore', '밀물 둑길을 탐색해 물때를 읽을 실마리 다섯을 모은다', '밀물 둑길을 탐색해 물때를 읽을 실마리 다섯을 모은다')
    ) v(q, st, t, old_r, new_r, goal, title)
  loop
    update public.world_quest_steps s
       set need = jsonb_set(s.need, '{tasks}', (
             select jsonb_agg(case when e->>'t' = x.t and e->'r' = jsonb_build_array(x.old_r)
                                   then jsonb_set(e, '{r}', jsonb_build_array(x.new_r)) else e end order by i)
               from jsonb_array_elements(s.need->'tasks') with ordinality a(e, i))),
           goal = x.goal,
           title = coalesce(x.title, s.title)
     where s.quest_id = x.q and s.step = x.st
       and exists (select 1 from jsonb_array_elements(s.need->'tasks') e where e->>'t' = x.t and e->'r' = jsonb_build_array(x.old_r));
    get diagnostics n = row_count;
    if n <> 1 then raise exception '% % 바꿀 할 일 %개', x.q, x.st, n; end if;
  end loop;
end $$;

do $$
declare n int;
begin
  update public.world_gathering_spots g set loot_items = g.loot_items || array['coconut_fiber']
   from public.world_exploration_nodes e
   where e.node_id = g.node_id and e.region_id = 'pd_city' and g.spot_name = '어귀의 널다리 짐 바구니' and not ('coconut_fiber' = any(g.loot_items));
  get diagnostics n = row_count;
  if n <> 1 then raise exception '파도너울성 어귀 채집터 %개', n; end if;
end $$;

select public.world_quest_label_refresh();

update public.world_patch_notes set body = body || $pn$
- [퀘스트] 건넛누리 안전지대 안에서 탐색·실마리 찾기·채집을 하도록 되어 있어 마칠 수 없던 할 일 몇 개를 바로 옆 바깥 지역으로 옮기고, 파도너울성 어귀 채집터에서 야자 껍질 섬유가 나게 했습니다(도해록·건넛누리 보조 퀘스트). 이미 그 장면에 있는 분도 옮긴 곳에서 하면 셉니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261202120000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
