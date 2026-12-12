select pg_temp.yh_fix('world_pfight_resolve(uuid)', array[
  $a$won boolean := false; before int; act text;$a$,
  $a$won boolean := false; before int; act text; wx jsonb; wxl jsonb := '[]'::jsonb;$a$,
  $a$        begin
        r := public.world_battle_action(act, mm.item);$a$,
  $a$        wx := public.world_well_hook(p_fight, mm.owner_id, 'pre', jsonb_build_object('act', act));
        if wx is not null then act := coalesce(wx ->> 'act', act); lines := lines || coalesce(wx -> 'lines', '[]'::jsonb); end if;
        begin
        r := public.world_battle_action(act, mm.item);$a$,
  $a$        select * into e from public.world_active_encounters where owner_id = mm.owner_id;
        if r is not null then$a$,
  $a$        wx := public.world_well_hook(p_fight, mm.owner_id, 'post', jsonb_build_object('act', act, 'r', r, 'mb', before, 'auto', auto));
        wxl := '[]'::jsonb; if wx is not null then r := case when jsonb_typeof(wx -> 'r') = 'object' then wx -> 'r' end; wxl := coalesce(wx -> 'lines', '[]'::jsonb); end if;
        select * into e from public.world_active_encounters where owner_id = mm.owner_id;
        if r is not null then$a$,
  $a$        for ln in select jsonb_array_elements_text(coalesce(r -> 'lines', '[]'::jsonb)) loop lines := lines || jsonb_build_array(mm.name || ' · ' || ln); end loop;$a$,
  $a$        for ln in select jsonb_array_elements_text(coalesce(r -> 'lines', '[]'::jsonb)) loop lines := lines || jsonb_build_array(mm.name || ' · ' || ln); end loop;
        lines := lines || wxl;$a$,
  $a$      turn_id = nxt, round_ends = now() + interval '30 seconds', log = log || lines where fight_id = p_fight;$a$,
  $a$      turn_id = nxt, round_ends = now() + make_interval(secs => coalesce((public.world_well_hook(p_fight, null, 'secs', null) ->> 's')::int, 30)), log = log || lines where fight_id = p_fight;$a$]);

select pg_temp.yh_fix('world_pfight_round(uuid,integer)', array[
  $a$    round_ends = now() + interval '30 seconds', round_dmg = 0,$a$,
  $a$    round_ends = now() + make_interval(secs => coalesce((public.world_well_hook(p_fight, null, 'secs', null) ->> 's')::int, 30)), round_dmg = 0,$a$]);

select pg_temp.yh_fix('world_pfight_snapshot(uuid)', array[
  $a$  return jsonb_build_object('fight_id', f.fight_id,$a$,
  $a$  return public.world_well_hook(p_fight, uid, 'view', jsonb_build_object('fight_id', f.fight_id,$a$,
  $a$where pm.fight_id = p_fight));
end$a$,
  $a$where pm.fight_id = p_fight)));
end$a$]);

select pg_temp.yh_fix('world_my_fight(uuid)', array[
  $a$       from public.world_bijang_runs x
      where x.status <> 'end' and (x.leader_id = p_uid$a$,
  $a$       from public.world_bijang_runs x
      where x.kind = 'bijang' and x.status <> 'end' and (x.leader_id = p_uid$a$,
  $a$      order by x.created_at desc limit 1)));$a$,
  $a$      order by x.created_at desc limit 1),
    (select jsonb_build_object('kind', 'well', 'id', x.run_id, 'name', '깊은 우물 ' || coalesce(x.well ->> 'floor', '') || '층', 'status', x.status)
       from public.world_bijang_runs x join public.world_bijang_members m on m.run_id = x.run_id and m.owner_id = p_uid
      where x.kind = 'well' and x.status <> 'end' and m.well ->> 'out' is null order by x.created_at desc limit 1)));$a$]);

select pg_temp.yh_fix('world_bijang_entries_left(uuid)', array[
  $a$    where m.owner_id = p_uid and m.entered and m.day = (now() at time zone 'Asia/Seoul')::date)$a$,
  $a$    where m.owner_id = p_uid and m.entered and m.day = (now() at time zone 'Asia/Seoul')::date
      and exists (select 1 from public.world_bijang_runs x where x.run_id = m.run_id and x.kind = 'bijang'))$a$]);

select pg_temp.yh_fix('world_bijang_brief(uuid)', array[
  $a$where y.owner_id = p_uid and r.status <> 'end')$a$,
  $a$where y.owner_id = p_uid and r.status <> 'end' and r.kind = 'bijang')$a$]);

select pg_temp.yh_fix('world_bijang_snapshot(uuid)', array[
  $a$     where (x.leader_id = uid or exists$a$,
  $a$     where x.kind = 'bijang' and (x.leader_id = uid or exists$a$]);

select pg_temp.yh_fix('world_bijang_advance(uuid)', array[
  $a$  if not found or r.status <> 'fight' or r.fight_id is null then return; end if;$a$,
  $a$  if not found or r.status <> 'fight' or r.fight_id is null or r.kind <> 'bijang' then return; end if;$a$]);

select pg_temp.yh_fix('world_guard_action_context', array[
  $a$AND k IN ('encounter', 'combat') AND NOT public.world_trade_raid_on(new.actor_id) THEN$a$,
  $a$AND k IN ('encounter', 'combat') AND NOT public.world_trade_raid_on(new.actor_id) AND coalesce(current_setting('yh.well', true), '') <> '1' THEN$a$]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$  delete from public.world_beast_rides where owner_id = p_uid;$a$,
  $a$  delete from public.world_beast_rides where owner_id = p_uid;
  delete from public.world_well_state where owner_id = p_uid;
  delete from public.world_well_records where owner_id = p_uid;
  delete from public.world_well_marks where owner_id = p_uid;$a$]);

select pg_temp.yh_fix('world_notify_group', array[
  $a$'party_exp_departed', 'party_exp_result', 'bijang',$a$,
  $a$'party_exp_departed', 'party_exp_result', 'bijang', 'well',$a$]);

select pg_temp.yh_fix('world_title_rule_ok', array[
  $a$  ELSIF p_rule ? 'beast' THEN RETURN public.world_beast_rule_count(p_owner, p_rule) >= n;$a$,
  $a$  ELSIF p_rule ? 'beast' THEN RETURN public.world_beast_rule_count(p_owner, p_rule) >= n;
  ELSIF p_rule ? 'well' THEN RETURN public.world_well_rule_count(p_owner, p_rule) >= n;$a$]);
select pg_temp.yh_fix('world_title_rule_progress', array[
  $a$elsif p_rule ? 'beast' then v := public.world_beast_rule_count(p_owner, p_rule);$a$,
  $a$elsif p_rule ? 'beast' then v := public.world_beast_rule_count(p_owner, p_rule); elsif p_rule ? 'well' then v := public.world_well_rule_count(p_owner, p_rule);$a$]);
select pg_temp.yh_fix('world_title_award_check', array[
  $a$    IF r ? 'beast' AND p_event_type IS NOT NULL AND p_event_type <> 'beast' THEN CONTINUE; END IF;$a$,
  $a$    IF r ? 'beast' AND p_event_type IS NOT NULL AND p_event_type <> 'beast' THEN CONTINUE; END IF;
    IF r ? 'well' AND p_event_type IS NOT NULL AND p_event_type <> 'well' THEN CONTINUE; END IF;$a$]);
