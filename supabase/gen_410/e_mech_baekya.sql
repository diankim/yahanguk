create or replace function public.world_bot_by_dist(p_a int, p_b int) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select case when p_a is null or p_b is null or p_a not between 1 and 14 or p_b not between 1 and 14 then 9
  else least(abs(((p_a - 1) % 7) - ((p_b - 1) % 7)), 7 - abs(((p_a - 1) % 7) - ((p_b - 1) % 7))) + case when (p_a <= 7) = (p_b <= 7) then 0 else 1 end end $f$;
select pg_temp.yh_share('public.world_bot_by_dist(int, int)');

create or replace function public.world_bot_by_pred(p_m public.world_gw_members) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select case when p_m.act ? 'm' and (p_m.act ->> 'm')::int = any (public.world_by_nb(p_m.pos)) then (p_m.act ->> 'm')::int else p_m.pos::int end $f$;
select pg_temp.yh_share('public.world_bot_by_pred(public.world_gw_members)');

create or replace function public.world_bot_by_esc(p_c int, p_cells int[]) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select coalesce(min(public.world_bot_by_dist(p_c, z)), 9) from generate_series(1, 14) z where not (z = any (p_cells)) $f$;
select pg_temp.yh_share('public.world_bot_by_esc(int, int[])');

create or replace function public.world_bot_by_look(p_c int, p_cells int[], p_lf int, p_w numeric) returns numeric
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select case when not (p_c = any (p_cells)) then 0 when p_lf <= 0 then 0
  when public.world_bot_by_esc(p_c, p_cells) > p_lf then p_w else 0.5 + 2.0 / p_lf end $f$;
select pg_temp.yh_share('public.world_bot_by_look(int, int[], int, numeric)');

create or replace function public.world_bot_by_roles(p_fight uuid) returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; b jsonb; lamps int[]; h jsonb; roles jsonb := '{}'; x record; bots uuid[] := '{}'; bpos int[] := '{}'; bprev int[] := '{}'; lock_ uuid[] := '{}';
  i int; j int; best int; bd numeric; dn numeric; d int; c int; need int; area int[]; cell int; un int[]; taken int[] := '{}'; bc int; lf int; tg public.world_gw_members%rowtype; spt text[];
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  b := coalesce(f.board, '{}'::jsonb);
  lamps := array(select jsonb_array_elements_text(coalesce(b -> 'lamps', '[]'::jsonb))::int);
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and bot is not null order by joined_at, owner_id loop
    bots := bots || x.owner_id; bpos := bpos || x.pos::int; bprev := bprev || case when x.prev ~ '^[0-9]+$' then x.prev::int end;
    if coalesce((b -> 'stun' ->> x.owner_id::text)::int = f.round, false)
       or exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'clock' and e ->> 't' = x.owner_id::text and (e ->> 'left')::int <= 0) then
      lock_ := lock_ || x.owner_id;
    end if;
  end loop;
  if coalesce(cardinality(bots), 0) = 0 then return roles; end if;
  spt := array(select e ->> 't' from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'spread');
  if b ? 'wn' then
  un := array(select z from generate_series(1, 7) z where not (z = any (lamps)) order by z);
  if coalesce(cardinality(un), 0) > 0 then
    loop
      best := null; bd := 99; bc := null;
      for i in 1 .. cardinality(bots) loop
        if roles ? bots[i]::text or bots[i] = any (lock_) then continue; end if;
        foreach c in array un loop
          if c = any (taken) then continue; end if;
          d := public.world_bot_by_dist(bpos[i], c);
          if d < bd then bd := d; best := i; bc := c; end if;
        end loop;
      end loop;
      exit when best is null;
      if not (b ? 'wn') and bd > 3 then exit; end if;
      taken := taken || bc;
      roles := roles || jsonb_build_object(bots[best]::text, jsonb_build_object('k', case when b ? 'wn' then 'light' else 'relight' end, 'cell', bc, 'c', bc));
    end loop;
  end if;
  end if;
  for h in select e from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e
            where e ->> 'k' in ('gust', 'tower', 'big', 'stack') and not (b ? 'wn' and e ->> 'k' = 'big') order by (e ->> 'k' = 'stack'), (e ->> 'id')::int loop
    lf := greatest(0, (h ->> 'left')::int);
    if h ->> 'k' = 'gust' then
      c := (h ->> 's')::int;
      if not (c = any (lamps)) and lf = 0 then continue; end if;
      need := 1; area := array[c];
    elsif h ->> 'k' = 'tower' then
      c := (h ->> 'c')::int; need := (h ->> 'need')::int; area := array[c];
    elsif h ->> 'k' = 'big' then
      c := (h ->> 'c')::int; need := 1; area := public.world_by_area(c);
    else
      select * into tg from public.world_gw_members where fight_id = p_fight and owner_id = (h ->> 't')::uuid;
      if tg.owner_id is null or tg.pos is null then continue; end if;
      c := tg.pos; need := case when tg.out_rounds > 0 or tg.rest then 2 else 1 end; area := array[c];
      need := need - (select count(*) from jsonb_each(roles) r where r.key <> h ->> 't' and (r.value ->> 'cell')::int = any (public.world_by_area(c)))::int;
      if need <= 0 then continue; end if;
    end if;
    for j in 1 .. need loop
      best := null; bd := 99;
      for i in 1 .. cardinality(bots) loop
        if roles ? bots[i]::text then continue; end if;
        if h ->> 'k' = 'stack' and bots[i]::text = h ->> 't' then continue; end if;
        if (h ->> 'k' = 'stack' or (h ->> 'k' = 'tower' and need > 1)) and bots[i]::text = any (spt) then continue; end if;
        select min(public.world_bot_by_dist(bpos[i], z)) into d from unnest(area) z;
        if bots[i] = any (lock_) and d > 0 then continue; end if;
        if d > lf + 1 then continue; end if;
        dn := d - case when bprev[i] is not null and (select min(public.world_bot_by_dist(bprev[i], z)) from unnest(area) z) > d then 0.5 else 0 end;
        if dn < bd then bd := dn; best := i; end if;
      end loop;
      if best is null then exit; end if;
      select z into cell from unnest(area) z order by public.world_bot_by_dist(bpos[best], z), z limit 1;
      roles := roles || jsonb_build_object(bots[best]::text, jsonb_build_object('k', h ->> 'k', 'id', h -> 'id', 'cell', cell, 'c', c, 'left', lf, 't', h -> 't'));
    end loop;
  end loop;
  if not (b ? 'wn') then
  un := array(select z from generate_series(1, 7) z where not (z = any (lamps)) order by z);
  if coalesce(cardinality(un), 0) > 0 then
    loop
      best := null; bd := 99; bc := null;
      for i in 1 .. cardinality(bots) loop
        if roles ? bots[i]::text or bots[i] = any (lock_) then continue; end if;
        foreach c in array un loop
          if c = any (taken) then continue; end if;
          d := public.world_bot_by_dist(bpos[i], c);
          if d < bd then bd := d; best := i; bc := c; end if;
        end loop;
      end loop;
      exit when best is null;
      if not (b ? 'wn') and bd > 3 then exit; end if;
      taken := taken || bc;
      roles := roles || jsonb_build_object(bots[best]::text, jsonb_build_object('k', case when b ? 'wn' then 'light' else 'relight' end, 'cell', bc, 'c', bc));
    end loop;
  end if;
  end if;
  return roles;
end $f$;
select pg_temp.yh_share('public.world_bot_by_roles(uuid)');

create or replace function public.world_bot_mech_baekya(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; o public.world_gw_members%rowtype; b jsonb; lamps int[]; hz jsonb; h jsonb; wn boolean;
  role jsonb; cands int[]; cand int; best int; bp numeric; p numeric; pd numeric; bpd numeric; pdue_here numeric := 0; lf int; c int; tp int; tpos int; cells int[];
  near_n int; mycl int; res jsonb; miss jsonb; a text; need boolean := false; noatk boolean := false; locked boolean := false; claimed int[] := '{}'; mv int;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if f.mode <> 'hard' or me.pos is null then return null; end if;
  b := coalesce(f.board, '{}'::jsonb); hz := coalesce(b -> 'hz', '[]'::jsonb); wn := b ? 'wn';
  lamps := array(select jsonb_array_elements_text(coalesce(b -> 'lamps', '[]'::jsonb))::int);
  if coalesce((b -> 'stun' ->> p_uid::text)::int = f.round, false) then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard'), 'miss', jsonb_build_object('a', 'guard'), 'noatk', true);
  end if;
  if exists (select 1 from jsonb_array_elements(hz) e where e ->> 'k' = 'clock' and e ->> 't' = p_uid::text and (e ->> 'left')::int <= 0) then locked := true; end if;
  select min((e ->> 'left')::int) into mycl from jsonb_array_elements(hz) e where e ->> 'k' = 'clock' and e ->> 't' = p_uid::text;
  role := public.world_bot_by_roles(p_fight) -> p_uid::text;
  for o in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and owner_id <> p_uid and world_gw_members.act ->> 'a' = 'light' loop
    claimed := claimed || public.world_bot_by_pred(o);
  end loop;
  cands := case when locked then array[me.pos::int] else array[me.pos::int] || public.world_by_nb(me.pos) end;
  best := me.pos; bp := 1e9; bpd := 0;
  foreach cand in array cands loop
    p := case when cand = me.pos then 0 else 0.3 end; pd := 0;
    for h in select * from jsonb_array_elements(hz) loop
      lf := greatest(0, (h ->> 'left')::int);
      if mycl is not null and mycl >= 1 and lf >= mycl then lf := lf - 1; end if;
      if h ->> 'k' = 'arrow' then
        if coalesce((h ->> 'frozen')::boolean, false) then
          if cand = (h ->> 'c')::int and wn then p := p + 1; end if;
          continue;
        end if;
        if (h ->> 'left')::int <= 0 then
          if cand = (h ->> 'c')::int then pd := pd + 30; end if;
        else p := p + public.world_bot_by_look(cand, array[(h ->> 'c')::int], lf, 25); end if;
      elsif h ->> 'k' = 'big' then
        if not (role ->> 'k' = 'big' and role ->> 'id' = h ->> 'id') then
          cells := public.world_by_area((h ->> 'c')::int);
          if (h ->> 'left')::int <= 0 then
            if cand = any (cells) then pd := pd + 60; end if;
          else p := p + public.world_bot_by_look(cand, cells, lf, 50); end if;
        end if;
      elsif h ->> 'k' = 'brush' then
        cells := public.world_by_sweep_cells((h ->> 's')::int, coalesce((public.world_boss_fight_rules(p_fight) -> 'board' -> 'brush' ->> 'width')::int, 1));
        if (h ->> 'left')::int <= 0 then
          if cand = any (cells) then pd := pd + 40; end if;
        else p := p + public.world_bot_by_look(cand, cells, lf, 35); end if;
      elsif h ->> 'k' = 'stack' then
        if h ->> 't' = p_uid::text and cand <> me.pos then p := p + case when lf = 0 then 6 else 2 end; end if;
      elsif h ->> 'k' = 'spread' then
        select * into o from public.world_gw_members where fight_id = p_fight and owner_id = (h ->> 't')::uuid;
        if o.owner_id is null or o.pos is null then continue; end if;
        if o.owner_id = p_uid then
          select count(*) into near_n from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and not y.rest and y.owner_id <> p_uid
            and public.world_bot_by_pred(y) = any (public.world_by_area(cand));
          if lf = 0 then pd := pd + 20 * near_n; else p := p + 4 * near_n; end if;
        else
          tpos := o.pos; tp := public.world_bot_by_pred(o);
          if lf = 0 then
            if cand = any (public.world_by_area(tp)) then pd := pd + 30;
            elsif o.act is null and public.world_bot_by_dist(cand, tpos) <= 2 then pd := pd + 8; end if;
          else
            p := p + public.world_bot_by_look(cand, public.world_by_area(tpos), lf, 25);
            if public.world_bot_by_dist(cand, tpos) <= 2 then p := p + (3 - public.world_bot_by_dist(cand, tpos)); end if;
          end if;
        end if;
      end if;
    end loop;
    if role is not null then
      c := (role ->> 'cell')::int; lf := coalesce((role ->> 'left')::int, 9);
      if role ->> 'k' = 'stack' then
        select * into o from public.world_gw_members where fight_id = p_fight and owner_id = (role ->> 't')::uuid;
        tp := public.world_bot_by_pred(o);
        if lf <= 0 then
          if not (cand = any (public.world_by_area(tp))) then pd := pd + 50; end if;
        else p := p + 3 * public.world_bot_by_dist(cand, o.pos) + case when public.world_bot_by_dist(cand, o.pos) > lf then 30 else 0 end; end if;
      elsif role ->> 'k' in ('tower', 'gust', 'big') then
        if lf <= 0 and role ->> 'k' <> 'big' and cand <> c then pd := pd + 70;
        elsif lf <= 0 and role ->> 'k' = 'big' and not (cand = any (public.world_by_area((role ->> 'c')::int))) then pd := pd + 70;
        else p := p + 3 * public.world_bot_by_dist(cand, c) + case when public.world_bot_by_dist(cand, c) > lf then 40 else 0 end; end if;
      elsif role ->> 'k' = 'light' then
        p := p + 3 * public.world_bot_by_dist(cand, c);
      elsif role ->> 'k' = 'relight' then
        p := p + public.world_bot_by_dist(cand, c);
      end if;
    end if;
    if wn and cand <= 7 and not (cand = any (lamps)) and not (cand = any (claimed)) then p := p - 10; end if;
    if cand = me.pos then pdue_here := pd; end if;
    if p + pd < bp then bp := p + pd; best := cand; bpd := pd; end if;
  end loop;
  if pdue_here > 0 or bpd > 0 then need := true; end if;
  if role ->> 'k' = 'gust' and best = (role ->> 'cell')::int and (role ->> 'left')::int <= 0 and best = any (lamps) then
    a := 'light'; need := true;
  elsif role ->> 'k' = 'big' and (role ->> 'left')::int <= 0 and best = any (public.world_by_area((role ->> 'c')::int)) then
    a := 'sweep'; c := (role ->> 'c')::int; need := true;
  elsif wn and best <= 7 and not (best = any (lamps)) and not (best = any (claimed)) then
    a := 'light'; need := true;
  elsif exists (select 1 from jsonb_array_elements(hz) e where e ->> 'k' in ('arrow', 'big') and (e ->> 'c')::int = best and (e ->> 'left')::int <= 0 and not coalesce((e ->> 'frozen')::boolean, false)) then
    a := 'sweep'; c := best; need := true;
  elsif wn and me.hp < (public.world_bot_rules() ->> 'heal_at')::int and me.items_used < (public.world_bot_rules() ->> 'items')::int then
    a := 'item'; need := true;
  elsif wn then
    a := 'guard'; need := true;
  elsif role ->> 'k' = 'gust' and best = (role ->> 'cell')::int and not (best = any (lamps)) then
    a := 'light';
  elsif role ->> 'k' = 'relight' and best = (role ->> 'cell')::int and not (best = any (lamps)) then
    a := 'light';
  elsif bpd > 0 then
    a := 'guard'; noatk := true;
  elsif coalesce((f.mech ->> 'aoe')::boolean, false) then
    a := 'guard'; need := true; noatk := true;
  end if;
  if locked then need := true; end if;
  if role ->> 'k' in ('tower', 'stack') and (role ->> 'left')::int <= 0 then need := true; end if;
  if wn then noatk := true; end if;
  res := case when a is not null then jsonb_build_object('a', a) else '{}'::jsonb end
    || case when a = 'sweep' then jsonb_build_object('c', c::text) when a = 'item' then jsonb_build_object('i', public.world_bot_rules() ->> 'heal_item', 't', p_uid) else '{}'::jsonb end
    || case when best <> me.pos then jsonb_build_object('m', best) else '{}'::jsonb end;
  if res = '{}'::jsonb and not need then return null; end if;
  if not need then return jsonb_build_object('need', false, 'act', res, 'noatk', noatk); end if;
  if locked then
    select z into mv from unnest(public.world_by_nb(me.pos)) z order by z limit 1;
    miss := (res - 'm') || jsonb_build_object('m', mv);
  elsif wn then
    miss := jsonb_build_object('a', 'guard') || case when res ? 'm' and coalesce(res ->> 'a', '') <> 'light' then jsonb_build_object('m', res -> 'm') else '{}'::jsonb end;
  elsif a in ('light', 'sweep') then
    miss := jsonb_build_object('a', 'attack') || case when res ? 'm' then jsonb_build_object('m', res -> 'm') else '{}'::jsonb end;
  elsif res ? 'm' then
    miss := res - 'm';
  elsif a = 'guard' then
    miss := jsonb_build_object('a', 'attack');
  else
    miss := jsonb_build_object('a', 'guard');
  end if;
  return jsonb_build_object('need', true, 'act', res, 'miss', miss, 'noatk', noatk);
end $f$;
select pg_temp.yh_share('public.world_bot_mech_baekya(uuid, uuid)');
