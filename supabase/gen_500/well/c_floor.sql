create or replace function public.world_well_on(p_w jsonb)
 returns text[] language sql immutable as $f$
  select coalesce(array(select x from jsonb_array_elements_text(coalesce(p_w -> 'mechs', '[]'::jsonb) || coalesce(p_w -> 'fx', '[]'::jsonb)) x
    where not coalesce(p_w -> 'off', '[]'::jsonb) ? x), '{}'::text[])
$f$;

create or replace function public.world_well_fx_roll(p_ru jsonb, p_floor int)
 returns jsonb language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare num jsonb := public.world_well_num(p_ru, p_floor); k int; out text[] := '{}'; x text; good boolean;
begin
  if p_floor % (p_ru -> 'rest' ->> 'every')::int = (p_ru -> 'rest' ->> 'at')::int then return '[]'::jsonb; end if;
  k := (num ->> 'fx_lo')::int + floor(random() * ((num ->> 'fx_hi')::int - (num ->> 'fx_lo')::int + 1))::int;
  if p_floor between (p_ru -> 'worst' ->> 'from')::int and (p_ru -> 'worst' ->> 'to')::int then
    select q into x from jsonb_object_keys(p_ru -> 'floorfx') q where not (p_ru -> 'floorfx' -> q ->> 'good')::boolean and coalesce((p_ru -> 'fx_from' ->> q)::int, 1) <= p_floor order by random() limit 1;
    if x is not null then out := out || x; end if;
  end if;
  for i in 1 .. k loop
    good := random() * 100 < (num ->> 'fx_good')::numeric;
    select q into x from jsonb_object_keys(p_ru -> 'floorfx') q where (p_ru -> 'floorfx' -> q ->> 'good')::boolean = good and not q = any(out) and coalesce((p_ru -> 'fx_from' ->> q)::int, 1) <= p_floor order by random() limit 1;
    if x is not null then out := out || x; end if;
  end loop;
  return to_jsonb(out);
end $f$;
revoke all on function public.world_well_fx_roll(jsonb, int) from public, anon, authenticated;

drop function if exists public.world_well_chest_offer(jsonb, text);
create or replace function public.world_well_chest_offer(p_ru jsonb, p_tier text, p_floor int)
 returns jsonb language sql volatile set search_path to 'pg_catalog', 'public' as $f$
  select coalesce(jsonb_agg(q), '[]'::jsonb) from (select q from (select distinct q from jsonb_array_elements_text(p_ru -> 'chest' -> 'pool' -> p_tier) q
     where coalesce((p_ru -> 'tool_from' ->> q)::int, 1) <= p_floor) c order by random() limit (p_ru -> 'chest' -> 'offer' ->> p_tier)::int) b
$f$;
revoke all on function public.world_well_chest_offer(jsonb, text, int) from public, anon, authenticated;

create or replace function public.world_well_box(p_ru jsonb, p_floor int, p_bump int, p_mim boolean)
 returns jsonb language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare t jsonb; r numeric; i int; x text; mb jsonb;
begin
  select c into t from jsonb_array_elements(p_ru -> 'chest' -> 'w') c where (c ->> 0)::int <= p_floor order by (c ->> 0)::int desc limit 1;
  r := random() * ((t ->> 1)::numeric + (t ->> 2)::numeric + (t ->> 3)::numeric);
  i := case when r < (t ->> 1)::numeric then 1 when r < (t ->> 1)::numeric + (t ->> 2)::numeric then 2 else 3 end + p_bump;
  x := (array['bronze', 'silver', 'gold'])[greatest(1, least(3, i))];
  mb := p_ru -> 'chest' -> 'mim' -> x;
  return jsonb_build_object('t', x, 'open', false, 'lit', false, 'seen', '{}'::jsonb,
    'm', p_mim and coalesce((select random() * 100 < (b ->> 2)::numeric from jsonb_array_elements(coalesce(mb, '[]'::jsonb)) b where p_floor between (b ->> 0)::int and (b ->> 1)::int limit 1), false));
end $f$;
revoke all on function public.world_well_box(jsonb, int, int, boolean) from public, anon, authenticated;

create or replace function public.world_well_box_n(p_ru jsonb)
 returns integer language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare r numeric; acc numeric := 0; i int := 0; v text;
begin
  r := random() * (select sum(x::numeric) from jsonb_array_elements_text(p_ru -> 'chest' -> 'place') x);
  for v in select jsonb_array_elements_text(p_ru -> 'chest' -> 'place') loop
    acc := acc + v::numeric;
    if r < acc then return i; end if;
    i := i + 1;
  end loop;
  return 0;
end $f$;
revoke all on function public.world_well_box_n(jsonb) from public, anon, authenticated;

create or replace function public.world_well_got(p_uid uuid, p_n int, p_boss boolean, p_week boolean)
 returns integer language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare tk jsonb := public.world_well_rules() -> 'tokens'; g jsonb; ev int := (public.world_well_rules() -> 'temper' ->> 'every')::int; mx int := (public.world_well_rules() -> 'temper' ->> 'max')::int; i int;
begin
  insert into public.world_well_state(owner_id) values (p_uid) on conflict do nothing;
  select got into g from public.world_well_state where owner_id = p_uid for update;
  if g ? 'auto' then update public.world_well_state set got = got - 'auto' where owner_id = p_uid; end if;
  for i in 1 .. greatest(0, p_n / ev - coalesce((g ->> 'tbest')::int, 0) / ev) loop
    update public.world_well_state set blade = blade + case when blade <= armor and blade < mx then 1 else 0 end,
        armor = armor + case when (blade > armor or blade >= mx) and armor < mx then 1 else 0 end,
        got = got || jsonb_build_object('auto', jsonb_build_object('n', p_n, 'k', case when blade <= armor and blade < mx then 'blade' when armor < mx then 'armor' end)), updated_at = now()
     where owner_id = p_uid;
  end loop;
  if p_n > coalesce((g ->> 'tbest')::int, 0) then update public.world_well_state set got = got || jsonb_build_object('tbest', p_n) where owner_id = p_uid; end if;
  if p_n <= coalesce((g ->> 'top')::int, 0) then return 0; end if;
  update public.world_well_state set got = got || jsonb_build_object('top', p_n), updated_at = now() where owner_id = p_uid;
  return (tk ->> 'floor')::int + case when p_boss then (tk ->> 'boss')::int else 0 end + case when p_week then (tk ->> 'week')::int else 0 end;
end $f$;

create or replace function public.world_well_award(p_uid uuid)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare e jsonb; dp int;
begin
  select deep into dp from public.world_well_state where owner_id = p_uid;
  for e in select x from jsonb_array_elements(public.world_well_rules() -> 'first') x where x ->> 'kind' = 'name_style' and coalesce(dp, 0) >= (x ->> 'deep')::int loop
    insert into public.world_faction_unlocks(owner_id, unlock_key) select p_uid, e ->> 'id'
     where not exists (select 1 from public.world_faction_unlocks u where u.owner_id = p_uid and u.unlock_key = e ->> 'id');
    if found then
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (p_uid, 'reward', '이름 색 「' || (e ->> 'name') || '」', '깊은 우물 ' || (e ->> 'deep') || '층에 닿아 이름 색 「' || (e ->> 'name') || '」을 받았습니다. 설정 › 프로필 › 채팅 이름 색에서 고릅니다.', jsonb_build_object('name_style', e ->> 'id'));
    end if;
  end loop;
  perform public.world_pet_skin_check(p_uid, 'well');
end $f$;

create or replace function public.world_well_floor(p_run uuid, p_step text, p_arg jsonb default '{}'::jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_well_rules(); r public.world_bijang_runs%rowtype; w jsonb; n int; k int; ms text[]; x text; t jsonb; alt text[]; gfx jsonb;
  wk date := public.world_merit_week(); wkm text[]; hard jsonb; m record; mon public.world_region_monsters%rowtype; lv int; hp int; v_atk int; df int; v_intent text;
  rk text; fid uuid; lead uuid; mates uuid[]; u uuid; nm text; cnt int; mul numeric; lines jsonb := '[]'::jsonb; f public.world_pfights%rowtype; tk int;
  st public.world_well_state%rowtype; rel jsonb; ok boolean; i int; psize int; num jsonb := ru -> 'num'; dep jsonb := ru -> 'depth'; sn jsonb; ch public.world_characters%rowtype; tg_on text[];
  gk text; gkc jsonb; gl jsonb; gr int;
begin
  if p_step = 'stance' then
    select * into r from public.world_bijang_runs where run_id = p_run;
    if not coalesce((ru ->> 'stance')::boolean, false) or (r.run_id is null and p_arg ->> 'uid' is null) then return null; end if;
    t := public.world_hold_rules(); lines := '{}'::jsonb;
    for x in select jsonb_object_keys(t -> 'stances') loop
      select string_agg(distinct public.world_job_name(c.job_key), '·') into nm
        from public.world_characters c
       where (case when r.run_id is null then c.owner_id = (p_arg ->> 'uid')::uuid
           else exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.owner_id = c.owner_id
             and (b.entered or r.well ->> 'phase' = 'gather') and coalesce(b.well ->> 'out', '') <> 'none') end)
         and exists (select 1 from jsonb_array_elements_text(t -> 'stances' -> x -> 'no') g where t -> g ? c.job_key);
      lines := lines || jsonb_build_object(x, ((t -> 'stances' -> x) - 'no') || jsonb_build_object('can', nm is null,
        'why', case when nm is not null then public.world_josa(nm, '이', '가') || ' 함께하면 쓸 수 없습니다.' end));
    end loop;
    return jsonb_build_object('mine', r.well ->> 'stance', 'opts', lines,
      'can_change', r.run_id is null);
  end if;
  perform set_config('yh.well', '1', true);
  select * into r from public.world_bijang_runs where run_id = p_run;
  if r.status = 'end' and p_step not in ('out', 'end', 'gen') then return null; end if;
  w := r.well;
  select array_agg(q.mk order by md5(wk::text || q.mk)) into wkm from (select mk from jsonb_object_keys(ru -> 'mechs') mk where ru -> 'mechs' -> mk ->> 'kind' <> 'stairs' order by md5(wk::text || mk) limit (ru ->> 'week_n')::int) q;

  if p_step = 'gen' then
    n := (p_arg ->> 'floor')::int;
    select (c ->> 1)::int into k from jsonb_array_elements(ru -> 'count') c where (c ->> 0)::int <= n order by (c ->> 0)::int desc limit 1;
    k := k + coalesce((w ->> 'more')::int, 0) + case when n % 10 = 0 then 0 else least((ru -> 'grow' ->> 'max')::int, coalesce((w ->> 'grow')::int, 0)) end
      - case when coalesce((w ->> 'ebb_next')::boolean, false) then 1 else 0 end;
    k := greatest(0, k);
    if n % 10 = 0 then k := least(k, (ru ->> 'boss_max')::int); end if;
    if n % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int then
      return jsonb_build_object('floor', n, 'mechs', '[]'::jsonb, 'rest', true);
    end if;
    if n % 10 = 0 then
      ms := '{}'::text[];
      while coalesce(array_length(ms, 1), 0) < k loop
        select q into x from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and not q = any(ms) and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n order by random() limit 1;
        exit when x is null; ms := ms || x;
      end loop;
      gfx := public.world_well_fx_roll(ru, n);
      if gfx ? 'seal' and 'poison' = any(ms) then
        select q into x from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and not q = any(ms) and q <> 'poison' and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n order by random() limit 1;
        ms := array_remove(ms, 'poison') || case when x is not null then array[x] else '{}'::text[] end;
      end if;
      return jsonb_build_object('floor', n, 'mechs', to_jsonb(ms), 'boss', true, 'fx', gfx, 'ebb', coalesce((w ->> 'ebb_next')::boolean, false));
    end if;
    for i in 1 .. 12 loop
      ms := array(select q from (select q, -ln(greatest(random(), 1e-9)) / (case when q = any(wkm) then (ru ->> 'week_w')::numeric else 1 end) wt
          from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' in ('room', 'stairs') and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n
            and (q <> 'slide' or not (n + 2 > (ru ->> 'bottom')::int or (n + 1) % 10 = 0 or (n + 2) % 10 = 0 or (n + 1) % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int or (n + 2) % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int))) a order by wt limit 1)
        || array(select q from (select q, -ln(greatest(random(), 1e-9)) / (case when q = any(wkm) then (ru ->> 'week_w')::numeric else 1 end) wt
          from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n) a order by wt limit k);
      if n < (ru -> 'hard' ->> 'free_below')::int and exists (select 1 from jsonb_array_elements(ru -> 'tangles') g
        where (g ->> 'hard')::boolean and g ->> 'a' = any(ms) and g ->> 'b' = any(ms)) then continue; end if;
      exit;
    end loop;
    k := coalesce(array_length(ms, 1), 0);
    if k >= 2 and n >= (ru -> 'hard' ->> 'from')::int and random() * 100 < (ru -> 'hard' ->> 'pct')::numeric then
      select g into hard from jsonb_array_elements(ru -> 'tangles') g where (g ->> 'hard')::boolean order by random() limit 1;
      ms := array[hard ->> 'a', hard ->> 'b'] || array(select q from unnest(ms) q where q not in (hard ->> 'a', hard ->> 'b')
        and not (ru -> 'mechs' -> q ->> 'kind' = 'room' and 'room' in (ru -> 'mechs' -> (hard ->> 'a') ->> 'kind', ru -> 'mechs' -> (hard ->> 'b') ->> 'kind')));
      ms := ms[1:k];
    end if;
    gfx := public.world_well_fx_roll(ru, n);
    if gfx ? 'seal' and 'poison' = any(ms) then
      select q into x from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and not q = any(ms) and q <> 'poison' and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n order by random() limit 1;
      ms := array_remove(ms, 'poison') || case when x is not null then array[x] else '{}'::text[] end;
    end if;
    if 'fork' = any(ms) then
      select q into x from jsonb_object_keys(ru -> 'mechs') q where ru -> 'mechs' -> q ->> 'kind' = 'fight' and not q = any(ms) and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n order by random() limit 1;
      alt := array_remove(ms, 'fork') || x;
    end if;
    return jsonb_build_object('floor', n, 'ebb', coalesce((w ->> 'ebb_next')::boolean, false), 'mechs', to_jsonb(array_remove(ms, 'fork')), 'alt', case when alt is not null then to_jsonb(alt) end, 'fx', gfx,
      'week', (select coalesce(jsonb_agg(q), '[]'::jsonb) from unnest(ms) q where q = any(wkm)));
  end if;

  if p_step = 'enter' then
    perform public.world_well_fallen(p_run, (p_arg ->> 'floor')::int);
    t := p_arg;
    n := (t ->> 'floor')::int;
    w := (w - 'trap' - 'lock' - 'mimic' - 'boxes' - 'mim' - 'next' - 'acts' - 'revived' - 'shown' - 'reveal' - 'called' - 'boss' - 'rest' - 'skip' - 'pz' - 'more' - 'lost' - 'gm' - 'failed'
          - 'fx' - 'fought' - 'lure' - 'danger' - 'chest' - 'pick' - 'traps_off' - 'ebb' - 'ebb_next')
      || jsonb_build_object('ebb', coalesce((t ->> 'ebb')::boolean, false), 'fx', coalesce(t -> 'fx', '[]'::jsonb), 'floor', n, 'mechs', case when coalesce((t ->> 'hard')::boolean, false) then t -> 'alt' else coalesce(t -> 'mechs', '[]'::jsonb) end,
        'hard', coalesce((t ->> 'hard')::boolean, false), 'off', '[]'::jsonb, 'at', now(), 'boss', coalesce((t ->> 'boss')::boolean, false),
        'rest', coalesce((t ->> 'rest')::boolean, false), 'week', coalesce(t -> 'week', '[]'::jsonb));
    update public.world_bijang_members set well = (well - 'used' - 'offer' - 'cured' - 'swapped' - 'cell' - 'hint' - 'trapped' - 'trap_hit' - 'ps' - 'sf' - 'untied' - 'cur')
        || jsonb_build_object('arm', coalesce(well -> 'arm', '{}'::jsonb) - 'morph' - 'breath' - 'stake', 'trapped', coalesce((well ->> 'trap_hit')::boolean, false),
          'faint', case when coalesce((t ->> 'rest')::boolean, false) or coalesce((well -> 'faint' ->> 'left')::int, 0) <= 1 then null else jsonb_set(well -> 'faint', '{left}', to_jsonb((well -> 'faint' ->> 'left')::int - 1)) end,
          'cur', case when coalesce((t ->> 'rest')::boolean, false) then '{}'::jsonb else (select coalesce(jsonb_object_agg(cz.key, cz.value::int - 1), '{}'::jsonb)
            from jsonb_each_text(coalesce(well -> 'cur', '{}'::jsonb)) cz where cz.value::int > 1) end)
     where run_id = p_run and entered and well ->> 'out' is null;
    ms := array(select jsonb_array_elements_text(w -> 'mechs'));
    lines := jsonb_build_array('— ' || n || '층 —' || case when (w ->> 'boss')::boolean then ' 우두머리 방' when (w ->> 'rest')::boolean then ' 쉬는 방' else '' end
      || case when (w ->> 'hard')::boolean then ' · 어려운 길' else '' end);
    if 'fog' = any(ms) then lines := lines || jsonb_build_array('물안개가 짙어 무엇이 도사리는지 알 수 없다.');
    else for x in select unnest(ms) loop lines := lines || jsonb_build_array(ru -> 'mechs' -> x ->> 'hint'); end loop; end if;
    if (w ->> 'rest')::boolean then
      update public.world_characters c set health = least(100, c.health + (ru -> 'rest' ->> 'hp')::int), spiritual_power = least(100, c.spiritual_power + (ru -> 'rest' ->> 'sp')::int), updated_at = now()
        from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and c.owner_id = b.owner_id and c.downed_at is null;
      lines := lines || jsonb_build_array('맑은 물이 고인 쉼터다. 모두 숨을 돌렸다(체력·영력 +' || (ru -> 'rest' ->> 'hp') || ', 걸린 우물 상태가 풀렸다).');
      if coalesce((w ->> 'grow')::int, 0) > 0 then
        w := w || jsonb_build_object('grow', greatest(0, (w ->> 'grow')::int - (ru -> 'grow' ->> 'rest')::int));
        lines := lines || jsonb_build_array('맑은 물에 불어난 물살이 가라앉았다(층마다 더 걸리는 수법 ' || (w ->> 'grow') || ').');
      end if;
      update public.world_bijang_members b set well = b.well || jsonb_build_object('tk', coalesce((b.well ->> 'tk')::int, 0) + public.world_well_got(b.owner_id, n, false, false))
       where b.run_id = p_run and b.entered and b.well ->> 'out' is null;
      update public.world_bijang_members b set well = b.well || jsonb_build_object('blade', s.blade, 'armor', s.armor)
       from public.world_well_state s where b.run_id = p_run and b.entered and b.well ->> 'out' is null and s.owner_id = b.owner_id;
      lines := lines || coalesce((select jsonb_agg(c.character_name || '의 ' || case s.got -> 'auto' ->> 'k' when 'blade' then '우물 날' else '우물 갑' end || '이 한 단계 벼려졌다(' || n || '층 처음 넘김).')
        from public.world_bijang_members b join public.world_well_state s on s.owner_id = b.owner_id join public.world_characters c on c.owner_id = b.owner_id
       where b.run_id = p_run and b.entered and b.well ->> 'out' is null and (s.got -> 'auto' ->> 'n')::int = n and s.got -> 'auto' ->> 'k' is not null), '[]'::jsonb);
      w := w || jsonb_build_object('phase', 'rest');
      update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
      perform public.world_bijang_say(p_run, lines);
      perform public.world_well_floor(p_run, 'stairs');
      return null;
    end if;
    num := public.world_well_num(ru, (w ->> 'floor')::int);
    if not (w ->> 'boss')::boolean and 'trap' = any(ms) then
      w := w || jsonb_build_object('phase', 'trap', 'trap', jsonb_build_object('cells', (select jsonb_agg(c) from (select c from generate_series(1, (num ->> 'trap_cells')::int) c order by random() limit (num ->> 'traps')::int) z),
        'ends', now() + make_interval(secs => (num ->> 'trap_s')::int), 'picks', '{}'::jsonb));
      lines := lines || jsonb_build_array('바닥 돌 ' || (num ->> 'trap_cells') || '칸 · ' || (num ->> 'trap_s') || '초 안에 저마다 한 칸을 고르세요.');
      update public.world_bijang_members b set well = b.well || jsonb_build_object('hint', w -> 'trap' -> 'cells' -> 0)
       where b.run_id = p_run and b.entered and b.well ->> 'out' is null
         and coalesce((public.world_combat_stats(b.owner_id) -> 'stats' ->> 'agility')::numeric, 0) + coalesce((public.world_combat_stats(b.owner_id) -> 'stats' ->> 'perception')::numeric, 0) >= (num ->> 'trap_agile')::numeric;
    elsif not (w ->> 'boss')::boolean and 'lock' = any(ms) then
      w := w || jsonb_build_object('phase', 'lock', 'lock', jsonb_build_object('found', 0, 'tries', 0, 'ends', case when 'suffocate' = any(ms) then now() + make_interval(secs => (num ->> 'lock_s')::int) end));
    elsif not (w ->> 'boss')::boolean and 'mimic' = any(ms) then
      w := w || jsonb_build_object('phase', 'mimic', 'mimic', jsonb_build_object('is', random() * 100 < (num ->> 'mimic')::numeric, 'seen', '{}'::jsonb,
        'tries', case when (select count(*) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) = 2 then 2 else 1 end));
    elsif not (w ->> 'boss')::boolean and exists (select 1 from unnest(ms) q where (ru -> 'rooms') ? q) then
      select q into x from unnest(ms) q where (ru -> 'rooms') ? q limit 1;
      tg_on := array(select g ->> 'k' from jsonb_array_elements(ru -> 'tangles') g where g ->> 'a' = any(ms) and g ->> 'b' = any(ms));
      cnt := (select count(*) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null);
      sn := case x
        when 'sluice' then jsonb_build_object('step', 0, 'rise', 0, 'heard', '{}'::jsonb,
          'sec', jsonb_build_object('order', (select jsonb_agg(g order by random()) from generate_series(1, (num ->> 'gates')::int) g)))
        when 'tablet' then jsonb_build_object('names', (select jsonb_agg(z) from (select z from jsonb_array_elements_text(ru -> 'tablet_names') z order by random() limit (num ->> 'names')::int) q),
          'gone', '[]'::jsonb, 'read', '{}'::jsonb, 'sec', jsonb_build_object('true', 1 + floor(random() * (num ->> 'names')::int)::int))
        when 'plates' then jsonb_build_object('need', (select jsonb_build_array(a, cnt + 1 - a) from (select 1 + floor(random() * cnt)::int a) q), 'on', '{}'::jsonb, 'lay', jsonb_build_array(0, 0), 'laid', '[]'::jsonb)
        when 'bridge' then jsonb_build_object('done', '{}'::jsonb, 'pulled', '{}'::jsonb, 'helped', '{}'::jsonb)
        when 'dark' then (select jsonb_build_object('n', (num ->> 'levers')::int, 'pulled', '[]'::jsonb, 'info', '{}'::jsonb, 'felt', '{}'::jsonb,
            'sec', jsonb_build_object('right', a[1], 'traps', jsonb_build_array(a[2], a[3])))
          from (select array_agg(g order by random()) a from generate_series(1, (num ->> 'levers')::int) g) q)
        when 'mirror' then (select jsonb_build_object('step', 0, 'last', null, 'shown', jsonb_agg(case d when 'left' then 'right' when 'right' then 'left' else d end order by o), 'sec', jsonb_build_object('seq', jsonb_agg(d order by o)))
          from (select o, (array['left', 'right', 'up', 'down'])[1 + floor(random() * 4)::int] d
            from generate_series(1, (num ->> 'steps')::int + case when n >= (num ->> 'steps_deep')::int then 1 else 0 end + case when 'shadow_mirror' = any(tg_on) then 1 else 0 end) o) q)
        end;
      w := w || jsonb_build_object('phase', x, 'pz', sn || jsonb_build_object('k', x, 'tries', case when cnt = 2 then 2 else 1 end));
      lines := lines || jsonb_build_array(case x when 'sluice' then '물이 발목까지 스며든다. 수문을 차례대로 당겨야 한다.' when 'tablet' then '돌판의 이름 가운데 하나를 불러야 길이 열린다.'
        when 'plates' then '발판 둘에 무게를 맞춰 서야 문이 열린다.' when 'bridge' then '저마다 디딤돌을 건너야 한다.' when 'dark' then '어둠 속 손잡이 가운데 문을 여는 것을 찾아야 한다.'
        else '물거울 속 그림자의 걸음을 좌우를 바꿔 따라 디뎌야 한다.' end);
    elsif (w ->> 'boss')::boolean then
      w := w || jsonb_build_object('phase', 'fight');
    else
      w := w || jsonb_build_object('phase', 'pickwait');
    end if;
    if not (w ->> 'boss')::boolean then
      cnt := public.world_well_box_n(ru);
      w := w || jsonb_build_object('boxes', (select coalesce(jsonb_agg(public.world_well_box(ru, n, 0, true)), '[]'::jsonb) from generate_series(1, cnt)));
      if cnt > 0 then lines := lines || jsonb_build_array('방 구석에 상자 ' || cnt || '개가 놓여 있다.'); end if;
    end if;
    lines := lines || coalesce((select jsonb_agg('층 효과 · 「' || (ru -> 'floorfx' -> z ->> 'name') || '」 — ' || (ru -> 'floorfx' -> z ->> 'desc')) from jsonb_array_elements_text(w -> 'fx') z), '[]'::jsonb);
    update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
    perform public.world_bijang_say(p_run, lines);
    if w ->> 'phase' = 'pickwait' then
      perform public.world_well_floor(p_run, 'pick');
      return null;
    end if;
    if w ->> 'phase' = 'fight' then
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('boss', (w ->> 'boss')::boolean));
    end if;
    return null;
  end if;

  if p_step = 'pick' then
    n := (w ->> 'floor')::int;
    select (c ->> 1)::int into k from jsonb_array_elements(ru -> 'pick' -> 'n') c where (c ->> 0)::int <= n order by (c ->> 0)::int desc limit 1;
    if coalesce((w ->> 'ebb')::boolean, false) then k := greatest(1, k - 1); end if;
    select c into t from jsonb_array_elements(ru -> 'pick' -> 'w') c where (c ->> 0)::int <= n order by (c ->> 0)::int desc limit 1;
    gl := '[]'::jsonb;
    for i in 1 .. k loop
      select x.monster_id, x.monster_name, x.kind, x.sg into m from (
          select q.monster_id, q.monster_name, q.kind, public.world_well_sigs(ru, q.monster_name, n, false) sg
            from (select distinct on (y.monster_name) y.* from public.world_region_monsters y
                   where y.role in ('common', 'main') and abs(y.min_level - (1 + 54 * ((((n - 1) % 100) / 10) * 10 + 5) / 100.0)) <= (ru -> 'roster' ->> 'span')::int
                   order by y.monster_name, y.monster_id) q
           order by md5('roster:' || (((n - 1) % 100) / 10) || ':' || q.monster_name) limit (ru -> 'roster' ->> 'n')::int) x
       where not exists (select 1 from jsonb_array_elements(gl) g where g ->> 'name' = x.monster_name)
       order by (i = k and x.sg ->> 'danger' = 'deadly' and not exists (select 1 from jsonb_array_elements(gl) g where g ->> 'danger' <> 'deadly')), -ln(greatest(random(), 1e-9)) / (t ->> case x.sg ->> 'danger' when 'easy' then 1 when 'warn' then 2 else 3 end)::numeric limit 1;
      gl := gl || jsonb_build_array(jsonb_build_object('i', i, 'mon', m.monster_id, 'name', m.monster_name, 'kind', m.kind, 'danger', m.sg ->> 'danger', 'sigd', m.sg,
        'pre', m.sg ->> 'pas' = 'preb' and random() * 100 < (ru -> 'roster' ->> 'preb_now')::numeric));
    end loop;
    w := w || jsonb_build_object('phase', 'pick', 'pick', gl);
    update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array('계단 앞에 파수꾼이 ' || k || '마리 서 있다. 하나를 골라 쓰러뜨리면 계단이 열린다. 누구든 고를 수 있다.'));
    return null;
  end if;

  if p_step = 'spawn' then
    for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null
       and not public.world_pfight_ready(b.owner_id, ru ->> 'region') loop
      perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', case when exists (select 1 from public.world_characters c
        where c.owner_id = m.owner_id and (c.health <= 0 or c.downed_at is not null)) then 'down' else 'gone' end));
    end loop;
    select array_agg(b.owner_id order by b.joined_at) into mates from public.world_bijang_members b
     where b.run_id = p_run and b.entered and b.well ->> 'out' is null and public.world_pfight_ready(b.owner_id, ru ->> 'region');
    if coalesce(array_length(mates, 1), 0) = 0 then
      if exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' = 'down' and (b.well ->> 'down_floor')::int = (w ->> 'floor')::int) then
        perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 모두 쓰러져 우물을 빠져나왔다.'));
        return null;
      end if;
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'away', 'line', '싸울 수 있는 사람이 없어 우물을 빠져나왔다.'));
      return null;
    end if;
    lead := case when r.leader_id = any(mates) then r.leader_id else mates[1] end;
    rk := case when coalesce((p_arg ->> 'boss')::boolean, false) then 'guardian' else 'elite' end;
    gk := coalesce(p_arg ->> 'gk', p_arg ->> 'mult', case when rk = 'guardian' then 'boss' else 'elite' end);
    if coalesce((p_arg ->> 'fail')::boolean, false) then w := w || '{"failed": true}'::jsonb; end if;
    n := coalesce((w ->> 'floor')::int, 1);
    select * into mon from public.world_region_monsters x where case when p_arg ? 'mon' then x.monster_id = p_arg ->> 'mon'
       else abs(x.min_level - (1 + 54 * least(n, (ru ->> 'bottom')::int) / (ru ->> 'bottom')::numeric)) <= (ru -> 'pool' ->> 'span')::int and case when rk = 'guardian' then x.role = 'guardian' else x.role in ('common', 'main') end end
     order by case when rk = 'guardian' and not p_arg ? 'mon' then md5('boss:' || (n / 10) || ':' || x.monster_name) end,
       -ln(greatest(random(), 1e-9)) / (1 + case when n >= (dep ->> 'gim_from')::int then (dep ->> 'gim_w')::numeric
       * (select count(*) from public.world_monster_gimmicks g where g.kind_key = x.kind and (dep -> 'gim_types') ? g.gtype) else 0 end) limit 1;
    sn := null;
    if gk in ('elite', 'boss') then
      sn := coalesce(nullif(p_arg -> 'sigd', 'null'::jsonb), public.world_well_sigs(ru, mon.monster_name, n, rk = 'guardian'));
      gl := sn -> 'list';
      gkc := (ru -> 'gk' -> gk) || jsonb_build_object('limit', (select coalesce(sum(1 + coalesce((ru -> 'gm' -> q ->> 'span')::int, 1)), 0)::int from jsonb_array_elements_text(gl) q) + (ru -> 'gk' -> gk ->> 'limit')::int - 2);
    else
      gkc := ru -> 'gk' -> case when ru -> 'gk' ? gk then gk when gk = 'mimic_b' or gk ~ '^[0-9.]+$' then 'mimic' else 'gate' end;
      select jsonb_agg(q) into gl from (select q from jsonb_array_elements_text(gkc -> 'pool') q order by random() limit (gkc ->> 'n')::int) z;
    end if;
    if gl is null or jsonb_array_length(gl) = 0 then w := w - 'gm';
    else
      w := w || jsonb_build_object('gm', jsonb_build_object('kind', case when ru -> 'gk' ? gk then gk when gk = 'mimic_b' or gk ~ '^[0-9.]+$' then 'mimic' else 'gate' end, 'list', gl, 'i', 0, 'at', 1, 'due', 1 + coalesce((ru -> 'gm' -> (gl ->> 0) ->> 'span')::int, 1), 'limit', (gkc ->> 'limit')::int, 'done', 0, 'acts', '{}'::jsonb,
        'pas', sn ->> 'pas', 'tgt', case when gl ->> 0 = 'wash' or coalesce((ru -> 'gm' -> (gl ->> 0) ->> 'tgt')::boolean, false) then mates[1 + floor(random() * array_length(mates, 1))::int] end));
    end if;
    lv := (ru ->> 'mlv')::int;
    t := ru -> 'guard' -> case when ru -> 'guard' ? gk then gk when rk = 'guardian' then 'boss' else 'elite' end;
    hp := round((70 + lv * 14) * (t ->> 0)::numeric);
    v_atk := round((8 + lv * 1.1) * (t ->> 1)::numeric * (100 + coalesce((p_arg ->> 'atk_pct')::numeric, 0)
      + case when sn ->> 'pas' = 'preb' and coalesce((p_arg ->> 'pre')::boolean, false) then (ru -> 'pas' -> 'preb' ->> 'atk')::numeric else 0 end) / 100);
    num := public.world_well_num(ru, n);
    hp := round(hp * (num ->> 'mon_hp')::numeric / 100 * (case when 'gloom' = any(public.world_well_on(w)) then 1.2 else 1 end)
      * (1 + coalesce((w ->> 'lure')::int, 0) * (num ->> 'lure_hp')::numeric / 100) * coalesce((p_arg ->> 'd_hp')::numeric, 100) / 100);
    v_atk := round(v_atk * (num ->> 'mon_atk')::numeric / 100 * (case when 'gloom' = any(public.world_well_on(w)) then 1.25 else 1 end)
      * (1 + coalesce((w ->> 'lure')::int, 0) * (num ->> 'lure_atk')::numeric / 100) * coalesce((p_arg ->> 'd_atk')::numeric, 100) / 100);
    df := round(lv * 0.6 * case when mon.mechanic_key = 'armored' then 2 else 1 end);
    v_intent := case when mon.mechanic_key = 'ambush' then 'strike' else public.world_battle_intent_k(mon.kind, lv, mon.mechanic_key, 1, rk) end;
    cnt := array_length(mates, 1);
    mul := coalesce((ru -> 'size' -> cnt::text ->> 'hp')::numeric, 1 + (ru -> 'guard' ->> 'join')::numeric * (cnt - 1)) * coalesce((p_arg ->> 'hp_pct')::numeric, 100) / 100;
    v_atk := round(v_atk * coalesce((ru -> 'size' -> cnt::text ->> 'atk')::numeric, 1));
    select character_name into nm from public.world_characters where owner_id = lead;
    insert into public.world_pfights(party_id, region_id, leader_id, monster_id, monster_name, rank, mlevel, base_hp, max_hp, hp, intent, fx, gather_ends, log)
    values (r.party_id, ru ->> 'region', lead, mon.monster_id, case when gk like 'mimic%' then ru -> 'gk' -> 'mimic' ->> 'name' else mon.monster_name end, rk, lv, hp, round(hp * (1 + (ru -> 'guard' ->> 'join')::numeric * (cnt - 1))), greatest(1, round(hp * mul)), v_intent, '{}'::jsonb, now(),
      jsonb_build_array(coalesce(w ->> 'floor', '?') || '층 · ' || case when gk like 'mimic%' then '상자가 입을 쩍 벌리고 덤벼들었다.' else mon.monster_name || '이(가) 길을 막았다.' end || case when w ? 'gm' then ' ' || replace(ru ->> 'gm_hold', '{who}', public.world_josa(gkc ->> 'name', '이', '가')) else '' end))
    returning fight_id into fid;
    foreach u in array mates loop
      insert into public.world_active_encounters(owner_id, region_id, monster_id, current_hp, max_hp, defeated, fled, started_at, updated_at,
        turn_count, analysis_turns, guard_until_turn, node_id, mlevel, atk, def, rank, intent, fx, pfx, log, last_action_at, result)
      select u, ru ->> 'region', mon.monster_id, f2.hp, f2.max_hp, false, false, now(), now(), 0, 0, 0, null, lv, v_atk, df, rk, v_intent, '{}', case when gk like 'mimic%' then jsonb_build_object('well', true, 'name', ru -> 'gk' -> 'mimic' ->> 'name') else '{"well": true}'::jsonb end,
        jsonb_build_array('우물 ' || coalesce(w ->> 'floor', '?') || '층 · ' || case when gk like 'mimic%' then '흉내 상자가' else mon.monster_name || '이(가)' end || ' 일어났다.'), now() - interval '1 second', null
        from public.world_pfights f2 where f2.fight_id = fid
      on conflict (owner_id) do update set region_id = excluded.region_id, monster_id = excluded.monster_id, current_hp = excluded.current_hp,
        max_hp = excluded.max_hp, defeated = false, fled = false, started_at = now(), updated_at = now(), turn_count = 0, analysis_turns = 0,
        guard_until_turn = 0, node_id = null, mlevel = excluded.mlevel, atk = excluded.atk, def = excluded.def, rank = excluded.rank,
        intent = excluded.intent, fx = '{}', pfx = excluded.pfx, log = excluded.log, last_action_at = excluded.last_action_at, result = null;
      insert into public.world_pfight_members(fight_id, owner_id, name) select fid, u, c.character_name from public.world_characters c where c.owner_id = u;
    end loop;
    insert into public.world_bijang_fights(fight_id, run_id, room) values (fid, p_run, coalesce((w ->> 'floor')::int, 0));
    if gk = 'lure' then
      k := hp / 2;
      w := w || jsonb_build_object('lured', jsonb_build_object('phase', w -> 'phase', 'fought', coalesce((w ->> 'fought')::boolean, false)),
        'adds', jsonb_build_object('kind', 'lure', 'r', 1, 'age', 0, 'list', (select coalesce(jsonb_agg(jsonb_build_object('name', q.monster_name, 'h', k, 'hp', k, 'dmg', round(v_atk * (ru -> 'adds' ->> 'lure_atk')::numeric / 100))), '[]'::jsonb)
          from (select x.monster_name from public.world_region_monsters x where abs(x.min_level - lv) <= (ru -> 'pool' ->> 'span')::int and x.role in ('common', 'main') and x.monster_id <> mon.monster_id
            order by random() limit greatest(1, round(((ru -> 'adds' ->> 'lure_min')::int + floor(random() * ((ru -> 'adds' ->> 'lure_max')::int - (ru -> 'adds' ->> 'lure_min')::int + 1))) * least(cnt, 4) / 4.0))::int) q)));
    end if;
    update public.world_bijang_runs set status = 'fight', fight_id = fid, well = w || jsonb_build_object('phase', 'fight', 'fought', gk <> 'lure' or coalesce((w ->> 'fought')::boolean, false)) - 'pick', updated_at = now() where run_id = p_run;
    perform public.world_pfight_start(fid, true);
    insert into public.world_notifications(user_id, kind, title, content, payload)
    select b.owner_id, 'well', '깊은 우물 · ' || coalesce(w ->> 'floor', '?') || '층', case when gk like 'mimic%' then '흉내 상자' else mon.monster_name end || '이(가) 길을 막았습니다. 싸움 화면으로 가세요.', jsonb_build_object('run_id', p_run, 'fight_id', fid)
      from public.world_bijang_members b where b.run_id = p_run and b.owner_id = any(mates) and b.owner_id <> lead;
    return jsonb_build_object('fight_id', fid);
  end if;

  if p_step = 'after' then
    if r.status <> 'fight' or r.fight_id is null then return null; end if;
    select * into f from public.world_pfights where fight_id = r.fight_id;
    if not found then perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', '싸움이 사라져 우물을 빠져나왔다.')); return null; end if;
    if f.status in ('gather', 'fight') then return null; end if;
    for m in select pm.owner_id, pm.out_reason from public.world_pfight_members pm where pm.fight_id = f.fight_id and pm.out_reason in ('down', 'fled', 'gone') loop
      perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', m.out_reason));
    end loop;
    for m in select b.owner_id from public.world_bijang_members b join public.world_characters c on c.owner_id = b.owner_id
     where b.run_id = p_run and b.entered and b.well ->> 'out' is null and (c.health <= 0 or c.downed_at is not null) loop
      perform public.world_well_floor(p_run, 'hurt', jsonb_build_object('uid', m.owner_id, 'dmg', 0));
    end loop;
    if not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 모두 쓰러져 우물을 빠져나왔다.'));
      return null;
    end if;
    if f.status <> 'won' then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'lost', 'line', (w ->> 'floor') || '층에서 모두 쓰러지거나 물러나 우물을 빠져나왔다.'));
      return null;
    end if;
    ms := public.world_well_on(w);
    if 'revive' = any(ms) and f.round_dmg < f.max_hp * (num ->> 'revive_burst')::numeric / 100 and coalesce((w ->> 'revived')::int, 0) < (num ->> 'revive_max')::int
       and not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and coalesce((b.well -> 'arm' ->> 'morph')::boolean, false)) then
      w := w || jsonb_build_object('revived', coalesce((w ->> 'revived')::int, 0) + 1);
      update public.world_bijang_runs set well = w where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array(f.monster_name || '이(가) 물속에서 다시 일어섰다! 마지막에 몰아치지 못했다(' || (w ->> 'revived') || '번째).'));
      perform public.world_well_floor(p_run, 'spawn', jsonb_build_object('boss', (w ->> 'boss')::boolean, 'mon', f.monster_id,
        'hp_pct', case when 'drought' = any(ms) then (num ->> 'revive_dry_hp')::int else (num ->> 'revive_hp')::int end));
      return null;
    end if;
    if w ? 'lured' then
      update public.world_bijang_runs set well = (w - 'lured' - 'adds') || jsonb_build_object('phase', w -> 'lured' -> 'phase', 'fought', w -> 'lured' -> 'fought'),
        status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
      perform public.world_bijang_say(p_run, jsonb_build_array('덫에 몰려든 무리를 모두 물리쳤다.'));
      return null;
    end if;
    if w ? 'mim' then
      x := w -> 'boxes' -> ((w -> 'mim' ->> 'i')::int) ->> 't';
      update public.world_bijang_runs set well = (w - 'mim') || jsonb_build_object('phase', w -> 'mim' -> 'phase', 'fought', w -> 'mim' -> 'fought')
          || case when w -> 'mim' ? 'pick' then jsonb_build_object('pick', w -> 'mim' -> 'pick') else '{}'::jsonb end,
        status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
      update public.world_bijang_members set well = well || jsonb_build_object('offer', public.world_well_chest_offer(ru, x, (w ->> 'floor')::int),
        'tk', coalesce((well ->> 'tk')::int, 0) + coalesce((ru -> 'chest' -> 'tk' ->> x)::int, 0),
        'aura', least((ru -> 'aura' ->> 'max')::int, coalesce((well ->> 'aura')::int, 0) + coalesce((ru -> 'chest' -> 'aura' ->> x)::int, 0)))
       where run_id = p_run and entered and well ->> 'out' is null;
      perform public.world_bijang_say(p_run, jsonb_build_array('흉내 상자를 쓰러뜨렸다. 뱃속에서 ' || (ru -> 'chest' -> 'names' ->> x) || '의 보물이 쏟아졌다(징표 +' || coalesce(ru -> 'chest' -> 'tk' ->> x, '0') || ').'));
      return null;
    end if;
    if coalesce((w -> 'chest' ->> 'mimic')::boolean, false) then
      w := jsonb_set(w, '{chest,mimic}', 'false') || jsonb_build_object('phase', 'chest');
      update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
      update public.world_bijang_members set well = well || jsonb_build_object('offer', public.world_well_chest_offer(ru, 'gold', (w ->> 'floor')::int),
        'tk', coalesce((well ->> 'tk')::int, 0) + coalesce((ru -> 'chest' -> 'tk' ->> 'gold')::int, 0),
        'aura', least((ru -> 'aura' ->> 'max')::int, coalesce((well ->> 'aura')::int, 0) + (ru -> 'chest' -> 'aura' ->> 'gold')::int))
       where run_id = p_run and entered and well ->> 'out' is null;
      perform public.world_bijang_say(p_run, jsonb_build_array('흉내 상자를 쓰러뜨렸다. 뱃속에서 금 상자의 보물이 쏟아졌다.'));
      return null;
    end if;
    perform public.world_well_floor(p_run, 'clear');
    return null;
  end if;

  if p_step = 'clear' and coalesce((p_arg ->> 'lost')::boolean, false) then
    n := (w ->> 'floor')::int;
    gr := least((ru -> 'grow' ->> 'max')::int, coalesce((w ->> 'grow')::int, 0) + (ru -> 'grow' ->> 'fail')::int);
    w := w || jsonb_build_object('phase', 'chest', 'slid', true, 'floor', n - 1, 'grow', gr);
    update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
    update public.world_bijang_members set well = well - 'offer' - 'extra' where run_id = p_run and entered and well ->> 'out' is null;
    gl := public.world_well_floor(p_run, 'cursed', '{"free": true}'::jsonb);
    perform public.world_bijang_say(p_run, jsonb_build_array('물길을 잘못 들어 길을 잃었다. 같은 깊이(' || n || '층)를 한 번 더 지나야 한다.',
      '헤맨 물살이 불어난다 — 이 바퀴 동안 층마다 수법이 ' || gr || '개 더 걸린다.') || (gl -> 'lines'));
    if (gl ->> 'over')::boolean then
      perform public.world_well_floor(p_run, 'end', gl -> 'end');
      return null;
    end if;
    perform public.world_well_floor(p_run, 'stairs');
    return null;
  end if;

  if p_step = 'curse' then
    k := 0;
    for m in select b.owner_id, b.name, b.well from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null
       and (p_arg ->> 'uid' is null or b.owner_id = (p_arg ->> 'uid')::uuid) loop
      x := p_arg ->> 'k';
      if ru -> 'curses' ? x then
        update public.world_bijang_members set well = well || jsonb_build_object('cur', coalesce(well -> 'cur', '{}'::jsonb) || jsonb_build_object(x, (ru -> 'curses' -> x ->> 'floors')::int))
         where run_id = p_run and owner_id = m.owner_id;
        lines := lines || jsonb_build_array(m.name || ' · 「' || (ru -> 'curses' -> x ->> 'name') || '」에 걸렸다.');
      elsif x = 'lose_tool' and jsonb_array_length(coalesce(m.well -> 'hand', '[]'::jsonb)) > 0 then
        select h.x, h.o into nm, i from jsonb_array_elements_text(m.well -> 'hand') with ordinality h(x, o) order by random() limit 1;
        update public.world_bijang_members set well = jsonb_set(well, '{hand}', (select coalesce(jsonb_agg(z.x order by z.o), '[]'::jsonb) from jsonb_array_elements_text(well -> 'hand') with ordinality z(x, o) where z.o <> i))
         where run_id = p_run and owner_id = m.owner_id;
        lines := lines || jsonb_build_array(m.name || ' · 손에 든 ' || (ru -> 'tools' -> nm ->> 'name') || '을(를) 물에 놓쳤다.');
      elsif x = 'lose_aura' then
        update public.world_bijang_members set well = well || jsonb_build_object('aura', greatest(0, coalesce((well ->> 'aura')::int, 0) - 1)) where run_id = p_run and owner_id = m.owner_id;
        lines := lines || jsonb_build_array(m.name || ' · 우물 기운 한 겹이 물에 씻겨 나갔다.');
      end if;
    end loop;
    if p_arg ->> 'k' = 'more' then
      update public.world_bijang_runs set well = well || jsonb_build_object('more', coalesce((well ->> 'more')::int, 0) + 1) where run_id = p_run;
      lines := lines || jsonb_build_array('물이 어지러워져 다음 층에 수법 하나가 더 걸린다.');
    end if;
    if p_arg ->> 'k' in ('more', 'lose_aura') and not coalesce((p_arg ->> 'nofail')::boolean, false) then update public.world_bijang_runs set well = well || '{"failed": true}'::jsonb where run_id = p_run; end if;
    if jsonb_array_length(lines) > 0 then perform public.world_bijang_say(p_run, lines); end if;
    return null;
  end if;

  if p_step = 'cursed' then
    if coalesce((p_arg ->> 'free')::boolean, false) then
      for i in 1 .. coalesce((ru -> 'curse_cap' ->> 'clear_floor')::int, 0) loop
        select z.key into x from public.world_bijang_members b, jsonb_each_text(coalesce(b.well -> 'cur', '{}'::jsonb)) z
         where b.run_id = p_run and b.entered and b.well ->> 'out' is null and ru -> 'curses' ? z.key
         group by z.key order by min(z.value::int), random() limit 1;
        exit when not found;
        update public.world_bijang_members set well = well || jsonb_build_object('cur', (well -> 'cur') - x)
         where run_id = p_run and entered and well ->> 'out' is null and coalesce(well -> 'cur', '{}'::jsonb) ? x;
        lines := lines || jsonb_build_array('가장 오래 걸려 있던 「' || (ru -> 'curses' -> x ->> 'name') || '」이(가) 풀렸다.');
      end loop;
    end if;
    cnt := (select count(distinct z) from public.world_bijang_members b, jsonb_object_keys(coalesce(b.well -> 'cur', '{}'::jsonb)) z
      where b.run_id = p_run and b.entered and b.well ->> 'out' is null and ru -> 'curses' ? z);
    return jsonb_build_object('n', cnt, 'cap', (ru -> 'curse_cap' ->> 'n')::int, 'over', cnt >= (ru -> 'curse_cap' ->> 'n')::int, 'lines', lines,
      'end', jsonb_build_object('result', 'lost', 'line', '우물 상태가 ' || (ru -> 'curse_cap' ->> 'n') || '겹 쌓여 이름이 흐려졌다. 모두 우물 밖으로 떠밀려 나왔다.'));
  end if;

  if p_step = 'clear' then
    n := (w ->> 'floor')::int;
    if not coalesce((w ->> 'boss')::boolean, false) and not coalesce((w ->> 'fought')::boolean, false) and not coalesce((w ->> 'rest')::boolean, false) then
      perform public.world_well_floor(p_run, 'pick');
      return null;
    end if;
    num := public.world_well_num(ru, n);
    i := coalesce((ru -> 'pick' -> 'dangers' -> (w ->> 'danger') ->> 'chest')::int, 0) + case when (w ->> 'boss')::boolean then 1 else 0 end;
    x := null;
    if i > 0 and not coalesce((w ->> 'slid')::boolean, false) and jsonb_array_length(coalesce(w -> 'boxes', '[]'::jsonb)) < jsonb_array_length(ru -> 'chest' -> 'place') - 1 then
      t := public.world_well_box(ru, n, i, false);
      x := t ->> 't';
      w := w || jsonb_build_object('boxes', coalesce(w -> 'boxes', '[]'::jsonb) || jsonb_build_array(t));
    end if;
    lines := jsonb_build_array(n || '층을 넘겼다.');
    if 'brim' = any(public.world_well_on(w)) then
      update public.world_characters c set health = least(100, c.health + round((num ->> 'brim')::numeric * case when 'dry' = any(public.world_well_on(w)) then 0.5 else 1 end)), updated_at = now()
        from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null and c.owner_id = b.owner_id and c.downed_at is null and c.health > 0 and not coalesce(b.well -> 'cur', '{}'::jsonb) ? 'grudge';
      lines := lines || jsonb_build_array('넘치는 샘물에 모두 숨을 돌렸다.');
    end if;
    if x is not null then lines := lines || jsonb_build_array('계단 곁에 ' || (ru -> 'chest' -> 'names' ->> x) || '가 놓여 있다.'); end if;
    if coalesce((w ->> 'failed')::boolean, false) then
      gr := least((ru -> 'grow' ->> 'max')::int, coalesce((w ->> 'grow')::int, 0) + (ru -> 'grow' ->> 'fail')::int);
      w := w || jsonb_build_object('grow', gr);
      lines := lines || jsonb_build_array('실수로 흐트러진 물살이 불어난다 — 이 바퀴 동안 층마다 수법이 ' || gr || '개 더 걸린다(쉬는 방에서 가라앉음).');
    end if;
    gl := public.world_well_floor(p_run, 'cursed', '{"free": true}'::jsonb);
    lines := lines || (gl -> 'lines');
    for m in select b.* from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
      t := m.well;
      tk := public.world_well_got(m.owner_id, n, coalesce((w ->> 'boss')::boolean, false), jsonb_array_length(coalesce(w -> 'week', '[]'::jsonb)) > 0);
      t := t || (select jsonb_build_object('blade', s.blade, 'armor', s.armor) from public.world_well_state s where s.owner_id = m.owner_id);
      if (w ->> 'boss')::boolean then
        t := t || jsonb_build_object('aura', least((ru -> 'aura' ->> 'max')::int, coalesce((t ->> 'aura')::int, 0) + 1));
        update public.world_well_state set lap = lap || jsonb_build_object('stone', greatest(coalesce((lap ->> 'stone')::int, 0), n)), updated_at = now() where owner_id = m.owner_id;
      end if;
      if (w ->> 'hard')::boolean then t := t || jsonb_build_object('aura', least((ru -> 'aura' ->> 'max')::int, coalesce((t ->> 'aura')::int, 0) + 1)); end if;
      t := t || jsonb_build_object('tk', coalesce((t ->> 'tk')::int, 0) + tk, 'deep', n,
        'extra', case when (w ->> 'hard')::boolean then 1 else 0 end);
      update public.world_bijang_members set well = t where run_id = p_run and owner_id = m.owner_id;
      psize := (select count(*) from public.world_bijang_members b2 where b2.run_id = p_run and b2.entered);
      insert into public.world_well_records(week, owner_id, size, floor) values (wk, m.owner_id, psize, n)
        on conflict (week, owner_id, size) do update set floor = greatest(public.world_well_records.floor, excluded.floor), at = case when excluded.floor > public.world_well_records.floor then now() else public.world_well_records.at end;
      update public.world_well_state set deep = greatest(deep, n), best = best || jsonb_build_object(psize::text, greatest(coalesce((best ->> psize::text)::int, 0), n)), updated_at = now()
       where owner_id = m.owner_id;
    end loop;
    if (w ->> 'boss')::boolean then lines := lines || jsonb_build_array('우두머리를 쓰러뜨렸다 · 우물 기운 한 겹 · ' || n || '층 쉼돌에 이름을 새겼다.'); end if;
    if (w ->> 'hard')::boolean then lines := lines || jsonb_build_array('어려운 길을 넘겨 우물 기운 한 겹을 얻었다.'); end if;
    lines := lines || coalesce((select jsonb_agg(c.character_name || '의 ' || case s.got -> 'auto' ->> 'k' when 'blade' then '우물 날' else '우물 갑' end || '이 한 단계 벼려졌다(' || n || '층 처음 넘김).')
      from public.world_bijang_members b join public.world_well_state s on s.owner_id = b.owner_id join public.world_characters c on c.owner_id = b.owner_id
     where b.run_id = p_run and b.entered and b.well ->> 'out' is null and (s.got -> 'auto' ->> 'n')::int = n and s.got -> 'auto' ->> 'k' is not null), '[]'::jsonb);
    perform public.world_bijang_say(p_run, lines);
    perform public.world_title_award_check(b.owner_id, 'well'), public.world_well_award(b.owner_id) from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null;
    if n >= (ru ->> 'bottom')::int then
      perform public.world_well_floor(p_run, 'end', jsonb_build_object('result', 'bottom', 'line', '우물 바닥에 닿았다!'));
      return null;
    end if;
    if (gl ->> 'over')::boolean then
      perform public.world_well_floor(p_run, 'end', gl -> 'end');
      return null;
    end if;
    w := w || jsonb_build_object('phase', 'chest', 'slid', false);
    update public.world_bijang_runs set well = w, status = 'room', fight_id = null, updated_at = now() where run_id = p_run;
    perform public.world_well_floor(p_run, 'stairs');
    return null;
  end if;

  if p_step = 'stairs' then
    select * into r from public.world_bijang_runs where run_id = p_run;
    w := r.well;
    t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (w ->> 'floor')::int + 1));
    update public.world_bijang_runs set well = w || jsonb_build_object('next', t), updated_at = now() where run_id = p_run;
    return t;
  end if;

  if p_step = 'out' then
    u := (p_arg ->> 'uid')::uuid;
    select * into m from public.world_bijang_members where run_id = p_run and owner_id = u;
    if not found or m.well ->> 'out' is not null then return null; end if;
    t := m.well;
    tk := coalesce((t ->> 'tk')::int, 0);
    update public.world_bijang_members set well = t || jsonb_build_object('out', coalesce(p_arg ->> 'why', 'exit'), 'paid', tk,
        'down_floor', case when p_arg ->> 'why' = 'down' then (w ->> 'floor')::int end) where run_id = p_run and owner_id = u;
    update public.world_well_state set tokens = tokens + tk,
      lap = case when p_arg ->> 'why' = 'bottom' then lap when p_arg ->> 'why' = 'down' then '{}'::jsonb
        else lap || jsonb_build_object('hand', coalesce(t -> 'hand', '[]'::jsonb), 'aura', coalesce((t ->> 'aura')::int, 0)) end,
      updated_at = now() where owner_id = u;
    if r.fight_id is not null then
      update public.world_pfight_members set out_reason = case when p_arg ->> 'why' = 'down' then 'down' else 'gone' end
       where fight_id = r.fight_id and owner_id = u and out_reason is null;
      update public.world_active_encounters set fled = true, result = coalesce(result, jsonb_build_object('outcome', 'defeat'))
       where owner_id = u and not defeated and not coalesce(fled, false) and coalesce((pfx ->> 'well')::boolean, false);
    end if;
    sn := t -> 'snap';
    if sn is not null and jsonb_typeof(sn) = 'object' then
      update public.world_characters set health = (sn ->> 'hp')::int, mental = (sn ->> 'mn')::int, spiritual_power = (sn ->> 'sp')::int, erosion = (sn ->> 'er')::int,
        erosion_stage = case when (sn ->> 'er')::int >= 80 then 4 when (sn ->> 'er')::int >= 55 then 3 when (sn ->> 'er')::int >= 30 then 2 when (sn ->> 'er')::int >= 10 then 1 else 0 end,
        downed_at = (sn ->> 'down')::timestamptz, updated_at = now() where owner_id = u;
      delete from public.world_character_statuses s where s.owner_id = u and not (public.world_status_rules() -> 'outside') ? s.status_key;
      insert into public.world_character_statuses(status_id, owner_id, status_key, stacks, potency, source_activity, applied_at, expires_at, metadata)
      select x.status_id, u, x.status_key, x.stacks, x.potency, x.source_activity, x.applied_at, x.expires_at, coalesce(x.metadata, '{}'::jsonb)
        from jsonb_populate_recordset(null::public.world_character_statuses, coalesce(sn -> 'st', '[]'::jsonb)) x
       where x.expires_at > now() and not (public.world_status_rules() -> 'outside') ? x.status_key
      on conflict (status_id) do nothing;
    end if;
    perform public.world_bijang_say(p_run, jsonb_build_array(m.name || case p_arg ->> 'why' when 'down' then '이(가) 쓰러져 우물에서 빠졌다. 이 바퀴의 쉼돌·도구·기운이 흩어졌다.' when 'fled' then '이(가) 물러나 우물에서 빠졌다.'
      when 'gone' then '이(가) 자리를 비워 우물에서 빠졌다.' when 'bottom' then ' ·' else '이(가) 우물을 나섰다.' end || case when tk > 0 then ' 우물 징표 ' || tk || '개.' else '' end));
    if coalesce((p_arg ->> 'last')::boolean, true) and not exists (select 1 from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null) then
      perform public.world_well_floor(p_run, 'end', case p_arg ->> 'why'
        when 'down' then jsonb_build_object('result', 'lost', 'line', coalesce(w ->> 'floor', '?') || '층에서 모두 쓰러져 우물을 빠져나왔다.')
        when 'fled' then jsonb_build_object('result', 'lost', 'line', coalesce(w ->> 'floor', '?') || '층에서 모두 물러나 우물을 빠져나왔다.')
        when 'gone' then jsonb_build_object('result', 'away', 'line', '모두 자리를 비워 우물 길이 닫혔다.')
        else jsonb_build_object('result', 'exit', 'line', '모두 우물을 나섰다.') end);
    end if;
    return null;
  end if;

  if p_step = 'hurt' then
    u := (p_arg ->> 'uid')::uuid;
    select * into m from public.world_bijang_members where run_id = p_run and owner_id = u;
    if not found or m.well ->> 'out' is not null then return jsonb_build_object('alive', false); end if;
    select * into ch from public.world_characters where owner_id = u;
    hp := least(100, ch.health) - case when coalesce((p_arg ->> 'room')::boolean, false) then public.world_well_room_dmg(coalesce((p_arg ->> 'dmg')::int, 0), coalesce((m.well ->> 'armor')::int, 0)) else coalesce((p_arg ->> 'dmg')::int, 0) end;
    if hp > 0 and ch.downed_at is null then
      if hp is distinct from ch.health then update public.world_characters set health = hp, updated_at = now() where owner_id = u; end if;
      return jsonb_build_object('alive', true);
    end if;
    if coalesce((m.well -> 'arm' ->> 'feather')::boolean, false) and not coalesce((p_arg ->> 'sure')::boolean, false) then
      update public.world_characters set health = (num ->> 'feather')::int, downed_at = null, updated_at = now() where owner_id = u;
      update public.world_bijang_members set well = jsonb_set(well, '{arm}', (well -> 'arm') - 'feather') where run_id = p_run and owner_id = u;
      perform public.world_bijang_say(p_run, jsonb_build_array(m.name || ' · 되살림 깃이 타올라 다시 일어섰다.'));
      perform public.world_well_faint(p_run, u, m.name);
      return jsonb_build_object('alive', true, 'feather', true);
    end if;
    if public.world_well_lie(p_run, u) then return jsonb_build_object('alive', false, 'fallen', true); end if;
    perform public.world_well_fallen(p_run, null);
    perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', u, 'why', 'down'));
    return jsonb_build_object('alive', false);
  end if;

  if p_step = 'end' then
    if r.status = 'end' then return null; end if;
    perform public.world_well_fallen(p_run, null);
    if p_arg ->> 'result' = 'bottom' then
      for m in select b.* from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
        select * into st from public.world_well_state where owner_id = m.owner_id for update;
        select z into rel from jsonb_array_elements(ru -> 'relics') z where not exists (select 1 from jsonb_array_elements(st.relics) y where y ->> 'k' = z ->> 'k') order by random() limit 1;
        ok := coalesce((w ->> 'start')::int, 1) = 1;
        update public.world_well_state set laps = laps + 1, lap = '{}'::jsonb, box = '[]'::jsonb, got = jsonb_strip_nulls(jsonb_build_object('tbest', got -> 'tbest')),
          relics = case when rel is null then relics else relics || jsonb_build_array(jsonb_build_object('k', rel ->> 'k', 'lap', laps + 1, 'at', now())) end,
          dash = dash + case when ok then 1 else 0 end,
          marks = (select coalesce(jsonb_agg(distinct q), '[]'::jsonb) from (select jsonb_array_elements_text(marks) q
            union all select 'dash' where ok union all select 'dash_solo' where ok and (w ->> 'size')::int = 1
            union all select 'dash0' where ok and coalesce((m.well ->> 'aura0')::boolean, false)) z),
          updated_at = now() where owner_id = m.owner_id;
        perform public.world_bijang_say(p_run, jsonb_build_array(m.name || ' · 바닥에서 ' || coalesce(rel ->> 'name', '아무것도') || '을(를) 건졌다. 우물이 처음으로 돌아간다.'));
        perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', 'bottom', 'last', false));
        perform public.world_title_award_check(m.owner_id, 'well');
        perform public.world_well_award(m.owner_id);
      end loop;
    end if;
    for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.entered and b.well ->> 'out' is null loop
      perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', case when p_arg ->> 'result' = 'lost' then 'down' else 'exit' end, 'last', false));
    end loop;
    update public.world_bijang_runs set status = 'end', result = p_arg ->> 'result', fight_id = null, ended_at = now(), updated_at = now(),
      well = well || jsonb_build_object('phase', 'end') where run_id = p_run;
    perform public.world_bijang_say(p_run, jsonb_build_array(p_arg ->> 'line'));
    insert into public.world_notifications(user_id, kind, title, content, payload)
    select b.owner_id, 'well', '깊은 우물', (p_arg ->> 'line') || ' 우물 징표 ' || coalesce((b.well ->> 'paid')::int, 0) || '개를 받았습니다.', jsonb_build_object('run_id', p_run, 'result', p_arg ->> 'result')
      from public.world_bijang_members b where b.run_id = p_run and b.entered and b.owner_id is distinct from public.fn_owner_auth_uid();
    return null;
  end if;
  return null;
end $f$;

create or replace function public.world_well_fallen(p_run uuid, p_floor int)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare m record;
begin
  for m in select b.owner_id from public.world_bijang_members b where b.run_id = p_run and b.well ->> 'out' = 'fallen'
      and (p_floor is null or coalesce((b.well ->> 'fell')::int, 0) < p_floor) loop
    update public.world_bijang_members set well = (well - 'out') - 'fell' where run_id = p_run and owner_id = m.owner_id;
    perform public.world_well_floor(p_run, 'out', jsonb_build_object('uid', m.owner_id, 'why', 'down', 'last', false));
  end loop;
end $f$;

create or replace function public.world_well_lie(p_run uuid, p_uid uuid)
 returns boolean language plpgsql security definer set search_path = public, pg_temp as $f$
declare r record; m record;
begin
  select * into r from public.world_bijang_runs where run_id = p_run;
  select * into m from public.world_bijang_members where run_id = p_run and owner_id = p_uid;
  if not found or m.well ->> 'out' is not null or coalesce(current_setting('yh.well_wipe', true), '') = '1' then return false; end if;
  if not exists (select 1 from public.world_bijang_members b join public.world_characters c on c.owner_id = b.owner_id
    where b.run_id = p_run and b.entered and b.well ->> 'out' is null and b.owner_id <> p_uid and c.health > 0 and c.downed_at is null) then return false; end if;
  update public.world_bijang_members set well = well || jsonb_build_object('out', 'fallen', 'fell', (r.well ->> 'floor')::int) where run_id = p_run and owner_id = p_uid;
  update public.world_characters set health = 1, downed_at = null, updated_at = now() where owner_id = p_uid;
  if r.fight_id is not null then
    update public.world_pfight_members set out_reason = 'down' where fight_id = r.fight_id and owner_id = p_uid and out_reason is null;
    update public.world_active_encounters set fled = true, result = coalesce(result, jsonb_build_object('outcome', 'defeat'))
     where owner_id = p_uid and not defeated and not coalesce(fled, false) and coalesce((pfx ->> 'well')::boolean, false);
  end if;
  perform public.world_bijang_say(p_run, jsonb_build_array(m.name || '이(가) 쓰러져 물가에 누웠다. 싸움이 끝난 뒤 이 층을 넘기기 전에 일으켜야 한다.'));
  perform public.world_well_faint(p_run, p_uid, m.name);
  return true;
end $f$;
revoke all on function public.world_well_lie(uuid, uuid) from public, anon, authenticated;
