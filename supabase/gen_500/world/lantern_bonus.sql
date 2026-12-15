create or replace function public.world_lantern_quest_bonus(p_uid uuid)
returns int language sql stable security definer set search_path to '' as $$
  select case when exists (
    select 1 from public.world_quest_steps s
      join public.world_quests q on q.quest_id = s.quest_id
      left join public.world_quest_progress g on g.owner_id = p_uid and g.quest_id = s.quest_id
     where s.need -> 'tasks' @> '[{"t":"lantern"}]'::jsonb
       and g.done_at is null
       and s.step = coalesce(g.step, 0) + 1
       and (g.owner_id is not null
            or (cardinality(coalesce(q.after, '{}'::text[])) > 0
                and (select count(*) from public.world_quest_progress d
                      where d.owner_id = p_uid and d.quest_id = any (q.after) and d.done_at is not null) = cardinality(q.after)))
       and not exists (select 1 from public.world_lanterns l
                        where l.author_id = p_uid
                          and l.created_at >= coalesce(g.step_started_at,
                                (select max(d.done_at) from public.world_quest_progress d
                                  where d.owner_id = p_uid and d.quest_id = any (q.after)))))
  then 1 else 0 end
$$;
revoke all on function public.world_lantern_quest_bonus(uuid) from public, anon, authenticated;

create or replace function public.world_lantern_day(p_uid uuid)
returns jsonb language sql stable security definer set search_path to '' as $function$
  select jsonb_build_object(
    'sent', (select count(*) from public.world_lanterns l where l.author_id = p_uid and l.created_at >= public.world_lantern_day0()),
    'send_cap', (public.world_lantern_rules() -> 'day' ->> 'send')::int + public.world_lantern_quest_bonus(p_uid),
    'caught', (select count(*) from public.world_lanterns l where l.catcher_id = p_uid and l.reply_to is null and l.caught_at >= public.world_lantern_day0()),
    'catch_cap', (public.world_lantern_rules() -> 'day' ->> 'catch')::int)
$function$;
