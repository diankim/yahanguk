select pg_temp.yh_fix('world_quest_journal', array[
$a$      if not after_ok and q.kind <> 'main' then if coalesce(q.cat, '') not like '외전·%' then hidden := hidden + 1; hbs := hbs || jsonb_build_object('a', (select x from unnest(q.after) x where not x = any (dn) limit 1), 'cat', q.cat); end if; continue; end if;
$a$, $a$      if not after_ok and q.kind <> 'main' then
        if coalesce(q.cat, '') like '외전·%' then continue; end if;
        arr := arr || jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'min_level', q.min_level, 'status', 'locked', 'locked_reason', 'after',
          'after_q', (select jsonb_build_object('id', w.quest_id, 'title', w.title, 'region', m2.region_name, 'lv', w.min_level)
            from public.world_quests w left join public.world_map_regions m2 on m2.region_id = w.region_id
           where w.quest_id = (select x from unnest(q.after) x where not x = any (dn) limit 1)));
        continue;
      end if;
$a$
]);
