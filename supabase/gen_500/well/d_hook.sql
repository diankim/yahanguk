create or replace function public.world_well_hook(p_fight uuid, p_uid uuid, p_stage text, p_ctx jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare rid uuid; w jsonb; mw jsonb; ru jsonb; num jsonb; mon text[]; a text; lines jsonb := '[]'::jsonb; nm text; f public.world_pfights%rowtype;
  rr jsonb; hb int; sb int; hp int; sp int; mh int; mb int; dm int; tk int; aura int; job text; push uuid; arm jsonb; d int; tg jsonb; tools jsonb; shown boolean;
  tg_on text[]; xd int := 0; cur jsonb; ps int; sf int; st jsonb; sx int; atk int; tgt uuid; hasd boolean; hash boolean;
  g jsonb; gk2 text; gp jsonb; gacts jsonb; gok boolean; gd int; ga int; gself int := 0; gdm int; glast uuid; jr jsonb; gmv jsonb; see boolean; pm2 record; ad jsonb; ai int; spk text; gfog boolean; gh boolean := false; hs jsonb; gwn text;
begin
  select b.run_id into rid from public.world_bijang_fights b join public.world_bijang_runs r on r.run_id = b.run_id where b.fight_id = p_fight and r.kind = 'well';
  if rid is null then return case when p_stage = 'view' then p_ctx end; end if;
  ru := public.world_well_rules(); num := ru -> 'num';
  select r.well into w from public.world_bijang_runs r where r.run_id = rid; num := public.world_well_num(ru, (w ->> 'floor')::int);
  mon := public.world_well_on(w);
  tg_on := array(select x ->> 'k' from jsonb_array_elements(ru -> 'tangles') x where x ->> 'a' = any(mon) and x ->> 'b' = any(mon));
  g := case when jsonb_typeof(w -> 'gm') = 'object' then w -> 'gm' end;
  if g is not null then
    gwn := coalesce(ru -> 'gk' -> (g ->> 'kind') ->> 'name', '파수꾼');
    ru := ru || jsonb_build_object('gm', replace(replace((ru -> 'gm')::text, '{whose}', gwn || '의'), '{who}', public.world_josa(gwn, '이', '가'))::jsonb,
      'gm_fog', replace(ru ->> 'gm_fog', '{who}', public.world_josa(gwn, '이', '가')), 'gm_hold', replace(ru ->> 'gm_hold', '{who}', public.world_josa(gwn, '이', '가')));
  end if;
  gfog := 'fog' = any(mon) and not coalesce((w ->> 'shown')::boolean, false) and not coalesce((w ->> 'reveal')::boolean, false);
  hs := case when w ? 'stance' then public.world_hold_rules() -> 'stances' -> (w ->> 'stance') end;
  if p_stage = 'pres' then return jsonb_build_object('p', coalesce((hs ->> 'presence')::int, 0)); end if;
  if p_stage = 'secs' then
    return jsonb_build_object('s', case when 'fog_fast' = any(tg_on) then (num ->> 'fog_fast_s')::int when 'fast' = any(mon) then (num ->> 'fast_s')::int else (num ->> 'turn_s')::int end);
  end if;
  if p_stage = 'view' then
    select coalesce(m.well, '{}'::jsonb) into mw from public.world_bijang_members m where m.run_id = rid and m.owner_id = p_uid;
    shown := (not ('fog' = any(mon)) or coalesce((w ->> 'shown')::boolean, false)) and not coalesce(mw -> 'cur', '{}'::jsonb) ? 'blind';
    tools := ru -> 'tools';
    if g is not null then
      select * into f from public.world_pfights where fight_id = p_fight;
      gk2 := g -> 'list' ->> (g ->> 'i')::int; gp := ru -> 'gm' -> gk2;
      see := not coalesce(mw -> 'cur', '{}'::jsonb) ? 'blind' and (not gfog or f.round >= ((g ->> 'due')::int - case when ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) -> 'need' ->> 't' = 'seq' then 1 else 0 end));
      gmv := jsonb_build_object('kind', g ->> 'kind', 'kname', ru -> 'gk' -> (g ->> 'kind') ->> 'name', 'n', jsonb_array_length(g -> 'list'), 'done', coalesce((g ->> 'done')::int, 0),
        'clear', coalesce((g ->> 'clear')::boolean, false), 'limit', (g ->> 'limit')::int, 'round', f.round, 'at', (g ->> 'at')::int, 'due', (g ->> 'due')::int, 'hold', ru ->> 'gm_hold',
        'list', (select jsonb_agg(jsonb_build_object('name', case when o - 1 < (g ->> 'i')::int or (o - 1 = (g ->> 'i')::int and see) then ru -> 'gm' -> x ->> 'name' else '???' end,
            'state', case when o - 1 < (g ->> 'i')::int then 'done' when o - 1 = (g ->> 'i')::int and not coalesce((g ->> 'clear')::boolean, false) then 'now' else 'next' end) order by o)
          from jsonb_array_elements_text(g -> 'list') with ordinality z(x, o)),
        'cur', case when not coalesce((g ->> 'clear')::boolean, false) then jsonb_build_object('k', case when see then gk2 end, 'name', case when see then gp ->> 'name' else '???' end,
          'tell', case when not see then ru ->> 'gm_fog' when f.round >= (g ->> 'due')::int then gp ->> 'due' else gp ->> 'tell' end,
          'now', f.round >= (g ->> 'due')::int,
          'tgt', case when see and g ->> 'tgt' is not null then (select pm.name from public.world_pfight_members pm where pm.fight_id = p_fight and pm.owner_id = (g ->> 'tgt')::uuid) end,
          'tgt_me', see and g ->> 'tgt' = p_uid::text,
          'called', coalesce((g ->> 'called')::int, 0) >= (g ->> 'at')::int, 'washed', coalesce((g ->> 'washed')::int, 0) >= (g ->> 'at')::int) end);
    end if;
    return (p_ctx - 'bijang') || case when shown then '{}'::jsonb else jsonb_build_object('intent', null,
        'battle', case when p_ctx -> 'battle' is null or jsonb_typeof(p_ctx -> 'battle') = 'null' then p_ctx -> 'battle' else (p_ctx -> 'battle') || jsonb_build_object('intent', null, 'gimmick', null) end) end
      || jsonb_build_object('well', jsonb_build_object('run', rid, 'floor', (w ->> 'floor')::int, 'boss', coalesce((w ->> 'boss')::boolean, false),
        'mechs', (select coalesce(jsonb_agg(jsonb_build_object('k', case when shown or x = 'fog' or coalesce((w ->> 'reveal')::boolean, false) then x end, 'name', case when shown or x = 'fog' or coalesce((w ->> 'reveal')::boolean, false) then ru -> 'mechs' -> x ->> 'name' else '???' end,
            'desc', case when shown or x = 'fog' or coalesce((w ->> 'reveal')::boolean, false) then ru -> 'mechs' -> x ->> 'desc' end, 'off', coalesce(w -> 'off', '[]'::jsonb) ? x)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(w -> 'mechs', '[]'::jsonb)) x),
        'tangles', (select coalesce(jsonb_agg(jsonb_build_object('k', gx ->> 'k', 'name', gx ->> 'name', 'desc', gx ->> 'desc')), '[]'::jsonb) from jsonb_array_elements(ru -> 'tangles') gx where gx ->> 'k' = any(tg_on) and shown),
        'hand', (select coalesce(jsonb_agg(jsonb_build_object('k', h, 'name', tools -> h ->> 'name', 'use', tools -> h ->> 'use', 'desc', tools -> h ->> 'desc',
            'used', coalesce(mw -> 'used', '[]'::jsonb) ? h)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(mw -> 'hand', '[]'::jsonb)) h),
        'aura', coalesce((mw ->> 'aura')::int, 0), 'arm', coalesce(mw -> 'arm', '{}'::jsonb), 'buf', coalesce(mw -> 'buf', '{}'::jsonb), 'blade', coalesce((mw ->> 'blade')::int, 0), 'armor', coalesce((mw ->> 'armor')::int, 0), 'faint', mw -> 'faint', 'called', coalesce((w ->> 'called')::boolean, false),
        'cur', (select coalesce(jsonb_agg(jsonb_build_object('k', cz.key, 'name', ru -> 'curses' -> cz.key ->> 'name', 'desc', ru -> 'curses' -> cz.key ->> 'desc', 'left', cz.value::int)), '[]'::jsonb)
          from jsonb_each_text(coalesce(mw -> 'cur', '{}'::jsonb)) cz),
        'due', (select coalesce(jsonb_agg(jsonb_build_object('k', d.k, 'text', d.t)), '[]'::jsonb) from (select 'collapse' k, '이번 라운드에 바닥이 꺼진다 — 「방어」로 버텨야 한다.' t, (num ->> 'collapse_every')::int e union all select 'suffocate', '이번 라운드에 숨이 막힌다 — 「방어」나 「물품」으로 숨을 골라야 한다.', (num ->> 'breath_every')::int) d
          where d.k = any(mon) and coalesce((select x.round from public.world_pfights x where x.fight_id = p_fight), 0) % d.e = 0),
        'can_call', true, 'adds', (select jsonb_agg(jsonb_build_object('name', x ->> 'name', 'h', greatest(0, (x ->> 'h')::int), 'hp', (x ->> 'hp')::int)) from jsonb_array_elements(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) x),
        'sp', (select jsonb_agg(jsonb_build_object('k', z.key, 'name', z.value ->> 'name', 'tip', z.value ->> 'tip')) from jsonb_each(ru -> 'sp') z),
        'at', w -> 'at', 'gm', gmv, 'grow', coalesce((w ->> 'grow')::int, 0), 'stance', case when hs is not null then (hs - 'no') || jsonb_build_object('k', w ->> 'stance') end,
        'cursed', (select count(distinct z) from public.world_bijang_members b, jsonb_object_keys(coalesce(b.well -> 'cur', '{}'::jsonb)) z where b.run_id = rid and b.entered and b.well ->> 'out' is null),
        'curse_cap', (ru -> 'curse_cap' ->> 'n')::int,
        'mates', (select coalesce(jsonb_object_agg(b.owner_id, jsonb_build_object('cur', (select coalesce(jsonb_agg(jsonb_build_object('k', cz.key, 'left', cz.value::int)), '[]'::jsonb) from jsonb_each_text(coalesce(b.well -> 'cur', '{}'::jsonb)) cz),
            'buf', coalesce(b.well -> 'buf', '{}'::jsonb), 'arm', coalesce(b.well -> 'arm', '{}'::jsonb), 'blade', coalesce((b.well ->> 'blade')::int, 0), 'armor', coalesce((b.well ->> 'armor')::int, 0), 'faint', b.well -> 'faint')), '{}'::jsonb)
          from public.world_bijang_members b where b.run_id = rid and b.entered),
        'next_fight', (select r.fight_id from public.world_bijang_runs r where r.run_id = rid and r.fight_id is distinct from p_fight and r.well ->> 'phase' = 'fight'),
        'revived', coalesce((w ->> 'revived')::int, 0),
        'fx', (select coalesce(jsonb_agg(jsonb_build_object('k', x, 'name', ru -> 'floorfx' -> x ->> 'name', 'desc', ru -> 'floorfx' -> x ->> 'desc', 'good', (ru -> 'floorfx' -> x ->> 'good')::boolean,
            'off', coalesce(w -> 'off', '[]'::jsonb) ? x)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(w -> 'fx', '[]'::jsonb)) x),
        'lure', coalesce((w ->> 'lure')::int, 0)));
  end if;
  select * into f from public.world_pfights where fight_id = p_fight;
  select coalesce(m.well, '{}'::jsonb), m.name into mw, nm from public.world_bijang_members m where m.run_id = rid and m.owner_id = p_uid;
  arm := coalesce(mw -> 'arm', '{}'::jsonb); cur := coalesce(mw -> 'cur', '{}'::jsonb);
  if p_stage = 'judge' then
    if g is null or coalesce((g ->> 'clear')::boolean, false) then return jsonb_build_object('self', 0, 'lines', '[]'::jsonb); end if;
    gk2 := g -> 'list' ->> (g ->> 'i')::int; gp := ru -> 'gm' -> gk2; gd := (g ->> 'due')::int; ga := (g ->> 'at')::int;
    gacts := coalesce(g -> 'acts' -> gd::text, '{}'::jsonb);
    gok := case gk2
      when 'brace' then exists (select 1 from jsonb_each_text(gacts) v where v.value = 'guard')
      when 'still' then not exists (select 1 from jsonb_each_text(gacts) v where v.value in ('attack', 'skill'))
      when 'name' then coalesce((g ->> 'called')::int, 0) between ga and gd
      when 'wash' then coalesce((g ->> 'washed')::int, 0) between ga and gd
        or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
        or exists (select 1 from jsonb_each(coalesce(g -> 'acts', '{}'::jsonb)) ra, jsonb_each_text(ra.value) v where ra.key::int between ga and gd and v.key = g ->> 'tgt' and v.value = 'item')
      else case gp -> 'need' ->> 't'
        when 'any' then exists (select 1 from jsonb_each_text(gacts) v where (gp -> 'need' -> 'acts') ? v.value)
        when 'none' then not exists (select 1 from jsonb_each_text(gacts) v where (gp -> 'need' -> 'acts') ? v.value)
        when 'all' then not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and not (gp -> 'need' -> 'acts') ? coalesce(gacts ->> pm.owner_id::text, 'guard'))
        when 'tgt' then g ->> 'tgt' is null or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
          or exists (select 1 from jsonb_each(coalesce(g -> 'acts', '{}'::jsonb)) ra, jsonb_each_text(ra.value) v where ra.key::int between ga and gd and v.key = g ->> 'tgt' and (gp -> 'need' -> 'acts') ? v.value)
        when 'call' then coalesce((g ->> 'called')::int, 0) between ga and gd
        when 'adds' then true
        when 'split' then not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and not case when pm.owner_id::text = g ->> 'tgt' then gp -> 'need' -> 'tgt' else gp -> 'need' -> 'rest' end ? coalesce(gacts ->> pm.owner_id::text, 'guard'))
        when 'seq' then not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and (not (gp -> 'need' -> 'first') ? coalesce(g -> 'acts' -> (gd - 1)::text ->> pm.owner_id::text, 'guard') or not (gp -> 'need' -> 'then') ? coalesce(gacts ->> pm.owner_id::text, 'guard')))
        when 'distinct' then (select count(distinct coalesce(gacts ->> pm.owner_id::text, 'guard')) = count(*) from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null)
        when 'pair' then g ->> 'tgt' is null or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
          or ((gp -> 'need' -> 'tgt') ? coalesce(gacts ->> (g ->> 'tgt'), 'guard')
            and ((select count(*) from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null) = 1 or exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text <> g ->> 'tgt' and (gp -> 'need' -> 'rest') ? coalesce(gacts ->> pm.owner_id::text, 'guard'))))
        when 'doom' then coalesce((g ->> 'called')::int, 0) between ga and gd or g ->> 'tgt' is null
          or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
          or coalesce((select c.health from public.world_characters c where c.owner_id::text = g ->> 'tgt'), 0) >= 100
        when 'half' then (select count(*) from jsonb_each_text(gacts) v where (gp -> 'need' -> 'acts') ? v.value) * 2
          >= (select count(*) from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null)
        when 'tgt_not' then g ->> 'tgt' is null or not exists (select 1 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null and pm.owner_id::text = g ->> 'tgt')
          or not (gp -> 'need' -> 'acts') ? coalesce(gacts ->> (g ->> 'tgt'), 'guard')
        else true end end;
    if gok then
      lines := lines || jsonb_build_array('「' || (gp ->> 'name') || '」 · ' || (gp ->> 'ok'));
      g := g || jsonb_build_object('done', coalesce((g ->> 'done')::int, 0) + 1, 'i', (g ->> 'i')::int + 1);
      if (g ->> 'i')::int >= jsonb_array_length(g -> 'list') then
        g := g || '{"clear": true}'::jsonb;
        lines := lines || jsonb_build_array('파수꾼의 수법을 모두 풀었다 — 이제 쓰러뜨릴 수 있다.');
      end if;
    else
      lines := lines || jsonb_build_array('「' || (gp ->> 'name') || '」 · ' || (gp ->> 'fail'));
      for pm2 in select pm.owner_id from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by pm.joined_at loop
        gdm := case when gp ? 'hit' then case gp -> 'hit' ->> 'who'
            when 'all' then (gp -> 'hit' ->> 'dmg')::int
            when 'tgt' then case when pm2.owner_id::text = g ->> 'tgt' then (gp -> 'hit' ->> 'dmg')::int else 0 end
            when 'idle' then case when not (gp -> 'need' -> 'acts') ? coalesce(gacts ->> pm2.owner_id::text, 'guard') then (gp -> 'hit' ->> 'dmg')::int else 0 end
            when 'bad' then case when (gp -> 'need' ->> 't' = 'none' and (gp -> 'need' -> 'acts') ? coalesce(gacts ->> pm2.owner_id::text, 'guard'))
              or (gp -> 'need' ->> 't' = 'all' and not (gp -> 'need' -> 'acts') ? coalesce(gacts ->> pm2.owner_id::text, 'guard')) then (gp -> 'hit' ->> 'dmg')::int else 0 end
            else 0 end * case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int and (gp -> 'hit' ->> 'dmg')::int < 999 then (ru -> 'roster' ->> 'deep_mul')::numeric else 1 end
          when gk2 in ('brace', 'name') then (gp ->> 'dmg')::int
          when gk2 = 'still' and gacts ->> pm2.owner_id::text in ('attack', 'skill') then (gp ->> 'dmg')::int
          when gk2 = 'wash' and pm2.owner_id::text = g ->> 'tgt' then (gp ->> 'dmg')::int else 0 end;
        if gdm > 0 and gp -> 'hit' ? 'curse' then perform public.world_well_floor(rid, 'curse', jsonb_build_object('uid', pm2.owner_id, 'k', gp -> 'hit' ->> 'curse', 'nofail', true)); end if;
        if gdm > 0 then
          if pm2.owner_id::text = p_ctx ->> 'who' then gself := gself + gdm;
          else perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', gdm)); end if;
        end if;
      end loop;
      if (gp -> 'hit' ->> 'heal')::int > 0 then
        update public.world_pfights pf set hp = least(pf.max_hp, pf.hp + round(max_hp * (gp -> 'hit' ->> 'heal')::numeric / 100)) where fight_id = p_fight;
        update public.world_active_encounters e set current_hp = x.hp from public.world_pfights x where x.fight_id = p_fight and e.owner_id in (select owner_id from public.world_pfight_members where fight_id = p_fight and out_reason is null);
      end if;
      if gk2 = 'name' then
        select pm.owner_id into tgt from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1;
        if tgt is not null then perform public.world_well_floor(rid, 'curse', jsonb_build_object('uid', tgt, 'k', case when (w ->> 'floor')::int >= 101 then 'toad' else 'frail' end, 'nofail', true)); end if;
      end if;
    end if;
    g := g || jsonb_build_object('judged', gd);
    if not coalesce((g ->> 'clear')::boolean, false) then
      g := (g - 'called' - 'washed' - 'said') || jsonb_build_object('at', gd + 1, 'due', gd + 1 + coalesce((ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) ->> 'span')::int, 1), 'acts', '{}'::jsonb,
        'tgt', case when g -> 'list' ->> (g ->> 'i')::int = 'wash' or coalesce((ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) ->> 'tgt')::boolean, false) then (select pm.owner_id::text from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1) end);
      if gd + 2 > (g ->> 'limit')::int then
        lines := lines || jsonb_build_array(case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then '물이 우물 목까지 차올랐다 — 수법을 다 풀지 못해 파수꾼의 물이 모두를 삼켰다.' else '물이 가슴까지 차올랐다 — 수법을 다 풀지 못해 거센 물살이 모두를 덮쳤다.' end);
        for pm2 in select pm.owner_id from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null loop
          if pm2.owner_id::text = p_ctx ->> 'who' then gself := gself + (case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then (ru ->> 'gm_wipe')::int else (ru ->> 'gm_wipe_lo')::int end); if (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then perform set_config('yh.well_wipe', '1', true); end if;
          else perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', (case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then (ru ->> 'gm_wipe')::int else (ru ->> 'gm_wipe_lo')::int end), 'sure', true)); end if;
        end loop;
      end if;
    end if;
    if exists (select 1 from public.world_bijang_runs x where x.run_id = rid and x.status <> 'end') then
      update public.world_bijang_runs set well = jsonb_set(well, '{gm}', g) where run_id = rid;
    end if;
    return jsonb_build_object('self', gself, 'lines', lines);
  end if;
  if 'tide' = any(mon) and ((select count(*) from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null) > 1 or f.round % 2 = 1) then
    select pm.owner_id into push from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by md5(rid::text || f.round || pm.owner_id::text) limit 1;
  end if;
  if p_stage = 'pre' then
    perform set_config('yh.well', '1', true);
    perform set_config('yh.well_sb', coalesce((select spiritual_power from public.world_characters where owner_id = p_uid), 0)::text, true);
    perform set_config('yh.well_hold', '', true); perform set_config('yh.well_wipe', '', true);
    perform set_config('yh.well_guard', coalesce(hs ->> 'guard', ''), true);
    a := p_ctx ->> 'act';
    if a = 'item' and 'seal' = any(mon) then raise exception '봉한 물 — 이 층에서는 물품을 쓸 수 없습니다.'; end if;
    if a = 'skill' and 'mute' = any(mon) then raise exception '잠긴 목 — 이 층에서는 기술을 쓸 수 없습니다.'; end if;
    if g is not null and not coalesce((g ->> 'clear')::boolean, false) and (g ->> 'due')::int < f.round and coalesce((g ->> 'judged')::int, 0) < (g ->> 'due')::int then
      jr := public.world_well_hook(p_fight, p_uid, 'judge', '{}'::jsonb);
      lines := lines || coalesce(jr -> 'lines', '[]'::jsonb);
      select r.well into w from public.world_bijang_runs r where r.run_id = rid;
      g := case when jsonb_typeof(w -> 'gm') = 'object' then w -> 'gm' end;
      if exists (select 1 from public.world_bijang_runs x where x.run_id = rid and x.status = 'end')
         or exists (select 1 from public.world_bijang_members b where b.run_id = rid and b.owner_id = p_uid and b.well ->> 'out' is not null) then
        return jsonb_build_object('act', 'guard', 'lines', lines);
      end if;
    end if;
    if g is not null and g ->> 'pas' is not null and coalesce((g ->> 'pr')::int, 0) < f.round then
      gp := ru -> 'pas' -> (g ->> 'pas');
      g := g || jsonb_build_object('pr', f.round);
      update public.world_bijang_runs set well = jsonb_set(well, '{gm,pr}', to_jsonb(f.round)) where run_id = rid;
      if g ->> 'pas' = 'regen' and f.hp < f.max_hp and f.round > 1 then
        update public.world_pfights pf set hp = least(pf.max_hp, pf.hp + round(max_hp * (gp ->> 'pct')::numeric / 100)) where fight_id = p_fight;
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', f.monster_name || '의'));
      elsif g ->> 'pas' = 'charge' and f.round = 1 then
        select pm.owner_id into tgt from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1;
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')));
        perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', tgt, 'dmg', (gp ->> 'dmg')::int));
      elsif g ->> 'pas' = 'last' and g -> 'last' is null and f.hp * 100 < f.max_hp * (gp ->> 'below')::int then
        select pm.owner_id, pm.name into pm2 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1;
        gwn := coalesce(gp -> 'moves' ->> (select x.kind from public.world_region_monsters x where x.monster_id = f.monster_id limit 1), gp ->> 'name');
        g := g || jsonb_build_object('last', jsonb_build_object('tgt', pm2.owner_id, 'r', f.round, 'mv', gwn));
        update public.world_bijang_runs set well = jsonb_set(well, '{gm,last}', g -> 'last') where run_id = rid;
        lines := lines || jsonb_build_array(replace(replace(replace(gp ->> 'tell', '{who}', public.world_josa(f.monster_name, '이', '가')), '{move}', gwn), '{tgt}', pm2.name));
      elsif g ->> 'pas' in ('skin', 'evade') and f.round % (gp ->> 'every')::int = 0 then
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')));
      elsif g ->> 'pas' = 'rage' and f.round = (gp ->> 'round')::int then
        update public.world_active_encounters e set atk = round(e.atk * (1 + (gp ->> 'atk')::numeric / 100)) where owner_id in (select owner_id from public.world_pfight_members where fight_id = p_fight);
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')));
      elsif g ->> 'pas' = 'frog' and not coalesce((g ->> 'ate')::boolean, false) then
        for pm2 in select b.owner_id, b.name from public.world_bijang_members b join public.world_pfight_members pm on pm.owner_id = b.owner_id and pm.fight_id = p_fight and pm.out_reason is null
           where b.run_id = rid and coalesce(b.well -> 'cur', '{}'::jsonb) ? 'toad' limit 1 loop
          lines := lines || jsonb_build_array(replace(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')), '{tgt}', pm2.name));
          update public.world_bijang_runs set well = jsonb_set(well, '{gm,ate}', 'true') where run_id = rid;
          perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', 999, 'sure', true));
        end loop;
      elsif g ->> 'pas' = 'doom' and f.hp * 100 < f.max_hp * (gp ->> 'below')::int and f.round % (gp ->> 'every')::int = 0 then
        lines := lines || jsonb_build_array(replace(gp ->> 'line', '{who}', public.world_josa(f.monster_name, '이', '가')));
        for pm2 in select pm.owner_id, c.health from public.world_pfight_members pm join public.world_characters c on c.owner_id = pm.owner_id where pm.fight_id = p_fight and pm.out_reason is null loop
          if pm2.health > 1 then perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', least((gp ->> 'pct')::int, pm2.health - 1))); end if;
        end loop;
      end if;
    end if;
    if g is not null and g -> 'last' ->> 'tgt' = p_uid::text and f.round > (g -> 'last' ->> 'r')::int and not coalesce((g -> 'last' ->> 'done')::boolean, false) then
      gp := ru -> 'pas' -> 'last';
      update public.world_bijang_runs set well = jsonb_set(well, '{gm,last,done}', 'true') where run_id = rid;
      g := jsonb_set(g, '{last,done}', 'true');
      lines := lines || jsonb_build_array(replace(replace(gp ->> 'hit', '{move}', g -> 'last' ->> 'mv'), '{tgt}', nm) || case when a = 'guard' then ' 받아 내 덜 다쳤다.' else '' end);
      perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', p_uid, 'dmg', round((gp ->> 'dmg')::numeric * case when a = 'guard' then (gp ->> 'guard')::numeric / 100 else 1 end
        * case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then (ru -> 'roster' ->> 'deep_mul')::numeric else 1 end)));
    end if;
    if g is not null and not coalesce((g ->> 'clear')::boolean, false) and f.round in ((g ->> 'at')::int, ((g ->> 'due')::int - case when ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) -> 'need' ->> 't' = 'seq' then 1 else 0 end), (g ->> 'due')::int) and coalesce((g ->> 'said')::int, 0) < f.round then
      gk2 := g -> 'list' ->> (g ->> 'i')::int; gp := ru -> 'gm' -> gk2;
      lines := lines || jsonb_build_array(case when gfog and f.round < ((g ->> 'due')::int - case when ru -> 'gm' -> (g -> 'list' ->> (g ->> 'i')::int) -> 'need' ->> 't' = 'seq' then 1 else 0 end) then ru ->> 'gm_fog'
        else '【' || (gp ->> 'name') || '】 ' || case when f.round >= (g ->> 'due')::int then gp ->> 'due' else gp ->> 'tell' end
          || case when gk2 = 'wash' then ' (' || coalesce((select pm.name from public.world_pfight_members pm where pm.fight_id = p_fight and pm.owner_id::text = g ->> 'tgt'), '?') || ')' else '' end end);
      g := g || jsonb_build_object('said', f.round);
      if gp -> 'need' ->> 't' = 'adds' and f.round = (g ->> 'at')::int and not w ? 'adds' then
        ad := jsonb_build_object('kind', gk2, 'r', f.round, 'age', 0, 'list', (select jsonb_agg(jsonb_build_object('name', ru -> 'adds' ->> 'boss_name',
            'h', greatest(1, round(f.max_hp * (ru -> 'adds' ->> 'hp_pct')::numeric / 100)), 'hp', greatest(1, round(f.max_hp * (ru -> 'adds' ->> 'hp_pct')::numeric / 100)), 'dmg', (ru -> 'adds' ->> 'dmg')::int))
          from generate_series(1, (select count(*)::int from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null) + (ru -> 'adds' ->> 'n_extra')::int)));
        w := w || jsonb_build_object('adds', ad);
        update public.world_bijang_runs set well = well || jsonb_build_object('adds', ad) where run_id = rid;
      end if;
    end if;
    if w ? 'adds' and (w -> 'adds' ->> 'r')::int < f.round then
      ad := w -> 'adds'; ai := coalesce((ad ->> 'age')::int, 0) + 1;
      if ad ->> 'kind' <> 'lure' and ai >= (ru -> 'adds' ->> 'limit')::int then
        lines := lines || jsonb_build_array(replace(replace(ru -> 'adds' ->> case when ad ->> 'kind' = 'adds_wipe' then 'wipe_line' else 'boom_line' end,
          '{name}', ru -> 'adds' ->> 'boss_name'), '{n}', jsonb_array_length(ad -> 'list')::text));
        for pm2 in select pm.owner_id from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null loop
          perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', case when ad ->> 'kind' = 'adds_wipe' then 999
            else round(jsonb_array_length(ad -> 'list') * (ru -> 'adds' ->> 'boom')::numeric * case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int then (ru -> 'roster' ->> 'deep_mul')::numeric else 1 end) end));
        end loop;
        w := w - 'adds';
        update public.world_bijang_runs set well = well - 'adds' where run_id = rid;
      else
        for gmv in select x from jsonb_array_elements(ad -> 'list') x loop
          select pm.owner_id, pm.name into pm2 from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null order by random() limit 1;
          exit when pm2.owner_id is null;
          lines := lines || jsonb_build_array(replace(replace(ru -> 'adds' ->> 'bite', '{n}', gmv ->> 'name'), '{tgt}', pm2.name));
          perform public.world_well_floor(rid, 'hurt', jsonb_build_object('uid', pm2.owner_id, 'dmg', round((gmv ->> 'dmg')::numeric
            * case when (w ->> 'floor')::int >= (ru -> 'roster' ->> 'deep')::int and ad ->> 'kind' <> 'lure' then (ru -> 'roster' ->> 'deep_mul')::numeric else 1 end)));
        end loop;
        ad := ad || jsonb_build_object('r', f.round, 'age', ai);
        w := w || jsonb_build_object('adds', ad);
        update public.world_bijang_runs set well = well || jsonb_build_object('adds', ad) where run_id = rid;
      end if;
    end if;
    if coalesce((arm ->> 'morph')::boolean, false) and a = 'item' then a := 'attack'; lines := lines || jsonb_build_array(nm || ' · 요괴 모습이라 물품을 쥘 수 없다 — 대신 덤벼들었다.'); end if;
    if cur ? 'toad' and f.round > (num ->> 'toad_rounds')::int then
      update public.world_bijang_members set well = well || jsonb_build_object('cur', (well -> 'cur') - 'toad') where run_id = rid and owner_id = p_uid;
      lines := lines || jsonb_build_array(nm || ' · 싸움 열기에 두꺼비 껍질이 벗겨져 제 몸으로 돌아왔다.'); cur := cur - 'toad';
    end if;
    perform set_config('yh.well_ctr', '', true);
    if (w -> 'callq' -> p_uid::text ->> 'r')::int = f.round and not cur ? 'toad' then
      spk := w -> 'callq' -> p_uid::text ->> 'k';
      a := spk; lines := lines || jsonb_build_array(nm || ' · ' || (ru -> 'sp' -> spk ->> 'line'));
      update public.world_bijang_runs set well = (well #- array['callq', p_uid::text]) || case when spk = 'call' and ('blur' = any(mon) or 'shadow' = any(mon)) then '{"called": true}'::jsonb else '{}'::jsonb end where run_id = rid;
      if spk = 'call' and ('blur' = any(mon) or 'shadow' = any(mon)) then w := w || '{"called": true}'::jsonb; end if;
      if spk = 'call' and g is not null and not coalesce((g ->> 'clear')::boolean, false) and f.round between (g ->> 'at')::int and (g ->> 'due')::int then g := g || jsonb_build_object('called', f.round); end if;
      if spk = 'counter' then perform set_config('yh.well_ctr', '1', true); end if;
    end if;
    if cur ? 'toad' and a in ('attack', 'skill', 'item') then a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 두꺼비 몸이라 개굴거릴 뿐 — 버티기만 했다.');
    elsif cur ? 'bound' and a = 'item' then a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 손이 묶여 물품을 쥘 수 없다 — 버티기만 했다.'); end if;
    if push = p_uid and not coalesce((arm ->> 'stake')::boolean, false) and a in ('attack', 'skill', 'item') then
      a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 밀물에 밀려 자리를 놓쳤다 — 버티기만 했다.');
    end if;
    if 'blur' = any(mon) and not coalesce((w ->> 'called')::boolean, false) and a <> 'guard'
       and random() * 100 < (num ->> 'blur')::numeric + (num ->> 'blur_step')::numeric * greatest(0, f.round - 1) then
      a := 'guard'; lines := lines || jsonb_build_array(nm || ' · 이름이 물에 번져 손이 헛돌았다.');
    end if;
    if 'echo' = any(mon) then
      if a not in ('call', 'back', 'hold', 'counter') and (a <> 'guard' or 'echo_fast' = any(tg_on)) and coalesce(w -> 'acts' -> f.round::text, '[]'::jsonb) ? a then
        lines := lines || jsonb_build_array(nm || ' · 같은 행동이 메아리에 겹쳐 흩어졌다.'); a := 'guard';
        update public.world_bijang_runs set well = jsonb_set(well, '{echoed}', to_jsonb(true)) where run_id = rid;
      else
        update public.world_bijang_runs set well = jsonb_set(well, '{acts}', jsonb_build_object(f.round::text, coalesce(well -> 'acts' -> f.round::text, '[]'::jsonb) || to_jsonb(p_ctx ->> 'act'))) where run_id = rid;
      end if;
    end if;
    if g is not null and not coalesce((g ->> 'clear')::boolean, false) then
      g := jsonb_set(g, array['acts', f.round::text], coalesce(g -> 'acts' -> f.round::text, '{}'::jsonb) || jsonb_build_object(p_uid::text, a));
      update public.world_bijang_runs set well = jsonb_set(well, '{gm}', g) where run_id = rid;
      perform set_config('yh.well_hold', '1', true);
    end if;
    return jsonb_build_object('act', case when a in ('call', 'back', 'hold') then 'guard' when a = 'counter' then 'attack' else a end, 'lines', lines);
  end if;
  if p_stage = 'post' then
    rr := p_ctx -> 'r';
    perform set_config('yh.well_guard', '', true);
    if current_setting('yh.well_hold', true) = '1' then
      perform set_config('yh.well_hold', '', true); gh := true;
      if coalesce((p_ctx ->> 'mb')::int, 0) > 1 and (select current_hp from public.world_active_encounters where owner_id = p_uid) = 1 then
        lines := lines || jsonb_build_array(f.monster_name || '이(가) 쓰러질 듯하다가 버텼다 — ' || (ru ->> 'gm_hold'));
      end if;
    end if;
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
      if not public.world_well_lie(rid, p_uid) then perform public.world_well_floor(rid, 'out', jsonb_build_object('uid', p_uid, 'why', 'down')); end if;
      perform set_config('yh.pf_hb', (hb + coalesce((select health from public.world_characters where owner_id = p_uid), 0))::text, true);
      return jsonb_build_object('r', rr, 'lines', lines);
    end if;
    if rr ->> 'ended' is not null or rr is null or jsonb_typeof(rr) = 'null' then return jsonb_build_object('r', rr, 'lines', lines); end if;
    dm := greatest(0, mb - mh);
    select coalesce(bool_or(c.job_key = any(array(select jsonb_array_elements_text(ru -> 'shield_jobs')))), false), coalesce(bool_or(c.job_key = any(array(select jsonb_array_elements_text(ru -> 'heal_jobs')))), false) into hasd, hash
      from public.world_pfight_members pm join public.world_characters c on c.owner_id = pm.owner_id where pm.fight_id = p_fight and pm.out_reason is null;
    if dm > 0 and 'shadow' = any(mon) and not coalesce((w ->> 'called')::boolean, false) and a in ('attack', 'skill') and random() * 100 < (case when 'shadow_blur' = any(tg_on) then (num ->> 'shadow_blur')::numeric else (num ->> 'shadow')::numeric end) then
      mh := mb; dm := 0; lines := lines || jsonb_build_array(nm || ' · 물그림자를 베었다 — 진짜는 멀쩡하다.');
    end if;
    if dm > 0 and g ->> 'pas' = 'evade' and f.round % (ru -> 'pas' -> 'evade' ->> 'every')::int = 0 then
      mh := mb; dm := 0; lines := lines || jsonb_build_array(nm || ' · 웅크린 몸에 칼끝이 미끄러졌다.');
    end if;
    if dm > 0 and g ->> 'pas' = 'skin' and f.round % (ru -> 'pas' -> 'skin' ->> 'every')::int = 0 then
      d := round(dm * (ru -> 'pas' -> 'skin' ->> 'cut')::numeric / 100); mh := least(f.max_hp, mh + d); dm := dm - d;
    end if;
    if a in ('attack', 'skill') and g ->> 'pas' = 'thorns' then xd := xd + (ru -> 'pas' -> 'thorns' ->> 'dmg')::int; end if;
    if dm > 0 and 'murk' = any(mon) and a in ('attack', 'skill') and random() * 100 < (num ->> 'murk')::numeric then
      mh := mb; dm := 0; lines := lines || jsonb_build_array(nm || ' · 흐린 눈에 공격이 빗나갔다.');
    end if;
    if dm > 0 and ('weakn' = any(mon) or cur ? 'frail' or coalesce((mw -> 'faint' ->> 'left')::int, 0) > 0 or 'swift' = any(mon) or coalesce((mw -> 'buf' ->> 'might')::int, 0) >= (w ->> 'floor')::int) then
      d := round(dm * ((case when 'weakn' = any(mon) then 0.25 else 0 end) + (case when cur ? 'frail' then 0.3 else 0 end) + (case when coalesce((mw -> 'faint' ->> 'left')::int, 0) > 0 then (ru -> 'faint' -> 'lv' -> ((mw -> 'faint' ->> 's')::int - 1) ->> 'dealt')::numeric / 100 else 0 end) - (case when 'swift' = any(mon) then 0.2 else 0 end)
        - (case when coalesce((mw -> 'buf' ->> 'might')::int, 0) >= (w ->> 'floor')::int then (ru -> 'tools' -> 'might' ->> 'pct')::numeric / 100 else 0 end))); mh := greatest(case when gh then 1 else 0 end, least(f.max_hp, mh + d)); dm := dm - d;
    end if;
    if dm > 0 and current_setting('yh.well_ctr', true) = '1' then
      perform set_config('yh.well_ctr', '', true);
      d := round(dm * (ru -> 'sp' -> 'counter' ->> 'cut')::numeric / 100); mh := least(f.max_hp, mh + d); dm := dm - d;
    end if;
    select r2.well into w from public.world_bijang_runs r2 where r2.run_id = rid;
    if greatest(dm, coalesce((rr ->> 'damage')::int, 0)) > 0 and a in ('attack', 'skill') and jsonb_array_length(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) > 0 then
      ad := w -> 'adds'; gmv := ad -> 'list' -> 0; mh := mb;
      gmv := gmv || jsonb_build_object('h', (gmv ->> 'h')::int - greatest(dm, coalesce((rr ->> 'damage')::int, 0))); dm := 0;
      if (gmv ->> 'h')::int <= 0 then
        ad := jsonb_set(ad, '{list}', (ad -> 'list') - 0);
        lines := lines || jsonb_build_array(nm || ' · ' || replace(replace(ru -> 'adds' ->> 'down', '{name}', gmv ->> 'name'), '{n}', jsonb_array_length(ad -> 'list')::text));
      else
        ad := jsonb_set(ad, '{list,0}', gmv);
        lines := lines || jsonb_build_array(nm || ' · ' || replace(ru -> 'adds' ->> 'block', '{name}', gmv ->> 'name'));
      end if;
      if jsonb_array_length(ad -> 'list') = 0 then
        lines := lines || jsonb_build_array(ru -> 'adds' ->> 'clear');
        update public.world_bijang_runs set well = well - 'adds' where run_id = rid;
      else
        update public.world_bijang_runs set well = well || jsonb_build_object('adds', ad) where run_id = rid;
      end if;
    end if;
    if dm > 0 and cur ? 'small' then
      d := round(dm * (num ->> 'small')::numeric / 100); mh := least(f.max_hp, mh + d); dm := dm - d;
      lines := lines || jsonb_build_array(nm || ' · 작아진 몸이라 힘이 반밖에 안 들었다.');
    end if;
    if dm > 0 then
      d := round(dm * aura * (ru -> 'aura' ->> 'dealt')::numeric / 100) + round(dm * coalesce((mw ->> 'blade')::int, 0) * (ru -> 'temper' ->> 'blade')::numeric / 100) + case when coalesce((arm ->> 'morph')::boolean, false) then round(dm * (num ->> 'morph')::numeric / 100) else 0 end
        + round(dm * coalesce((hs ->> 'dmg')::numeric, 0) / 100);
      if d <> 0 then mh := greatest(case when gh then 1 else 0 end, least(mb, mh - d)); end if;
    end if;
    if hp > hb and a = 'item' and 'dry' = any(mon) then hp := hb + (hp - hb) / 2; end if;
    if hp > hb and a = 'item' and cur ? 'grudge' then hp := hb; lines := lines || jsonb_build_array(nm || ' · 앙심이 들러붙어 물품이 듣지 않았다.'); end if;
    if hb > hp then
      d := hb - hp;
      if 'thin' = any(mon) then xd := xd + round(d * 0.3); end if;
      if coalesce((mw -> 'buf' ->> 'steel')::int, 0) >= (w ->> 'floor')::int then hp := hp + round(d * (ru -> 'tools' -> 'steel' ->> 'pct')::numeric / 100); end if;
      if cur ? 'frail' then xd := xd + round(d * 0.3); end if;
      if coalesce((mw -> 'faint' ->> 'left')::int, 0) > 0 then xd := xd + round(d * (ru -> 'faint' -> 'lv' -> ((mw -> 'faint' ->> 's')::int - 1) ->> 'taken')::numeric / 100); end if;
      if 'stagnant' = any(mon) and not coalesce((arm ->> 'breath')::boolean, false) and not job = any(array(select jsonb_array_elements_text(ru -> 'shield_jobs')))
         and (a <> 'guard' or (push = p_uid and 'stagnant_tide' = any(tg_on))) then
        xd := xd + round(d * (num ->> 'stagnant')::numeric / 100);
      end if;
      if coalesce((mw ->> 'trapped')::boolean, false) then xd := xd + round(d * (num ->> 'trap_taken')::numeric / 100); end if;
      if aura > 0 then hp := hp + round(d * aura * (ru -> 'aura' ->> 'taken')::numeric / 100); end if;
      if coalesce((mw ->> 'armor')::int, 0) > 0 then hp := hp + round(d * (mw ->> 'armor')::int * (ru -> 'temper' ->> 'armor')::numeric / 100); end if;
    elsif hp > hb and 'reverse' = any(mon) and hash then
      lines := lines || jsonb_build_array(nm || ' · 치유하는 손이 거꾸로 선 물을 바로 세워, 채운 체력이 그대로 들었다.');
    elsif hp > hb and 'reverse' = any(mon) then
      hp := hb - (hp - hb); lines := lines || jsonb_build_array(nm || ' · 거꾸로 선 물에 채운 체력이 도리어 깎였다.');
    end if;
    if 'drought' = any(mon) and sp > sb then sp := sb; lines := lines || jsonb_build_array(nm || ' · 메마른 바람에 영력이 차지 않는다.'); end if;
    if 'drought_fast' = any(tg_on) and coalesce((p_ctx ->> 'auto')::boolean, false) then sp := greatest(0, sp - (num ->> 'dry_cost')::int); end if;
    ps := coalesce((mw ->> 'ps')::int, 0); sf := coalesce((mw ->> 'sf')::int, 0);
    if 'poison' = any(mon) and not coalesce((mw ->> 'cured')::boolean, false) and a = 'skill' and job = any(array(select jsonb_array_elements_text(ru -> 'heal_jobs'))) then
      update public.world_bijang_members set well = well || '{"cured": true, "ps": 0}'::jsonb where run_id = rid and entered and well ->> 'out' is null;
      lines := lines || jsonb_build_array(nm || ' · 치유의 손길로 모두의 독기를 씻어 냈다.'); ps := 0; mw := mw || '{"cured": true}'::jsonb;
    end if;
    if 'poison' = any(mon) and not coalesce((mw ->> 'cured')::boolean, false) then
      if a = 'item' and not 'poison_reverse' = any(tg_on) then
        update public.world_bijang_members set well = well || '{"cured": true}'::jsonb where run_id = rid and owner_id = p_uid;
        lines := lines || jsonb_build_array(nm || ' · 물품으로 독기를 씻어 냈다.'); ps := 0;
      else
        ps := ps + 1;
        d := (num ->> 'poison')::int * ps * case when 'poison_suffocate' = any(tg_on) and f.round % (num ->> 'breath_every')::int = 0 then 2 else 1 end;
        if 'poison_reverse' = any(tg_on) and a = 'guard' then d := d / 2; end if;
        xd := xd + d;
      end if;
    end if;
    if 'suffocate' = any(mon) and f.round % (num ->> 'breath_every')::int = 0 and a not in ('guard', 'item') then
      xd := xd + public.world_well_room_dmg((num ->> 'breath_dmg')::int, coalesce((mw ->> 'armor')::int, 0)); lines := lines || jsonb_build_array(nm || ' · 숨이 막혀 숨을 고르지 못했다(체력 −' || public.world_well_room_dmg((num ->> 'breath_dmg')::int, coalesce((mw ->> 'armor')::int, 0)) || ').');
    end if;
    if 'shadow' = any(mon) and f.round % (num ->> 'shadow_every')::int = 0 then
      select pm.owner_id into tgt from public.world_pfight_members pm where pm.fight_id = p_fight and pm.out_reason is null
       order by not (hasd and (select c.job_key from public.world_characters c where c.owner_id = pm.owner_id) = any(array(select jsonb_array_elements_text(ru -> 'shield_jobs')))), (pm.owner_id = f.target_id and (select count(*) from public.world_pfight_members q where q.fight_id = p_fight and q.out_reason is null) > 1), md5(rid::text || f.round || pm.owner_id::text) limit 1;
      if tgt = p_uid then
        select e.atk into atk from public.world_active_encounters e where e.owner_id = p_uid;
        st := public.world_combat_stats(p_uid);
        sx := round(coalesce(atk, 0) * (0.9 + random() * 0.2) * 100.0 / (100 + coalesce((st ->> 'defense')::numeric, 0) * 3) * (1 + greatest(-60, coalesce((st ->> 'incoming_pct')::numeric, 0) - coalesce((hs ->> 'guard')::numeric, 0)) / 100.0)
          * case when a = 'guard' then 0.35 else 1 end);
        hp := hp - sx; lines := lines || jsonb_build_array(nm || ' · 물그림자가 덤벼들었다(체력 −' || sx || ').');
      end if;
    end if;
    if 'collapse' = any(mon) and f.round % (case when 'collapse_revive' = any(tg_on) and coalesce((w ->> 'revived')::int, 0) > 0 then (num ->> 'collapse_rv')::int else (num ->> 'collapse_every')::int end) = 0 and a <> 'guard' then
      xd := xd + public.world_well_room_dmg((num ->> 'collapse_dmg')::int, coalesce((mw ->> 'armor')::int, 0)); lines := lines || jsonb_build_array(nm || ' · 바닥이 쩍 갈라져 꺼졌다 — 버티지 못했다(체력 −' || public.world_well_room_dmg((num ->> 'collapse_dmg')::int, coalesce((mw ->> 'armor')::int, 0)) || ').');
    end if;
    if g is not null and not coalesce((g ->> 'clear')::boolean, false) and f.round = (g ->> 'due')::int and coalesce((g ->> 'judged')::int, 0) < f.round then
      select (o.v ->> 'id')::uuid into glast from jsonb_array_elements(f.turn_order) with ordinality o(v, i)
        join public.world_pfight_members pm on pm.fight_id = p_fight and pm.owner_id = (o.v ->> 'id')::uuid and pm.out_reason is null order by o.i desc limit 1;
      if glast = p_uid then
        jr := public.world_well_hook(p_fight, p_uid, 'judge', jsonb_build_object('who', p_uid));
        xd := xd + coalesce((jr ->> 'self')::int, 0); lines := lines || coalesce(jr -> 'lines', '[]'::jsonb);
        if exists (select 1 from public.world_bijang_runs x where x.run_id = rid and x.status = 'end') then
          return jsonb_build_object('r', rr || jsonb_build_object('ended', 'defeat'), 'lines', lines);
        end if;
      end if;
    end if;
    if ps <> coalesce((mw ->> 'ps')::int, 0) or sf <> coalesce((mw ->> 'sf')::int, 0) then
      update public.world_bijang_members set well = well || jsonb_build_object('ps', ps, 'sf', sf) where run_id = rid and owner_id = p_uid;
    end if;
    if coalesce((arm ->> 'spring')::int, 0) > 0 and cur ? 'grudge' then
      lines := lines || jsonb_build_array(nm || ' · 앙심이 샘물을 막았다.');
      update public.world_bijang_members set well = jsonb_set(well, '{arm,spring}', to_jsonb((arm ->> 'spring')::int - 1)) where run_id = rid and owner_id = p_uid;
    elsif coalesce((arm ->> 'spring')::int, 0) > 0 then
      d := round((num ->> 'spring')::numeric * case when 'dry' = any(mon) then 0.5 else 1 end);
      if 'reverse' = any(mon) and not hash then xd := xd + d; lines := lines || jsonb_build_array(nm || ' · 거꾸로 선 물에 샘물이 도리어 몸을 깎았다.');
      else hp := hp + d; lines := lines || jsonb_build_array(nm || ' · 우물 샘물이 스며 체력 +' || d || '.'); end if;
      update public.world_bijang_members set well = jsonb_set(well, '{arm,spring}', to_jsonb((arm ->> 'spring')::int - 1)) where run_id = rid and owner_id = p_uid;
    end if;
    if xd > 0 then lines := lines || jsonb_build_array(nm || ' · 우물의 수법에 체력 −' || least(xd, greatest(hp, 0))); hp := hp - xd; end if;
    hp := least(hp, 100);
    if hp <= 0 and coalesce((arm ->> 'feather')::boolean, false) and coalesce(current_setting('yh.well_wipe', true), '') <> '1' then
      hp := (num ->> 'feather')::int;
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', arm - 'feather') where run_id = rid and owner_id = p_uid;
      lines := lines || jsonb_build_array(nm || ' · 되살림 깃이 타올라 다시 일어섰다.');
    elsif hp <= 0 then
      if mh is distinct from (select current_hp from public.world_active_encounters where owner_id = p_uid) then
        update public.world_active_encounters set current_hp = mh where owner_id = p_uid;
      end if;
      if not public.world_well_lie(rid, p_uid) then perform public.world_well_floor(rid, 'out', jsonb_build_object('uid', p_uid, 'why', 'down')); end if;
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
