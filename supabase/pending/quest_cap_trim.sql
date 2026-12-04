lock table public.world_characters in share row exclusive mode;
create temp table yh_trim on commit drop as
select owner_id, quest_id, step from (
  select g.owner_id, g.quest_id, g.step,
         row_number() over (partition by g.owner_id order by g.step desc, g.step_started_at desc nulls last, g.started_at desc nulls last, g.quest_id) rn
    from public.world_quest_progress g join public.world_quests q on q.quest_id = g.quest_id
   where g.done_at is null and coalesce(g.step, 0) >= 1 and public.world_quest_is_side(q.kind, q.cat, q.quest_id)) x
 where rn > (public.world_quest_cap_rules() ->> 'max')::int;
insert into public.world_quest_abandons(owner_id, quest_id, paid_step)
select owner_id, quest_id, step from yh_trim
on conflict (owner_id, quest_id) do update set paid_step = greatest(public.world_quest_abandons.paid_step, excluded.paid_step),
  times = public.world_quest_abandons.times + 1, abandoned_at = now();
delete from public.world_quest_progress g using yh_trim t where g.owner_id = t.owner_id and g.quest_id = t.quest_id;
insert into public.world_notifications(user_id, kind, title, content, payload)
select owner_id, 'guide', '보조 퀘스트를 정리했습니다', '진행 중이던 보조 퀘스트 가운데 ' || count(*) || '개를 내려놓았습니다. 다시 받으면 처음부터 진행합니다(이미 보상을 받은 장면은 보상이 없습니다).', jsonb_build_object('tip', 'quest_cap')
  from yh_trim group by owner_id;
select owner_id, count(*) from yh_trim group by 1;
