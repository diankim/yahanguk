create or replace function public.world_well_act_in(p_run uuid, p_uid uuid, p_act text, p_arg jsonb)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_well_rules(); num jsonb; tools jsonb; r public.world_bijang_runs%rowtype; w jsonb; me public.world_bijang_members%rowtype; mw jsonb;
  m record; mon text[]; tg text[]; k text; pz jsonb; cu jsonb; v numeric; j int; tu uuid; t jsonb; n int; lo int; hp int; lines jsonb := '[]'::jsonb; stone int; st public.world_well_state%rowtype; aura int;
  today date := (now() at time zone 'Asia/Seoul')::date; cnt int; cell int; push uuid; per numeric; ok boolean; hand jsonb; tl jsonb; seg int; i int;
begin
  num := ru -> 'num'; tools := ru -> 'tools';
  select * into r from public.world_bijang_runs where run_id = p_run;
  w := r.well; num := public.world_well_num(ru, (w ->> 'floor')::int);
  mon := public.world_well_on(w);
  tg := array(select g ->> 'k' from jsonb_array_elements(ru -> 'tangles') g where g ->> 'a' = any(mon) and g ->> 'b' = any(mon));
  select * into me from public.world_bijang_members where run_id = p_run and owner_id = p_uid;
  mw := coalesce(me.well, '{}'::jsonb); cu := coalesce(mw -> 'cur', '{}'::jsonb); pz := w -> 'pz';
  if 'mire' = any(mon) then
    num := num || jsonb_build_object('listen_cap', (num ->> 'listen_cap')::int - (num ->> 'calm')::int, 'read_cap', (num ->> 'read_cap')::int - (num ->> 'calm')::int,
      'feel_cap', (num ->> 'feel_cap')::int - (num ->> 'calm')::int, 'key_pct', (num ->> 'key_pct')::int - (num ->> 'calm')::int, 'bridge_base', (num ->> 'bridge_base')::int - (num ->> 'calm')::int);
  end if;
  if r.status = 'room' and (p_act = 'key' or (p_act = 'pz' and p_arg ->> 'do' in ('pull', 'press', 'feel', 'step', 'listen', 'read', 'call')))
     and not coalesce((w ->> 'traps_off')::boolean, false) and not coalesce((w ->> 'boss')::boolean, false) and random() * 100 < (num ->> 'room_trap')::numeric then
    select g into t from jsonb_array_elements(ru -> 'traps') g where (g ->> 'from')::int <= (w ->> 'floor')::int order by -ln(greatest(random(), 1e-9)) / (g ->> 'w')::numeric limit 1;
    k := t ->> 'k';
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 발밑에서 딸깍 소리가 났다 — 「' || (t ->> 'name') || '」을(를) 밟았다! 이번 손길은 덫에 빼앗겼다.'));
    if k = 'mine' then
      perform public.world_bijang_say(p_run, jsonb_build_array('쾅! 바닥이 터져 ' || me.name || '의 체력 −' || public.world_well_room_dmg((num ->> 'mine_dmg')::int, coalesce((mw ->> 'armor')::int, 0)) || '.'));
      perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', (num ->> 'mine_dmg')::int, 'room', true));
      if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 덫에 모두 쓰러져 우물을 빠져나왔다.'));
      end if;
    elsif k = 'lure' then
      perform public.world_bijang_say(p_run, jsonb_build_array('사방의 물그늘에서 무언가가 우르르 몰려나왔다!'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('gk', 'lure'));
    else
      perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', k));
    end if;
    return;
  end if;

  if p_act = 'tick' then
    if r.status = 'end' then return; end if;
    if w ->> 'phase' = 'gather' then
      if now() >= (w ->> 'ends')::timestamptz then perform public.world_well_act_in(p_run, r.leader_id, 'go', '{}'::jsonb); end if;
      return;
    end if;
    if r.status = 'fight' then perform public.world_well_floor(p_run, 'after'); return; end if;
    for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
      if not public.world_bijang_here(m.owner_id, r.region_id) then perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', 'gone')); end if;
    end loop;
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'away', 'line', '모두 자리를 비워 우물 길이 닫혔다.')); return;
    end if;
    if r.leader_id not in (select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      update public.world_bijang_runs set leader_id = (select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null order by b.joined_at limit 1) where run_id = p_run;
    end if;
    if w ->> 'phase' = 'trap' and now() >= (w -> 'trap' ->> 'ends')::timestamptz then perform public.world_well_act_in(p_run, p_uid, 'trap_go', '{}'::jsonb); end if;
    if w ->> 'phase' = 'lock' and w -> 'lock' ->> 'ends' is not null and now() >= (w -> 'lock' ->> 'ends')::timestamptz then
      perform public.world_bijang_say(p_run, jsonb_build_array('숨이 막혀 더는 열쇠를 찾을 수 없다 — 문지기가 깨어났다.'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int, 'gk', 'gate'));
    end if;
    return;
  end if;

  if p_act = 'join' then
    if w ->> 'phase' <> 'gather' or now() >= (w ->> 'ends')::timestamptz then raise exception '이미 내려가기 시작한 우물 길입니다.'; end if;
    if me.owner_id is not null then raise exception '이미 함께하고 있습니다.'; end if;
    if not exists (select 1 from public.world_party_members pm where pm.party_id = r.party_id and pm.owner_id = p_uid) then raise exception '같은 파티원만 함께 내려갈 수 있습니다.'; end if;
    if (select count(*) from public.world_bijang_members where run_id = p_run) >= (ru ->> 'party_max')::int then raise exception '이미 % 명이 함께합니다.', ru ->> 'party_max'; end if;
    perform public.world_well_act_in(p_run, p_uid, 'ready', p_arg);
    insert into public.world_bijang_members(run_id, owner_id, name, is_owner, well)
    select p_run, p_uid, c.character_name, false, public.world_well_act_hand(p_uid, p_arg) from public.world_characters c where c.owner_id = p_uid;
    perform public.world_bijang_say(p_run, jsonb_build_array((select character_name from public.world_characters where owner_id = p_uid) || '이(가) 함께 내려가기로 했다.'));
    return;
  end if;

  if p_act = 'ready' then
    if (select level from public.world_characters where owner_id = p_uid) < (ru ->> 'lv')::int then raise exception 'Lv.%부터 우물에 들어갈 수 있습니다.', ru ->> 'lv'; end if;
    if not public.world_quest_done(p_uid, ru ->> 'quest') then raise exception '도해록 15장을 마친 뒤 우물에 들어갈 수 있습니다.'; end if;
    if not public.world_pfight_ready(p_uid, ru ->> 'region') then raise exception '우물 어귀(%)에 있어야 하고, 싸움·원정·이동·자율 중이거나 쓰러져 있으면 안 됩니다.', (select region_name from public.world_map_regions where region_id = ru ->> 'region'); end if;
    if exists (select 1 from public.world_bijang_members b join public.world_bijang_runs x on x.run_id = b.run_id
       where b.owner_id = p_uid and x.kind = 'well' and x.status <> 'end' and coalesce(b.well ->> 'out', 'fallen') = 'fallen' and x.run_id is distinct from p_run) then raise exception '이미 우물 길에 있습니다.'; end if;
    return;
  end if;

  if me.owner_id is null then raise exception '이 우물 길에 함께하지 않았습니다.'; end if;
  if r.status = 'end' then raise exception '이미 끝난 우물 길입니다.'; end if;

  if p_act = 'go' then
    if w ->> 'phase' <> 'gather' then return; end if;
    if p_uid <> r.leader_id then raise exception '함께 내려가기는 길잡이가 정합니다.'; end if;
    for m in select b.owner_id, b.well from public.world_bijang_members b where b.run_id = p_run order by b.joined_at loop
      perform pg_advisory_xact_lock(hashtext('yh-well-entry'), hashtext(m.owner_id::text));
      ok := true;
      begin perform public.world_well_act_in(p_run, m.owner_id, 'ready', '{}'::jsonb); exception when others then ok := false; end;
      if ok then
        update public.world_bijang_members set entered = true, day = today where run_id = p_run and owner_id = m.owner_id;
      else
        update public.world_bijang_members set well = well || '{"out": "none"}'::jsonb where run_id = p_run and owner_id = m.owner_id;
      end if;
    end loop;
    cnt := (select count(*) from public.world_bijang_members where run_id = p_run and entered);
    if cnt = 0 then
      update public.world_bijang_runs set status = 'end', result = 'none', ended_at = now(), well = well || '{"phase": "end"}'::jsonb where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('들어갈 수 있는 사람이 없어 우물 길이 닫혔다.'));
      return;
    end if;
    select min(coalesce((s.lap ->> 'stone')::int, 0)) into stone from public.world_bijang_members b left join public.world_well_state s on s.owner_id = b.owner_id
     where b.run_id = p_run and b.entered;
    stone := least(coalesce(stone, 0), greatest(0, coalesce((w ->> 'from')::int, stone)));
    stone := stone - stone % (ru ->> 'stone')::int;
    if coalesce((w ->> 'deep_go')::boolean, false) then
      if exists (select 1 from public.world_bijang_members b left join public.world_well_state s on s.owner_id = b.owner_id
         where b.run_id = p_run and b.entered and coalesce(s.deep, 0) < (ru -> 'deep_start' ->> 'need')::int) then
        w := w - 'deep_go';
        perform public.world_bijang_say(p_run, jsonb_build_array('아직 ' || (ru -> 'deep_start' ->> 'need') || '층 우두머리를 넘기지 못한 사람이 있어 ' || (ru -> 'deep_start' ->> 'floor') || '층부터 내려갈 수 없다.'));
      else
        stone := greatest(stone, (ru -> 'deep_start' ->> 'floor')::int - 1);
      end if;
    end if;
    for m in select b.owner_id, b.well from public.world_bijang_members b where b.run_id = p_run and b.entered loop
      insert into public.world_well_state(owner_id) values (m.owner_id) on conflict do nothing;
      select * into st from public.world_well_state where owner_id = m.owner_id for update;
      aura := least((ru -> 'aura' ->> 'max')::int, coalesce((m.well ->> 'aura')::int, 0) + st.aura_next);
      if coalesce((w ->> 'deep_go')::boolean, false) then
        aura := least((ru -> 'aura' ->> 'max')::int, (ru -> 'deep_start' ->> 'aura')::int + st.aura_next);
        m.well := m.well || jsonb_build_object('hand', coalesce(m.well -> 'hand', '[]'::jsonb) || (select coalesce(jsonb_agg(z.tk), '[]'::jsonb) from (
          (select q.tk from (select distinct p.tk from jsonb_array_elements_text(ru -> 'chest' -> 'pool' -> 'silver') p(tk)) q
            where coalesce((ru -> 'tool_from' ->> q.tk)::int, 1) <= stone + 1 and not coalesce(m.well -> 'hand', '[]'::jsonb) ? q.tk
            order by random() limit coalesce((ru -> 'deep_start' ->> 'path')::int, 0))
          union all
          (select q.tk from jsonb_object_keys(ru -> 'tools') q(tk) where coalesce((ru -> 'tool_from' ->> q.tk)::int, 1) <= stone + 1 and not coalesce(m.well -> 'hand', '[]'::jsonb) ? q.tk
            and not (ru -> 'chest' -> 'pool' -> 'silver') ? q.tk
           order by random() limit (ru -> 'deep_start' ->> 'tools')::int)) z));
        update public.world_bijang_members set well = well || jsonb_build_object('hand', m.well -> 'hand') where run_id = p_run and owner_id = m.owner_id;
      end if;
      update public.world_well_state set aura_next = 0, lap = lap || jsonb_build_object('stone', stone, 'hand', coalesce(m.well -> 'hand', '[]'::jsonb), 'aura', aura), updated_at = now() where owner_id = m.owner_id;
      update public.world_bijang_members set well = well || jsonb_build_object('aura', aura, 'aura0', aura = 0, 'blade', st.blade, 'armor', st.armor,
          'snap', (select jsonb_build_object('hp', c.health, 'mn', c.mental, 'sp', c.spiritual_power, 'er', c.erosion, 'down', c.downed_at,
            'st', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from public.world_character_statuses x where x.owner_id = c.owner_id))
            from public.world_characters c where c.owner_id = m.owner_id))
       where run_id = p_run and owner_id = m.owner_id;
    end loop;
    w := (w - 'ends') || jsonb_build_object('start', stone + 1, 'size', cnt);
    update public.world_bijang_runs set well = w where run_id = p_run;
    if w ? 'stance' and not coalesce((public.world_well_floor(p_run, 'stance') -> 'opts' -> (w ->> 'stance') ->> 'can')::boolean, false) then
      w := w - 'stance';
      update public.world_bijang_runs set well = w where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('함께 내려가는 직업으로는 고른 태세를 쓸 수 없어 풀었다.'));
    end if;
    perform public.world_bijang_say(p_run, jsonb_build_array(cnt || '명이 ' || (stone + 1) || '층부터 우물로 내려간다.'));
    perform public.world_well_floor(p_run, 'enter', public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', stone + 1)));
    return;
  end if;

  if p_act = 'stance' then
    raise exception '태세는 우물에 내려가기 전 어귀에서만 고를 수 있습니다.' using hint = 'stance_lobby';
  end if;

  if not me.entered or mw ->> 'out' is not null then raise exception '이 우물 길에서 이미 빠졌습니다.'; end if;

  if p_act = 'raise' then
    tu := (p_arg ->> 'uid')::uuid;
    select b.* into m from public.world_bijang_members b where b.run_id = p_run and b.owner_id = tu;
    if not found or m.well ->> 'out' is distinct from 'fallen' then raise exception '일으킬 동료가 아닙니다.'; end if;
    if r.status = 'fight' or r.fight_id is not null then raise exception '싸우는 동안에는 쓰러진 동료를 일으킬 수 없습니다. 싸움이 끝난 뒤 이 층을 넘기기 전에 일으키세요.' using hint = 'raise_fight'; end if;
    if (select job_key from public.world_characters where owner_id = p_uid) = any(array(select jsonb_array_elements_text(ru -> 'heal_jobs'))) and coalesce((mw ->> 'raised')::int, 0) <> (w ->> 'floor')::int then
      update public.world_bijang_members set well = well || jsonb_build_object('raised', (w ->> 'floor')::int) where run_id = p_run and owner_id = p_uid;
      t := jsonb_build_object('how', 'skill');
    else
      hand := coalesce(mw -> 'hand', '[]'::jsonb);
      if not hand ? 'feather' then raise exception '되살림 깃이 있어야 일으킬 수 있습니다(의무관·진법가는 층마다 한 번 깃 없이 일으킴).' using hint = 'raise_need'; end if;
      if cu ? 'bound' then raise exception '손이 묶여 깃을 쓸 수 없습니다.'; end if;
      if 'seal' = any(mon) then raise exception '봉한 물 — 이 층에서는 깃을 쓸 수 없습니다.'; end if;
      hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where o <> (select min(o2) from jsonb_array_elements_text(hand) with ordinality z2(x2, o2) where x2 = 'feather'));
      update public.world_bijang_members set well = well || jsonb_build_object('hand', hand) where run_id = p_run and owner_id = p_uid;
      t := jsonb_build_object('how', 'feather');
    end if;
    update public.world_bijang_members set well = (well - 'out') - 'fell' where run_id = p_run and owner_id = tu;
    update public.world_characters set health = (num ->> 'feather')::int, downed_at = null, updated_at = now() where owner_id = tu;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || case when t ->> 'how' = 'skill' then '손을 써서' else '되살림 깃을 태워' end || ' 쓰러진 ' || m.name || '을(를) 일으켰다(체력 ' || (num ->> 'feather') || ').'));
    return;
  end if;

  if p_act = 'trap_go' then
    if w ->> 'phase' <> 'trap' then return; end if;
    if 'tide_trap' = any(tg) then
      select b.owner_id into push from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null
        and not coalesce((b.well -> 'arm' ->> 'stake')::boolean, false) order by random() limit 1;
    end if;
    for m in select b.owner_id, b.name, b.well from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
      cell := coalesce((w -> 'trap' -> 'picks' ->> m.owner_id::text)::int, 1 + floor(random() * (num ->> 'trap_cells')::int)::int);
      if m.owner_id = push then
        cell := greatest(1, least((num ->> 'trap_cells')::int, cell + case when random() < 0.5 then -1 else 1 end));
        lines := lines || jsonb_build_array(m.name || ' · 밀물에 밀려 ' || cell || '번 칸으로 미끄러졌다.');
      end if;
      if (w -> 'trap' -> 'cells') @> to_jsonb(cell) then
        lines := lines || jsonb_build_array(m.name || ' · ' || cell || '번 칸 · 덫이 튀어 올랐다(체력 −' || public.world_well_room_dmg((num ->> 'trap_dmg')::int, coalesce((m.well ->> 'armor')::int, 0)) || ', 다음 층 싸움에서 받는 피해 +' || (num ->> 'trap_taken') || '%).');
        perform public.world_bijang_say(p_run, lines); lines := '[]'::jsonb;
        if (public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', m.owner_id, 'dmg', (num ->> 'trap_dmg')::int, 'room', true)) ->> 'alive')::boolean then
          update public.world_bijang_members set well = well || '{"trap_hit": true}'::jsonb where run_id = p_run and owner_id = m.owner_id;
        end if;
      else
        lines := lines || jsonb_build_array(m.name || ' · ' || cell || '번 칸 · 무사히 건넜다.');
      end if;
    end loop;
    update public.world_bijang_runs set well = jsonb_set(well, '{phase}', '"done"') where run_id = p_run;
    perform public.world_bijang_say(p_run, lines || jsonb_build_array('덫 칸은 ' || (select string_agg(x, '·') from jsonb_array_elements_text(w -> 'trap' -> 'cells') x) || '번이었다.'));
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층의 덫에 모두 쓰러져 우물을 빠져나왔다.'));
      return;
    end if;
    perform public.world_well_floor(p_run, 'clear');
    return;
  end if;

  if p_act = 'cell' then
    n := (p_arg ->> 'n')::int;
    if w ->> 'phase' <> 'trap' then raise exception '지금은 칸을 고를 때가 아닙니다.'; end if;
    if n is null or n not between 1 and (num ->> 'trap_cells')::int then raise exception '칸 번호가 맞지 않습니다.'; end if;
    if w -> 'trap' -> 'picks' ? p_uid::text then raise exception '이미 칸을 골랐습니다.'; end if;
    update public.world_bijang_runs set well = jsonb_set(well, array['trap', 'picks', p_uid::text], to_jsonb(n)) where run_id = p_run;
    if not exists (select 1 from public.world_bijang_members b, public.world_bijang_runs x where x.run_id = p_run and b.run_id = p_run and b.entered and b.well ->> 'out' is null
         and not (x.well -> 'trap' -> 'picks' ? b.owner_id::text)) then
      perform public.world_well_act_in(p_run, p_uid, 'trap_go', '{}'::jsonb);
    end if;
    return;
  end if;

  if p_act = 'key' then
    if w ->> 'phase' <> 'lock' then raise exception '지금은 열쇠를 찾을 때가 아닙니다.'; end if;
    if (w -> 'lock' ->> 'tries')::int >= (num ->> 'key_tries')::int then raise exception '더 찾을 곳이 없습니다. 문을 부수세요.'; end if;
    if p_arg ? 'spot' then
      if (p_arg ->> 'spot')::int not between 0 and (num ->> 'key_tries')::int - 1 or coalesce(w -> 'lock' -> 'spots', '[]'::jsonb) @> to_jsonb((p_arg ->> 'spot')::int) then raise exception '이미 뒤진 곳입니다.'; end if;
      w := jsonb_set(w, '{lock,spots}', coalesce(w -> 'lock' -> 'spots', '[]'::jsonb) || to_jsonb((p_arg ->> 'spot')::int));
    end if;
    per := coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0);
    ok := random() * 100 < (num ->> 'key_pct')::numeric + per * (num ->> 'key_per')::numeric;
    w := jsonb_set(w, '{lock,tries}', to_jsonb((w -> 'lock' ->> 'tries')::int + 1));
    if ok then w := jsonb_set(w, '{lock,found}', to_jsonb((w -> 'lock' ->> 'found')::int + 1)); end if;
    update public.world_bijang_runs set well = w where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when ok then ' · 벽 틈에서 열쇠 조각을 찾았다(' || (w -> 'lock' ->> 'found') || '/' || (num ->> 'keys') || ').'
      else ' · 더듬던 벽 틈에서 날 선 돌이 튀었다(체력 −' || public.world_well_room_dmg((num ->> 'key_dmg')::int, coalesce((mw ->> 'armor')::int, 0)) || ').' end));
    if not ok then
      perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', (num ->> 'key_dmg')::int, 'room', true));
      if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층 잠긴 문 앞에서 모두 쓰러져 우물을 빠져나왔다.'));
      end if;
      return;
    end if;
    if (w -> 'lock' ->> 'found')::int >= (num ->> 'keys')::int then
      perform public.world_bijang_say(p_run, jsonb_build_array('조각을 맞추자 돌문이 열렸다.'));
      perform public.world_well_floor(p_run, 'clear');
    end if;
    return;
  end if;

  if p_act = 'force' then
    if w ->> 'phase' <> 'lock' then raise exception '지금은 문을 부술 때가 아닙니다.'; end if;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 돌문을 두드리자 문지기가 성나 깨어났다.'));
    perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int, 'gk', 'gate'));
    return;
  end if;

  if p_act = 'peek' then
    if w ->> 'phase' <> 'mimic' then raise exception '살필 상자가 없습니다.'; end if;
    i := (select count(*) from jsonb_object_keys(coalesce(w -> 'mimic' -> 'seen', '{}'::jsonb)) q where split_part(q, '#', 1) = p_uid::text);
    if i >= coalesce((w -> 'mimic' ->> 'tries')::int, 1) then raise exception '이미 살펴보았습니다.'; end if;
    if 'fog_mimic' = any(tg) then raise exception '안개가 짙어 살펴서는 알 수 없습니다. 거울이 있어야 합니다.'; end if;
    per := coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0);
    ok := random() * 100 < (num ->> 'peek_pct')::numeric + per * (num ->> 'peek_per')::numeric;
    w := jsonb_set(w, array['mimic', 'seen', p_uid::text || case when i > 0 then '#' || (i + 1) else '' end], 'true');
    if ok then w := jsonb_set(w, '{mimic,lit}', 'true'); end if;
    update public.world_bijang_runs set well = w where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when not ok then ' · 상자를 살폈지만 알 수 없었다.'
      when (w -> 'mimic' ->> 'is')::boolean then ' · 상자 뚜껑 틈으로 이빨이 보인다 — 흉내 상자다!' else ' · 상자는 그냥 상자다.' end));
    return;
  end if;

  if p_act in ('open', 'skip') then
    if w ->> 'phase' <> 'mimic' then raise exception '열 상자가 없습니다.'; end if;
    if p_act = 'skip' then
      update public.world_bijang_runs set well = well || '{"slid": true}'::jsonb where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('상자를 그대로 두고 지나갔다.'));
      perform public.world_well_floor(p_run, 'clear');
    elsif (w -> 'mimic' ->> 'is')::boolean then
      perform public.world_bijang_say(p_run, jsonb_build_array('상자가 입을 쩍 벌렸다 — 흉내 상자다!'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('mult', num ->> 'mimic_guard'));
    else
      perform public.world_bijang_say(p_run, jsonb_build_array('상자 안에 우물 도구가 들어 있었다.'));
      perform public.world_well_floor(p_run, 'clear');
      update public.world_bijang_members set well = well || '{"extra": 1}'::jsonb where run_id = p_run and entered and well ->> 'out' is null;
    end if;
    return;
  end if;

  if p_act = 'call' then
    if cu ? 'toad' then raise exception '두꺼비 몸으로는 할 수 없습니다.'; end if;
    if (r.status <> 'fight' or r.fight_id is null) and ('blur' = any(mon) or 'shadow' = any(mon)) and not coalesce((w ->> 'called')::boolean, false) then
      update public.world_bijang_runs set well = well || '{"called": true}'::jsonb where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 동료들의 이름을 또렷이 불렀다. 번진 이름이 다시 맺히고 물그림자가 걷혔다.'));
      return;
    end if;
    if r.status <> 'fight' or r.fight_id is null then raise exception '싸움 중에만 할 수 있습니다.'; end if;
    if not exists (select 1 from public.world_pfights f where f.fight_id = r.fight_id and f.status = 'fight' and f.turn_id = p_uid) then
      raise exception '내 차례에만 할 수 있습니다.'; end if;
    if not (ru -> 'sp') ? coalesce(p_arg ->> 'k', 'call') then raise exception '알 수 없는 행동입니다.'; end if;
    update public.world_bijang_runs set well = jsonb_set(well, '{callq}', coalesce(well -> 'callq', '{}'::jsonb) || jsonb_build_object(p_uid::text,
      jsonb_build_object('r', (select f.round from public.world_pfights f where f.fight_id = r.fight_id), 'k', coalesce(p_arg ->> 'k', 'call')))) where run_id = p_run;
    perform public.world_pfight_act(r.fight_id, case when coalesce(p_arg ->> 'k', 'call') = 'counter' then 'attack' else 'guard' end);
    return;
  end if;

  if p_act = 'untie' then
    tu := (p_arg ->> 'target')::uuid; k := p_arg ->> 'k';
    if tu is null or tu = p_uid then raise exception '내 몸의 상태는 동료가 풀어 줘야 합니다.'; end if;
    if cu ? 'toad' or cu ? 'bound' then raise exception '두꺼비거나 손이 묶여서는 남을 풀어 줄 수 없습니다.'; end if;
    if coalesce((mw ->> 'untied')::boolean, false) then raise exception '이 층에서는 이미 한 사람을 풀어 주었습니다.'; end if;
    if not coalesce((ru -> 'curses' -> k ->> 'mate')::boolean, false) then raise exception '동료가 풀어 줄 수 없는 상태입니다.'; end if;
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.owner_id = tu and b.entered and b.well ->> 'out' is null and coalesce(b.well -> 'cur', '{}'::jsonb) ? k) then
      raise exception '그 동료에게 걸린 상태가 아닙니다.'; end if;
    update public.world_bijang_members set well = well || jsonb_build_object('cur', (well -> 'cur') - k) where run_id = p_run and owner_id = tu;
    update public.world_bijang_members set well = well || '{"untied": true}'::jsonb where run_id = p_run and owner_id = p_uid;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || (select name from public.world_bijang_members where run_id = p_run and owner_id = tu) || '의 「' || (ru -> 'curses' -> k ->> 'name') || '」을(를) 풀어 주었다.'));
    return;
  end if;

  if p_act = 'pz' then
    if pz is null or w ->> 'phase' <> pz ->> 'k' then raise exception '지금 풀 방이 없습니다.'; end if;
    k := p_arg ->> 'do'; n := (p_arg ->> 'n')::int;
    if k in ('pull', 'press', 'feel', 'step', 'listen', 'read', 'call') and (cu ? 'toad' or cu ? 'heavy') then
      raise exception '%', case when cu ? 'toad' then '두꺼비 몸으로는 방 사물을 다룰 수 없습니다.' else '몸이 무거워 방 사물을 당기거나 누를 수 없습니다.' end; end if;
    if k in ('listen', 'read', 'feel') and cu ? 'blind' then raise exception '눈이 멀어 낌새를 살필 수 없습니다.'; end if;
    if pz ->> 'k' = 'sluice' then
      if k = 'listen' then
        i := (select count(*) from jsonb_object_keys(coalesce(pz -> 'heard', '{}'::jsonb)) q where split_part(q, '#', 1) = p_uid::text);
        if i >= coalesce((pz ->> 'tries')::int, 1) then raise exception '이미 귀를 기울였습니다.'; end if;
        ok := random() * 100 < least((num ->> 'listen_cap')::numeric, coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0));
        j := (pz -> 'sec' -> 'order' ->> (pz ->> 'step')::int)::int;
        if ok and 'echo_sluice' = any(tg) and random() < 0.5 then j := 1 + (j + floor(random() * 2)::int) % (num ->> 'gates')::int; end if;
        pz := jsonb_set(pz, array['heard', p_uid::text || case when i > 0 then '#' || (i + 1) else '' end], jsonb_build_object('step', (pz ->> 'step')::int, 'gate', case when ok then j end));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when ok then ' · 물소리에 귀를 기울였다. 어느 수문 뒤에서 물이 우는지 들렸다.' else ' · 귀를 기울였지만 물소리가 뒤섞여 알 수 없었다.' end));
      elsif k = 'pull' then
        if n is null or n not between 1 and (num ->> 'gates')::int then raise exception '수문 번호가 맞지 않습니다.'; end if;
        if n = (pz -> 'sec' -> 'order' ->> (pz ->> 'step')::int)::int then
          pz := jsonb_set(pz, '{step}', to_jsonb((pz ->> 'step')::int + 1));
          update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 수문이 덜컹 열려 물이 한 단 빠졌다(' || (pz ->> 'step') || '/' || (num ->> 'gates') || ').'));
          if (pz ->> 'step')::int >= (num ->> 'gates')::int then
            perform public.world_bijang_say(p_run, jsonb_build_array('수문이 차례로 열려 물이 모두 빠졌다.'));
            perform public.world_well_floor(p_run, 'clear');
          end if;
        else
          pz := jsonb_set(pz, '{rise}', to_jsonb((pz ->> 'rise')::int + 1));
          update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 수문은 틀렸다. 물이 한 단 차올랐다(' || (pz ->> 'rise') || '/' || (num ->> 'rise_max') || ').'));
          if (pz ->> 'rise')::int >= (num ->> 'rise_max')::int then
            perform public.world_bijang_say(p_run, jsonb_build_array('물이 가득 차 모두 떠밀려 넘어갔다.'));
            perform public.world_well_floor(p_run, 'curse', jsonb_build_object('k', 'heavy'));
            perform public.world_well_floor(p_run, 'curse', jsonb_build_object('k', 'more'));
            perform public.world_well_floor(p_run, 'clear');
          end if;
        end if;
      elsif k = 'force' then
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 앞장서 모두 차오르는 물을 헤엄쳐 건넜다.'));
        perform public.world_well_floor(p_run, 'curse', jsonb_build_object('k', 'lose_aura'));
        perform public.world_well_floor(p_run, 'clear');
      else raise exception '수문 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'tablet' then
      if k = 'read' then
        i := (select count(*) from jsonb_object_keys(coalesce(pz -> 'read', '{}'::jsonb)) q where split_part(q, '#', 1) = p_uid::text);
        if i >= coalesce((pz ->> 'tries')::int, 1) then raise exception '이미 살펴 읽었습니다.'; end if;
        ok := random() * 100 < least((num ->> 'read_cap')::numeric, coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0));
        select g into j from generate_series(1, jsonb_array_length(pz -> 'names')) g where g <> (pz -> 'sec' ->> 'true')::int and not (pz -> 'gone') @> to_jsonb(g) order by random() limit 1;
        pz := jsonb_set(pz, array['read', p_uid::text || case when i > 0 then '#' || (i + 1) else '' end], 'true');
        if ok and j is not null then pz := jsonb_set(pz, '{gone}', (pz -> 'gone') || to_jsonb(j)); end if;
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when ok and j is not null then ' · 이끼를 걷어 보니 「' || (pz -> 'names' ->> (j - 1)) || '」은(는) 나중에 덧새긴 가짜였다.' else ' · 돌판을 살폈지만 알아낸 것이 없다.' end));
      elsif k = 'call' then
        if n is null or n not between 1 and jsonb_array_length(pz -> 'names') or (pz -> 'gone') @> to_jsonb(n) then raise exception '부를 수 없는 이름입니다.'; end if;
        if n = (pz -> 'sec' ->> 'true')::int then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 「' || (pz -> 'names' ->> (n - 1)) || '」을(를) 부르자 돌판이 물러나며 길이 열렸다.'));
          perform public.world_well_floor(p_run, 'clear');
        else
          pz := jsonb_set(pz, '{gone}', (pz -> 'gone') || to_jsonb(n));
          update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
          v := least((num ->> 'will_cap')::numeric, coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'willpower')::numeric, 0));
          if random() * 100 < v then
            perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 「' || (pz -> 'names' ->> (n - 1)) || '」은(는) 틀린 이름이었다. 몸이 오그라들려 했지만 제 이름을 붙잡고 버텼다.'));
          else
            perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 「' || (pz -> 'names' ->> (n - 1)) || '」은(는) 틀린 이름이었다.'));
            perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', case when (w ->> 'floor')::int >= 101 then 'toad' else 'frail' end));
          end if;
        end if;
      elsif k = 'skip' then
        perform public.world_bijang_say(p_run, jsonb_build_array('돌판을 두고 옆 물길로 돌아 지나갔다.'));
        perform public.world_well_floor(p_run, 'curse', jsonb_build_object('k', 'more'));
        perform public.world_well_floor(p_run, 'clear');
      else raise exception '돌판 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'plates' then
      if k = 'stand' then
        if n is null or n not between 0 and 2 then raise exception '발판 번호가 맞지 않습니다.'; end if;
        pz := jsonb_set(pz, '{on}', case when n = 0 then (pz -> 'on') - p_uid::text else (pz -> 'on') || jsonb_build_object(p_uid::text, n) end);
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
      elsif k = 'lay' then
        if n is null or n not between 1 and 2 then raise exception '발판 번호가 맞지 않습니다.'; end if;
        k := p_arg ->> 'tool'; hand := coalesce(mw -> 'hand', '[]'::jsonb);
        if not hand ? k then raise exception '손에 없는 도구입니다.'; end if;
        if cu ? 'toad' or cu ? 'bound' then raise exception '지금은 도구를 내려놓을 수 없습니다.'; end if;
        if k = 'stake' and coalesce(mw -> 'used', '[]'::jsonb) ? 'stake' then raise exception '쇠말뚝은 이 층에서 이미 썼습니다.'; end if;
        pz := jsonb_set(pz, '{lay}', jsonb_set(pz -> 'lay', array[(n - 1)::text], to_jsonb((pz -> 'lay' ->> (n - 1))::int + case when k = 'stake' then 2 else 1 end)));
        pz := jsonb_set(pz, '{laid}', (pz -> 'laid') || jsonb_build_object('k', k, 'n', n, 'by', me.name));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        if k = 'stake' then
          update public.world_bijang_members set well = jsonb_set(well, '{used}', coalesce(well -> 'used', '[]'::jsonb) || '"stake"'::jsonb) where run_id = p_run and owner_id = p_uid;
        else
          update public.world_bijang_members set well = jsonb_set(well, '{hand}', (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(well -> 'hand') with ordinality z(x, o)
            where o <> (select min(o2) from jsonb_array_elements_text(well -> 'hand') with ordinality z2(x2, o2) where x2 = k))) where run_id = p_run and owner_id = p_uid;
        end if;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 발판에 ' || (tools -> k ->> 'name') || '을(를) ' || case when k = 'stake' then '박았다.' else '올려놓았다.' end));
      elsif k = 'press' then
        if (select count(*) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and pz -> 'on' ? b.owner_id::text) = 0
           and (pz -> 'lay' ->> 0)::int + (pz -> 'lay' ->> 1)::int = 0 then raise exception '아무도 발판에 서지 않았습니다.'; end if;
        select coalesce(sum(case when (pz -> 'on' ->> b.owner_id::text)::int = 1 then case when coalesce(b.well -> 'cur', '{}'::jsonb) ? 'heavy' then 2 else 1 end else 0 end), 0),
               coalesce(sum(case when (pz -> 'on' ->> b.owner_id::text)::int = 2 then case when coalesce(b.well -> 'cur', '{}'::jsonb) ? 'heavy' then 2 else 1 end else 0 end), 0)
          into n, j from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null;
        n := n + (pz -> 'lay' ->> 0)::int; j := j + (pz -> 'lay' ->> 1)::int;
        if n = (pz -> 'need' ->> 0)::int and j = (pz -> 'need' ->> 1)::int then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 단추를 누르자 발판 둘이 나란히 가라앉으며 문이 열렸다.'));
          perform public.world_well_floor(p_run, 'clear');
        else
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 단추를 눌렀지만 무게가 맞지 않았다(' || n || '·' || j || ' / ' || (pz -> 'need' ->> 0) || '·' || (pz -> 'need' ->> 1) || ').'));
          for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and pz -> 'on' ? b.owner_id::text loop
            perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', m.owner_id, 'k', 'small'));
          end loop;
        end if;
      elsif k = 'force' then
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 돌문을 두드리자 문지기가 성나 깨어났다.'));
        perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int, 'gk', 'gate'));
      else raise exception '발판 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'bridge' then
      if k = 'cross' then
        if pz -> 'done' ? p_uid::text then raise exception '이미 건넜습니다.'; end if;
        v := (num ->> 'bridge_base')::numeric + coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'agility')::numeric, 0) * (num ->> 'bridge_agi')::numeric
          + coalesce((pz -> 'pulled' ->> p_uid::text)::int, 0) * (num ->> 'bridge_pull')::numeric
          + case when coalesce((mw -> 'arm' ->> 'stake')::boolean, false) then (num ->> 'bridge_stake')::numeric else 0 end
          - case when cu ? 'heavy' then (num ->> 'bridge_heavy')::numeric else 0 end - case when 'tide_bridge' = any(tg) then (num ->> 'bridge_tide')::numeric else 0 end;
        ok := coalesce((pz ->> 'lit')::boolean, false) or random() * 100 < least((num ->> 'bridge_cap')::numeric, v);
        pz := jsonb_set(pz, array['done', p_uid::text], to_jsonb(case when ok then 'ok' else 'fell' end));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        if ok then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 디딤돌을 사뿐히 건넜다.'));
        else
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 발이 미끄러져 물살에 떠내려갔다가 겨우 건너편 기슭을 붙잡았다' || case when coalesce((pz ->> 'tied')::boolean, false) then '(묶은 줄 덕에 도구는 지켰다).' else '.' end));
          if not coalesce((pz ->> 'tied')::boolean, false) then perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', 'lose_tool')); end if;
          perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', (num ->> 'bridge_dmg')::int, 'room', true));
        end if;
        select well -> 'pz' into pz from public.world_bijang_runs where run_id = p_run;
        if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and not pz -> 'done' ? b.owner_id::text) then
          if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
            perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층 다리에서 모두 쓰러져 우물을 빠져나왔다.'));
          else
            perform public.world_bijang_say(p_run, jsonb_build_array('모두 다리를 건넜다.'));
            perform public.world_well_floor(p_run, 'clear');
          end if;
        end if;
      elsif k = 'help' then
        tu := (p_arg ->> 'target')::uuid;
        if pz -> 'done' ->> p_uid::text is distinct from 'ok' then raise exception '먼저 무사히 건너야 끌어 줄 수 있습니다.'; end if;
        if pz -> 'helped' ? p_uid::text then raise exception '이미 한 사람을 끌어 주었습니다.'; end if;
        if tu is null or pz -> 'done' ? tu::text or not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.owner_id = tu and b.entered and b.well ->> 'out' is null) then
          raise exception '끌어 줄 사람이 아닙니다.'; end if;
        pz := jsonb_set(jsonb_set(pz, array['helped', p_uid::text], 'true'), array['pulled', tu::text], to_jsonb(coalesce((pz -> 'pulled' ->> tu::text)::int, 0) + 1));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 건너편에서 손을 뻗어 ' || (select name from public.world_bijang_members where run_id = p_run and owner_id = tu) || '을(를) 끌어 줄 채비를 했다.'));
      else raise exception '다리 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'dark' and k = 'force' then
      perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 어둠 속 벽을 더듬다 문을 밀어젖히자 문지기가 깨어났다.'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int, 'gk', 'gate'));
    elsif pz ->> 'k' = 'dark' then
      if n is null or n not between 1 and (pz ->> 'n')::int then raise exception '손잡이 번호가 맞지 않습니다.'; end if;
      if (pz -> 'pulled') @> to_jsonb(n) then raise exception '이미 당긴 손잡이입니다.'; end if;
      if k = 'feel' then
        if 'fog_dark' = any(tg) then raise exception '안개가 짙어 손끝으로는 알 수 없습니다.'; end if;
        if coalesce((pz -> 'felt' ->> p_uid::text)::int, 0) >= (num ->> 'feels')::int * coalesce((pz ->> 'tries')::int, 1) then raise exception '더 더듬을 수 없습니다(사람마다 %번).', (num ->> 'feels')::int * coalesce((pz ->> 'tries')::int, 1); end if;
        ok := random() * 100 < least((num ->> 'feel_cap')::numeric, coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0));
        pz := jsonb_set(pz, array['felt', p_uid::text], to_jsonb(coalesce((pz -> 'felt' ->> p_uid::text)::int, 0) + 1));
        if ok then pz := jsonb_set(pz, array['info', n::text], to_jsonb(case when (pz -> 'sec' -> 'traps') @> to_jsonb(n) then 'trap' else 'safe' end)); end if;
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 손잡이를 더듬었다' || case when not ok then '. 알 수 없었다.' when (pz -> 'sec' -> 'traps') @> to_jsonb(n) then '. 뒤에서 무언가 숨어 기다리는 느낌이다 — 덫이다.' else '. 덫은 아닌 것 같다.' end));
      elsif k = 'pull' then
        pz := jsonb_set(pz, '{pulled}', (pz -> 'pulled') || to_jsonb(n));
        update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
        if n = (pz -> 'sec' ->> 'right')::int then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || n || '번 손잡이를 당기자 어둠 저편에서 문이 열렸다.'));
          perform public.world_well_floor(p_run, 'clear');
        elsif (pz -> 'sec' -> 'traps' ->> 0)::int = n or (pz -> 'sec' -> 'traps' ->> 1)::int = n then
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 손잡이는 덫이었다!'));
          perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', case when (pz -> 'sec' -> 'traps' ->> 0)::int = n then 'bound' else 'blind' end));
        else
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || n || '번 손잡이는 헛것이었다.'));
        end if;
      else raise exception '손잡이 방에서 할 수 없는 일입니다.'; end if;
    elsif pz ->> 'k' = 'mirror' then
      if k = 'step' then
        if p_arg ->> 'dir' not in ('left', 'right', 'up', 'down') then raise exception '디딜 곳이 맞지 않습니다.'; end if;
        if pz ->> 'last' = p_uid::text and (select count(*) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) > 1 then
          raise exception '한 사람이 잇달아 디딜 수 없습니다. 동료와 번갈아 디디세요.'; end if;
        if p_arg ->> 'dir' = pz -> 'sec' -> 'seq' ->> (pz ->> 'step')::int then
          pz := jsonb_set(jsonb_set(pz, '{step}', to_jsonb((pz ->> 'step')::int + 1)), '{last}', to_jsonb(p_uid::text));
          update public.world_bijang_runs set well = jsonb_set(well, '{pz}', pz) where run_id = p_run;
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 물거울 위를 바르게 디뎠다(' || (pz ->> 'step') || '/' || jsonb_array_length(pz -> 'sec' -> 'seq') || ').'));
          if (pz ->> 'step')::int >= jsonb_array_length(pz -> 'sec' -> 'seq') then
            perform public.world_bijang_say(p_run, jsonb_build_array('물거울이 잔잔해지며 길이 드러났다.'));
            perform public.world_well_floor(p_run, 'clear');
          end if;
        else
          perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 그림자를 그대로 따라 디뎠다 — 물그림자가 거울 밖으로 걸어 나왔다!'));
          perform public.world_well_floor(p_run, 'spawn', '{"fail": true}'::jsonb);
        end if;
      elsif k = 'skip' then
        perform public.world_well_floor(p_run, 'clear', jsonb_build_object('lost', true));
      else raise exception '물거울 방에서 할 수 없는 일입니다.'; end if;
    end if;
    return;
  end if;

  if p_act = 'guard' then
    if w ->> 'phase' <> 'pick' then raise exception '지금은 파수꾼을 고를 때가 아닙니다.'; end if;
    select g into t from jsonb_array_elements(w -> 'pick') g where (g ->> 'i')::int = (p_arg ->> 'i')::int;
    if t is null then raise exception '없는 파수꾼입니다.'; end if;
    tl := ru -> 'pick' -> 'dangers' -> (t ->> 'danger');
    update public.world_bijang_runs set well = well || jsonb_build_object('danger', t ->> 'danger') where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || (t ->> 'name') || '에게 다가섰다.'));
    perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('mon', t ->> 'mon', 'gk', 'elite', 'sigd', t -> 'sigd', 'pre', t -> 'pre', 'd_hp', tl ->> 'hp', 'd_atk', tl ->> 'atk'));
    return;
  end if;

  if p_act in ('box_peek', 'box_open') then
    i := (p_arg ->> 'i')::int;
    t := w -> 'boxes' -> i;
    if r.status <> 'room' or w ->> 'phase' not in ('pick', 'chest') or w ? 'mim' then raise exception '지금은 상자를 다룰 때가 아닙니다.'; end if;
    if t is null or coalesce((t ->> 'open')::boolean, false) then raise exception '열 상자가 없습니다.'; end if;
    k := t ->> 't';
    if p_act = 'box_peek' then
      if t -> 'seen' ? p_uid::text then raise exception '이미 살펴보았습니다.'; end if;
      if coalesce((t ->> 'lit')::boolean, false) then raise exception '이미 속을 알아낸 상자입니다.'; end if;
      if 'fog' = any(mon) then raise exception '안개가 짙어 살펴서는 알 수 없습니다. 거울이 있어야 합니다.'; end if;
      per := coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0);
      ok := random() * 100 < (num ->> 'peek_pct')::numeric + per * (num ->> 'peek_per')::numeric;
      t := jsonb_set(t, array['seen', p_uid::text], 'true');
      if ok then t := t || '{"lit": true}'::jsonb; end if;
      update public.world_bijang_runs set well = jsonb_set(well, array['boxes', i::text], t) where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · ' || (ru -> 'chest' -> 'names' ->> k) || case when not ok then '를 살폈지만 알 수 없었다.'
        when (t ->> 'm')::boolean then ' 뚜껑 틈으로 이빨이 보인다 — 흉내 상자다!' else '는 그냥 상자다.' end));
      return;
    end if;
    if exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and jsonb_typeof(b.well -> 'offer') = 'array') then
      raise exception '먼저 열어 둔 상자에서 챙길 것을 고르세요.';
    end if;
    w := jsonb_set(w, array['boxes', i::text, 'open'], 'true') || jsonb_build_object('lbox', i);
    if (t ->> 'm')::boolean then
      w := w || jsonb_build_object('mim', jsonb_build_object('i', i, 'phase', w -> 'phase', 'fought', coalesce((w ->> 'fought')::boolean, false))
        || case when w ? 'pick' then jsonb_build_object('pick', w -> 'pick') else '{}'::jsonb end);
      update public.world_bijang_runs set well = w where run_id = p_run;
      if k = 'gold' then
        perform public.world_bijang_say(p_run, jsonb_build_array('금 상자가 입을 쩍 벌렸다 — 흉내 상자다! 앙심 어린 소리가 상자를 연 ' || me.name || '에게 들러붙는다.'));
        perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', 'grudge', 'nofail', true));
      else
        perform public.world_bijang_say(p_run, jsonb_build_array((ru -> 'chest' -> 'names' ->> k) || '가 입을 쩍 벌렸다 — 흉내 상자다!'));
      end if;
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('gk', case when k = 'bronze' then 'mimic_b' else 'mimic' end));
      return;
    end if;
    update public.world_bijang_runs set well = w where run_id = p_run;
    if k = 'silver' and random() * 100 < (num ->> 'boom')::numeric then
      perform public.world_bijang_say(p_run, jsonb_build_array('은 상자가 열리자마자 터졌다! 모두 체력 −' || (num ->> 'boom_dmg') || '(우물 갑만큼 덜).'));
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
        perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', m.owner_id, 'dmg', (num ->> 'boom_dmg')::int, 'room', true));
      end loop;
      if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 터진 상자에 모두 쓰러져 우물을 빠져나왔다.'));
      end if;
      return;
    end if;
    update public.world_bijang_members set well = well || jsonb_build_object('offer', public.world_well_chest_offer(ru, k, (w ->> 'floor')::int),
        'tk', coalesce((well ->> 'tk')::int, 0) + coalesce((ru -> 'chest' -> 'tk' ->> k)::int, 0),
      'aura', least((ru -> 'aura' ->> 'max')::int, coalesce((well ->> 'aura')::int, 0) + coalesce((ru -> 'chest' -> 'aura' ->> k)::int, 0)))
     where run_id = p_run and entered and well ->> 'out' is null;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || (ru -> 'chest' -> 'names' ->> k) || '를 열었다. 저마다 하나씩 챙길 수 있다(징표 +' || coalesce(ru -> 'chest' -> 'tk' ->> k, '0') || ').'));
    if k = 'silver' and random() * 100 < (ru -> 'temper' ->> 'chest_pct')::numeric then
      j := case when random() < 0.5 then 0 else 1 end;
      update public.world_well_state s set blade = least((ru -> 'temper' ->> 'max')::int, blade + case when j = 0 then 1 else 0 end),
          armor = least((ru -> 'temper' ->> 'max')::int, armor + case when j = 1 then 1 else 0 end), updated_at = now()
       from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      update public.world_bijang_members b set well = b.well || jsonb_build_object('blade', s.blade, 'armor', s.armor)
       from public.world_well_state s where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      perform public.world_bijang_say(p_run, jsonb_build_array('상자 바닥에 우물 물이 고여 있었다 — 모두의 ' || case when j = 0 then '우물 날' else '우물 갑' end || '이 한 단계 벼려졌다.'));
    end if;
    return;
  end if;

  if p_act in ('chest_open', 'chest_skip') then
    if w ->> 'phase' <> 'chest' or jsonb_typeof(w -> 'chest') <> 'object' or coalesce((w -> 'chest' ->> 'open')::boolean, false) then raise exception '열 상자가 없습니다.'; end if;
    k := w -> 'chest' ->> 'tier';
    update public.world_bijang_runs set well = jsonb_set(well, '{chest,open}', 'true') where run_id = p_run;
    if p_act = 'chest_skip' then
      perform public.world_bijang_say(p_run, jsonb_build_array((ru -> 'chest' -> 'names' ->> k) || '를 열지 않고 두기로 했다.'));
      return;
    end if;
    if k = 'silver' and random() * 100 < (num ->> 'boom')::numeric then
      perform public.world_bijang_say(p_run, jsonb_build_array('은 상자가 열리자마자 터졌다! 모두 체력 −' || (num ->> 'boom_dmg') || '(우물 갑만큼 덜).'));
      for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
        perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', m.owner_id, 'dmg', (num ->> 'boom_dmg')::int, 'room', true));
      end loop;
      if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 터진 상자에 모두 쓰러져 우물을 빠져나왔다.'));
      end if;
      return;
    end if;
    if k = 'gold' and random() * 100 < (num ->> 'mimic_gold')::numeric then
      update public.world_bijang_runs set well = jsonb_set(well, '{chest,mimic}', 'true') where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('금 상자가 입을 쩍 벌렸다 — 흉내 상자다! 앙심 어린 소리가 상자를 연 ' || me.name || '에게 들러붙는다.'));
      perform public.world_well_floor(p_run, 'curse', jsonb_build_object('uid', p_uid, 'k', 'grudge', 'nofail', true));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('mult', num ->> 'mimic_guard'));
      return;
    end if;
    update public.world_bijang_members set well = well || jsonb_build_object('offer', public.world_well_chest_offer(ru, k, (w ->> 'floor')::int),
        'tk', coalesce((well ->> 'tk')::int, 0) + coalesce((ru -> 'chest' -> 'tk' ->> k)::int, 0),
      'aura', least((ru -> 'aura' ->> 'max')::int, coalesce((well ->> 'aura')::int, 0) + coalesce((ru -> 'chest' -> 'aura' ->> k)::int, 0)))
     where run_id = p_run and entered and well ->> 'out' is null;
    perform public.world_bijang_say(p_run, jsonb_build_array((ru -> 'chest' -> 'names' ->> k) || '를 열었다. 저마다 하나씩 챙길 수 있다.'));
    if k = 'silver' and random() * 100 < (ru -> 'temper' ->> 'chest_pct')::numeric then
      j := case when random() < 0.5 then 0 else 1 end;
      update public.world_well_state s set blade = least((ru -> 'temper' ->> 'max')::int, blade + case when j = 0 then 1 else 0 end),
          armor = least((ru -> 'temper' ->> 'max')::int, armor + case when j = 1 then 1 else 0 end), updated_at = now()
       from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      update public.world_bijang_members b set well = b.well || jsonb_build_object('blade', s.blade, 'armor', s.armor)
       from public.world_well_state s where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      perform public.world_bijang_say(p_run, jsonb_build_array('상자 바닥에 우물 물이 고여 있었다 — 모두의 ' || case when j = 0 then '우물 날' else '우물 갑' end || '이 한 단계 벼려졌다.'));
    end if;
    return;
  end if;

  if p_act = 'pick' or p_act = 'pass' then
    if jsonb_typeof(mw -> 'offer') is distinct from 'array' then raise exception '고를 상자가 없습니다.'; end if;
    hand := coalesce(mw -> 'hand', '[]'::jsonb);
    if p_act = 'pick' then
      k := p_arg ->> 'tool';
      if not (mw -> 'offer') ? k then raise exception '상자에 없는 도구입니다.'; end if;
      if p_arg ->> 'drop' is not null then
        if not hand ? (p_arg ->> 'drop') then raise exception '버릴 도구가 손에 없습니다.'; end if;
        hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where o <> (select min(o2) from jsonb_array_elements_text(hand) with ordinality z2(x2, o2) where x2 = p_arg ->> 'drop'));
      end if;
      if not hand ? k and (select count(distinct h) from jsonb_array_elements_text(hand) h) >= (ru ->> 'slots')::int then raise exception '도구 칸 %개가 찼습니다. 버릴 도구를 고르세요.', ru ->> 'slots'; end if;
      if (select count(*) from jsonb_array_elements_text(hand) h where h = k) >= (ru ->> 'stack')::int then raise exception '같은 도구는 %개까지 들 수 있습니다. 하나를 버리거나 다른 도구를 고르세요.', ru ->> 'stack'; end if;
      hand := hand || to_jsonb(k);
      insert into public.world_well_state(owner_id) values (p_uid) on conflict do nothing;
      update public.world_well_state set box = case when box ? k then box else box || to_jsonb(k) end, updated_at = now() where owner_id = p_uid;
      perform public.world_bijang_say(p_run, jsonb_build_array(me.name || ' · 상자에서 ' || (tools -> k ->> 'name') || '을(를) 챙겼다.'));
    end if;
    update public.world_bijang_members set well = well || jsonb_build_object('hand', hand,
      'offer', case when coalesce((well ->> 'extra')::int, 0) > 0 then (select jsonb_agg(q) from (select q from jsonb_object_keys(tools) q order by random() limit (ru ->> 'offer')::int) z) end,
      'extra', greatest(0, coalesce((well ->> 'extra')::int, 0) - 1)) where run_id = p_run and owner_id = p_uid;
    return;
  end if;

  if p_act = 'swap' then
    if w ->> 'phase' <> 'rest' then raise exception '쉬는 방에서만 도구를 바꿀 수 있습니다.'; end if;
    if coalesce((mw ->> 'swapped')::boolean, false) then raise exception '이 쉬는 방에서는 이미 바꾸었습니다.'; end if;
    hand := coalesce(mw -> 'hand', '[]'::jsonb);
    select coalesce(box, '[]'::jsonb) into tl from public.world_well_state where owner_id = p_uid;
    if not coalesce(tl, '[]'::jsonb) ? (p_arg ->> 'take') then raise exception '도구함에 없는 도구입니다.'; end if;
    if p_arg ->> 'drop' is not null then
      if not hand ? (p_arg ->> 'drop') then raise exception '버릴 도구가 손에 없습니다.'; end if;
      hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where o <> (select min(o2) from jsonb_array_elements_text(hand) with ordinality z2(x2, o2) where x2 = p_arg ->> 'drop'));
    end if;
    if not hand ? (p_arg ->> 'take') and (select count(distinct h) from jsonb_array_elements_text(hand) h) >= (ru ->> 'slots')::int then raise exception '도구 칸이 찼습니다. 버릴 도구를 고르세요.'; end if;
    if (select count(*) from jsonb_array_elements_text(hand) h where h = p_arg ->> 'take') >= (ru ->> 'stack')::int then raise exception '같은 도구는 %개까지 들 수 있습니다.', ru ->> 'stack'; end if;
    update public.world_bijang_members set well = well || jsonb_build_object('hand', hand || to_jsonb(p_arg ->> 'take'), 'swapped', true) where run_id = p_run and owner_id = p_uid;
    return;
  end if;

  if p_act = 'burn' then
    k := p_arg ->> 'mech';
    if coalesce((w ->> 'boss')::boolean, false) then raise exception '우두머리 방에서는 기운을 태울 수 없습니다.'; end if;
    if not k = any(mon) or not (ru -> 'mechs') ? k then raise exception '지금 걸린 수법이 아닙니다.'; end if;
    seg := (w ->> 'floor')::int / 10;
    if coalesce((w ->> 'burn_seg')::int, -1) = seg then raise exception '이 쉼돌 구간에서는 이미 기운을 태웠습니다.'; end if;
    if coalesce((mw ->> 'aura')::int, 0) < (ru -> 'aura' ->> 'burn')::int then raise exception '우물 기운이 % 겹 있어야 합니다.', ru -> 'aura' ->> 'burn'; end if;
    update public.world_bijang_runs set well = well || jsonb_build_object('off', coalesce(well -> 'off', '[]'::jsonb) || to_jsonb(k), 'burn_seg', seg) where run_id = p_run;
    update public.world_bijang_members set well = well || jsonb_build_object('aura', (well ->> 'aura')::int - (ru -> 'aura' ->> 'burn')::int) where run_id = p_run and owner_id = p_uid;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 우물 기운 ' || (ru -> 'aura' ->> 'burn') || '겹을 태워 「' || (ru -> 'mechs' -> k ->> 'name') || '」을(를) 껐다.'));
    return;
  end if;

  if p_act = 'use' then
    k := p_arg ->> 'tool';
    hand := coalesce(mw -> 'hand', '[]'::jsonb);
    if not hand ? k then raise exception '손에 없는 도구입니다.'; end if;
    if cu ? 'toad' and k <> 'incense' then raise exception '두꺼비 몸으로는 정화 향 밖의 도구를 쥘 수 없습니다.'; end if;
    if cu ? 'bound' then raise exception '손이 묶여 도구를 쓸 수 없습니다.'; end if;
    if 'seal' = any(mon) and k <> 'clearw' then raise exception '봉한 물 — 이 층에서는 맑게 하는 물 말고는 물품·도구를 쓸 수 없습니다.'; end if;
    if k = 'spring' and r.status <> 'fight' then raise exception '우물 샘물은 싸움에서 마십니다.'; end if;
    tl := tools -> k;
    if tl ->> 'use' = 'floor' and coalesce(mw -> 'used', '[]'::jsonb) ? k then raise exception '이 층에서는 이미 썼습니다(층마다 한 번).'; end if;
    if w ->> 'phase' in ('gather', 'end') then raise exception '우물에 들어선 뒤에 쓸 수 있습니다.'; end if;
    if k = 'bell' and r.status <> 'fight' then raise exception '파수꾼과 싸울 때 쓰는 도구입니다.'; end if;
    if k = 'bell' and 'nopush' = any(mon) then raise exception '고인 물 — 종소리가 물에 먹혀 파수꾼이 흔들리지 않습니다.'; end if;
    if k = 'rope' and r.status <> 'fight' and w ->> 'phase' <> 'bridge' then raise exception '싸움이나 흐르는 다리에서 쓰는 도구입니다.'; end if;
    if k = 'water' and (r.status = 'fight' or coalesce((w ->> 'boss')::boolean, false) or not (w ->> 'phase' in ('trap', 'lock', 'mimic') or (ru -> 'rooms') ? (w ->> 'phase'))) then
      raise exception '여는 물은 싸움이 없는 방에서 씁니다.'; end if;
    if k = 'thread' and r.status = 'fight' then raise exception '길 찾는 실은 싸움 밖에서 씁니다.'; end if;
    if k = 'haze' and (r.status <> 'fight' or coalesce((w ->> 'boss')::boolean, false)) then raise exception '요기 흐리기는 우두머리가 아닌 요괴와 싸울 때 씁니다.'; end if;
    if k = 'ebb' and r.status = 'fight' then raise exception '요기 줄이기는 싸움 밖에서 씁니다.'; end if;
    if tl ? 'off' then
      update public.world_bijang_runs set well = well || jsonb_build_object('off', coalesce(well -> 'off', '[]'::jsonb) || (tl -> 'off'),
        'shown', coalesce((well ->> 'shown')::boolean, false) or k = 'lamp', 'reveal', coalesce((well ->> 'reveal')::boolean, false) or k = 'echo') where run_id = p_run;
    end if;
    if k in ('incense', 'fan') and r.status = 'fight' and jsonb_typeof(w -> 'gm') = 'object' and not coalesce((w -> 'gm' ->> 'clear')::boolean, false)
       and w -> 'gm' -> 'list' ->> (w -> 'gm' ->> 'i')::int = 'wash' then
      j := (select f.round from public.world_pfights f where f.fight_id = r.fight_id);
      if j between (w -> 'gm' ->> 'at')::int and (w -> 'gm' ->> 'due')::int then
        update public.world_bijang_runs set well = jsonb_set(well, '{gm,washed}', to_jsonb(j)) where run_id = p_run;
        lines := lines || jsonb_build_array('정화하는 바람에 검은 물이 씻겨 나갔다.');
      end if;
    end if;
    if k = 'mirror' and w ? 'mimic' then update public.world_bijang_runs set well = jsonb_set(well, '{mimic,lit}', 'true') where run_id = p_run; end if;
    if k = 'mirror' and jsonb_typeof(w -> 'boxes') = 'array' then update public.world_bijang_runs set well = jsonb_set(well, '{boxes}', (select coalesce(jsonb_agg(x || '{"lit": true}'::jsonb order by o), '[]'::jsonb) from jsonb_array_elements(well -> 'boxes') with ordinality z(x, o))) where run_id = p_run; end if;
    if k = 'thread' and w ->> 'phase' = 'trap' then update public.world_bijang_runs set well = jsonb_set(well, '{trap,lit}', 'true') where run_id = p_run; end if;
    if pz is not null and w ->> 'phase' = pz ->> 'k' then
      if (k = 'thread' and pz ->> 'k' = 'bridge') or (k = 'echo' and pz ->> 'k' in ('sluice', 'tablet')) or (k = 'mirror' and pz ->> 'k' = 'mirror') then
        update public.world_bijang_runs set well = jsonb_set(well, '{pz,lit}', 'true') where run_id = p_run;
      elsif k = 'rope' and pz ->> 'k' = 'bridge' then
        update public.world_bijang_runs set well = jsonb_set(well, '{pz,tied}', 'true') where run_id = p_run;
      elsif k = 'lamp' and pz ->> 'k' = 'dark' then
        update public.world_bijang_runs set well = jsonb_set(well, '{pz,info}', (select jsonb_object_agg(g::text, case when g = (pz -> 'sec' ->> 'right')::int then 'right' when (pz -> 'sec' -> 'traps') @> to_jsonb(g) then 'trap' else 'safe' end)
          from generate_series(1, (pz ->> 'n')::int) g)) where run_id = p_run;
      end if;
    end if;
    if tl ? 'cure' and coalesce(mw -> 'cur', '{}'::jsonb) ?| array(select jsonb_array_elements_text(tl -> 'cure')) then
      update public.world_bijang_members set well = well || jsonb_build_object('cur', (well -> 'cur') - array(select jsonb_array_elements_text(tl -> 'cure'))) where run_id = p_run and owner_id = p_uid;
      lines := lines || jsonb_build_array(me.name || ' · 걸려 있던 우물 상태가 풀렸다.');
    end if;
    if k = 'spring' then
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', coalesce(well -> 'arm', '{}'::jsonb) || jsonb_build_object('spring', (num ->> 'spring_n')::int)) where run_id = p_run and owner_id = p_uid;
    end if;
    if k in ('might', 'steel') then
      update public.world_bijang_members set well = well || jsonb_build_object('buf', coalesce(well -> 'buf', '{}'::jsonb) || jsonb_build_object(k, (w ->> 'floor')::int + (tl ->> 'floors')::int - 1)) where run_id = p_run and owner_id = p_uid;
      lines := lines || jsonb_build_array(me.name || ' · ' || (tl ->> 'desc'));
    end if;
    if k = 'clearw' then
      update public.world_bijang_runs set well = well || jsonb_build_object('off', coalesce(well -> 'off', '[]'::jsonb) || coalesce(well -> 'fx', '[]'::jsonb)) where run_id = p_run;
      lines := lines || jsonb_build_array('맑은 물이 번져 이 층의 층 효과가 모두 걷혔다.');
    end if;
    if k in ('thread', 'lamp') then
      update public.world_bijang_runs set well = well || '{"traps_off": true}'::jsonb where run_id = p_run;
      lines := lines || jsonb_build_array('숨은 덫 자리가 드러나 이 층에서는 덫을 밟지 않는다.');
    end if;
    if k in ('breath', 'stake', 'morph', 'feather', 'double') then
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', coalesce(well -> 'arm', '{}'::jsonb) || jsonb_build_object(k, true)) where run_id = p_run and owner_id = p_uid;
    end if;
    if k = 'bell' then
      update public.world_pfights pf set hp = greatest(1, pf.hp - round(pf.max_hp * (num ->> 'bell')::numeric / 100)), updated_at = now() where pf.fight_id = r.fight_id;
      update public.world_bijang_runs set well = well || '{"shown": true}'::jsonb where run_id = p_run;
    end if;
    if k = 'rope' and r.status = 'fight' then update public.world_pfights set mon_done = true, updated_at = now() where fight_id = r.fight_id; end if;
    if k = 'haze' then
      update public.world_pfights pf set hp = greatest(1, round(pf.hp * (tl ->> 'pct')::numeric / 100)), max_hp = greatest(1, round(pf.max_hp * (tl ->> 'pct')::numeric / 100)), updated_at = now() where pf.fight_id = r.fight_id;
      update public.world_active_encounters e set current_hp = x.hp, max_hp = x.max_hp, atk = round(e.atk * (tl ->> 'pct')::numeric / 100)
        from public.world_pfights x where x.fight_id = r.fight_id and e.owner_id in (select owner_id from public.world_pfight_members where fight_id = r.fight_id and out_reason is null);
      update public.world_bijang_runs set well = case when jsonb_typeof(well -> 'gm') = 'object' then jsonb_set(well, '{gm,clear}', 'true') else well end - 'adds' where run_id = p_run;
      lines := lines || jsonb_build_array('요기가 흐려지자 파수꾼이 쪼그라들었다 — 품고 있던 수법도 흩어졌다.');
    end if;
    if k = 'ebb' then
      update public.world_bijang_runs set well = well || '{"ebb_next": true}'::jsonb
        || case when well ? 'next' then jsonb_build_object('next', (well -> 'next') || jsonb_build_object('ebb', true, 'mechs', coalesce((well -> 'next' -> 'mechs') - (jsonb_array_length(coalesce(well -> 'next' -> 'mechs', '[]'::jsonb)) - 1), '[]'::jsonb))) else '{}'::jsonb end
       where run_id = p_run;
      lines := lines || jsonb_build_array('아래층에서 올라오던 요기가 잦아들었다 — 다음 층은 조금 덜 붐빌 것이다.');
    end if;
    if k = 'cake' then
      update public.world_characters set health = case when 'reverse' = any(mon) then health else least(100, health + (num ->> 'cake')::int) end,
        spiritual_power = least(100, spiritual_power + (num ->> 'cake')::int), updated_at = now() where owner_id = p_uid and health > 0;
      if 'reverse' = any(mon) then perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', (num ->> 'cake')::int)); end if;
    end if;
    select well into mw from public.world_bijang_members where run_id = p_run and owner_id = p_uid;
    if k <> 'double' and coalesce((mw -> 'arm' ->> 'double')::boolean, false) then
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', (well -> 'arm') - 'double') where run_id = p_run and owner_id = p_uid;
      lines := lines || jsonb_build_array(me.name || ' · 겹쳐 쓰기 부적이 타며 ' || (tl ->> 'name') || '이(가) 손에 그대로 남았다.');
    elsif tl ->> 'use' = 'once' then
      update public.world_bijang_members set well = jsonb_set(well, '{hand}', (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(well -> 'hand') with ordinality z(x, o)
          where o <> (select min(o2) from jsonb_array_elements_text(well -> 'hand') with ordinality z2(x2, o2) where x2 = k))) where run_id = p_run and owner_id = p_uid;
    else
      update public.world_bijang_members set well = jsonb_set(well, '{used}', coalesce(well -> 'used', '[]'::jsonb) || to_jsonb(k)) where run_id = p_run and owner_id = p_uid;
    end if;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) ' || (tl ->> 'name') || '을(를) 썼다.') || lines);
    if k = 'water' then
      perform public.world_bijang_say(p_run, jsonb_build_array('맑은 물이 스며들자 길이 저절로 열렸다.'));
      perform public.world_well_floor(p_run, 'clear');
    end if;
    return;
  end if;

  if p_act in ('descend', 'slide') then
    if w ->> 'phase' not in ('chest', 'rest') then raise exception '아직 다음 층으로 내려갈 때가 아닙니다.'; end if;
    t := w -> 'next';
    if p_act = 'slide' then
      if not 'slide' = any(mon) then raise exception '이 층에는 우물 바닥 물결이 없습니다.'; end if;
      if (t ->> 'floor')::int + 1 > (ru ->> 'bottom')::int or ((t ->> 'floor')::int + 1) % 10 = 0 or (t ->> 'floor')::int % 10 = 0 or (t ->> 'floor')::int % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int or ((t ->> 'floor')::int + 1) % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int then raise exception '쉼돌·우두머리 층은 건너뛸 수 없습니다.'; end if;
      update public.world_bijang_members set well = well - 'offer' - 'extra' where run_id = p_run and entered and well ->> 'out' is null;
      perform public.world_bijang_say(p_run, jsonb_build_array('상자를 버리고 물결에 몸을 맡겨 한 층 아래로 미끄러졌다.'));
      t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (t ->> 'floor')::int + 1));
    elsif coalesce((p_arg ->> 'hard')::boolean, false) then
      if t -> 'alt' is null or jsonb_typeof(t -> 'alt') <> 'array' then raise exception '이 계단에는 갈림길이 없습니다.'; end if;
      t := t || '{"hard": true}'::jsonb;
    end if;
    update public.world_bijang_members set well = well - 'offer' - 'extra' where run_id = p_run and entered and well ->> 'out' is null;
    perform public.world_well_floor(p_run, 'enter', t);
    return;
  end if;

  if p_act = 'exit' then
    if r.status = 'fight' and exists (select 1 from public.world_pfight_members pm where pm.fight_id = r.fight_id and pm.owner_id = p_uid and pm.out_reason is null) then
      raise exception '싸우는 중에는 나갈 수 없습니다. 싸움 화면에서 달아나면 우물에서도 빠집니다.'; end if;
    perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', p_uid, 'why', 'exit'));
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'exit', 'line', '모두 우물을 나섰다.'));
    elsif r.leader_id = p_uid then
      update public.world_bijang_runs set leader_id = (select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null order by b.joined_at limit 1) where run_id = p_run;
    end if;
    return;
  end if;
  raise exception '알 수 없는 행동입니다.';
end $f$;

create or replace function public.world_well_act_hand(p_uid uuid, p_arg jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_well_rules(); st public.world_well_state%rowtype; h jsonb;
begin
  insert into public.world_well_state(owner_id) values (p_uid) on conflict do nothing;
  if coalesce((p_arg ->> 'fresh')::boolean, false) then
    update public.world_well_state set lap = '{}'::jsonb, updated_at = now() where owner_id = p_uid;
  end if;
  select * into st from public.world_well_state where owner_id = p_uid;
  if st.lap <> '{}'::jsonb and (coalesce((st.lap ->> 'stone')::int, 0) > 0 or jsonb_array_length(coalesce(st.lap -> 'hand', '[]'::jsonb)) > 0) then
    return jsonb_build_object('hand', coalesce(st.lap -> 'hand', '[]'::jsonb), 'aura', coalesce((st.lap ->> 'aura')::int, 0), 'saved', true);
  end if;
  h := (select coalesce(jsonb_agg(x), '[]'::jsonb) from (select distinct x from jsonb_array_elements_text(case when jsonb_typeof(p_arg -> 'tools') = 'array' then p_arg -> 'tools' else '[]'::jsonb end) x
    where st.box ? x limit (ru ->> 'carry')::int) z);
  return jsonb_build_object('hand', h, 'aura', 0, 'saved', false);
end $f$;

create or replace function public.world_well_act(p_act text, p_arg jsonb default '{}'::jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_well_rules(); rid uuid; fid uuid; pid uuid; r public.world_bijang_runs%rowtype; nm text; mk public.world_well_marks%rowtype;
  me public.world_bijang_members%rowtype; words text; n int; today date := (now() at time zone 'Asia/Seoul')::date;
  chr public.world_characters%rowtype; wst public.world_well_state%rowtype; sx jsonb; cost int; dk text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  p_arg := coalesce(p_arg, '{}'::jsonb);
  if p_act not in ('mark', 'vote', 'reset') then perform public.world_travel_guard('깊은 우물'); end if;
  perform public.world_seal_guard();
  if p_act = 'enter' then
    perform 1 from public.world_characters where owner_id = uid for update;
    perform public.world_well_act_in(null, uid, 'ready', p_arg);
    select party_id into pid from public.world_party_members where owner_id = uid;
    if pid is not null and exists (select 1 from public.world_bijang_runs x where x.kind = 'well' and x.party_id = pid and x.status <> 'end' and x.well ->> 'phase' = 'gather') then
      raise exception '파티원이 이미 우물 길을 모으고 있습니다. 그 길에 함께하세요.'; end if;
    insert into public.world_bijang_runs(map_id, leader_id, party_id, tier, region_id, status, kind, well)
    values (null, uid, coalesce(pid, uid), 0, ru ->> 'region', 'room', 'well',
      jsonb_build_object('phase', 'gather', 'from', (p_arg ->> 'from')::int, 'deep_go', coalesce((p_arg ->> 'deep')::boolean, false), 'ends', now() + make_interval(secs => (ru ->> 'gather_s')::int))
      || case when public.world_hold_rules() -> 'stances' ? (p_arg ->> 'stance') then jsonb_build_object('stance', p_arg ->> 'stance') else '{}'::jsonb end) returning run_id into rid;
    insert into public.world_bijang_members(run_id, owner_id, name, is_owner, well)
    select rid, uid, c.character_name, true, public.world_well_act_hand(uid, p_arg) from public.world_characters c where c.owner_id = uid;
    select character_name into nm from public.world_characters where owner_id = uid;
    perform public.world_bijang_say(rid, jsonb_build_array(nm || '이(가) 마른 우물 어귀에 섰다.'));
    insert into public.world_notifications(user_id, kind, title, content, payload)
    select pm.owner_id, 'well', '깊은 우물', nm || '이(가) 깊은 우물로 내려가려 합니다. 60초 안에 함께하면 같이 내려갑니다.', jsonb_build_object('run_id', rid, 'join', true)
      from public.world_party_members pm where pm.party_id = pid and pm.owner_id <> uid and public.world_bijang_here(pm.owner_id, ru ->> 'region')
        and not exists (select 1 from public.world_bijang_members b join public.world_bijang_runs x on x.run_id = b.run_id
          where b.owner_id = pm.owner_id and x.kind = 'well' and x.status <> 'end' and coalesce(b.well ->> 'out', 'fallen') = 'fallen' and x.run_id <> rid);
    if not found or pid is null or coalesce((p_arg ->> 'solo')::boolean, false) then
      perform public.world_well_act_in(rid, uid, 'go', '{}'::jsonb);
    end if;
    return public.world_well_view(rid);
  end if;
  if p_act = 'temper' then
    if p_arg ->> 'k' not in ('blade', 'armor') then raise exception '고를 수 없는 강화입니다.'; end if;
    insert into public.world_well_state(owner_id) values (uid) on conflict do nothing;
    select * into wst from public.world_well_state where owner_id = uid for update;
    n := case p_arg ->> 'k' when 'blade' then wst.blade else wst.armor end;
    if n >= (ru -> 'temper' ->> 'max')::int then raise exception '이미 끝까지 벼렸습니다.'; end if;
    cost := (ru -> 'temper' ->> 'cost')::int + n / (ru -> 'temper' ->> 'cost_div')::int;
    if wst.tokens < cost then raise exception '우물 징표가 모자랍니다(% 필요, 지금 %).', cost, wst.tokens; end if;
    if p_arg ->> 'k' = 'blade' then update public.world_well_state set blade = blade + 1, tokens = tokens - cost, updated_at = now() where owner_id = uid;
    else update public.world_well_state set armor = armor + 1, tokens = tokens - cost, updated_at = now() where owner_id = uid; end if;
    return public.world_well_view(null);
  end if;
  if p_act = 'reset' then
    if exists (select 1 from public.world_bijang_members b join public.world_bijang_runs x on x.run_id = b.run_id where b.owner_id = uid and x.kind = 'well' and x.status <> 'end' and coalesce(b.well ->> 'out', 'fallen') = 'fallen') then
      raise exception '우물 길에 있는 동안에는 저장을 지울 수 없습니다.'; end if;
    update public.world_well_state set lap = '{}'::jsonb, updated_at = now() where owner_id = uid;
    return public.world_well_view(null);
  end if;
  if p_act in ('buy', 'dye') then
    select * into chr from public.world_characters where owner_id = uid for update;
    if chr.health <= 0 or chr.downed_at is not null then raise exception '전투불능 상태에서는 바꿀 수 없습니다.'; end if;
    if not public.world_bijang_here(uid, ru ->> 'region') then
      raise exception '우물 징표 교환은 %에서만 할 수 있습니다.', (select region_name from public.world_map_regions where region_id = ru ->> 'region'); end if;
    insert into public.world_well_state(owner_id) values (uid) on conflict do nothing;
    select * into wst from public.world_well_state where owner_id = uid for update;
    if p_act = 'buy' then
      select x into sx from jsonb_array_elements(ru -> 'shop') x where x ->> 'k' = p_arg ->> 'k';
      if sx is null then raise exception '바꿀 수 없는 것입니다.'; end if;
      if wst.bought ? (sx ->> 'k') then raise exception '이미 바꾼 것입니다. 같은 것은 한 번만 바꿀 수 있습니다.'; end if;
      if sx ->> 'need' = 'bottom' and wst.laps < 1 then raise exception '우물 바닥을 본 조사원만 바꿀 수 있습니다.'; end if;
      cost := (sx ->> 'price')::int;
      if sx ->> 'kind' = 'outfit' and exists (select 1 from public.world_wardrobe o where o.owner_id = uid and o.look_key = sx ->> 'k') then
        raise exception '이미 옷장에 있는 옷입니다.'; end if;
    else
      if not (ru -> 'dye' -> 'pieces') ? (p_arg ->> 'k') then raise exception '물빛을 들일 수 없는 옷입니다.'; end if;
      if not exists (select 1 from jsonb_array_elements(ru -> 'dye' -> 'colors') x where x ->> 'k' = p_arg ->> 'color') then raise exception '고를 수 없는 물빛입니다.'; end if;
      if not exists (select 1 from public.world_wardrobe o where o.owner_id = uid and o.look_key = p_arg ->> 'k') then raise exception '옷장에 있는 우물 옷에만 물빛을 들일 수 있습니다.'; end if;
      dk := (p_arg ->> 'k') || '_dy_' || (p_arg ->> 'color');
      if exists (select 1 from public.world_wardrobe o where o.owner_id = uid and o.look_key = dk) then raise exception '이미 그 물빛으로 들인 옷이 있습니다.'; end if;
      cost := (ru -> 'dye' ->> 'price')::int;
    end if;
    if wst.tokens < cost then raise exception '우물 징표가 모자랍니다(% 필요, 지금 %).', cost, wst.tokens; end if;
    if p_act = 'buy' and sx ->> 'kind' = 'item' then
      if public.world_bag_room(chr.inventory, sx ->> 'k', public.world_bag_limit(uid), uid) < 1 then raise exception '가방 자리가 모자랍니다.'; end if;
      update public.world_characters set inventory = public.world_inv_add(inventory, sx ->> 'k', 1), updated_at = now() where owner_id = uid;
    elsif p_act = 'buy' then
      perform public.world_outfit_give(uid, sx ->> 'k', '우물 징표로');
    else
      perform public.world_outfit_give(uid, dk, '물빛을 들여');
    end if;
    update public.world_well_state set tokens = tokens - cost, bought = case when p_act = 'buy' then bought || to_jsonb(sx ->> 'k') else bought end, updated_at = now() where owner_id = uid;
    return public.world_well_view(null);
  end if;
  if p_act = 'mark' then
    select b.* into me from public.world_bijang_members b join public.world_bijang_runs x on x.run_id = b.run_id
     where b.owner_id = uid and x.kind = 'well' and b.well ->> 'down_floor' is not null and not coalesce((b.well ->> 'marked')::boolean, false) order by x.created_at desc limit 1;
    if me.owner_id is null then raise exception '표시를 남길 쓰러진 자리가 없습니다.'; end if;
    if not (ru -> 'words') ? (p_arg ->> 'lead') then raise exception '낱말을 골라 주세요.'; end if;
    words := (p_arg ->> 'lead')
      || case when ru -> 'mechs' ? (p_arg ->> 'mech') then ' · ' || (ru -> 'mechs' -> (p_arg ->> 'mech') ->> 'name') else '' end
      || case when ru -> 'tools' ? (p_arg ->> 'tool') then ' · ' || public.world_josa(ru -> 'tools' -> (p_arg ->> 'tool') ->> 'name', '을', '를') || ' 써라' else '' end;
    n := (me.well ->> 'down_floor')::int;
    insert into public.world_well_marks(floor, owner_id, name, words) values (n, uid, me.name, words);
    delete from public.world_well_marks where floor = n and id not in (select id from public.world_well_marks where floor = n order by at desc limit (ru ->> 'mark_keep')::int);
    update public.world_bijang_members set well = well || '{"marked": true}'::jsonb where run_id = me.run_id and owner_id = uid;
    return public.world_well_view(null);
  end if;
  if p_act = 'vote' then
    select * into mk from public.world_well_marks where id = (p_arg ->> 'id')::bigint for update;
    if not found then raise exception '사라진 표시입니다.'; end if;
    if mk.owner_id = uid then raise exception '내가 남긴 표시입니다.'; end if;
    if uid = any(mk.voters) then raise exception '이미 「도움이 됐다」를 눌렀습니다.'; end if;
    update public.world_well_marks set votes = votes + 1, voters = voters || uid, vote_day = today where id = mk.id;
    if mk.vote_day is distinct from today then
      insert into public.world_well_state(owner_id) values (mk.owner_id) on conflict do nothing;
      update public.world_well_state set aura_next = least((ru -> 'aura' ->> 'max')::int, aura_next + 1), updated_at = now() where owner_id = mk.owner_id;
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (mk.owner_id, 'well', '깊은 우물 · 쓰러진 자리', mk.floor || '층에 남긴 표시가 누군가에게 도움이 됐습니다. 다음 도전에 우물 기운 한 겹을 안고 들어갑니다.', jsonb_build_object('mark', mk.id));
    end if;
    return public.world_well_view(nullif(p_arg ->> 'run', '')::uuid);
  end if;
  rid := nullif(p_arg ->> 'run', '')::uuid;
  if rid is null then
    select x.run_id into rid from public.world_bijang_runs x join public.world_bijang_members b on b.run_id = x.run_id and b.owner_id = uid
     where x.kind = 'well' and x.status <> 'end' and b.well ->> 'out' is null order by x.created_at desc limit 1;
  end if;
  if rid is null then raise exception '지금 내려가는 우물 길이 없습니다.'; end if;
  select x.fight_id into fid from public.world_bijang_runs x where x.run_id = rid and x.kind = 'well';
  if fid is not null then perform 1 from public.world_pfights where fight_id = fid for update; end if;
  select * into r from public.world_bijang_runs where run_id = rid and kind = 'well' for update;
  if not found then raise exception '없는 우물 길입니다.'; end if;
  if r.status <> 'end' and r.status = 'fight' then perform public.world_well_floor(rid, 'after'); end if;
  perform public.world_well_act_in(rid, uid, p_act, p_arg);
  return public.world_well_view(rid);
end $f$;
