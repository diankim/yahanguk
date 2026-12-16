select pg_temp.yh_fix_all('public.world_faction_snapshot()'::regprocedure,
  $o$if c.major_faction_id is null then return jsonb_build_object('faction_id', null); end if;$o$,
  $n$if c.major_faction_id is null then
    return jsonb_build_object('faction_id', null,
      'rejoin_at', (select max(e.created_at) + interval '12 hours' from public.world_events e
                     where e.actor_id = uid and e.event_type = 'faction' and e.payload ->> 'left' = 'true' and e.created_at > now() - interval '12 hours'));
  end if;$n$, 1);
