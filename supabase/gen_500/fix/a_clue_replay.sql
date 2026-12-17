select pg_temp.yh_fix('world_pending_clue_task', array[
$a$  if not exists (select 1 from public.world_faction_progress fp$a$,
$b$  if exists (
      select 1 from public.world_quest_replays p
        join public.world_quest_steps s on s.quest_id = p.quest_id and s.step = p.step + 1
        cross join lateral jsonb_array_elements(coalesce(s.need -> 'tasks', '[]'::jsonb)) t
       where p.owner_id = p_uid and t ->> 't' = 'clue'
         and (not t ? 'r' or t -> 'r' ? p_region)
         and public.world_task_count(p_uid, t, coalesce(p.step_started_at, p.started_at)) < coalesce((t ->> 'n')::int, 1)) then
    return true;
  end if;
  if not exists (select 1 from public.world_faction_progress fp$b$]);
