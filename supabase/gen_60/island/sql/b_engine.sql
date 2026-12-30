create table if not exists public.world_isle_marks (
  owner_id uuid primary key references public.world_characters(owner_id) on delete cascade,
  xp int not null default 0,
  job text,
  job_xp jsonb not null default '{}'::jsonb,
  habit text,
  boss_day date,
  cnt jsonb not null default '{}'::jsonb,
  hunt jsonb,
  hunt_day date,
  hunt_n int not null default 0,
  updated_at timestamptz not null default now()
);
alter table public.world_isle_marks enable row level security;
revoke all on public.world_isle_marks from public, anon, authenticated;

create table if not exists public.world_isle_state (
  key text primary key,
  rest_until timestamptz,
  run jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.world_isle_state enable row level security;
revoke all on public.world_isle_state from public, anon, authenticated;
do $g$
declare x text;
begin
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant select, insert, update, delete on public.world_isle_marks, public.world_isle_state to %I', x);
  end loop;
end $g$;

create or replace function public.world_isle_lvl(p_uid uuid, p_sync boolean default true)
 returns int language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_isle_rules(); s jsonb := r -> 'skill'; st int; cap int := 0; z record; lv int := 1; acc int := 0; x int; sy int;
begin
  select stage into st from public.world_projects where project_key = r ->> 'project';
  for z in select value from jsonb_each(r -> 'zones') loop
    if coalesce(st, 0) >= (z.value ->> 'stage')::int then cap := greatest(cap, (z.value ->> 'cap')::int); end if;
  end loop;
  select xp into x from public.world_isle_marks where owner_id = p_uid;
  loop
    exit when lv >= (s ->> 'max')::int;
    acc := acc + (s ->> 'step_base')::int + (s ->> 'step_k')::int * lv;
    exit when coalesce(x, 0) < acc;
    lv := lv + 1;
  end loop;
  lv := least(lv, cap);
  if p_sync then
    select (r -> 'zones' -> (r -> 'fights' -> w.boss_key ->> 'zone') ->> 'sync')::int into sy from public.world_raid_members m join public.world_raids w on w.raid_id = m.raid_id
     where m.owner_id = p_uid and w.boss_key like 'isle\_%' and w.status in ('signup', 'fight') and m.left_at is null limit 1;
    if sy is not null then lv := least(lv, sy); end if;
  end if;
  return lv;
end $f$;

create or replace function public.world_isle_fx(p_key text)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := public.fn_owner_auth_uid(); r jsonb; z int; mk public.world_isle_marks%rowtype; lv int; gr int; v numeric := 0; j text; hb text; s jsonb;
begin
  if p_key not in ('combat_damage_pct', 'incoming_damage_pct') and p_key not like 'isle\_%' then return 0; end if;
  z := public.world_isle_zone((select c.location from public.world_characters c where c.owner_id = uid));
  if z is null then return 0; end if;
  r := public.world_isle_rules(); s := r -> 'skill';
  select * into mk from public.world_isle_marks where owner_id = uid;
  if p_key in ('combat_damage_pct', 'incoming_damage_pct') then
    lv := public.world_isle_lvl(uid);
    gr := (r -> 'zones' -> z::text ->> 'grade')::int;
    v := lv * (s -> 'power' ->> p_key)::numeric;
    if lv < gr then
      v := v + case when p_key = 'incoming_damage_pct' then least((s -> 'gap' ->> 'cap_in')::numeric, (gr - lv) * (s -> 'gap' ->> 'incoming_damage_pct')::numeric)
                    else greatest(-(s -> 'gap' ->> 'cap_out')::numeric, (gr - lv) * (s -> 'gap' ->> 'combat_damage_pct')::numeric) end;
    end if;
    return v;
  end if;
  for j, hb in select mk.job, 'full' union all select mk.habit, 'half' loop
    continue when j is null or (hb = 'half' and j = mk.job);
    v := v + least((r ->> 'job_max')::int, greatest(0, coalesce((mk.job_xp ->> j)::int, 0) / (r ->> 'job_step')::int))
             * coalesce((r -> 'jobs' -> j -> 'each' ->> p_key)::numeric, 0) * case when hb = 'half' then (r ->> 'habit')::numeric else 1 end;
  end loop;
  return v;
end $f$;

create or replace function public.world_isle_open(p_fight text, p_region text, p_secs int)
 returns uuid language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_isle_rules(); fr jsonb := r -> 'fights' -> p_fight; id uuid; reg text; fin boolean := p_fight = (r -> 'final' ->> 'key');
begin
  if fr is null then return null; end if;
  if (select count(*) from public.world_raids where boss_key like 'isle\_%' and boss_key <> (r -> 'final' ->> 'key') and status in ('signup', 'fight')) >= (r -> 'chain' ->> 'max_open')::int and not fin then return null; end if;
  insert into public.world_raids(kind, boss_key, boss_name, region_id, status, signup_until, spawn_at)
  values ('world', p_fight, fr ->> 'name', p_region, 'signup', now() + make_interval(secs => p_secs), now()) returning raid_id into id;
  select region_name into reg from public.world_map_regions where region_id = p_region;
  perform public.world_raid_say(id, 'phase', '「' || (fr ->> 'name') || '」이(가) ' || reg || '에 나타났습니다. ' || ceil(p_secs / 60.0) || '분 동안 모인 뒤 싸움이 시작됩니다.');
  insert into public.world_notifications(user_id, kind, title, content, payload)
  select distinct c.owner_id, case when fin then 'isle_boss' else 'isle_fight' end, case when fin then '쌍둥이섬 · 짝울림' else '쌍둥이섬 · 소동' end,
         reg || '에 「' || (fr ->> 'name') || '」이(가) 나타났습니다 · 모임 ' || ceil(p_secs / 60.0) || '분', jsonb_build_object('raid_id', id, 'region', reg)
    from public.world_characters c
   where (r -> 'by_name') ? c.location
      or exists (select 1 from public.world_isle_marks k where k.owner_id = c.owner_id
                  and k.updated_at > now() - case when fin then make_interval(days => (r -> 'final' ->> 'notice_days')::int) else make_interval(mins => (r -> 'chain' ->> 'notice_recent_min')::int) end);
  if fin then perform public.world_raid_chat_k(p_fight, '짝바위가 울었습니다! 짝봉우리에 「' || (fr ->> 'name') || '」이(가) 일어섭니다. ' || ceil(p_secs / 60.0) || '분 뒤 달래기가 시작됩니다.'); end if;
  return id;
end $f$;

create or replace function public.world_isle_on_event(p_uid uuid, p_k text, p_p jsonb, p_won boolean, p_loc text)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_isle_rules(); g jsonb := r -> 'skill' -> 'gain'; z int := (r -> 'by_name' ->> p_loc)::int; add int := 0; mk public.world_isle_marks%rowtype;
  hu jsonb := r -> 'hunt'; h jsonb; node uuid; nd uuid; guard boolean; seen numeric; slot int; ph text; we text; gid text; gnm text; gl int; hp int; jl int;
  hd jsonb; kd text; st public.world_isle_state%rowtype; pf text; caught boolean := false; esc boolean := false; t date := (now() at time zone 'Asia/Seoul')::date;
begin
  if z is null then return; end if;
  if p_k = 'move' and not exists (select 1 from public.world_isle_marks x where x.owner_id = p_uid and x.hunt ->> 's' = 'hide') then return; end if;
  ph := coalesce(p_p ->> 'env_phase', public.world_time_phase(now()));
  we := coalesce(p_p ->> 'env_weather', public.world_weather_key(r ->> 'terr', now()));
  gid := hu -> 'guards' -> z::text ->> 0; gnm := hu -> 'guards' -> z::text ->> 1;
  add := case p_k when 'combat' then case when p_won then coalesce((g -> 'combat' ->> coalesce(p_p ->> 'rank', 'normal'))::int, 0) else 0 end
                  when 'gather' then (g ->> 'gather')::int when 'explore' then (g ->> 'explore')::int when 'fish' then (g ->> 'fish')::int else 0 end;
  insert into public.world_isle_marks(owner_id) values (p_uid) on conflict (owner_id) do nothing;
  select * into mk from public.world_isle_marks where owner_id = p_uid for update;
  jl := case when mk.job = 'guide' then least((r ->> 'job_max')::int, coalesce((mk.job_xp ->> 'guide')::int, 0) / (r ->> 'job_step')::int) else 0 end;
  h := mk.hunt;
  if h is not null and (h ->> 'until')::timestamptz <= now() then
    if h ->> 's' = 'guard' then insert into public.world_notifications(user_id, kind, title, content) values (p_uid, 'isle_hunt', '쌍둥이섬 · 꼬마 도깨비', hu -> 'lines' ->> 'bored'); end if;
    h := null;
  end if;
  if h is not null and coalesce((h ->> 'fight')::boolean, false) then
    if p_k = 'combat' and p_p ->> 'monster_id' = h ->> 'gid' then
      if p_won then
        h := h || jsonb_build_object('fight', false, 'seen', true, 'grade', case h ->> 'grade' when 'gold' then 'silver' else 'wood' end);
        insert into public.world_notifications(user_id, kind, title, content) values (p_uid, 'isle_hunt', '쌍둥이섬 · 숨바꼭질', gnm || '을(를) 물리쳤습니다. 상자가 한 등급 낮아진 채 그 자리에 남았습니다.');
      else
        esc := true;
      end if;
    elsif not exists (select 1 from public.world_active_encounters a where a.owner_id = p_uid and a.monster_id = h ->> 'gid' and not a.defeated and not coalesce(a.fled, false)) then
      esc := true;
    end if;
    if esc then
      h := h || jsonb_build_object('fight', false, 'seen', true, 'flee', (h ->> 'flee')::int + 1,
             'node', (select n.node_id from public.world_exploration_nodes n where n.region_id = h ->> 'region' and n.node_id::text <> h ->> 'node'
                       and n.hierarchy_level = any (array(select jsonb_array_elements_text(hu -> 'deep_levels')::int)) order by random() limit 1));
      if (h ->> 'flee')::int > (hu ->> 'flee_max')::int then
        h := null;
        insert into public.world_notifications(user_id, kind, title, content) values (p_uid, 'isle_hunt', '쌍둥이섬 · 숨바꼭질', '보물 상자가 아주 달아났습니다.');
      else
        insert into public.world_notifications(user_id, kind, title, content) values (p_uid, 'isle_hunt', '쌍둥이섬 · 숨바꼭질', '상자 지기를 놓쳐 보물 상자가 다른 곳으로 달아났습니다.');
      end if;
    end if;
  end if;
  if p_k = 'combat' and p_won and h is not null and h ->> 's' = 'guard' and h ->> 'region' = p_p ->> 'region_id' then
    h := jsonb_set(h, '{n}', to_jsonb((h ->> 'n')::int + 1));
    if (h ->> 'n')::int >= (hu ->> 'guard_n')::int then
      slot := floor(random() * 100);
      h := jsonb_build_object('s', 'hide', 'region', h ->> 'region', 'gid', gid,
             'node', (select n.node_id from public.world_exploration_nodes n where n.region_id = h ->> 'region'
                       and n.hierarchy_level = any (array(select jsonb_array_elements_text(hu -> 'deep_levels')::int)) order by random() limit 1),
             'grade', case when slot < (hu -> 'grade' ->> 'gold')::int * case when z >= 3 then (hu ->> 'deep_mul')::numeric else 1 end then 'gold'
                  when slot < ((hu -> 'grade' ->> 'gold')::int + (hu -> 'grade' ->> 'silver')::int) * case when z >= 3 then (hu ->> 'deep_mul')::numeric else 1 end then 'silver' else 'wood' end,
             'flee', 0, 'seen', false, 'fight', false, 'until', now() + make_interval(mins => (hu ->> 'hunt_min')::int), 'zone', z);
      insert into public.world_notifications(user_id, kind, title, content) values (p_uid, 'isle_hunt', '쌍둥이섬 · 숨바꼭질', '꼬마 도깨비가 보물을 숨겼습니다. 웃음소리를 따라가 보세요.');
    end if;
  elsif p_k in ('explore', 'move') and h is not null and h ->> 's' = 'hide' and not coalesce((h ->> 'fight')::boolean, false) and h ->> 'region' = p_p ->> 'region_id' then
    nd := (p_p ->> 'node_id')::uuid; node := (h ->> 'node')::uuid;
    guard := nd = node or exists (select 1 from public.world_exploration_nodes n where n.node_id = nd and (n.parent_node_id = node or n.node_id = (select parent_node_id from public.world_exploration_nodes where node_id = node)));
    if guard then
      seen := case when (abs(hashtext(node::text || floor(extract(epoch from now()) / (hu ->> 'patrol_s')::int)::text)) % 3) = 0 then (hu ->> 'seen_p')::numeric else (hu ->> 'unseen_p')::numeric end;
      seen := seen * (1 - coalesce((p_p ->> 'quiet_mode')::numeric, 0) / 100.0)
            * case we when 'fog' then (hu -> 'mul' ->> 'fog')::numeric when 'rain' then (hu -> 'mul' ->> 'rain')::numeric else 1 end
            * case when ph = 'dusk' then (hu -> 'mul' ->> 'dusk')::numeric else 1 end
            * (1 - (hu -> 'mul' ->> 'guide_step')::numeric * jl);
      if random() < seen then
        if random() * 100 < public.world_sneak_pct(p_uid, (r ->> 'lv')::int, 'elite') then
          insert into public.world_notifications(user_id, kind, title, content) values (p_uid, 'isle_hunt', '쌍둥이섬 · 숨바꼭질', gnm || '의 눈빛이 스쳤지만 숨을 죽여 넘겼습니다.');
          if nd = node then h := h || '{"s": "found"}'::jsonb; end if;
        elsif not exists (select 1 from public.world_active_encounters a where a.owner_id = p_uid and not a.defeated and not coalesce(a.fled, false)) then
          select max_level into gl from public.world_region_monsters where monster_id = gid;
          hp := round((70 + gl * 14) * (hu -> 'guard_mul' ->> 'hp')::numeric);
          insert into public.world_active_encounters(owner_id, region_id, monster_id, current_hp, max_hp, defeated, fled, started_at, updated_at,
            turn_count, analysis_turns, guard_until_turn, node_id, mlevel, atk, def, rank, intent, fx, pfx, log, last_action_at, result)
          values (p_uid, h ->> 'region', gid, hp, hp, false, false, now(), now(), 0, 0, 0, nd, gl, round((8 + gl * 1.1) * (hu -> 'guard_mul' ->> 'atk')::numeric), round(gl * 0.6), 'elite',
            public.world_battle_intent_k((select kind from public.world_region_monsters where monster_id = gid), gl, 'ambush', 1, 'elite'), '{}', '{"isle_warden": true}'::jsonb,
            jsonb_build_array(gnm || '이(가) 보물 둘레에서 날아들었다!'), now() - interval '1 second', null)
          on conflict (owner_id) do update set region_id = excluded.region_id, monster_id = excluded.monster_id, current_hp = excluded.current_hp, max_hp = excluded.max_hp, defeated = false,
            fled = false, started_at = now(), updated_at = now(), turn_count = 0, analysis_turns = 0, guard_until_turn = 0, node_id = excluded.node_id, mlevel = excluded.mlevel,
            atk = excluded.atk, def = excluded.def, rank = excluded.rank, intent = excluded.intent, fx = '{}', pfx = excluded.pfx, log = excluded.log, last_action_at = excluded.last_action_at, result = null;
          h := h || jsonb_build_object('fight', true, 'seen', true);
          caught := true;
          insert into public.world_notifications(user_id, kind, title, content) values (p_uid, 'isle_hunt', '쌍둥이섬 · 숨바꼭질', gnm || '에게 들켰습니다! 물리치면 상자는 한 등급 낮아진 채 남고, 놓치면 달아납니다.');
        else
          h := h || jsonb_build_object('fight', true, 'seen', true);
        end if;
      elsif nd = node and p_k = 'explore' then
        h := h || '{"s": "found"}'::jsonb;
      end if;
    end if;
  end if;
  if h is null and mk.hunt is null and p_k = 'explore' and coalesce(mk.hunt_day, t) = t and coalesce(mk.hunt_n, 0) < (hu ->> 'day_n')::int
     and random() < (hu ->> 'appear_p')::numeric * (1 + 0.2 * jl) then
    h := jsonb_build_object('s', 'guard', 'region', p_p ->> 'region_id', 'n', 0, 'until', now() + make_interval(secs => (hu ->> 'guard_s')::int));
    insert into public.world_notifications(user_id, kind, title, content) values (p_uid, 'isle_hunt', '쌍둥이섬 · 꼬마 도깨비', hu -> 'lines' ->> 'appear');
    mk.hunt_n := case when mk.hunt_day = t then mk.hunt_n + 1 else 1 end; mk.hunt_day := t;
  end if;
  if h is null and p_k = 'explore' and random() < (r -> 'sparkle' ->> 'p')::numeric * (1 + 0.2 * jl) then
    slot := floor(random() * 100);
    h := jsonb_build_object('s', 'found', 'spark', true, 'region', p_p ->> 'region_id', 'node', p_p ->> 'node_id', 'until', now() + interval '10 minutes',
           'grade', case when slot < (r -> 'sparkle' -> 'grade' ->> 'gold')::int then 'gold' when slot < (r -> 'sparkle' -> 'grade' ->> 'gold')::int + (r -> 'sparkle' -> 'grade' ->> 'silver')::int then 'silver' else 'wood' end, 'zone', z);
  end if;
  update public.world_isle_marks set xp = xp + add,
    job_xp = case when job is not null and add > 0 then job_xp || jsonb_build_object(job, coalesce((job_xp ->> job)::int, 0) + add / 2) else job_xp end,
    hunt = h, hunt_day = mk.hunt_day, hunt_n = coalesce(mk.hunt_n, 0), updated_at = now()
   where owner_id = p_uid;
  if p_k <> 'combat' or not p_won or caught or p_p ->> 'monster_id' = gid then return; end if;
  if coalesce(current_setting('yh.pf_resolve', true), '') = '1' then
    select 'pf:' || m.fight_id into pf from public.world_pfight_members m where m.owner_id = p_uid order by m.joined_at desc limit 1;
    if pf is not null then
      delete from public.world_isle_state where key like 'pf:%' and rest_until < now();
      insert into public.world_isle_state(key, rest_until) values (pf, now() + interval '1 hour') on conflict (key) do nothing;
      if not found then return; end if;
    end if;
  end if;
  select kind into kd from public.world_region_monsters where monster_id = p_p ->> 'monster_id';
  for hd in select value from jsonb_array_elements(r -> 'heads') loop
    continue when (hd ->> 'zone')::int <> z or hd ->> 'kind' <> kd;
    continue when hd -> 'when' ? 'phase' and not (hd -> 'when' -> 'phase') ? coalesce(ph, '');
    continue when hd -> 'when' ? 'weather' and not (hd -> 'when' -> 'weather') ? coalesce(we, '');
    select * into st from public.world_isle_state where key = hd ->> 'key';
    continue when st.rest_until is not null and st.rest_until > now();
    continue when random() >= (r -> 'chain' ->> 'roll_p')::numeric;
    if public.world_isle_open(hd ->> 'fight', p_p ->> 'region_id', (r -> 'chain' ->> 'gather_s')::int) is not null then
      insert into public.world_isle_state(key, rest_until, run) values (hd ->> 'key', now() + interval '6 hours', jsonb_build_object('fight', hd ->> 'fight'))
      on conflict (key) do update set rest_until = excluded.rest_until, run = excluded.run, updated_at = now();
    end if;
    exit;
  end loop;
end $f$;

create or replace function public.world_isle_after(p_raid uuid, p_won boolean)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_isle_rules(); rd public.world_raids%rowtype; fr jsonb; fin boolean; m record; tot numeric; sh numeric; add int; nx text; head jsonb; pts numeric := 0; ok numeric := 0;
  pk text := r ->> 'project'; ln int; t date := (now() at time zone 'Asia/Seoul')::date; first boolean; prj public.world_projects%rowtype; gg jsonb := r -> 'skill' -> 'gain'; ck text; n_in int;
begin
  select * into rd from public.world_raids where raid_id = p_raid;
  fr := r -> 'fights' -> rd.boss_key; fin := rd.boss_key = (r -> 'final' ->> 'key'); ln := coalesce((fr ->> 'link')::int, 1);
  select greatest(1, sum(contrib)), count(*) filter (where acts > 0) into tot, n_in from public.world_raid_members where raid_id = p_raid;
  ck := case when fin then 'final' when coalesce((fr ->> 'last')::boolean, false) then 'last' else 'link' end;
  if p_won then
    for m in select x.owner_id, x.contrib, x.acts from public.world_raid_members x where x.raid_id = p_raid and x.acts > 0 loop
      sh := coalesce(m.contrib, 0) / tot;
      insert into public.world_isle_marks(owner_id) values (m.owner_id) on conflict (owner_id) do nothing;
      select boss_day is distinct from t into first from public.world_isle_marks where owner_id = m.owner_id;
      continue when fin and not first;
      ok := ok + sh;
      add := round(case when fin then (gg ->> 'final')::numeric else (gg -> 'link' ->> (ln - 1))::numeric end * ((gg ->> 'share_base')::numeric + sh));
      update public.world_isle_marks set xp = xp + add,
        job_xp = case when job is not null then job_xp || jsonb_build_object(job, coalesce((job_xp ->> job)::int, 0) + add / 2) else job_xp end,
        boss_day = case when fin then t else boss_day end,
        cnt = cnt || jsonb_build_object(ck, coalesce((cnt ->> ck)::int, 0) + 1)
               || case when fin and n_in = 2 then jsonb_build_object('duo', coalesce((cnt ->> 'duo')::int, 0) + 1) else '{}'::jsonb end
               || case when fin and coalesce((rd.fx ->> 'regrown')::numeric, 0) = 0 then jsonb_build_object('clean', coalesce((cnt ->> 'clean')::int, 0) + 1) else '{}'::jsonb end,
        updated_at = now()
       where owner_id = m.owner_id;
      if fin then perform public.world_housing_grant_once(m.owner_id, 'isle_final_first', rd.boss_name || ' 첫 달래 보냄'); end if;
      if not fin and random() < (r -> 'hunt' ->> 'appear_link_p')::numeric then
        update public.world_isle_marks set hunt = jsonb_build_object('s', 'guard', 'region', rd.region_id, 'n', 0, 'until', now() + make_interval(secs => (r -> 'hunt' ->> 'guard_s')::int))
         where owner_id = m.owner_id and hunt is null;
      end if;
      perform public.world_title_award_check(m.owner_id, 'isle');
    end loop;
    pts := round(case when fin then (r -> 'final' ->> 'project')::numeric else (r -> 'link_mul' -> 'project' ->> (ln - 1))::numeric end * least(1, ok));
    if pts > 0 then
      insert into public.world_projects(project_key, stage, points, goal, total) values (pk, 0, 0, public.world_project_goal(pk, 0), 0) on conflict (project_key) do nothing;
      update public.world_projects set points = points + pts, total = total + pts, updated_at = now() where project_key = pk returning * into prj;
      if prj.points >= prj.goal then perform public.world_project_stage_up(pk, null); end if;
    end if;
  end if;
  if fin then
    insert into public.world_isle_state(key, rest_until) values ('final', now() + make_interval(hours => (r -> 'final' ->> 'rest_h')::int))
    on conflict (key) do update set rest_until = excluded.rest_until, updated_at = now();
    return;
  end if;
  for head in select value from jsonb_array_elements(r -> 'heads') loop
    if head ->> 'fight' = rd.boss_key then
      update public.world_isle_state set rest_until = now() + make_interval(mins => (r -> 'chain' ->> 'rest_min')::int), updated_at = now() where key = head ->> 'key';
    end if;
  end loop;
  if not p_won then return; end if;
  nx := coalesce(r -> 'next' ->> rd.boss_key, (select h ->> 'next' from jsonb_array_elements(r -> 'heads') h where h ->> 'fight' = rd.boss_key limit 1));
  if coalesce((fr ->> 'last')::boolean, false) then
    perform public.world_raid_say(p_raid, 'phase', '짝바위가 웁니다 — 짝울림!');
    if (select stage from public.world_projects where project_key = pk) >= (r -> 'zones' -> '4' ->> 'stage')::int
       and coalesce((select rest_until from public.world_isle_state where key = 'final'), now() - interval '1 second') <= now()
       and (now() at time zone 'Asia/Seoul')::time between (r -> 'final' ->> 'from')::time and (r -> 'final' ->> 'to')::time
       and not exists (select 1 from public.world_raids where boss_key = (r -> 'final' ->> 'key') and status in ('signup', 'fight')) then
      perform public.world_isle_open(r -> 'final' ->> 'key', r -> 'final' ->> 'region', (r -> 'final' ->> 'gather_min')::int * 60);
    elsif (select rest_until from public.world_isle_state where key = 'final') > now() then
      perform public.world_raid_say(p_raid, 'phase', '짝바위가 울었지만 섬지기는 아직 깊이 잠들어 있습니다(' || ceil(extract(epoch from (select rest_until from public.world_isle_state where key = 'final') - now()) / 60) || '분 뒤).');
    end if;
  elsif nx is not null and random() < (r -> 'chain' ->> 'p')::numeric then
    perform public.world_isle_open(nx, rd.region_id, (r -> 'chain' ->> 'gap_s')::int + (r -> 'chain' ->> 'gather_s')::int);
  end if;
end $f$;

create or replace function public.world_isle_beat(p_raid uuid, p_fx jsonb, p_tick boolean, p_bt int, p_now numeric, p_ph numeric, p_phase int)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare rd public.world_raids%rowtype; rr jsonb; mk jsonb; bf jsonb := p_fx; m record; pick uuid; nm text; n int; d int; fin boolean; mech text; ord jsonb; q jsonb := coalesce(p_fx -> 'q', '[]'::jsonb);
  hp int; maxhp int; pc numeric; hi int; a int; b int; ha int; hb int; tall int; tl numeric := coalesce((p_fx ->> 'itell')::numeric, 0); sts jsonb := '[]'::jsonb; s jsonb; solo boolean;
begin
  select * into rd from public.world_raids where raid_id = p_raid;
  rr := public.world_raid_boss_rules(p_raid); mk := rr -> 'mk2'; fin := rd.boss_key = (public.world_isle_rules() -> 'final' ->> 'key');
  hp := rd.hp; maxhp := rd.max_hp; pc := coalesce((mk -> 'miss' ->> 'pierce')::numeric, 0);
  bf := bf || jsonb_build_object('pm', 1);

  if bf ? 'ib' and p_now >= (bf -> 'ib' ->> 'at')::numeric then
    if fin then
      select count(*) into n from public.world_neol_active(p_raid) x where x.owner_id::text in (select jsonb_array_elements_text(bf -> 'ib' -> 'tg')) and coalesce((x.fx -> 'pa' ->> 'a'), '') = 'guard' and (x.fx -> 'pa' ->> 't')::numeric >= p_now - 2.2;
      solo := n = 1 and bf ? 'isolo' and exists (select 1 from public.world_neol_active(p_raid) x where x.owner_id = (bf ->> 'isolo')::uuid
                and (bf -> 'ib' -> 'tg') ? x.owner_id::text and coalesce((x.fx -> 'pa' ->> 'a'), '') = 'guard' and (x.fx -> 'pa' ->> 't')::numeric >= p_now - 2.2);
      for m in select x.owner_id, x.level from public.world_neol_active(p_raid) x where x.owner_id::text in (select jsonb_array_elements_text(bf -> 'ib' -> 'tg')) loop
        continue when solo and m.owner_id <> (bf ->> 'isolo')::uuid;
        d := public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * case when n >= 2 or solo then 1 else (mk -> 'pair' ->> 'mul')::numeric end, 'buster',
               case when n >= 2 or solo then 0 else (mk -> 'pair' ->> 'pierce')::numeric end);
      end loop;
      if solo then bf := bf - 'isolo'; end if;
      perform public.world_raid_say(p_raid, case when n >= 2 or solo then 'good' else 'boss' end, case when solo then '결계꾼이 짝 낙인을 혼자 받아 냈습니다.' when n >= 2 then '짝 낙인이 맞물려 흩어졌습니다.' else '짝이 맞지 않아 낙인이 크게 터졌습니다!' end);
    else
      select x.owner_id, x.level, coalesce(x.fx -> 'pa' ->> 'a', '') = 'guard' and (x.fx -> 'pa' ->> 't')::numeric >= p_now - 2.2 as g into m from public.world_neol_active(p_raid) x where x.owner_id = (bf -> 'ib' ->> 'tg')::uuid;
      if m.owner_id is not null then
        perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * case when m.g then 1 else (mk -> 'brand' ->> 'mul')::numeric end, 'buster', case when m.g then 0 else pc end);
      end if;
    end if;
    bf := (bf - 'ib') || jsonb_build_object('free', round(p_now + (mk -> 'one' ->> 'gap')::numeric * 2, 2));
  end if;

  if bf ? 'it' and p_now >= (bf -> 'it' ->> 'at')::numeric then
    hi := coalesce((mk -> 'tide' ->> 'high')::int, 0) + coalesce((bf -> 'it' ->> 'add')::int, 0); a := 0;
    for m in select x.owner_id, x.level, coalesce(x.fx -> 'sp' ->> 'a', '') = 'high' and (x.fx -> 'sp' ->> 't')::numeric >= (bf -> 'it' ->> 't0')::numeric as up,
                    coalesce(x.fx -> 'pa' ->> 'a', '') = 'guard' and (x.fx -> 'pa' ->> 't')::numeric >= p_now - 2.2 as g
               from public.world_neol_active(p_raid) x order by (coalesce(x.fx -> 'sp' ->> 'a', '') = 'high') desc, (x.fx -> 'sp' ->> 't')::numeric nulls last loop
      if fin then
        if m.up and a < hi then a := a + 1; continue; end if;
        perform public.world_raid_hit(p_raid, m.owner_id, (mk -> 'tide' ->> 'dmg')::numeric * case when m.g then 0.5 else 1 end, 'soak', 0);
        if not m.g then sts := sts || jsonb_build_array(jsonb_build_array(m.owner_id, 'isle_wet', mk -> 'tide' -> 'wet_cap', mk -> 'tide' -> 'wet_s')); end if;
      elsif not m.g then
        perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (mk -> 'tide' ->> 'first')::numeric, 'slam', pc);
      end if;
    end loop;
    update public.world_raid_members set fx = fx - 'sp' where raid_id = p_raid and fx -> 'sp' ->> 'a' = 'high';
    perform public.world_raid_say(p_raid, 'boss', case when fin then '밀물이 마당을 덮습니다!' else '물이 덮칩니다!' end);
    bf := (bf - 'it') || jsonb_build_object('free', round(p_now + (mk -> 'one' ->> 'gap')::numeric * 2, 2));
  end if;

  if bf ? 'iw' and p_now >= (bf -> 'iw' ->> 'at')::numeric then
    select count(*) into n from public.world_neol_active(p_raid) x where x.owner_id = (bf -> 'iw' ->> 'tg')::uuid or (coalesce(x.fx -> 'pa' ->> 'a', '') = 'guard' and (x.fx -> 'pa' ->> 't')::numeric >= p_now - (mk -> 'weight' ->> 'window')::numeric);
    for m in select x.owner_id, x.level from public.world_neol_active(p_raid) x where x.owner_id = (bf -> 'iw' ->> 'tg')::uuid or (coalesce(x.fx -> 'pa' ->> 'a', '') = 'guard' and (x.fx -> 'pa' ->> 't')::numeric >= p_now - (mk -> 'weight' ->> 'window')::numeric) loop
      perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (mk -> 'weight' ->> 'mul')::numeric / greatest(1, n), 'weight',
        case when n < least((mk -> 'weight' ->> 'team')::int, (select count(*)::int from public.world_neol_active(p_raid))) then pc else 0 end);
    end loop;
    bf := (bf - 'iw') || jsonb_build_object('free', round(p_now + (mk -> 'one' ->> 'gap')::numeric * 2, 2));
  end if;

  if bf ? 'is' and p_tick then
    for m in select x.owner_id, x.fx -> 'pa' ->> 'a' act, (x.fx -> 'pa' ->> 't')::numeric t from public.world_neol_active(p_raid) x loop
      if (bf -> 'is' -> 'grp' ->> m.owner_id::text) is not null and not (coalesce(m.t, 0) >= p_now - 2.2 and m.act = case bf -> 'is' -> 'grp' ->> m.owner_id::text when 'a' then 'attack' else 'guard' end) then
        perform public.world_raid_hit(p_raid, m.owner_id, (mk -> 'song' ->> 'dmg')::numeric, 'soak', 0);
        sts := sts || jsonb_build_array(jsonb_build_array(m.owner_id, 'isle_off', mk -> 'song' -> 'off_cap', mk -> 'song' -> 'off_s'));
      end if;
    end loop;
    bf := (bf - 'is') || jsonb_build_object('free', round(p_now + (mk -> 'one' ->> 'gap')::numeric * 2, 2));
  end if;

  if bf ? 'iv' and p_now >= (bf -> 'iv' ->> 'at')::numeric then
    select count(*) filter (where coalesce(x.fx -> 'sp' ->> 'a', '') = 'echo' and (x.fx -> 'sp' ->> 't')::numeric >= p_now - 2.2) into n from public.world_neol_active(p_raid) x;
    for m in select x.owner_id, x.level, coalesce(x.fx -> 'pa' ->> 'a', '') = 'guard' and (x.fx -> 'pa' ->> 't')::numeric >= p_now - 2.2 as g from public.world_neol_active(p_raid) x loop
      if not m.g then perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * case when n >= 2 then (mk -> 'wave' ->> 'echo_half')::numeric else 1 end, 'slam', (mk -> 'wave' ->> 'pierce')::numeric); end if;
    end loop;
    perform public.world_raid_say(p_raid, 'boss', '두 몸이 함께 웁니다 — 짝울림 파도!');
    bf := bf - 'iv';
  end if;

  if fin and p_tick then
    for m in select x.owner_id from public.world_raid_members x where x.raid_id = p_raid and x.fx -> 'sp' ->> 'a' = 'side' loop
      update public.world_raid_members set fx = (fx - 'sp') || jsonb_build_object('side', case when coalesce(fx ->> 'side', case when abs(hashtext(owner_id::text)) % 2 = 0 then 'a' else 'b' end) = 'a' then 'b' else 'a' end)
       where raid_id = p_raid and owner_id = m.owner_id;
    end loop;
    if bf ? 'sp2' and coalesce((bf ->> 'lhp')::int, hp) > hp then
      select count(*) filter (where coalesce(x.fx ->> 'side', case when abs(hashtext(x.owner_id::text)) % 2 = 0 then 'a' else 'b' end) = 'a'), count(*) into a, b
        from public.world_neol_active(p_raid) x where x.fx -> 'pa' ->> 'a' = 'attack' and (x.fx -> 'pa' ->> 't')::numeric >= p_now - 2.2;
      d := (bf ->> 'lhp')::int - hp;
      bf := jsonb_set(bf, '{sp2}', (bf -> 'sp2') || jsonb_build_object('a', greatest(0, (bf -> 'sp2' ->> 'a')::int - round(d * a::numeric / greatest(1, b))::int),
                                                                       'b', greatest(0, (bf -> 'sp2' ->> 'b')::int - (d - round(d * a::numeric / greatest(1, b))::int))));
    end if;
    bf := bf || jsonb_build_object('lhp', hp);
  end if;

  if fin and hp * 100 <= maxhp * (mk -> 'split' ->> 'at_pct')::numeric then
    if not (bf ? 'sp2') then
      bf := bf || jsonb_build_object('sp2', jsonb_build_object('a', hp / 2, 'b', hp - hp / 2, 'over', null));
      perform public.world_raid_say(p_raid, 'boss', rd.boss_name || '의 몸이 둘로 갈라집니다! 맏 몸과 아우 몸의 체력을 나란히 맞추세요.');
    else
      ha := (bf -> 'sp2' ->> 'a')::int; hb := (bf -> 'sp2' ->> 'b')::int; tall := greatest(1, maxhp / 2);
      if abs(ha - hb) * 100 > tall * (mk -> 'split' ->> 'diff')::numeric then
        if bf -> 'sp2' ->> 'over' is null then bf := jsonb_set(bf, '{sp2,over}', to_jsonb(round(p_now, 2)));
        elsif p_now - (bf -> 'sp2' ->> 'over')::numeric >= (mk -> 'split' ->> 'grace_s')::numeric
              and coalesce((bf ->> 'regrown')::numeric, 0) < (mk -> 'miss' ->> 'cap')::numeric then
          d := ceil(maxhp * (mk -> 'miss' ->> 'regrow')::numeric / 100.0);
          bf := jsonb_set(bf, '{sp2}', (bf -> 'sp2') || jsonb_build_object('a', greatest(ha, hb), 'b', greatest(ha, hb), 'over', null))
                || jsonb_build_object('regrown', coalesce((bf ->> 'regrown')::numeric, 0) + (mk -> 'miss' ->> 'regrow')::numeric, '_hp', d);
          perform public.world_raid_say(p_raid, 'boss', '높은 몸이 낮은 몸을 채웁니다(체력 +' || (mk -> 'miss' ->> 'regrow') || '%).');
        end if;
      else
        bf := jsonb_set(bf, '{sp2,over}', 'null'::jsonb);
      end if;
    end if;
  end if;

  if p_tick and not (bf ?| array['ib', 'it', 'iw', 'is', 'iv', 'grip', 'charge']) and p_now >= coalesce((bf ->> 'free')::numeric, 0) then
    ord := case when fin then mk -> 'order' -> least(3, p_phase)::text else to_jsonb(array(select jsonb_array_elements_text(rr -> 'mech'))) end;
    n := coalesce((bf ->> 'ix')::int, 0);
    mech := ord ->> (n % jsonb_array_length(ord));
    if fin and bf ? 'sp2' and p_bt % (mk -> 'wave' ->> 'every')::int = 0 then mech := 'wave'; end if;
    if mech in ('brand', 'pair') then
      if fin then
        bf := bf || jsonb_build_object('ib', jsonb_build_object('at', round(p_now + (mk -> 'pair' ->> 'delay')::numeric + tl, 2),
                 'tg', (select jsonb_agg(z.owner_id) from (select x.owner_id from public.world_neol_active(p_raid) x order by random() limit 2) z)));
        perform public.world_raid_say(p_raid, 'boss', '짝 낙인 — 두 사람이 이어졌습니다. ' || ((mk -> 'pair' ->> 'delay')::numeric + tl) || '초 뒤 둘이 함께 방어하세요!');
      else
        select x.owner_id, x.name into pick, nm from public.world_neol_active(p_raid) x order by x.pres desc, random() limit 1;
        if pick is not null then
          bf := bf || jsonb_build_object('ib', jsonb_build_object('at', round(p_now + (mk -> 'brand' ->> 'delay')::numeric + tl, 2), 'tg', pick));
          perform public.world_raid_say(p_raid, 'boss', nm || '에게 낙인이 찍혔습니다. ' || ((mk -> 'brand' ->> 'delay')::numeric + tl) || '초 뒤 터집니다 — 방어하세요!');
        end if;
      end if;
    elsif mech = 'tide' then
      bf := bf || jsonb_build_object('it', jsonb_build_object('at', round(p_now + (mk -> 'tide' ->> 'tell')::numeric + tl, 2), 't0', round(p_now, 2), 'add', coalesce((bf ->> 'stake')::int, 0))) - 'stake';
      perform public.world_raid_say(p_raid, 'boss', case when fin then '물때가 바뀝니다. ' || ((mk -> 'tide' ->> 'tell')::numeric + tl) || '초 뒤 밀물 — 「높은 데로」(자리 ' || ((mk -> 'tide' ->> 'high')::int + coalesce((bf -> 'it' ->> 'add')::int, 0)) || ')!' else '물이 빠져 나갑니다. ' || ((mk -> 'tide' ->> 'tell')::numeric + tl) || '초 뒤 덮치는 물 — 방어하세요!' end);
    elsif mech = 'weight' then
      select x.owner_id, x.name into pick, nm from public.world_neol_active(p_raid) x order by x.pres desc, random() limit 1;
      if pick is not null then
        bf := bf || jsonb_build_object('iw', jsonb_build_object('at', round(p_now + (mk -> 'weight' ->> 'delay')::numeric + tl, 2), 'tg', pick));
        perform public.world_raid_say(p_raid, 'boss', nm || '의 머리 위로 바람 무게가 얹힙니다. 곁에서 방어해 함께 지세요!');
      end if;
    elsif mech = 'song' then
      bf := bf || jsonb_build_object('is', jsonb_build_object('grp', (select jsonb_object_agg(z.owner_id::text, case when z.i % 2 = 0 then 'a' else 'b' end)
               from (select x.owner_id, row_number() over (order by random()) i from public.world_neol_active(p_raid) x) z)));
      perform public.world_raid_say(p_raid, 'boss', '갈라선 노래 — 맏 노래는 다음 박자에 공격, 아우 노래는 방어!');
    elsif mech = 'wave' then
      bf := bf || jsonb_build_object('iv', jsonb_build_object('at', round(p_now + 2 + tl, 2)));
      perform public.world_raid_say(p_raid, 'boss', '두 몸이 숨을 들이켭니다 — 곧 짝울림 파도! 방어하거나 두 쪽에서 맞울림!');
    elsif mech = 'grip' and not (bf ? 'grip') then
      select x.owner_id, x.name into pick, nm from public.world_neol_active(p_raid) x order by x.pres asc, random() limit 1;
      if pick is not null then
        bf := bf || jsonb_build_object('grip', jsonb_build_object('tgt', pick));
        update public.world_raid_members set fx = fx || jsonb_build_object('grip', jsonb_build_object('left', (mk -> 'grip' ->> 'beats')::int)) where raid_id = p_raid and owner_id = pick;
        perform public.world_raid_say(p_raid, 'boss', nm || '이(가) 붙잡혔습니다(박자마다 체력 −' || (mk -> 'grip' ->> 'dmg') || '·공격 절반). 대신 막기·해독 침이나 방패 직업의 버팀 기술로 떼어 내세요!');
      end if;
    elsif mech = 'ink' then
      select x.owner_id, x.name into pick, nm from public.world_neol_active(p_raid) x order by random() limit 1;
      if pick is not null then
        update public.world_raid_members set fx = fx || jsonb_build_object('ink', jsonb_build_object('n', (mk -> 'ink' ->> 'beats')::int, 'b', p_bt)) where raid_id = p_raid and owner_id = pick;
        perform public.world_raid_say(p_raid, 'boss', nm || '의 발이 갯벌에 빠졌습니다 — 회복품·응급 처치·해독 침으로 빼내세요!');
      end if;
    end if;
    bf := (bf - 'itell') || jsonb_build_object('ix', n + 1);
    if p_bt % (mk -> 'one' ->> 'swing')::int = 0 and not q ? 'swing' then q := q || '["swing"]'::jsonb; end if;
    if q ? 'swing' then bf := bf || '{"_swing": true}'::jsonb; q := q - 'swing'; end if;
  end if;

  if p_tick then
    for m in select x.owner_id from public.world_raid_members x where x.raid_id = p_raid and x.fx ? 'ink' and x.out_until is null and x.left_at is null and coalesce((x.fx -> 'ink' ->> 'b')::int, -1) < p_bt loop
      perform public.world_raid_hit(p_raid, m.owner_id, (mk -> 'ink' ->> 'dmg')::numeric, 'ink', 0);
      update public.world_raid_members set fx = case when coalesce((fx -> 'ink' ->> 'n')::int, 1) <= 1 then fx - 'ink' else jsonb_set(fx, '{ink,n}', to_jsonb((fx -> 'ink' ->> 'n')::int - 1)) end
       where raid_id = p_raid and owner_id = m.owner_id;
    end loop;
    if bf ? 'grip' then
      select x.owner_id, coalesce((x.fx -> 'grip' ->> 'left')::int, 0) into pick, a from public.world_raid_members x
       where x.raid_id = p_raid and x.owner_id = (bf -> 'grip' ->> 'tgt')::uuid and x.fx ? 'grip' and x.out_until is null and x.left_at is null;
      if pick is null then
        update public.world_raid_members set fx = fx - 'grip' where raid_id = p_raid and fx ? 'grip';
        bf := bf - 'grip';
      else
        perform public.world_raid_hit(p_raid, pick, (mk -> 'grip' ->> 'dmg')::numeric, 'grip', 0);
        update public.world_raid_members set fx = case when a <= 1 then fx - 'grip' else jsonb_set(fx, '{grip,left}', to_jsonb(a - 1)) end where raid_id = p_raid and owner_id = pick;
        if a <= 1 then bf := bf - 'grip'; end if;
      end if;
    end if;
  end if;

  for s in select value from jsonb_array_elements(sts) loop
    update public.world_character_statuses set stacks = least((s ->> 2)::int, stacks + 1), expires_at = now() + make_interval(secs => (s ->> 3)::int)
     where owner_id = (s ->> 0)::uuid and status_key = s ->> 1 and expires_at > now();
    if not found then
      insert into public.world_character_statuses(owner_id, status_key, stacks, potency, source_activity, applied_at, expires_at)
      values ((s ->> 0)::uuid, s ->> 1, 1, 1, 'isle', now(), now() + make_interval(secs => (s ->> 3)::int));
    end if;
  end loop;
  return bf || jsonb_build_object('q', q);
end $f$;

create or replace function public.world_isle_rule_count(p_owner uuid, p_rule jsonb)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare k text := p_rule ->> 'isle'; c jsonb;
begin
  select cnt into c from public.world_isle_marks where owner_id = p_owner;
  if k = 'both' then
    return case when (select count(*) from public.world_quest_progress q where q.owner_id = p_owner and q.done_at is not null
                       and q.quest_id = any (array(select jsonb_array_elements_text(public.world_isle_rules() -> 'stories')))) >= jsonb_array_length(public.world_isle_rules() -> 'stories')
                 then coalesce((c ->> 'final')::int, 0) else 0 end;
  end if;
  return coalesce((c ->> k)::numeric, 0);
end $f$;

create or replace function public.world_isle_view(p_raid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare rd public.world_raids%rowtype; t numeric := extract(epoch from now()); r jsonb := public.world_isle_rules(); fr jsonb;
begin
  select * into rd from public.world_raids where raid_id = p_raid;
  if not found or rd.boss_key not like 'isle\_%' then return null; end if;
  fr := r -> 'fights' -> rd.boss_key;
  return jsonb_build_object('zone', (fr ->> 'zone')::int, 'link', (fr ->> 'link')::int, 'last', coalesce((fr ->> 'last')::boolean, false), 'final', rd.boss_key = (r -> 'final' ->> 'key'),
    'brand', case when rd.fx ? 'ib' then jsonb_build_object('tg', rd.fx -> 'ib' -> 'tg', 'secs', greatest(0, round((rd.fx -> 'ib' ->> 'at')::numeric - t, 1))) end,
    'tide', case when rd.fx ? 'it' then jsonb_build_object('secs', greatest(0, round((rd.fx -> 'it' ->> 'at')::numeric - t, 1)),
      'high', coalesce((fr -> 'mk2' -> 'tide' ->> 'high')::int, 0) + coalesce((rd.fx -> 'it' ->> 'add')::int, 0)) end,
    'weight', case when rd.fx ? 'iw' then jsonb_build_object('tg', rd.fx -> 'iw' ->> 'tg', 'secs', greatest(0, round((rd.fx -> 'iw' ->> 'at')::numeric - t, 1))) end,
    'song', case when rd.fx ? 'is' then rd.fx -> 'is' -> 'grp' end,
    'wave', case when rd.fx ? 'iv' then jsonb_build_object('secs', greatest(0, round((rd.fx -> 'iv' ->> 'at')::numeric - t, 1))) end,
    'grip', rd.fx -> 'grip' ->> 'tgt', 'stake', coalesce((rd.fx ->> 'stake')::int, 0), 'trace', coalesce((rd.fx ->> 'itell')::numeric, 0) > 0,
    'split', case when rd.fx ? 'sp2' then rd.fx -> 'sp2' end, 'regrown', coalesce((rd.fx ->> 'regrown')::numeric, 0),
    'gather_until', case when rd.status = 'signup' then rd.signup_until end);
end $f$;

create or replace function public.world_isle_brief(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_isle_rules(); z int; mk public.world_isle_marks%rowtype; nd uuid; d int; here uuid; st int; cap int := 0; zz record; jl jsonb;
begin
  select (r -> 'by_name' ->> c.location)::int, c.current_exploration_node_id into z, here from public.world_characters c where c.owner_id = p_uid;
  if z is null then return null; end if;
  select * into mk from public.world_isle_marks where owner_id = p_uid;
  select stage into st from public.world_projects where project_key = r ->> 'project';
  for zz in select value from jsonb_each(r -> 'zones') loop
    if coalesce(st, 0) >= (zz.value ->> 'stage')::int then cap := greatest(cap, (zz.value ->> 'cap')::int); end if;
  end loop;
  select coalesce(jsonb_object_agg(k, least((r ->> 'job_max')::int, coalesce((mk.job_xp ->> k)::int, 0) / (r ->> 'job_step')::int)), '{}'::jsonb) into jl from jsonb_object_keys(r -> 'jobs') k;
  if mk.hunt is not null and mk.hunt ->> 's' in ('hide', 'found') and (mk.hunt ->> 'until')::timestamptz > now() then
    nd := (mk.hunt ->> 'node')::uuid;
    d := case when here = nd then 0 when exists (select 1 from public.world_exploration_nodes n where n.node_id = here and (n.parent_node_id = nd or n.node_id = (select parent_node_id from public.world_exploration_nodes where node_id = nd))) then 1 else 2 end;
  end if;
  return jsonb_build_object('zone', z, 'skill', public.world_isle_lvl(p_uid, false), 'cap', cap, 'stage', coalesce(st, 0), 'job', mk.job, 'habit', mk.habit, 'jobs', jl,
    'xp', coalesce(mk.xp, 0), 'port', exists (select 1 from jsonb_array_elements(r -> 'ports') p, public.world_characters c where c.owner_id = p_uid and p.value ->> 'name' = c.location),
    'fights', (select coalesce(jsonb_agg(jsonb_build_object('id', w.raid_id, 'boss', w.boss_name, 'status', w.status, 'region', x.region_name, 'final', w.boss_key = (r -> 'final' ->> 'key'),
                 'link', (r -> 'fights' -> w.boss_key ->> 'link')::int, 'until', coalesce(case when w.status = 'signup' then w.signup_until end, w.ends_at)) order by w.created_at), '[]'::jsonb)
                 from public.world_raids w join public.world_map_regions x on x.region_id = w.region_id where w.boss_key like 'isle\_%' and w.status in ('signup', 'fight')),
    'final_rest', (select rest_until from public.world_isle_state where key = 'final' and rest_until > now()),
    'boss_today', mk.boss_day = (now() at time zone 'Asia/Seoul')::date,
    'hunt', case when mk.hunt is null or (mk.hunt ->> 'until')::timestamptz <= now() then null
                 when mk.hunt ->> 's' = 'guard' then jsonb_build_object('s', 'guard', 'n', (mk.hunt ->> 'n')::int, 'need', (r -> 'hunt' ->> 'guard_n')::int, 'until', mk.hunt ->> 'until')
                 else jsonb_build_object('s', mk.hunt ->> 's', 'near', r -> 'hunt' -> 'near' ->> d, 'until', mk.hunt ->> 'until', 'here', d = 0, 'fight', coalesce((mk.hunt ->> 'fight')::boolean, false),
                        'grade', case when mk.hunt ->> 's' = 'found' then mk.hunt ->> 'grade' end, 'spark', coalesce((mk.hunt ->> 'spark')::boolean, false),
                        'patrol', case when d <= 1 then (abs(hashtext(nd::text || floor(extract(epoch from now()) / (r -> 'hunt' ->> 'patrol_s')::int)::text)) % 3) = 0 end,
                        'patrol_next', (floor(extract(epoch from now()) / (r -> 'hunt' ->> 'patrol_s')::int) + 1) * (r -> 'hunt' ->> 'patrol_s')::int) end);
end $f$;

create or replace function public.world_isle_act(p_act text, p_arg text default null, p_arg2 text default null, p_fx jsonb default null)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := public.fn_owner_auth_uid(); r jsonb := public.world_isle_rules(); mk public.world_isle_marks%rowtype; c public.world_characters%rowtype; ch jsonb; g int; k text; v jsonb; n int;
  inv jsonb; lim int; room int; got jsonb := '{}'::jsonb; gold_clean boolean; ef jsonb; bf jsonb := coalesce(p_fx, '{}'::jsonb);
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_act = 'coop' then
    if coalesce(current_setting('yh.isle_coop', true), '') <> '1' then raise exception '알 수 없는 행동입니다.'; end if;
    select effect into ef from public.world_coop_skills where skill_id = p_arg;
    if ef ? 'isle_tell_s' then bf := bf || jsonb_build_object('itell', (ef ->> 'isle_tell_s')::numeric);
    elsif ef ? 'isle_pair_solo' then bf := bf || jsonb_build_object('isolo', uid);
    elsif ef ? 'isle_high_add' then bf := bf || jsonb_build_object('stake', coalesce((bf ->> 'stake')::int, 0) + (ef ->> 'isle_high_add')::int);
    elsif ef ? 'isle_cure' then
      delete from public.world_character_statuses where status_id = (select s.status_id from public.world_character_statuses s where s.owner_id = coalesce(nullif(p_arg2, '')::uuid, uid)
        and s.status_key in ('isle_wet', 'isle_off') and s.expires_at > now() order by s.stacks desc limit 1);
    end if;
    return bf;
  end if;
  perform public.world_seal_guard();
  if p_act = 'job' then
    perform public.world_fight_guard(uid, '섬 일 바꾸기');
    select * into c from public.world_characters where owner_id = uid;
    if c.location not in (select x.value ->> 'name' from jsonb_array_elements(r -> 'ports') x) then raise exception '섬 일은 섬 나루에서 바꿉니다.' using hint = 'not_port'; end if;
    if p_arg is not null and not (r -> 'jobs') ? p_arg then raise exception '알 수 없는 섬 일입니다.'; end if;
    insert into public.world_isle_marks(owner_id) values (uid) on conflict (owner_id) do nothing;
    select * into mk from public.world_isle_marks where owner_id = uid for update;
    if p_arg2 is not null and coalesce((mk.job_xp ->> p_arg2)::int, 0) / (r ->> 'job_step')::int < (r ->> 'job_max')::int then
      raise exception '다섯 단계까지 익힌 섬 일만 몸에 밸 수 있습니다.' using hint = 'habit'; end if;
    update public.world_isle_marks set job = p_arg, habit = coalesce(p_arg2, habit), updated_at = now() where owner_id = uid;
    return jsonb_build_object('job', p_arg, 'habit', coalesce(p_arg2, mk.habit));
  end if;
  if p_act <> 'dig' then raise exception '알 수 없는 행동입니다.'; end if;
  perform public.world_travel_guard('보물 꺼내기');
  select * into c from public.world_characters where owner_id = uid for update;
  select * into mk from public.world_isle_marks where owner_id = uid for update;
  if mk.hunt is null or mk.hunt ->> 's' <> 'found' or (mk.hunt ->> 'until')::timestamptz <= now() or c.current_exploration_node_id::text <> mk.hunt ->> 'node' then
    raise exception '여기에는 꺼낼 보물이 없습니다.' using hint = 'no_chest';
  end if;
  ch := r -> 'chest' -> (mk.hunt ->> 'grade');
  g := (ch -> 'gil' ->> 0)::int + floor(random() * ((ch -> 'gil' ->> 1)::int - (ch -> 'gil' ->> 0)::int + 1))::int;
  inv := coalesce(c.inventory, '{}'::jsonb); lim := public.world_bag_limit(uid);
  for k, v in select key, value from jsonb_each(ch -> 'items') loop
    n := (v ->> 0)::int + floor(random() * ((v ->> 1)::int - (v ->> 0)::int + 1))::int;
    room := least(n, public.world_bag_room(inv, k, lim, uid));
    if room > 0 then inv := public.world_inv_add(inv, k, room); got := got || jsonb_build_object(k, room); end if;
  end loop;
  for k, v in select key, value from jsonb_each(coalesce(ch -> 'rare', '{}'::jsonb)) loop
    if random() < v::text::numeric and public.world_bag_room(inv, k, lim, uid) > 0 then inv := public.world_inv_add(inv, k, 1); got := got || jsonb_build_object(k, 1); end if;
  end loop;
  update public.world_characters set inventory = inv, gil = gil + g, updated_at = now() where owner_id = uid;
  gold_clean := mk.hunt ->> 'grade' = 'gold' and not coalesce((mk.hunt ->> 'seen')::boolean, false) and not coalesce((mk.hunt ->> 'spark')::boolean, false);
  update public.world_isle_marks set hunt = null, cnt = case when gold_clean then cnt || jsonb_build_object('gold', coalesce((cnt ->> 'gold')::int, 0) + 1) else cnt end, updated_at = now() where owner_id = uid;
  if gold_clean then perform public.world_title_award_check(uid, 'isle'); end if;
  return jsonb_build_object('grade', mk.hunt ->> 'grade', 'gil', g, 'items', got, 'line', case when coalesce((mk.hunt ->> 'spark')::boolean, false) then null else r -> 'hunt' -> 'lines' ->> 'found' end);
end $f$;

do $$ declare f text; begin
  foreach f in array array['world_isle_rules()', 'world_isle_lvl(uuid, boolean)', 'world_isle_fx(text)', 'world_isle_open(text, text, integer)', 'world_isle_on_event(uuid, text, jsonb, boolean, text)',
    'world_isle_after(uuid, boolean)', 'world_isle_beat(uuid, jsonb, boolean, integer, numeric, numeric, integer)', 'world_isle_view(uuid)', 'world_isle_brief(uuid)',
    'world_isle_rule_count(uuid, jsonb)', 'world_isle_act(text, text, text, jsonb)'] loop
    perform pg_temp.yh_share('public.' || f);
  end loop;
end $$;
grant execute on function public.world_isle_act(text, text, text, jsonb) to authenticated;
