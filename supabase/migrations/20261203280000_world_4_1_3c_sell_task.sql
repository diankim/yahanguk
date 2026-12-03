lock table public.world_quest_steps in share row exclusive mode;
update public.world_quest_steps s
   set need = jsonb_set(s.need, '{tasks}', (
     select jsonb_agg(case when t ->> 't' = 'sell' then t - 'r' else t end order by o)
       from jsonb_array_elements(s.need -> 'tasks') with ordinality x(t, o)))
 where exists (select 1 from jsonb_array_elements(s.need -> 'tasks') t where t ->> 't' = 'sell' and t ? 'r');
select public.world_quest_label_refresh();
