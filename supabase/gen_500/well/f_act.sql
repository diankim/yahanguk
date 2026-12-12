create or replace function public.world_well_act_in(p_run uuid, p_uid uuid, p_act text, p_arg jsonb)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_well_rules(); num jsonb; tools jsonb; r public.world_bijang_runs%rowtype; w jsonb; me public.world_bijang_members%rowtype; mw jsonb;
  m record; mon text[]; tg text[]; k text; t jsonb; n int; lo int; hp int; lines jsonb := '[]'::jsonb; stone int; st public.world_well_state%rowtype; aura int;
  today date := (now() at time zone 'Asia/Seoul')::date; cnt int; cell int; push uuid; per numeric; ok boolean; hand jsonb; tl jsonb; seg int;
begin
  num := ru -> 'num'; tools := ru -> 'tools';
  select * into r from public.world_bijang_runs where run_id = p_run;
  w := r.well;
  mon := public.world_well_on(w);
  tg := array(select g ->> 'k' from jsonb_array_elements(ru -> 'tangles') g where g ->> 'a' = any(mon) and g ->> 'b' = any(mon));
  select * into me from public.world_bijang_members where run_id = p_run and owner_id = p_uid;
  mw := coalesce(me.well, '{}'::jsonb);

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
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int));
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
       where b.owner_id = p_uid and x.kind = 'well' and x.status <> 'end' and b.well ->> 'out' is null and x.run_id is distinct from p_run) then raise exception '이미 우물 길에 있습니다.'; end if;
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
    for m in select b.owner_id, b.well from public.world_bijang_members b where b.run_id = p_run and b.entered loop
      insert into public.world_well_state(owner_id) values (m.owner_id) on conflict do nothing;
      select * into st from public.world_well_state where owner_id = m.owner_id for update;
      aura := least((ru -> 'aura' ->> 'max')::int, coalesce((m.well ->> 'aura')::int, 0) + st.aura_next);
      update public.world_well_state set aura_next = 0, lap = lap || jsonb_build_object('stone', stone, 'hand', coalesce(m.well -> 'hand', '[]'::jsonb), 'aura', aura), updated_at = now() where owner_id = m.owner_id;
      update public.world_bijang_members set well = well || jsonb_build_object('aura', aura, 'aura0', aura = 0,
          'snap', (select jsonb_build_object('hp', c.health, 'mn', c.mental, 'sp', c.spiritual_power, 'er', c.erosion, 'down', c.downed_at,
            'st', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from public.world_character_statuses x where x.owner_id = c.owner_id))
            from public.world_characters c where c.owner_id = m.owner_id))
       where run_id = p_run and owner_id = m.owner_id;
    end loop;
    w := (w - 'ends') || jsonb_build_object('start', stone + 1, 'size', cnt);
    update public.world_bijang_runs set well = w where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(cnt || '명이 ' || (stone + 1) || '층부터 우물로 내려간다.'));
    perform public.world_well_floor(p_run, 'enter', public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', stone + 1)));
    return;
  end if;

  if not me.entered or mw ->> 'out' is not null then raise exception '이 우물 길에서 이미 빠졌습니다.'; end if;

  if p_act = 'trap_go' then
    if w ->> 'phase' <> 'trap' then return; end if;
    if 'tide_trap' = any(tg) then
      select b.owner_id into push from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null
        and not coalesce((b.well -> 'arm' ->> 'stake')::boolean, false) order by random() limit 1;
    end if;
    for m in select b.owner_id, b.name from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
      cell := coalesce((w -> 'trap' -> 'picks' ->> m.owner_id::text)::int, 1 + floor(random() * (num ->> 'trap_cells')::int)::int);
      if m.owner_id = push then
        cell := greatest(1, least((num ->> 'trap_cells')::int, cell + case when random() < 0.5 then -1 else 1 end));
        lines := lines || jsonb_build_array(m.name || ' · 밀물에 밀려 ' || cell || '번 칸으로 미끄러졌다.');
      end if;
      if (w -> 'trap' -> 'cells') @> to_jsonb(cell) then
        lines := lines || jsonb_build_array(m.name || ' · ' || cell || '번 칸 · 덫이 튀어 올랐다(체력 −' || (num ->> 'trap_dmg') || ', 이 층 싸움에서 받는 피해 +' || (num ->> 'trap_taken') || '%).');
        perform public.world_bijang_say(p_run, lines); lines := '[]'::jsonb;
        if (public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', m.owner_id, 'dmg', (num ->> 'trap_dmg')::int)) ->> 'alive')::boolean then
          update public.world_bijang_members set well = well || '{"trapped": true}'::jsonb where run_id = p_run and owner_id = m.owner_id;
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
    per := coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0);
    ok := random() * 100 < (num ->> 'key_pct')::numeric + per * (num ->> 'key_per')::numeric;
    w := jsonb_set(w, '{lock,tries}', to_jsonb((w -> 'lock' ->> 'tries')::int + 1));
    if ok then w := jsonb_set(w, '{lock,found}', to_jsonb((w -> 'lock' ->> 'found')::int + 1)); end if;
    update public.world_bijang_runs set well = w where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when ok then ' · 벽 틈에서 열쇠 조각을 찾았다(' || (w -> 'lock' ->> 'found') || '/' || (num ->> 'keys') || ').'
      else ' · 더듬던 벽 틈에서 날 선 돌이 튀었다(체력 −' || (num ->> 'key_dmg') || ').' end));
    if not ok then
      perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', (num ->> 'key_dmg')::int));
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
    perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('atk_pct', (num ->> 'gate_atk')::int));
    return;
  end if;

  if p_act = 'peek' then
    if w ->> 'phase' <> 'mimic' then raise exception '살필 상자가 없습니다.'; end if;
    if w -> 'mimic' -> 'seen' ? p_uid::text then raise exception '이미 살펴보았습니다.'; end if;
    if 'fog_mimic' = any(tg) then raise exception '안개가 짙어 살펴서는 알 수 없습니다. 거울이 있어야 합니다.'; end if;
    per := coalesce((public.world_combat_stats(p_uid) -> 'stats' ->> 'perception')::numeric, 0);
    ok := random() * 100 < (num ->> 'peek_pct')::numeric + per * (num ->> 'peek_per')::numeric;
    w := jsonb_set(w, array['mimic', 'seen', p_uid::text], 'true');
    if ok then w := jsonb_set(w, '{mimic,lit}', 'true'); end if;
    update public.world_bijang_runs set well = w where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || case when not ok then ' · 상자를 살폈지만 알 수 없었다.'
      when (w -> 'mimic' ->> 'is')::boolean then ' · 상자 뚜껑 틈으로 이빨이 보인다 — 미믹이다!' else ' · 상자는 그냥 상자다.' end));
    return;
  end if;

  if p_act in ('open', 'skip') then
    if w ->> 'phase' <> 'mimic' then raise exception '열 상자가 없습니다.'; end if;
    if p_uid <> r.leader_id then raise exception '상자는 길잡이가 정합니다.'; end if;
    if p_act = 'skip' then
      update public.world_bijang_runs set well = well || '{"slid": true}'::jsonb where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('상자를 그대로 두고 지나갔다.'));
      perform public.world_well_floor(p_run, 'clear');
    elsif (w -> 'mimic' ->> 'is')::boolean then
      perform public.world_bijang_say(p_run, jsonb_build_array('상자가 입을 쩍 벌렸다 — 미믹이다!'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('mult', num ->> 'mimic_guard'));
    else
      perform public.world_bijang_say(p_run, jsonb_build_array('상자 안에 우물 도구가 들어 있었다.'));
      perform public.world_well_floor(p_run, 'clear');
      update public.world_bijang_members set well = well || '{"extra": 1}'::jsonb where run_id = p_run and entered and well ->> 'out' is null;
    end if;
    return;
  end if;

  if p_act = 'call' then
    if r.status <> 'fight' or not 'blur' = any(mon) then raise exception '지금은 이름을 부를 때가 아닙니다.'; end if;
    if coalesce((w ->> 'called')::boolean, false) then raise exception '이미 이름을 불러 두었습니다.'; end if;
    update public.world_bijang_runs set well = well || '{"called": true}'::jsonb where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(me.name || '이(가) 동료들의 이름을 또렷이 불렀다. 번진 이름이 다시 맺혔다.'));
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
      if jsonb_array_length(hand) >= (ru ->> 'slots')::int then raise exception '도구 칸 %개가 찼습니다. 버릴 도구를 고르세요.', ru ->> 'slots'; end if;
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
    if jsonb_array_length(hand) >= (ru ->> 'slots')::int then raise exception '도구 칸이 찼습니다. 버릴 도구를 고르세요.'; end if;
    update public.world_bijang_members set well = well || jsonb_build_object('hand', hand || to_jsonb(p_arg ->> 'take'), 'swapped', true) where run_id = p_run and owner_id = p_uid;
    return;
  end if;

  if p_act = 'burn' then
    k := p_arg ->> 'mech';
    if coalesce((w ->> 'boss')::boolean, false) then raise exception '우두머리 방에서는 기운을 태울 수 없습니다.'; end if;
    if not k = any(mon) then raise exception '지금 걸린 수법이 아닙니다.'; end if;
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
    tl := tools -> k;
    if tl ->> 'use' = 'floor' and coalesce(mw -> 'used', '[]'::jsonb) ? k then raise exception '이 층에서는 이미 썼습니다(층마다 한 번).'; end if;
    if w ->> 'phase' in ('gather', 'end') then raise exception '우물에 들어선 뒤에 쓸 수 있습니다.'; end if;
    if k in ('bell', 'rope') and r.status <> 'fight' then raise exception '파수꾼과 싸울 때 쓰는 도구입니다.'; end if;
    if k = 'water' and (r.status = 'fight' or coalesce((w ->> 'boss')::boolean, false) or w ->> 'phase' not in ('trap', 'lock', 'mimic')) then
      raise exception '여는 물은 싸움이 없는 방(덫·잠긴 문·상자)에서 씁니다.'; end if;
    if k = 'thread' and w ->> 'phase' <> 'trap' then raise exception '숨은 덫 방에서 씁니다.'; end if;
    if tl ? 'off' then
      update public.world_bijang_runs set well = well || jsonb_build_object('off', coalesce(well -> 'off', '[]'::jsonb) || (tl -> 'off'),
        'shown', coalesce((well ->> 'shown')::boolean, false) or k = 'lamp', 'reveal', coalesce((well ->> 'reveal')::boolean, false) or k = 'echo') where run_id = p_run;
    end if;
    if k = 'mirror' and w ? 'mimic' then update public.world_bijang_runs set well = jsonb_set(well, '{mimic,lit}', 'true') where run_id = p_run; end if;
    if k = 'thread' then update public.world_bijang_runs set well = jsonb_set(well, '{trap,lit}', 'true') where run_id = p_run; end if;
    if k in ('breath', 'stake', 'morph', 'feather', 'double') then
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', coalesce(well -> 'arm', '{}'::jsonb) || jsonb_build_object(k, true)) where run_id = p_run and owner_id = p_uid;
    end if;
    if k = 'bell' then
      update public.world_pfights set hp = greatest(1, hp - round(max_hp * (num ->> 'bell')::numeric / 100)), updated_at = now() where fight_id = r.fight_id;
      update public.world_bijang_runs set well = well || '{"shown": true}'::jsonb where run_id = p_run;
    end if;
    if k = 'rope' then update public.world_pfights set mon_done = true, updated_at = now() where fight_id = r.fight_id; end if;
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
    if p_uid <> r.leader_id then raise exception '다음 층으로는 길잡이가 이끕니다.'; end if;
    t := w -> 'next';
    if p_act = 'slide' then
      if not 'slide' = any(mon) then raise exception '이 층에는 우물 바닥 물결이 없습니다.'; end if;
      if (t ->> 'floor')::int + 1 > (ru ->> 'bottom')::int or ((t ->> 'floor')::int + 1) % 10 = 0 or (t ->> 'floor')::int % 10 = 0 then raise exception '쉼돌·우두머리 층은 건너뛸 수 없습니다.'; end if;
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
      jsonb_build_object('phase', 'gather', 'from', (p_arg ->> 'from')::int, 'ends', now() + make_interval(secs => (ru ->> 'gather_s')::int))) returning run_id into rid;
    insert into public.world_bijang_members(run_id, owner_id, name, is_owner, well)
    select rid, uid, c.character_name, true, public.world_well_act_hand(uid, p_arg) from public.world_characters c where c.owner_id = uid;
    select character_name into nm from public.world_characters where owner_id = uid;
    perform public.world_bijang_say(rid, jsonb_build_array(nm || '이(가) 마른 우물 어귀에 섰다.'));
    insert into public.world_notifications(user_id, kind, title, content, payload)
    select pm.owner_id, 'well', '깊은 우물', nm || '이(가) 깊은 우물로 내려가려 합니다. 60초 안에 함께하면 같이 내려갑니다.', jsonb_build_object('run_id', rid, 'join', true)
      from public.world_party_members pm where pm.party_id = pid and pm.owner_id <> uid and public.world_bijang_here(pm.owner_id, ru ->> 'region');
    if not found or pid is null or coalesce((p_arg ->> 'solo')::boolean, false) then
      perform public.world_well_act_in(rid, uid, 'go', '{}'::jsonb);
    end if;
    return public.world_well_view(rid);
  end if;
  if p_act = 'reset' then
    if exists (select 1 from public.world_bijang_members b join public.world_bijang_runs x on x.run_id = b.run_id where b.owner_id = uid and x.kind = 'well' and x.status <> 'end' and b.well ->> 'out' is null) then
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
