create or replace function public.world_well_hook(p_fight uuid, p_uid uuid, p_stage text, p_ctx jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare rid uuid; w jsonb; mw jsonb; ru jsonb; num jsonb; mon text[]; a text; lines jsonb := '[]'::jsonb; nm text; f public.world_pfights%rowtype;
  rr jsonb; hb int; sb int; hp int; sp int; mh int; mb int; dm int; tk int; aura int; job text; push uuid; arm jsonb; d int; tg jsonb; tools jsonb; shown boolean;
  tg_on text[]; xd int := 0; cur jsonb; ps int; sf int; st jsonb; sx int; atk int; tgt uuid;
begin
  select b.run_id into rid from public.world_bijang_fights b join public.world_bijang_runs r on r.run_id = b.run_id where b.fight_id = p_fight and r.kind = 'well';
  if rid is null then return case when p_stage = 'view' then p_ctx end; end if;
  ru := public.world_well_rules(); num := ru -> 'num';
  select r.well into w from public.world_bijang_runs r where r.run_id = rid;
  mon := public.world_well_on(w);
  tg_on := array(select g ->> 'k' from jsonb_array_elements(ru -> 'tangles') g where g ->> 'a' = any(mon) and g ->> 'b' = any(mon));
  if p_stage = 'secs' then
    return jsonb_build_object('s', case when 'fog_fast' = any(tg_on) then (num ->> 'fog_fast_s')::int when 'fast' = any(mon) then (num ->> 'fast_s')::int else (num ->> 'turn_s')::int end);
  end if;
  if p_stage = 'view' then
    select coalesce(m.well, '{}'::jsonb) into mw from public.world_bijang_members m where m.run_id = rid and m.owner_id = p_uid;
    shown := (not ('fog' = any(mon)) or coalesce((w ->> 'shown')::boolean, false)) and not coalesce(mw -> 'cur', '{}'::jsonb) ? 'blind';
    tools := ru -> 'tools';
    return (p_ctx - 'bijang') || case when shown then '{}'::jsonb else jsonb_build_object('intent', null,
        'battle', case when p_ctx -> 'battle' is null or jsonb_typeof(p_ctx -> 'battle') = 'null' then p_ctx -> 'battle' else (p_ctx -> 'battle') || jsonb_build_object('intent', null, 'gimmick', null) end) end
      || jsonb_build_object('well', jsonb_build_object('run', rid, 'floor', (w ->> 'floor')::int, 'boss', coalesce((w ->> 'boss')::boolean, false),
        'mechs', (select coalesce(jsonb_agg(jsonb_build_object('k', case when shown or x = 'fog' or coalesce((w ->> 'reveal')::boolean, false) then x end, 'name', case when shown or x = 'fog' or coalesce((w ->> 'reveal')::boolean, false) then ru -> 'mechs' -> x ->> 'name' else '???' end,
            'desc', case when shown or x = 'fog' or coalesce((w ->> 'reveal')::boolean, false) then ru -> 'mechs' -> x ->> 'desc' end, 'off', coalesce(w -> 'off', '[]'::jsonb) ? x)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(w -> 'mechs', '[]'::jsonb)) x),
        'tangles', (select coalesce(jsonb_agg(jsonb_build_object('k', g ->> 'k', 'name', g ->> 'name', 'desc', g ->> 'desc')), '[]'::jsonb) from jsonb_array_elements(ru -> 'tangles') g where g ->> 'k' = any(tg_on) and shown),
        'hand', (select coalesce(jsonb_agg(jsonb_build_object('k', h, 'name', tools -> h ->> 'name', 'use', tools -> h ->> 'use', 'desc', tools -> h ->> 'desc',
            'used', coalesce(mw -> 'used', '[]'::jsonb) ? h)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(mw -> 'hand', '[]'::jsonb)) h),
        'aura', coalesce((mw ->> 'aura')::int, 0), 'arm', coalesce(mw -> 'arm', '{}'::jsonb), 'called', coalesce((w ->> 'called')::boolean, false),
        'cur', (select coalesce(jsonb_agg(jsonb_build_object('k', cz.key, 'name', ru -> 'curses' -> cz.key ->> 'name', 'desc', ru -> 'curses' -> cz.key ->> 'desc', 'left', cz.value::int)), '[]'::jsonb)
          from jsonb_each_text(coalesce(mw -> 'cur', '{}'::jsonb)) cz),
        'can_call', 'blur' = any(mon) and not coalesce((w ->> 'called')::boolean, false), 'at', w -> 'at'));
  end if;
  select * into f from public.world_pfights where fight_id = p_fight;
  select coalesce(m.well, '{}'::jsonb), m.name into mw, nm from public.world_bijang_members m where m.run_id = rid and m.owner_id = p_uid;
  arm := coalesce(mw -> 'arm', '{}'::jsonb); cur := coalesce(mw -> 'cur', '{}'::jsonb);
  if 'tide' = any(mon) and ((select count(*) from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null) > 1 or f.round % 2 = 1) then
    select pm.owner_id into push from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by md5(rid::text || f.round || pm.owner_id::text) limit 1;
  end if;
  if p_stage = 'pre' then
    perform set_config('yh.well', '1', true);
    perform set_config('yh.well_sb', coalesce((select spiritual_power from public.world_characters where owner_id = p_uid), 0)::text, true);
    a := p_ctx ->> 'act';
    if coalesce((arm ->> 'morph')::boolean, false) and a = 'item' then a := 'attack'; lines := lines || jsonb_build_array(nm || ' · 요괴 모습이라 물품을 쥘 수 없다 — 대신 덤벼들었다.'); end if;
    if cur ? 'toad' and f.round > (num ->> 'toad_rounds')::int then
      update public.world_bijang_members set well = well || jsonb_build_object('cur', (well -> 'cur') - 'toad') where run_id = rid and owner_id = p_uid;
      lines := lines || jsonb_build_array(nm || ' · 싸움 열기에 두꺼비 껍질이 벗겨져 제 몸으로 돌아왔다.'); cur := cur - 'toad';
    end if;
    if cur ? 'toad' and a in ('attack', 'skill', 'item') then a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 두꺼비 몸이라 개굴거릴 뿐 — 버티기만 했다.');
    elsif cur ? 'bound' and a = 'item' then a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 손이 묶여 물품을 쥘 수 없다 — 버티기만 했다.'); end if;
    if push = p_uid and not coalesce((arm ->> 'stake')::boolean, false) and a <> 'guard' then
      a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 밀물에 밀려 자리를 놓쳤다 — 버티기만 했다.');
    end if;
    if 'blur' = any(mon) and not coalesce((w ->> 'called')::boolean, false) and a <> 'guard'
       and random() * 100 < (num ->> 'blur')::numeric + (num ->> 'blur_step')::numeric * greatest(0, f.round - 1) then
      a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 이름이 물에 번져 손이 헛돌았다.');
    end if;
    if 'echo' = any(mon) then
      if (a <> 'guard' or 'echo_fast' = any(tg_on)) and coalesce(w -> 'acts' -> f.round::text, '[]'::jsonb) ? a then
        lines := lines || jsonb_build_array(nm || ' · 같은 행동이 메아리에 겹쳐 흩어졌다.'); a := 'guard';
        update public.world_bijang_runs set well = jsonb_set(well, '{echoed}', to_jsonb(true)) where run_id = rid;
      else
        update public.world_bijang_runs set well = jsonb_set(well, '{acts}', jsonb_build_object(f.round::text, coalesce(well -> 'acts' -> f.round::text, '[]'::jsonb) || to_jsonb(p_ctx ->> 'act'))) where run_id = rid;
      end if;
    end if;
    return jsonb_build_object('act', a, 'lines', lines);
  end if;
  if p_stage = 'post' then
    rr := p_ctx -> 'r';
    hb := coalesce(nullif(current_setting('yh.pf_hb', true), '')::int, 0); sb := coalesce(nullif(current_setting('yh.well_sb', true), '')::int, 0);
    select health, spiritual_power, job_key into hp, sp, job from public.world_characters where owner_id = p_uid;
    select current_hp into mh from public.world_active_encounters where owner_id = p_uid;
    mb := coalesce((p_ctx ->> 'mb')::int, mh); a := p_ctx ->> 'act'; aura := coalesce((mw ->> 'aura')::int, 0);
    if rr ->> 'ended' = 'defeat' and coalesce((arm ->> 'feather')::boolean, false) then
      update public.world_characters set health = (num ->> 'feather')::int, downed_at = null, updated_at = now() where owner_id = p_uid;
      update public.world_active_encounters set fled = false, defeated = false, result = null where owner_id = p_uid;
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', arm - 'feather') where run_id = rid and owner_id = p_uid;
      return jsonb_build_object('r', rr - 'ended', 'lines', jsonb_build_array(nm || ' · 되살림 깃이 타올라 다시 일어섰다.'));
    end if;
    if rr ->> 'ended' = 'defeat' then
      perform public.world_well_floor(rid, 'out', jsonb_build_object('uid', p_uid, 'why', 'down'));
      perform set_config('yh.pf_hb', (hb + coalesce((select health from public.world_characters where owner_id = p_uid), 0))::text, true);
      return jsonb_build_object('r', rr, 'lines', lines);
    end if;
    if rr ->> 'ended' is not null or rr is null or jsonb_typeof(rr) = 'null' then return jsonb_build_object('r', rr, 'lines', lines); end if;
    dm := greatest(0, mb - mh);
    if dm > 0 and 'shadow' = any(mon) and a in ('attack', 'skill') and random() * 100 < (case when 'shadow_blur' = any(tg_on) then (num ->> 'shadow_blur')::numeric else (num ->> 'shadow')::numeric end) then
      mh := mb; dm := 0; lines := lines || jsonb_build_array(nm || ' · 물그림자를 베었다 — 진짜는 멀쩡하다.');
    end if;
    if dm > 0 and cur ? 'small' then
      d := round(dm * (num ->> 'small')::numeric / 100); mh := least(f.max_hp, mh + d); dm := dm - d;
      lines := lines || jsonb_build_array(nm || ' · 작아진 몸이라 힘이 반밖에 안 들었다.');
    end if;
    if dm > 0 then
      d := round(dm * aura * (ru -> 'aura' ->> 'dealt')::numeric / 100) + case when coalesce((arm ->> 'morph')::boolean, false) then round(dm * (num ->> 'morph')::numeric / 100) else 0 end;
      if d > 0 then mh := greatest(0, mh - d); end if;
    end if;
    if hb > hp then
      d := hb - hp;
      if 'stagnant' = any(mon) and not coalesce((arm ->> 'breath')::boolean, false) and not job = any(array(select jsonb_array_elements_text(ru -> 'shield_jobs')))
         and (a <> 'guard' or (push = p_uid and 'stagnant_tide' = any(tg_on))) then
        xd := xd + round(d * (num ->> 'stagnant')::numeric / 100);
      end if;
      if coalesce((mw ->> 'trapped')::boolean, false) then xd := xd + round(d * (num ->> 'trap_taken')::numeric / 100); end if;
      if aura > 0 then hp := hp + round(d * aura * (ru -> 'aura' ->> 'taken')::numeric / 100); end if;
    elsif hp > hb and 'reverse' = any(mon) then
      hp := hb - (hp - hb); lines := lines || jsonb_build_array(nm || ' · 거꾸로 선 물에 채운 체력이 도리어 깎였다.');
    end if;
    if 'drought' = any(mon) and sp > sb then sp := sb; lines := lines || jsonb_build_array(nm || ' · 메마른 바람에 영력이 차지 않는다.'); end if;
    if 'drought_fast' = any(tg_on) and coalesce((p_ctx ->> 'auto')::boolean, false) then sp := greatest(0, sp - (num ->> 'dry_cost')::int); end if;
    ps := coalesce((mw ->> 'ps')::int, 0); sf := coalesce((mw ->> 'sf')::int, 0);
    if 'poison' = any(mon) and not coalesce((mw ->> 'cured')::boolean, false) then
      if a = 'item' and not 'poison_reverse' = any(tg_on) then
        update public.world_bijang_members set well = well || '{"cured": true}'::jsonb where run_id = rid and owner_id = p_uid;
        lines := lines || jsonb_build_array(nm || ' · 물품으로 독기를 씻어 냈다.'); ps := 0;
      else
        ps := ps + 1;
        d := (num ->> 'poison')::int * ps * case when 'poison_suffocate' = any(tg_on) and now() > (w ->> 'at')::timestamptz + make_interval(secs => (num ->> 'suffocate_s')::int) then 2 else 1 end;
        if 'poison_reverse' = any(tg_on) and a = 'guard' then d := d / 2; end if;
        xd := xd + d;
      end if;
    end if;
    if 'suffocate' = any(mon) and now() > (w ->> 'at')::timestamptz + make_interval(secs => (num ->> 'suffocate_s')::int) then sf := sf + 1; xd := xd + (num ->> 'suffocate')::int * sf; end if;
    if 'shadow' = any(mon) and f.round % (num ->> 'shadow_every')::int = 0 then
      select pm.owner_id into tgt from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null
       order by (pm.owner_id = f.target_id and (select count(*) from public.world_pfight_members q where q.fight_id = p_fight and q.out_reason is null) > 1), md5(rid::text || f.round || pm.owner_id::text) limit 1;
      if tgt = p_uid then
        select e.atk into atk from public.world_active_encounters e where e.owner_id = p_uid;
        st := public.world_combat_stats(p_uid);
        sx := round(coalesce(atk, 0) * (0.9 + random() * 0.2) * 100.0 / (100 + coalesce((st ->> 'defense')::numeric, 0) * 3) * (1 + coalesce((st ->> 'incoming_pct')::numeric, 0) / 100.0)
          * case when a = 'guard' then 0.35 else 1 end);
        hp := hp - sx; lines := lines || jsonb_build_array(nm || ' · 물그림자가 덤벼들었다(체력 −' || sx || ').');
      end if;
    end if;
    if 'collapse' = any(mon) and f.round > (case when 'collapse_revive' = any(tg_on) and coalesce((w ->> 'revived')::int, 0) > 0 then (num ->> 'collapse_rv')::int else (num ->> 'collapse_r')::int end) then
      xd := xd + 999; lines := lines || jsonb_build_array('바닥이 쩍 갈라져 꺼졌다!');
    end if;
    if ps <> coalesce((mw ->> 'ps')::int, 0) or sf <> coalesce((mw ->> 'sf')::int, 0) then
      update public.world_bijang_members set well = well || jsonb_build_object('ps', ps, 'sf', sf) where run_id = rid and owner_id = p_uid;
    end if;
    if xd > 0 then lines := lines || jsonb_build_array(nm || ' · 우물의 수법에 체력 −' || least(xd, greatest(hp, 0))); hp := hp - xd; end if;
    hp := least(hp, 100);
    if hp <= 0 and coalesce((arm ->> 'feather')::boolean, false) then
      hp := (num ->> 'feather')::int;
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', arm - 'feather') where run_id = rid and owner_id = p_uid;
      lines := lines || jsonb_build_array(nm || ' · 되살림 깃이 타올라 다시 일어섰다.');
    elsif hp <= 0 then
      if mh is distinct from (select current_hp from public.world_active_encounters where owner_id = p_uid) then
        update public.world_active_encounters set current_hp = mh where owner_id = p_uid;
      end if;
      perform public.world_well_floor(rid, 'out', jsonb_build_object('uid', p_uid, 'why', 'down'));
      perform set_config('yh.pf_hb', (hb + coalesce((select health from public.world_characters where owner_id = p_uid), 0))::text, true);
      return jsonb_build_object('r', rr || jsonb_build_object('ended', 'defeat'), 'lines', lines || jsonb_build_array(nm || ' · 우물의 수법을 견디지 못하고 쓰러졌다.'));
    end if;
    update public.world_characters set health = hp, spiritual_power = sp, updated_at = now()
     where owner_id = p_uid and (health is distinct from hp or spiritual_power is distinct from sp) and health > 0;
    if mh is distinct from (select current_hp from public.world_active_encounters where owner_id = p_uid) then
      update public.world_active_encounters set current_hp = mh where owner_id = p_uid;
    end if;
    return jsonb_build_object('r', rr, 'lines', lines);
  end if;
  return null;
end $f$;
