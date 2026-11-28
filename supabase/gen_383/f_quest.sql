select pg_temp.yh_fix('world_quest_journal', array[
$a$      if not after_ok and q.kind <> 'main' then if coalesce(q.cat, '') not like '외전·%' then hidden := hidden + 1; hbs := hbs || jsonb_build_object('a', (select x from unnest(q.after) x where not x = any (dn) limit 1), 'cat', q.cat); end if; continue; end if;
$a$, '',
$a$      'open_text', case when status = 'locked' and not gate_ok then public.world_quest_gate_text(q.open_req) end,$a$,
$a$      'open_text', case when status = 'locked' and not gate_ok then public.world_quest_gate_text(q.open_req) end,
      'after_q', case when status = 'locked' and not after_ok then (select jsonb_build_object('id', w.quest_id, 'title', w.title, 'region', m2.region_name, 'lv', w.min_level)
          from public.world_quests w left join public.world_map_regions m2 on m2.region_id = w.region_id
         where w.quest_id = (select x from unnest(q.after) x where not x = any (dn) limit 1)) end,$a$,
$a$      'scenes', (select coalesce(jsonb_agg($a$,
$a$      'scenes', case when status = 'locked' and not after_ok then '[]'::jsonb else (select coalesce(jsonb_agg($a$,
$a$                   from public.world_quest_steps s where s.quest_id = q.quest_id),$a$,
$a$                   from public.world_quest_steps s where s.quest_id = q.quest_id) end,$a$
]);
