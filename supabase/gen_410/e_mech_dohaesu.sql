create or replace function public.world_bot_dh_trace(b jsonb, rb jsonb, wetm boolean, uid uuid, c int, brace boolean, wet0 int, blocked boolean, glim int default 0, tfail boolean default false) returns jsonb
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare h jsonb; sc numeric := 0; p int := c; i int; n int; nx int; wet int := wet0; tpos int; rift int[]; ex int; fell boolean := false; pf int;
begin
  rift := array(select jsonb_array_elements_text(rb -> 'rift')::int);
  ex := coalesce((rb -> 'wet' ->> 'extra_at')::int, 99);
  if c = any (rift) then sc := sc - 3; end if;
  for h in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) loop
    if h ->> 'k' = 'whirl' then
      if p = (h ->> 'c')::int then
        sc := sc - 150;
        nx := public.world_dh_step(p, coalesce(b ->> 'dir', 'E'));
        if nx is not null and not nx = any (rift) then p := nx; if wetm then wet := least(3, wet + 1); end if; end if;
      elsif (h ->> 'life')::int > 1 and p = public.world_dh_step((h ->> 'c')::int, coalesce(b ->> 'dir', 'E')) then sc := sc - 8;
      end if;
      continue;
    end if;
    if (h ->> 'left')::int > 0 then
      if h ->> 'k' = 'spray' and (h ->> 'left')::int <= 1 and c = any (array(select jsonb_array_elements_text(h -> 'cells')::int)) then sc := sc - 25; end if;
      continue;
    end if;
    if h ->> 'k' in ('current', 'surge') or (h ->> 'k' = 'breath' and not blocked) then
      n := case when h ->> 'k' = 'surge' then coalesce((rb -> 'surge' ->> 'push')::int, 2) when h ->> 'k' = 'breath' then coalesce((rb -> 'breath' ->> 'pull')::int, 1) else 1 end
        - case when brace then 1 else 0 end + case when wetm and h ->> 'k' <> 'breath' and wet >= ex then 1 else 0 end;
      for i in 1 .. greatest(0, n) loop
        nx := public.world_dh_step(p, case when h ->> 'k' = 'breath' then 'C' else h ->> 'dir' end);
        exit when nx is null;
        if nx = any (rift) then fell := true; exit; end if;
        p := nx;
      end loop;
      exit when fell;
      if wetm and h ->> 'k' <> 'breath' then wet := least(3, wet + 1); end if;
    elsif h ->> 'k' = 'spray' and p = any (array(select jsonb_array_elements_text(h -> 'cells')::int)) then
      sc := sc - 60; if wetm then wet := least(3, wet + 1); end if;
    elsif h ->> 'k' = 'tentacle' and uid in ((h ->> 'a')::uuid, (h ->> 'b')::uuid) then
      tpos := p;
      if tfail then
        sc := sc - 60;
        nx := public.world_dh_step(p, 'C');
        if nx is not null and not nx = any (rift) then p := nx; end if;
      end if;
    end if;
  end loop;
  if fell then return jsonb_build_object('s', -5000, 'fell', true, 'p', p, 't', coalesce(tpos, p), 'pf', p); end if;
  if p = any (rift) then sc := sc - 3; end if;
  pf := p;
  for h in select e from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'k' in ('current', 'surge') and (e ->> 'left')::int > 0 and (e ->> 'left')::int < glim order by (e ->> 'left')::int loop
    n := case when h ->> 'k' = 'surge' then coalesce((rb -> 'surge' ->> 'push')::int, 2) else 1 end - 1 + case when wetm and wet >= ex then 1 else 0 end;
    for i in 1 .. greatest(0, n) loop
      nx := public.world_dh_step(pf, h ->> 'dir');
      exit when nx is null or nx = any (rift);
      pf := nx;
    end loop;
  end loop;
  return jsonb_build_object('s', sc - case when wetm then 2 * wet else 0 end, 'p', p, 't', coalesce(tpos, p), 'pf', pf);
end $f$;
select pg_temp.yh_share('public.world_bot_dh_trace(jsonb, jsonb, boolean, uuid, int, boolean, int, boolean, int, boolean)');

create or replace function public.world_bot_dh_plan(p_fight uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; rb jsonb; x public.world_gw_members; hz jsonb; need int := 0; guiders uuid[] := '{}'; due_g boolean := false; g_left int := 99; keep_only boolean := false;
  hd int; na int; wetm boolean; blocked boolean := false; opts jsonb := '{}'; ch jsonb := '{}'; o jsonb; tr jsonb; c int; k int; s numeric;
  tn jsonb; a uuid; bb uuid; tl int; oa jsonb; ob jsonb; bs numeric; pa jsonb; pb jsonb; tdist int; dist int; tent boolean; tf int; e0 jsonb; prim uuid[];
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.boss_id <> 'dohaesu' or f.status <> 'fight' then return null; end if;
  rb := public.world_boss_fight_rules(p_fight) -> 'board';
  dist := coalesce((rb -> 'tentacle' ->> 'dist')::int, 4);
  hd := (f.board ->> 'head')::int;
  wetm := coalesce(f.mech -> 'mechs', '[]'::jsonb) ? 'wet';
  select count(*) into na from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and (not rest or bot is not null);
  for hz in select * from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) loop
    if hz ->> 'k' = 'head' then need := greatest(need, 1); g_left := least(g_left, (hz ->> 'left')::int); due_g := due_g or (hz ->> 'left')::int = 0; end if;
    if hz ->> 'k' = 'breath' then need := greatest(need, ceil(na / 2.0)::int); g_left := least(g_left, (hz ->> 'left')::int); due_g := due_g or (hz ->> 'left')::int = 0; end if;
  end loop;
  if need = 0 and coalesce(f.mech -> 'mechs', '[]'::jsonb) ? 'head' then
    need := case when f.mech -> 'mechs' ? 'breath' then ceil(na / 2.0)::int else 1 end; g_left := 3; keep_only := true;
  end if;
  if need > 0 and hd is not null then
    guiders := array(select owner_id from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and bot is not null and pos is not null
      order by public.world_dh_dist(pos, hd), joined_at limit need + 1);
    prim := guiders[1:need];
    blocked := not keep_only and cardinality(prim) * 2 >= na
      and (select count(*) from public.world_gw_members where owner_id = any (prim) and fight_id = p_fight and public.world_dh_dist(pos, hd) <= 1) = cardinality(prim);
  end if;
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and bot is not null and pos is not null order by joined_at loop
    o := '[]';
    tent := exists (select 1 from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'tentacle' and (e ->> 'left')::int = 0 and x.owner_id::text in (e ->> 'a', e ->> 'b'));
    foreach c in array array[x.pos] || public.world_dh_nb(x.pos) loop
      for k in 0 .. 1 loop
        e0 := null;
        for tf in 0 .. case when tent then 1 else 0 end loop
          tr := public.world_bot_dh_trace(f.board, rb, wetm, x.owner_id, c, k = 1, coalesce(x.gval, 0), blocked, g_left, tf = 1);
          s := (tr ->> 's')::numeric - case when k = 1 then 6 else 0 end - case when c = x.pos then 0 else 0.5 end;
          if x.owner_id = any (guiders) then
            s := s - case when keep_only then 15 * greatest(0, public.world_dh_dist((tr ->> 'p')::int, hd) - 1) + 3 * public.world_dh_dist((tr ->> 'p')::int, hd)
              when g_left = 0 then 0 else 60 * greatest(0, public.world_dh_dist((tr ->> 'pf')::int, hd) - g_left) + 4 * public.world_dh_dist((tr ->> 'pf')::int, hd) end;
            if due_g and c = hd then s := s + 300; end if;
          end if;
          if tf = 0 then e0 := tr || jsonb_build_object('s', s, 'c', c, 'br', k = 1);
          else e0 := e0 || jsonb_build_object('sf', s); end if;
        end loop;
        o := o || jsonb_build_array(e0);
      end loop;
    end loop;
    opts := opts || jsonb_build_object(x.owner_id::text, o);
    ch := ch || jsonb_build_object(x.owner_id::text, (select e from jsonb_array_elements(o) e order by (e ->> 's')::numeric desc, (e ->> 'c')::int = x.pos desc limit 1));
  end loop;
  for tn in select * from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'tentacle' loop
    a := (tn ->> 'a')::uuid; bb := (tn ->> 'b')::uuid; tl := (tn ->> 'left')::int;
    continue when not (opts ? a::text or opts ? bb::text);
    bs := -1e12;
    for oa in select * from jsonb_array_elements(coalesce(opts -> a::text, (select jsonb_build_array(jsonb_build_object('s', 0, 'fixed', true, 'c', pos, 'p', pos, 't', pos)) from public.world_gw_members where fight_id = p_fight and owner_id = a))) loop
      for ob in select * from jsonb_array_elements(coalesce(opts -> bb::text, (select jsonb_build_array(jsonb_build_object('s', 0, 'fixed', true, 'c', pos, 'p', pos, 't', pos)) from public.world_gw_members where fight_id = p_fight and owner_id = bb))) loop
        tdist := public.world_dh_dist(case when tl = 0 then (oa ->> 't')::int else (oa ->> 'p')::int end, case when tl = 0 then (ob ->> 't')::int else (ob ->> 'p')::int end);
        s := case when tl = 0 and tdist < dist then coalesce((oa ->> 'sf')::numeric, (oa ->> 's')::numeric) + coalesce((ob ->> 'sf')::numeric, (ob ->> 's')::numeric) - 400
            else (oa ->> 's')::numeric + (ob ->> 's')::numeric end
          + case when tl = 0 then 0
                 else 8 * least(tdist, 6) - case when tl <= 2 then 40 * greatest(0, dist + 1 - tdist) else 0 end end;
        if s > bs then bs := s; pa := oa; pb := ob; end if;
      end loop;
    end loop;
    if opts ? a::text then ch := ch || jsonb_build_object(a::text, pa || jsonb_build_object('tent', true)); end if;
    if opts ? bb::text then ch := ch || jsonb_build_object(bb::text, pb || jsonb_build_object('tent', true)); end if;
  end loop;
  return jsonb_build_object('round', f.round, 'hd', hd, 'due', due_g, 'guiders', to_jsonb(guiders), 'opts', opts, 'ch', ch);
end $f$;
select pg_temp.yh_share('public.world_bot_dh_plan(uuid)');

create or replace function public.world_bot_mech_dohaesu(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; pl jsonb; o jsonb; opt jsonb; stay jsonb; alt jsonb; best int; br boolean;
  hd int; guider boolean; due boolean; aoe boolean; act jsonb; miss jsonb; mv jsonb; gap numeric;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.boss_id <> 'dohaesu' or f.status <> 'fight' then return null; end if;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found or me.out_rounds > 0 or me.pos is null then return null; end if;
  pl := public.world_bot_dh_plan(p_fight);
  o := pl -> 'ch' -> p_uid::text;
  if o is null then return null; end if;
  opt := pl -> 'opts' -> p_uid::text;
  best := (o ->> 'c')::int; br := coalesce((o ->> 'br')::boolean, false);
  hd := (pl ->> 'hd')::int; due := coalesce((pl ->> 'due')::boolean, false);
  guider := coalesce(pl -> 'guiders' @> to_jsonb(p_uid::text), false);
  aoe := coalesce((f.mech ->> 'aoe')::boolean, false);
  mv := case when best is distinct from me.pos then jsonb_build_object('m', best) else '{}'::jsonb end;
  select e into stay from jsonb_array_elements(opt) e where (e ->> 'c')::int = me.pos and not (e ->> 'br')::boolean limit 1;
  if guider and due and best = hd then
    act := jsonb_build_object('a', 'guide') || mv;
    miss := case when best is distinct from me.pos then jsonb_build_object('a', 'guide') else jsonb_build_object('a', 'attack') end;
    if best is distinct from me.pos and coalesce((stay ->> 's')::numeric, -9999) <= -4000 then miss := jsonb_build_object('a', 'attack') || mv; end if;
    return jsonb_build_object('need', true, 'act', act, 'miss', miss);
  end if;
  if br then
    act := jsonb_build_object('a', 'brace') || mv;
    select e into alt from jsonb_array_elements(opt) e where (e ->> 'c')::int = best and not (e ->> 'br')::boolean limit 1;
    if coalesce((alt ->> 's')::numeric, -9999) > -4000 then miss := jsonb_build_object('a', 'attack') || mv;
    elsif best is distinct from me.pos and coalesce((select (e ->> 's')::numeric from jsonb_array_elements(opt) e where (e ->> 'c')::int = me.pos and (e ->> 'br')::boolean limit 1), -9999) > -4000 then
      miss := jsonb_build_object('a', 'brace');
    else miss := act; end if;
    return jsonb_build_object('need', true, 'act', act, 'miss', miss);
  end if;
  gap := (o ->> 's')::numeric - coalesce((stay ->> 's')::numeric, -9999);
  if best is distinct from me.pos and gap >= 10 then
    if coalesce((stay ->> 's')::numeric, -9999) > -4000 then miss := '{}'::jsonb;
    else
      select e into alt from jsonb_array_elements(opt) e where (e ->> 's')::numeric > -4000 and (e ->> 'c')::int <> best order by (e ->> 's')::numeric desc limit 1;
      miss := case when alt is null then mv when (alt ->> 'br')::boolean then jsonb_build_object('a', 'brace', 'm', (alt ->> 'c')::int) else jsonb_build_object('m', (alt ->> 'c')::int) end;
      if miss ? 'm' and (miss ->> 'm')::int = me.pos then miss := miss - 'm'; end if;
    end if;
    if aoe then return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || (coalesce(miss, '{}'::jsonb) - 'a')); end if;
    return jsonb_build_object('need', true, 'act', mv, 'miss', miss);
  end if;
  if aoe then return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv); end if;
  if best is distinct from me.pos then return jsonb_build_object('need', false, 'act', mv); end if;
  return null;
end $f$;
select pg_temp.yh_share('public.world_bot_mech_dohaesu(uuid, uuid)');
