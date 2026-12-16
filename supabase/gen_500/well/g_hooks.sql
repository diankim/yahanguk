select pg_temp.yh_fix('world_pfight_resolve(uuid)', array[
  $a$won boolean := false; before int; act text;$a$,
  $a$won boolean := false; before int; act text; wx jsonb; wxl jsonb := '[]'::jsonb;$a$,
  $a$        lines := lines || jsonb_build_array(mm.name || ' · ' || sqlerrm || ' — 대신 방어했다.');$a$,
  $a$        lines := lines || jsonb_build_array(mm.name || ' · ' || sqlerrm || ' — 대신 방어했다.'); act := 'guard';$a$,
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
  $a$      update public.world_pfights set status = 'won', hp = 0, fx = f.fx,$a$,
  $a$      update public.world_pfights set status = 'won', hp = 0, round_dmg = f.round_dmg, fx = f.fx,$a$,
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
    (select jsonb_build_object('kind', 'well', 'id', x.run_id, 'name', coalesce((x.well ->> 'floor') || '층', '어귀'), 'status', x.status)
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

select pg_temp.yh_fix('world_notify_downed', array[
  $a$declare rec record; n integer:=0;
begin$a$,
  $a$declare rec record; n integer:=0;
begin
 if coalesce(current_setting('yh.well', true), '') = '1' then return new; end if;$a$]);

select pg_temp.yh_fix('world_yohwa_onset()', array[
  $a$declare hit boolean := false;
begin$a$,
  $a$declare hit boolean := false;
begin
  if coalesce(current_setting('yh.well', true), '') = '1' then return null; end if;$a$]);
select pg_temp.yh_fix('world_yohwa_overflow(uuid,numeric)', array[
  $a$  if p_uid is null or coalesce(p_over, 0) <= 0 then return false; end if;$a$,
  $a$  if p_uid is null or coalesce(p_over, 0) <= 0 or coalesce(current_setting('yh.well', true), '') = '1' then return false; end if;$a$]);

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

select pg_temp.yh_fix('world_battle_action(text,text)', array[
  $a$mt := CASE WHEN coalesce((a.pfx ->> 'borrowed')::boolean, false) THEN$a$,
  $a$mt := CASE WHEN coalesce((a.pfx ->> 'borrowed')::boolean, false) OR coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1' THEN$a$,
  $a$IF coalesce((inv ->> 'revival_charm')::int, 0) > 0 AND NOT coalesce((v_pfx ->> 'revived')::boolean, false) THEN$a$,
  $a$IF coalesce((inv ->> 'revival_charm')::int, 0) > 0 AND NOT coalesce((v_pfx ->> 'revived')::boolean, false) AND NOT coalesce((a.pfx ->> 'well')::boolean, false) THEN$a$,
  $a$    VALUES (uid, c.character_name, 'battle_lost', m.monster_name || '에게 쓰러졌습니다.', jsonb_build_object('region_id', a.region_id, 'monster_id', m.monster_id));$a$,
  $a$    SELECT uid, c.character_name, 'battle_lost', m.monster_name || '에게 쓰러졌습니다.', jsonb_build_object('region_id', a.region_id, 'monster_id', m.monster_id) WHERE NOT coalesce((a.pfx ->> 'well')::boolean, false);$a$,
  $a$  v_pfx := v_pfx - 'bound'; v_fx := v_fx - 'evade' - 'thorns' - 'mirror';
  IF a.current_hp <= 0 THEN$a$,
  $a$  v_pfx := v_pfx - 'bound'; v_fx := v_fx - 'evade' - 'thorns' - 'mirror';
  IF a.current_hp <= 0 AND coalesce(current_setting('yh.well_hold', true), '') = '1' THEN a.current_hp := 1; END IF;
  IF a.current_hp <= 0 THEN$a$,
  $a$sig := public.world_gear_roll(m.mechanic_key, a.mlevel, a.rank, rare);$a$,
  $a$sig := CASE WHEN coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1' THEN NULL ELSE public.world_gear_roll(m.mechanic_key, a.mlevel, a.rank, rare) END;$a$,
  $a$lines := lines || jsonb_build_array('이야기를 따라 흘러든 요괴라 거둘 것이 남지 않았다.');$a$,
  $a$lines := lines || jsonb_build_array('이야기를 따라 흘러든 요괴라 거둘 것이 남지 않았다.');
    ELSIF coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1' THEN
      loot := '{}'::jsonb; xp := -12; gil_gain := 0;
      lines := lines || jsonb_build_array('우물 속 파수꾼은 물에 풀려 거둘 것이 남지 않았다.');$a$,
  $a$'first_aid', coalesce((v_pfx ->> 'u_fa')::int, 0))));$a$,
  $a$'first_aid', coalesce((v_pfx ->> 'u_fa')::int, 0))) || CASE WHEN coalesce((a.pfx ->> 'well')::boolean, false) OR coalesce(current_setting('yh.well', true), '') = '1' THEN '{"well": true}'::jsonb ELSE '{}'::jsonb END);$a$]);

select pg_temp.yh_fix('world_event_char_apply', array[
  $a$when 'supply' then 3 when 'craft_refine' then 18 when 'rest' then 2 else 0 end;$a$,
  $a$when 'supply' then 3 when 'craft_refine' then 18 when 'rest' then 2 else 0 end;
  if k = 'combat' and coalesce((p ->> 'well')::boolean, false) then award := 0; end if;$a$]);
select pg_temp.yh_fix('world_housing_event_trg', array[
  $a$if new.actor_id is null or coalesce((p ->> 'borrowed')::boolean, false) then return new; end if;$a$,
  $a$if new.actor_id is null or coalesce((p ->> 'borrowed')::boolean, false) or coalesce((p ->> 'well')::boolean, false) then return new; end if;$a$]);
select pg_temp.yh_fix('world_gwiryeong_roll', array[
  $a$if new.actor_id is null or coalesce((new.payload ->> 'borrowed')::boolean, false) then return new; end if;$a$,
  $a$if new.actor_id is null or coalesce((new.payload ->> 'borrowed')::boolean, false) or coalesce((new.payload ->> 'well')::boolean, false) then return new; end if;$a$]);

select pg_temp.yh_fix('world_pet_skin_prog', array[
  $a$  elsif by_ = 'craft' then$a$,
  $a$  elsif by_ = 'well' then
    select coalesce(max(s.laps), 0) into v from public.world_well_state s where s.owner_id = p_uid;
  elsif by_ = 'craft' then$a$]);

select pg_temp.yh_fix('world_housing_snapshot', array[
  $a$'drawings', public.world_drawing_room(uid, h.wall),$a$,
  $a$'drawings', public.world_drawing_room(uid, h.wall), 'well', (select jsonb_build_object('deep', s.deep, 'relics', (select coalesce(jsonb_agg(r ->> 'k'), '[]'::jsonb) from jsonb_array_elements(s.relics) r)) from public.world_well_state s where s.owner_id = own),$a$]);

select pg_temp.yh_fix('world_hud_snapshot', array[
  $a$'bijang', public.world_bijang_brief(uid),$a$,
  $a$'bijang', public.world_bijang_brief(uid), 'pouch', (select jsonb_build_object('well', s.tokens, 'relics', jsonb_array_length(s.relics)) from public.world_well_state s where s.owner_id = uid),$a$]);

select pg_temp.yh_fix('world_battle_action(text,text)', array[
  $a$  defv := (st ->> 'defense')::numeric; inc := (st ->> 'incoming_pct')::numeric;$a$,
  $a$  defv := (st ->> 'defense')::numeric; inc := (st ->> 'incoming_pct')::numeric;
  IF coalesce((a.pfx ->> 'well')::boolean, false) AND coalesce(current_setting('yh.well_guard', true), '') <> '' THEN inc := greatest(-60, inc - current_setting('yh.well_guard', true)::numeric); END IF;$a$]);

select pg_temp.yh_fix('world_pfight_round(uuid,integer)', array[
  $a$   order by public.world_cb_pick_key((public.world_combat_stats(pm.owner_id) ->> 'presence')::numeric) limit 1;$a$,
  $a$   order by public.world_cb_pick_key((public.world_combat_stats(pm.owner_id) ->> 'presence')::numeric + coalesce((public.world_well_hook(p_fight, pm.owner_id, 'pres', null) ->> 'p')::numeric, 0)) limit 1;$a$]);
select pg_temp.yh_fix('world_battle_action(text,text)', array[
  $a$  SELECT * INTO m FROM public.world_region_monsters WHERE monster_id = a.monster_id;$a$,
  $a$  SELECT * INTO m FROM public.world_region_monsters WHERE monster_id = a.monster_id;
  IF coalesce(a.pfx ->> 'name', '') <> '' THEN m.monster_name := a.pfx ->> 'name'; END IF;$a$]);
