create or replace function public.world_bot_gg_step(p_v int, p_a text, p_max int) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select case p_a when 'attack' then least(p_max, p_v + 1) when 'deal' then greatest(0, p_v - 5) else p_v end $f$;
select pg_temp.yh_share('public.world_bot_gg_step(int, text, int)');

create or replace function public.world_bot_gg_reach(p_v int, p_r int, p_max int) returns jsonb
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$
  with recursive w(n, v, atk, first, pri) as (
    select 0, p_v, 0, null::text, 0
    union all
    select w.n + 1, public.world_bot_gg_step(w.v, a.a, p_max), w.atk + case when a.a = 'attack' then 1 else 0 end, coalesce(w.first, a.a),
      case when w.first is null then a.p else w.pri end
      from w cross join (values ('attack', 0), ('deal', 1), ('guard', 2)) a(a, p) where w.n < p_r
  ), b as (
    select distinct on (v) v, atk, first from w where n = p_r order by v, atk desc, pri
  )
  select coalesce(jsonb_object_agg(v::text, jsonb_build_array(atk, first)), '{}'::jsonb) from b
$f$;
select pg_temp.yh_share('public.world_bot_gg_reach(int, int, int)');

create or replace function public.world_bot_gg_pred(p_m public.world_gw_members, p_r int, p_max int) returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare v int := coalesce(p_m.gval, 0); a text := coalesce(p_m.act ->> 'a', case when p_m.bot is null then 'attack' else 'guard' end); p int := p_m.pos;
begin
  if p_m.act ? 'm' and (p_m.act ->> 'm')::int = any (public.world_gg_nb(p_m.pos)) then p := (p_m.act ->> 'm')::int; end if;
  v := public.world_bot_gg_step(v, a, p_max);
  if p_m.bot is null and p_r > 1 then v := least(p_max, v + p_r - 1); end if;
  return jsonb_build_object('pos', p, 'v', v);
end $f$;
select pg_temp.yh_share('public.world_bot_gg_pred(public.world_gw_members, int, int)');

create or replace function public.world_bot_gg_plan(p_fight uuid) returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; rb jsonb; h jsonb; cells int[]; r int; mx int; x public.world_gw_members%rowtype; pr jsonb;
  hum_v int := 0; covered int[] := '{}'; bots uuid[] := '{}'; bpos int[] := '{}'; bval int[] := '{}'; asg jsonb := '{}'; c int; i int; best int; bd int;
  ab uuid[] := '{}'; ac int[] := '{}'; rs jsonb[] := '{}'; need int; nadue int; kneed int; k1 text; k2 text; k3 text; sc int; bs int := -1; pick text[]; nb int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  rb := public.world_boss_fight_rules(p_fight) -> 'board'; mx := coalesce((rb ->> 'max')::int, 9);
  select e into h from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'ledger' limit 1;
  if h is null then return null; end if;
  cells := array(select jsonb_array_elements_text(h -> 'cells')::int);
  r := greatest(0, (h ->> 'left')::int) + 1;
  select count(*) into nadue from public.world_gw_members where fight_id = p_fight
    and ((bot is null and out_rounds = 0 and not rest) or (bot is not null and out_rounds <= r - 1));
  kneed := least(cardinality(cells), nadue);
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and (not rest or bot is not null) order by joined_at, owner_id loop
    if x.bot is null then
      pr := public.world_bot_gg_pred(x, r, mx);
      if (pr ->> 'pos')::int = any (cells) then hum_v := hum_v + (pr ->> 'v')::int; covered := covered || (pr ->> 'pos')::int; end if;
    else
      bots := bots || x.owner_id; bpos := bpos || x.pos::int; bval := bval || coalesce(x.gval, 0)::int;
    end if;
  end loop;
  foreach c in array cells loop
    if c = any (covered) then continue; end if;
    for i in 1 .. coalesce(cardinality(bots), 0) loop
      if bpos[i] = c and not (bots[i] = any (ab)) then
        ab := ab || bots[i]; ac := ac || c; rs := rs || public.world_bot_gg_reach(bval[i], r, mx); covered := covered || c; exit;
      end if;
    end loop;
  end loop;
  foreach c in array cells loop
    if c = any (covered) then continue; end if;
    best := null; bd := 99;
    for i in 1 .. coalesce(cardinality(bots), 0) loop
      if bots[i] = any (ab) then continue; end if;
      if public.world_gg_dist(bpos[i], c) <= r and public.world_gg_dist(bpos[i], c) < bd then best := i; bd := public.world_gg_dist(bpos[i], c); end if;
    end loop;
    if best is null then continue; end if;
    ab := ab || bots[best]; ac := ac || c; rs := rs || public.world_bot_gg_reach(bval[best], r, mx); covered := covered || c;
  end loop;
  if coalesce(cardinality(covered), 0) < kneed then return jsonb_build_object('ok', false, 'cells', to_jsonb(cells), 'left', h ->> 'left'); end if;
  need := (h ->> 't')::int - hum_v;
  nb := coalesce(cardinality(ab), 0);
  for k1 in select jsonb_object_keys(case when nb >= 1 then rs[1] else '{"0":[0,null]}'::jsonb end) loop
    for k2 in select jsonb_object_keys(case when nb >= 2 then rs[2] else '{"0":[0,null]}'::jsonb end) loop
      for k3 in select jsonb_object_keys(case when nb >= 3 then rs[3] else '{"0":[0,null]}'::jsonb end) loop
        if k1::int + k2::int + k3::int <> need then continue; end if;
        sc := coalesce((rs[1] -> k1 ->> 0)::int, 0) + coalesce((rs[2] -> k2 ->> 0)::int, 0) + coalesce((rs[3] -> k3 ->> 0)::int, 0);
        if sc > bs then bs := sc; pick := array[k1, k2, k3]; end if;
      end loop;
    end loop;
  end loop;
  for i in 1 .. nb loop
    asg := asg || jsonb_build_object(ab[i]::text, jsonb_build_object('cell', ac[i], 'tgt', case when pick is null then null else pick[i]::int end,
      'first', case when pick is null then 'attack' else rs[i] -> pick[i] ->> 1 end));
  end loop;
  return jsonb_build_object('ok', pick is not null, 'cells', to_jsonb(cells), 'left', h ->> 'left', 'who', asg);
end $f$;
select pg_temp.yh_share('public.world_bot_gg_plan(uuid)');

create or replace function public.world_bot_mech_gapgwi(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; rb jsonb; mx int; hz jsonb; h jsonb; closed int[]; plan jsonb; my jsonb;
  cand int; best int; bp numeric; p numeric; col int; lf int; pp int; pm public.world_gw_members%rowtype; cells int[]; d int;
  act jsonb; miss jsonb; need boolean := false; a text; due_bar boolean := false; bar_pend boolean := false; jdue int[] := '{}'; tdue boolean := false;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if f.mode <> 'hard' or me.pos is null then return null; end if;
  rb := public.world_boss_fight_rules(p_fight) -> 'board'; mx := coalesce((rb ->> 'max')::int, 9);
  hz := coalesce(f.board -> 'hz', '[]'::jsonb);
  closed := array(select jsonb_array_elements_text(coalesce(f.board -> 'closed', '[]'::jsonb))::int);
  plan := public.world_bot_gg_plan(p_fight);
  my := case when coalesce((plan ->> 'ok')::boolean, false) then plan -> 'who' -> p_uid::text end;
  if plan is not null then cells := array(select jsonb_array_elements_text(plan -> 'cells')::int); else cells := '{}'; end if;
  for h in select * from jsonb_array_elements(hz) loop
    if h ->> 'k' = 'bargain' then if (h ->> 'left')::int <= 0 then due_bar := true; else bar_pend := true; end if; end if;
  end loop;
  best := me.pos; bp := 1e9;
  foreach cand in array array[me.pos::int] || public.world_gg_nb(me.pos) loop
    col := ((cand - 1) % 5) + 1;
    p := case when cand = me.pos then 0 else 0.5 end;
    if col = any (closed) then p := p + 50; end if;
    for h in select * from jsonb_array_elements(hz) loop
      lf := greatest(0, (h ->> 'left')::int);
      if h ->> 'k' = 'close' and col = (h ->> 'col')::int then p := p + case when lf = 0 then 50 else 8 end; end if;
      if h ->> 'k' = 'judge' and col = (h ->> 'col')::int then p := p + case when lf = 0 then 40 when lf = 1 then 6 else 1 end; end if;
      if h ->> 'k' = 'tether' and p_uid::text in (h ->> 'a', h ->> 'b') then
        select * into pm from public.world_gw_members where fight_id = p_fight and owner_id = case when h ->> 'a' = p_uid::text then (h ->> 'b')::uuid else (h ->> 'a')::uuid end;
        pp := pm.pos;
        if pm.act ? 'm' and (pm.act ->> 'm')::int = any (public.world_gg_nb(pm.pos)) then pp := (pm.act ->> 'm')::int; end if;
        d := public.world_gg_dist(cand, pp);
        if d < (rb -> 'tether' ->> 'dist')::int then p := p + ((rb -> 'tether' ->> 'dist')::int - d) * case when lf = 0 then 15 else 3 end; end if;
      end if;
    end loop;
    if plan is not null then
      lf := greatest(0, (plan ->> 'left')::int);
      if my is not null then
        d := public.world_gg_dist(cand, (my ->> 'cell')::int);
        p := p + case when lf = 0 and d > 0 then 60 when d > lf then 45 else d * 2 end;
      elsif cand = any (cells) then
        p := p + case when lf = 0 and (coalesce(me.gval, 0) > 0 or coalesce((plan ->> 'ok')::boolean, false) is false) then 30 when lf = 0 then 4 else 2 end;
      end if;
    end if;
    if p < bp then bp := p; best := cand; end if;
  end loop;
  for h in select * from jsonb_array_elements(hz) loop
    if (h ->> 'left')::int > 0 then continue; end if;
    if h ->> 'k' = 'judge' then jdue := jdue || (h ->> 'col')::int; need := true; end if;
    if h ->> 'k' = 'close' then need := true; end if;
    if h ->> 'k' = 'tether' and p_uid::text in (h ->> 'a', h ->> 'b') then tdue := true; need := true; end if;
  end loop;
  if my is not null then
    a := my ->> 'first';
    if (plan ->> 'left')::int <= 0 then need := true; end if;
  elsif due_bar then
    a := 'guard'; need := true;
  elsif bar_pend and coalesce(me.gval, 0) >= 4 then
    a := 'deal';
  elsif (((best - 1) % 5) + 1) = any (jdue) then
    a := 'guard';
  elsif plan is not null and (plan ->> 'left')::int <= 0 and best = any (cells) then
    need := true;
  end if;
  act := case when a is not null then jsonb_build_object('a', a) else '{}'::jsonb end || case when best <> me.pos then jsonb_build_object('m', best) else '{}'::jsonb end;
  if act = '{}'::jsonb then return null; end if;
  if not need then
    return jsonb_build_object('need', false, 'act', act);
  end if;
  if act ? 'm' then miss := act - 'm';
  else miss := jsonb_build_object('a', case when coalesce(act ->> 'a', 'attack') = 'attack' then 'guard' else 'attack' end); end if;
  return jsonb_build_object('need', true, 'act', act, 'miss', miss, 'noatk', a = 'guard');
end $f$;
select pg_temp.yh_share('public.world_bot_mech_gapgwi(uuid, uuid)');
