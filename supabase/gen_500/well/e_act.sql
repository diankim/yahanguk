
create or replace function public.world_well_rule_count(p_owner uuid, p_rule jsonb)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return coalesce((select case p_rule ->> 'well'
    when 'deep' then s.deep when 'laps' then s.laps when 'dash' then s.dash
    else case when s.marks ? (p_rule ->> 'well') then 1 else 0 end end
    from public.world_well_state s where s.owner_id = p_owner), 0);
end $f$;

create or replace function public.world_well_view(p_run uuid default null)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_well_rules(); r public.world_bijang_runs%rowtype; f public.world_pfights%rowtype;
  me public.world_bijang_members%rowtype; st public.world_well_state%rowtype; w jsonb; mon text[]; shown boolean; tools jsonb := ru -> 'tools'; mechs jsonb := ru -> 'mechs';
  c public.world_characters%rowtype; wk date := public.world_merit_week(); wkj jsonb; why text; nx jsonb; nshown boolean;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_run is null then
    select x.run_id into p_run from public.world_bijang_runs x join public.world_bijang_members y on y.run_id = x.run_id and y.owner_id = uid
     where x.kind = 'well' and x.status <> 'end' and (y.well ->> 'out' is null or y.well ->> 'out' = 'fallen')
     order by x.created_at desc limit 1;
  end if;
  if p_run is not null then
    select * into r from public.world_bijang_runs where run_id = p_run and kind = 'well';
    if not found then raise exception '없는 우물 길입니다.'; end if;
    if not exists (select 1 from public.world_bijang_members where run_id = p_run and owner_id = uid)
       and not exists (select 1 from public.world_party_members where party_id = r.party_id and owner_id = uid) then
      raise exception '함께 내려간 사람만 볼 수 있습니다.'; end if;
    if r.status = 'fight' and r.fight_id is not null then perform public.world_pfight_resolve(r.fight_id); end if;
    if r.status <> 'end' then
      select * into r from public.world_bijang_runs where run_id = p_run for update;
      perform public.world_well_act_in(p_run, uid, 'tick', '{}'::jsonb);
      select * into r from public.world_bijang_runs where run_id = p_run;
    end if;
  end if;
  select * into st from public.world_well_state where owner_id = uid;
  select array_agg(q.k order by md5(wk::text || q.k)) into mon from (select k from jsonb_object_keys(mechs) k where mechs -> k ->> 'kind' <> 'stairs' order by md5(wk::text || k) limit (ru ->> 'week_n')::int) q;
  wkj := (select coalesce(jsonb_agg(jsonb_build_object('k', x, 'name', mechs -> x ->> 'name')), '[]'::jsonb) from unnest(mon) x);
  select * into c from public.world_characters where owner_id = uid;
  why := case when c.level < (ru ->> 'lv')::int then 'Lv.' || (ru ->> 'lv') || '부터 들어갈 수 있습니다.'
    when not public.world_quest_done(uid, ru ->> 'quest') then '도해록 15장을 마친 뒤 들어갈 수 있습니다.'
    when not public.world_bijang_here(uid, ru ->> 'region') then (select region_name from public.world_map_regions where region_id = ru ->> 'region') || '에 있어야 들어갈 수 있습니다.' end;
  if r.run_id is null then
    return jsonb_build_object('lobby', true, 'now', now(), 'week', wkj, 'stance', public.world_well_floor(null, 'stance', jsonb_build_object('uid', uid)),
      'can_enter', why is null, 'why', why,
      'state', jsonb_build_object('stone', coalesce((st.lap ->> 'stone')::int, 0), 'hand', coalesce(st.lap -> 'hand', '[]'::jsonb), 'aura', coalesce((st.lap ->> 'aura')::int, 0),
        'saved', st.lap is not null and st.lap <> '{}'::jsonb, 'box', coalesce(st.box, '[]'::jsonb), 'laps', coalesce(st.laps, 0), 'deep', coalesce(st.deep, 0), 'best', coalesce(st.best, '{}'::jsonb),
        'dash', coalesce(st.dash, 0), 'relics', coalesce(st.relics, '[]'::jsonb), 'tokens', coalesce(st.tokens, 0), 'aura_next', coalesce(st.aura_next, 0),
        'top', coalesce((st.got ->> 'top')::int, 0), 'bought', coalesce(st.bought, '[]'::jsonb), 'blade', coalesce(st.blade, 0), 'armor', coalesce(st.armor, 0),
        'owned', (select coalesce(jsonb_agg(o.look_key), '[]'::jsonb) from public.world_wardrobe o where o.owner_id = uid and o.look_key like '%:well\_%')),
      'shop_here', public.world_bijang_here(uid, ru ->> 'region'),
      'party_run', (select jsonb_build_object('run_id', x.run_id, 'leader', (select character_name from public.world_characters where owner_id = x.leader_id), 'ends', x.well -> 'ends')
         from public.world_bijang_runs x join public.world_party_members pm on pm.party_id = x.party_id and pm.owner_id = uid
        where x.kind = 'well' and x.status <> 'end' and x.well ->> 'phase' = 'gather' order by x.created_at desc limit 1),
      'marks', (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'floor', k.floor, 'words', k.words, 'votes', k.votes, 'at', k.at) order by k.at desc), '[]'::jsonb)
         from (select * from public.world_well_marks where owner_id = uid order by at desc limit 10) k),
      'board', jsonb_build_object('week', (select coalesce(jsonb_object_agg(z.size, z.list), '{}'::jsonb) from (select q.size, jsonb_agg(jsonb_build_object('name', q.name, 'floor', q.floor, 'me', q.owner_id = uid) order by q.floor desc, q.at) list
           from (select rc.size, rc.floor, rc.at, rc.owner_id, ch.character_name name, row_number() over (partition by rc.size order by rc.floor desc, rc.at) rn
                   from public.world_well_records rc join public.world_characters ch on ch.owner_id = rc.owner_id where rc.week = wk and not exists (select 1 from public.world_staff sf where sf.owner_id = rc.owner_id)) q where q.rn <= 10 group by q.size) z),
        'all', (select coalesce(jsonb_object_agg(z.size, z.list), '{}'::jsonb) from (select q.size, jsonb_agg(jsonb_build_object('name', q.name, 'floor', q.floor, 'laps', q.laps, 'me', q.owner_id = uid) order by q.floor desc) list
           from (select b.key size, b.value::int floor, s.owner_id, s.laps, ch.character_name name, row_number() over (partition by b.key order by b.value::int desc) rn
                   from public.world_well_state s cross join lateral jsonb_each_text(s.best) b join public.world_characters ch on ch.owner_id = s.owner_id where not exists (select 1 from public.world_staff sf where sf.owner_id = s.owner_id)) q where q.rn <= 10 group by q.size) z)));
  end if;
  w := r.well;
  mon := public.world_well_on(w);
  select * into me from public.world_bijang_members where run_id = r.run_id and owner_id = uid;
  shown := (not ('fog' = any(mon)) or coalesce((w ->> 'shown')::boolean, false) or coalesce((w ->> 'reveal')::boolean, false)) and not coalesce(me.well -> 'cur', '{}'::jsonb) ? 'blind';
  nx := w -> 'next';
  nshown := (nx is null or not coalesce(nx -> 'mechs', '[]'::jsonb) ? 'fog') and not coalesce(me.well -> 'cur', '{}'::jsonb) ? 'blind';
  select * into f from public.world_pfights where fight_id = r.fight_id;
  return jsonb_build_object('run_id', r.run_id, 'status', r.status, 'result', r.result, 'phase', w ->> 'phase', 'floor', (w ->> 'floor')::int, 'start', (w ->> 'start')::int,
    'bottom', (ru ->> 'bottom')::int, 'boss', coalesce((w ->> 'boss')::boolean, false), 'rest', coalesce((w ->> 'rest')::boolean, false), 'hard', coalesce((w ->> 'hard')::boolean, false),
    'ends', w -> 'ends', 'leader_id', r.leader_id, 'now', now(), 'week', wkj, 'size', (w ->> 'size')::int,
    'stance', public.world_well_floor(r.run_id, 'stance'),
    'grow', coalesce((w ->> 'grow')::int, 0), 'grow_max', (ru -> 'grow' ->> 'max')::int, 'more', coalesce((w ->> 'more')::int, 0), 'curse_cap', (ru -> 'curse_cap' ->> 'n')::int,
    'cursed', (select count(distinct z) from public.world_bijang_members b, jsonb_object_keys(coalesce(b.well -> 'cur', '{}'::jsonb)) z where b.run_id = r.run_id and b.entered and b.well ->> 'out' is null),
    'mechs', (select coalesce(jsonb_agg(jsonb_build_object('k', case when shown or x = 'fog' then x end, 'name', case when shown or x = 'fog' then mechs -> x ->> 'name' else '???' end,
        'desc', case when shown or x = 'fog' then mechs -> x ->> 'desc' end,
        'off', coalesce(w -> 'off', '[]'::jsonb) ? x, 'week', coalesce(w -> 'week', '[]'::jsonb) ? x)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(w -> 'mechs', '[]'::jsonb)) x),
    'tangles', (select coalesce(jsonb_agg(jsonb_build_object('k', g ->> 'k', 'name', g ->> 'name', 'desc', g ->> 'desc')), '[]'::jsonb) from jsonb_array_elements(ru -> 'tangles') g
       where shown and g ->> 'a' = any(mon) and g ->> 'b' = any(mon)),
    'next', case when nx is not null then jsonb_build_object('floor', (nx ->> 'floor')::int, 'boss', coalesce((nx ->> 'boss')::boolean, false), 'rest', coalesce((nx ->> 'rest')::boolean, false),
       'mechs', (select coalesce(jsonb_agg(case when nshown or x = 'fog' then mechs -> x ->> 'name' else '???' end), '[]'::jsonb) from jsonb_array_elements_text(coalesce(nx -> 'mechs', '[]'::jsonb)) x),
       'alt', case when nx -> 'alt' is not null and jsonb_typeof(nx -> 'alt') = 'array' then (select jsonb_agg(case when nshown or x = 'fog' then mechs -> x ->> 'name' else '???' end) from jsonb_array_elements_text(nx -> 'alt') x) end,
       'slide', 'slide' = any(mon)) end,
    'num', public.world_well_num(ru, (w ->> 'floor')::int),
    'fx', (select coalesce(jsonb_agg(jsonb_build_object('k', x, 'name', ru -> 'floorfx' -> x ->> 'name', 'desc', ru -> 'floorfx' -> x ->> 'desc', 'good', (ru -> 'floorfx' -> x ->> 'good')::boolean,
        'off', coalesce(w -> 'off', '[]'::jsonb) ? x)), '[]'::jsonb) from jsonb_array_elements_text(coalesce(w -> 'fx', '[]'::jsonb)) x),
    'pick', case when w ->> 'phase' = 'pick' then (select jsonb_agg((g - 'danger' - 'sigd' - 'pre') || jsonb_build_object('cue', case when coalesce((g ->> 'pre')::boolean, false) then replace(ru -> 'pas' -> 'preb' ->> 'cue', '{who}', public.world_josa(g ->> 'name', '이', '가')) end,
        'kname', coalesce((select k.kind_name from public.world_monster_kinds k where k.kind_key = g ->> 'kind'), g ->> 'kind')) order by (g ->> 'i')::int) from jsonb_array_elements(w -> 'pick') g) end,
    'lure', coalesce((w ->> 'lure')::int, 0), 'traps_off', coalesce((w ->> 'traps_off')::boolean, false),
    'chest', case when jsonb_typeof(w -> 'chest') = 'object' then jsonb_build_object('tier', w -> 'chest' ->> 'tier', 'name', ru -> 'chest' -> 'names' ->> (w -> 'chest' ->> 'tier'),
        'open', coalesce((w -> 'chest' ->> 'open')::boolean, false)) end,
    'boxes', (select coalesce(jsonb_agg(jsonb_build_object('i', o - 1, 't', x ->> 't', 'name', ru -> 'chest' -> 'names' ->> (x ->> 't'), 'open', coalesce((x ->> 'open')::boolean, false),
        'known', case when coalesce((x ->> 'lit')::boolean, false) then (x ->> 'm')::boolean end, 'peeked', coalesce(x -> 'seen', '{}'::jsonb) ? uid::text, 'last', (w ->> 'lbox')::int = o - 1) order by o), '[]'::jsonb)
      from jsonb_array_elements(coalesce(w -> 'boxes', '[]'::jsonb)) with ordinality z(x, o)),
    'box_on', w ->> 'phase' in ('pick', 'chest') and not w ? 'mim' and r.status = 'room', 'peek_fog', 'fog' = any(mon),
    'stack', (ru ->> 'stack')::int,
    'trap', case when w -> 'trap' is not null then jsonb_build_object('ends', w -> 'trap' -> 'ends', 'n', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'trap_cells')::int, 'mine', w -> 'trap' -> 'picks' -> uid::text,
       'lit', case when coalesce((w -> 'trap' ->> 'lit')::boolean, false) or w ->> 'phase' <> 'trap' then w -> 'trap' -> 'cells' end,
       'hint', case when w ->> 'phase' = 'trap' then me.well -> 'hint' end, 'picked', (select count(*) from jsonb_object_keys(coalesce(w -> 'trap' -> 'picks', '{}'::jsonb)))) end,
    'lock', case when w -> 'lock' is not null then (w -> 'lock') || jsonb_build_object('need', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'keys')::int, 'max', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'key_tries')::int) end,
    'pz', case when w -> 'pz' is not null then ((w -> 'pz') - 'sec' - 'heard' - 'read' - 'felt' - 'helped')
       || jsonb_build_object('heard', (select h.value ->> 'gate' from jsonb_each(coalesce(w -> 'pz' -> 'heard', '{}'::jsonb)) h where split_part(h.key, '#', 1) = uid::text and (h.value ->> 'step')::int = (w -> 'pz' ->> 'step')::int and h.value ->> 'gate' is not null limit 1),
         'listened', (select count(*) from jsonb_object_keys(coalesce(w -> 'pz' -> 'heard', '{}'::jsonb)) q where split_part(q, '#', 1) = uid::text) >= coalesce((w -> 'pz' ->> 'tries')::int, 1),
         'read_me', (select count(*) from jsonb_object_keys(coalesce(w -> 'pz' -> 'read', '{}'::jsonb)) q where split_part(q, '#', 1) = uid::text) >= coalesce((w -> 'pz' ->> 'tries')::int, 1),
         'felt_me', coalesce((w -> 'pz' -> 'felt' ->> uid::text)::int, 0), 'helped_me', coalesce(w -> 'pz' -> 'helped', '{}'::jsonb) ? uid::text,
         'order', case when coalesce((w -> 'pz' ->> 'lit')::boolean, false) then w -> 'pz' -> 'sec' -> 'order' end,
         'true', case when coalesce((w -> 'pz' ->> 'lit')::boolean, false) then w -> 'pz' -> 'sec' -> 'true' end,
         'ans', case when coalesce((w -> 'pz' ->> 'lit')::boolean, false) then w -> 'pz' -> 'sec' -> 'seq' end,
         'gates', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'gates')::int, 'rise_max', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'rise_max')::int, 'feels', (public.world_well_num(ru, (w ->> 'floor')::int) ->> 'feels')::int * coalesce((w -> 'pz' ->> 'tries')::int, 1)) end,
    'mimic', case when w -> 'mimic' is not null then jsonb_build_object('known', case when coalesce((w -> 'mimic' ->> 'lit')::boolean, false) then (w -> 'mimic' ->> 'is')::boolean end,
       'peeked', (select count(*) from jsonb_object_keys(coalesce(w -> 'mimic' -> 'seen', '{}'::jsonb)) q where split_part(q, '#', 1) = uid::text) >= coalesce((w -> 'mimic' ->> 'tries')::int, 1), 'peek_ok', not ('fog' = any(mon) and 'mimic' = any(mon))) end,
    'fight', case when f.fight_id is not null then jsonb_build_object('id', f.fight_id, 'status', f.status, 'monster', f.monster_name, 'rank', f.rank, 'kname', ru -> 'gk' -> (w -> 'gm' ->> 'kind') ->> 'name', 'hp', f.hp, 'max_hp', f.max_hp,
       'mine', exists (select 1 from public.world_pfight_members pm where pm.fight_id = f.fight_id and pm.owner_id = uid and pm.out_reason is null)) end,
    'me', jsonb_build_object('id', uid, 'member', me.owner_id is not null, 'entered', coalesce(me.entered, false), 'out', me.well ->> 'out',
       'hand', (select coalesce(jsonb_agg(jsonb_build_object('k', h, 'name', tools -> h ->> 'name', 'use', tools -> h ->> 'use', 'desc', tools -> h ->> 'desc', 'used', coalesce(me.well -> 'used', '[]'::jsonb) ? h)), '[]'::jsonb)
         from jsonb_array_elements_text(coalesce(me.well -> 'hand', '[]'::jsonb)) h),
       'offer', (select jsonb_agg(jsonb_build_object('k', h, 'name', tools -> h ->> 'name', 'use', tools -> h ->> 'use', 'desc', tools -> h ->> 'desc')) from jsonb_array_elements_text(case when jsonb_typeof(me.well -> 'offer') = 'array' then me.well -> 'offer' else '[]'::jsonb end) h),
       'aura', coalesce((me.well ->> 'aura')::int, 0), 'arm', coalesce(me.well -> 'arm', '{}'::jsonb), 'buf', coalesce(me.well -> 'buf', '{}'::jsonb), 'blade', coalesce((me.well ->> 'blade')::int, 0), 'armor', coalesce((me.well ->> 'armor')::int, 0), 'untied', coalesce((me.well ->> 'untied')::boolean, false),
       'cur', (select coalesce(jsonb_agg(jsonb_build_object('k', cz.key, 'left', cz.value::int)), '[]'::jsonb) from jsonb_each_text(coalesce(me.well -> 'cur', '{}'::jsonb)) cz), 'tk', coalesce((me.well ->> 'tk')::int, 0), 'paid', (me.well ->> 'paid')::int,
       'down_floor', (me.well ->> 'down_floor')::int, 'marked', coalesce((me.well ->> 'marked')::boolean, false), 'swapped', coalesce((me.well ->> 'swapped')::boolean, false),
       'box', coalesce(st.box, '[]'::jsonb), 'can_burn', coalesce((me.well ->> 'aura')::int, 0) >= (ru -> 'aura' ->> 'burn')::int and not coalesce((w ->> 'boss')::boolean, false)
         and coalesce((w ->> 'burn_seg')::int, -1) <> coalesce((w ->> 'floor')::int, 0) / 10 and w ->> 'phase' not in ('end', 'gather', 'rest')),
    'members', (select coalesce(jsonb_agg(jsonb_build_object('id', m.owner_id, 'name', m.name, 'job', ch.job_key, 'hp', ch.health, 'sp', ch.spiritual_power, 'leader', m.owner_id = r.leader_id,
        'entered', m.entered, 'out', m.well ->> 'out', 'aura', coalesce((m.well ->> 'aura')::int, 0),
        'cur', (select coalesce(jsonb_agg(jsonb_build_object('k', cz.key, 'left', cz.value::int)), '[]'::jsonb) from jsonb_each_text(coalesce(m.well -> 'cur', '{}'::jsonb)) cz), 'tools', jsonb_array_length(coalesce(m.well -> 'hand', '[]'::jsonb)),
        'buf', coalesce(m.well -> 'buf', '{}'::jsonb), 'arm', coalesce(m.well -> 'arm', '{}'::jsonb), 'blade', coalesce((m.well ->> 'blade')::int, 0), 'armor', coalesce((m.well ->> 'armor')::int, 0), 'faint', m.well -> 'faint',
        'picked', jsonb_typeof(m.well -> 'offer') is distinct from 'array', 'here', public.world_bijang_here(m.owner_id, r.region_id)) order by m.joined_at), '[]'::jsonb)
      from public.world_bijang_members m join public.world_characters ch on ch.owner_id = m.owner_id where m.run_id = r.run_id),
    'marks', case when w ->> 'phase' not in ('end', 'gather') then (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'name', k.name, 'words', k.words, 'votes', k.votes,
        'voted', uid = any(k.voters), 'mine', k.owner_id = uid) order by k.at desc), '[]'::jsonb)
      from (select * from public.world_well_marks where floor = (w ->> 'floor')::int order by at desc limit 3) k) end,
    'log', r.log, 'state', jsonb_build_object('tokens', coalesce(st.tokens, 0), 'stone', coalesce((st.lap ->> 'stone')::int, 0)));
end $f$;
