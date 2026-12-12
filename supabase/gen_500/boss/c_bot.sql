create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

create or replace function public.world_bot_mb_after(rb jsonb, b jsonb, c int, dir text, n int) returns int
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare i int; nx int; k text;
begin
  for i in 1 .. greatest(0, n) loop
    nx := public.world_mb_step(rb, c, dir);
    k := public.world_mb_kind(rb, b, nx);
    if k in ('off', 'block') then exit; end if;
    if k like 'fall:%' then return -1; end if;
    c := nx;
  end loop;
  return c;
end $f$;
select pg_temp.yh_share('public.world_bot_mb_after(jsonb, jsonb, int, text, int)');

create or replace function public.world_bot_mb_bfs(rb jsonb, b jsonb, t int) returns jsonb
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare d jsonb := jsonb_build_object(t::text, 0); fr int[] := array[t]; nf int[]; c int; z int; dr text; k int := 0;
begin
  loop
    nf := '{}'; k := k + 1;
    foreach c in array fr loop
      if c <> t and public.world_mb_kind(rb, b, c) <> 'floor' then continue; end if;
      foreach dr in array array['N', 'S', 'E', 'W'] loop
        z := public.world_mb_step(rb, c, dr);
        if z is null or d ? z::text or public.world_mb_kind(rb, b, z) <> 'floor' then continue; end if;
        d := d || jsonb_build_object(z::text, k); nf := nf || z;
      end loop;
    end loop;
    exit when cardinality(nf) = 0;
    fr := nf;
  end loop;
  return d;
end $f$;
select pg_temp.yh_share('public.world_bot_mb_bfs(jsonb, jsonb, int)');

create or replace function public.world_bot_mb_go(rb jsonb, b jsonb, c int, t int) returns int
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare d jsonb; z int; best int := c; bd int;
begin
  if c = t then return c; end if;
  d := public.world_bot_mb_bfs(rb, b, t);
  bd := coalesce((d ->> c::text)::int, 999);
  foreach z in array public.world_mb_nb(rb, b, c) loop
    if z = t then return z; end if;
    if public.world_mb_kind(rb, b, z) <> 'floor' then continue; end if;
    if coalesce((d ->> z::text)::int, 999) < bd then best := z; bd := (d ->> z::text)::int; end if;
  end loop;
  return best;
end $f$;
select pg_temp.yh_share('public.world_bot_mb_go(jsonb, jsonb, int, int)');

create or replace function public.world_bot_mb_plan(p_fight uuid, p_all boolean) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; rb jsonb; b jsonb; x public.world_gw_members; hz jsonb; sp jsonb; done_u uuid[] := '{}'; g jsonb; q jsonb; c int; t int; u uuid;
  s numeric; bs numeric; bc int; bbr boolean; k int; fin int; hard boolean; side_a int := 0; side_b int := 0; z int; partner int; base int; gate int;
  plan jsonb := '{}'; uk text; entry int[]; tr int; soon boolean; diver uuid; s8 int := 0; s18 int := 0; free_m int[];
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.status <> 'fight' or not public.world_mb_on(f.boss_id) then return '{}'::jsonb; end if;
  rb := public.world_boss_fight_rules(p_fight) -> 'board'; b := coalesce(f.board, '{}'::jsonb); base := coalesce((rb -> 'sub' ->> 'base')::int, 100); hard := f.mode <> 'story';
  gate := (b -> 'gate' ->> 0)::int;
  for uk in select jsonb_object_keys(coalesce(b -> 'inside', '{}'::jsonb)) loop
    if b -> 'inside' -> uk ->> 'k' <> 'inside' then continue; end if;
    select y.owner_id, (select z0 from unnest(array(select jsonb_array_elements_text(rb -> 'side')::int)) z0 order by public.world_mb_dist(rb, y.pos, z0) limit 1)
      into u, t from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and y.pos <= base and not (y.owner_id = any (done_u))
        and (p_all or y.bot is not null) and (not y.rest or y.bot is not null)
      order by (select min(public.world_mb_dist(rb, y.pos, z0)) from unnest(array(select jsonb_array_elements_text(rb -> 'side')::int)) z0), y.joined_at limit 1;
    if u is null then continue; end if;
    select * into x from public.world_gw_members where fight_id = p_fight and owner_id = u;
    c := public.world_bot_mb_go(rb, b, x.pos, t);
    plan := plan || jsonb_build_object(u::text, case when c = t then jsonb_build_object('a', 'call', 't', uk, 'need', true, 'miss', jsonb_build_object('a', 'attack'))
      else jsonb_build_object('a', 'attack', 'need', true, 'miss', jsonb_build_object('a', 'attack')) end || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
    done_u := done_u || u;
  end loop;
  for hz in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) order by (value ->> 'left')::int loop
    continue when hz ->> 'type' <> 'point' or (hz ->> 'left')::int > 8;
    continue when hz ? 'no' and exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e2 where e2 ->> 'key' = hz ->> 'key' and (e2 ->> 'no')::int = (hz ->> 'no')::int - 1
      and (e2 ->> 'left')::int = (hz ->> 'left')::int - 1 and public.world_mb_dist(rb, (e2 -> 'groups' -> 0 ->> 0)::int, (hz -> 'groups' -> 0 ->> 0)::int) = 1);
    for g in select * from jsonb_array_elements(hz -> 'groups') loop
      for q in select * from jsonb_array_elements(g) loop
        t := (q #>> '{}')::int; u := null;
        if t > base then
          select y.owner_id into u from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos > base and not (y.owner_id = any (done_u))
            and (p_all or y.bot is not null) and (not y.rest or y.bot is not null)
            and coalesce((b -> 'inside' -> y.owner_id::text ->> 'left')::int, 0) >= (hz ->> 'left')::int + case when p_all then 0 else 1 end
              + (select min(public.world_mb_dist(rb, t, gz::int)) from jsonb_array_elements_text(rb -> 'sub' -> 'gates') gz)
            order by public.world_mb_dist(rb, y.pos, t) limit 1;
          if u is null then
            entry := array(select jsonb_array_elements_text(rb -> 'fall' -> 'beyond' -> 'cells')::int)
              || case when rb ->> 'gone_fall' = 'beyond' then array(select jsonb_array_elements_text(coalesce(b -> 'gone', '[]'::jsonb))::int) else '{}'::int[] end;
            select y.owner_id into u from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and y.pos <= base and not (y.owner_id = any (done_u))
              and (p_all or y.bot is not null) and (not y.rest or y.bot is not null)
              order by (select min(coalesce((public.world_bot_mb_bfs(rb, b, e) ->> y.pos::text)::int, 99)) from unnest(entry) e), y.joined_at limit 1;
            if u is null then continue; end if;
            select * into x from public.world_gw_members where fight_id = p_fight and owner_id = u;
            select e into tr from unnest(entry) e order by coalesce((public.world_bot_mb_bfs(rb, b, e) ->> x.pos::text)::int, 99) limit 1;
            if coalesce((public.world_bot_mb_bfs(rb, b, tr) ->> x.pos::text)::int, 99) + public.world_mb_dist(rb, (rb -> 'sub' ->> 'start')::int, t) >= (hz ->> 'left')::int then
              c := public.world_bot_mb_go(rb, b, x.pos, tr);
            else c := x.pos; end if;
            plan := plan || jsonb_build_object(u::text, jsonb_build_object('a', 'attack', 'need', true, 'miss', jsonb_build_object('a', 'attack')) || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
            done_u := done_u || u; continue;
          end if;
        else
          continue when (hz ->> 'left')::int > 3;
          select y.owner_id into u from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and y.pos <= base and not (y.owner_id = any (done_u))
            and (p_all or y.bot is not null) and (not y.rest or y.bot is not null)
            order by public.world_mb_dist(rb, y.pos, t), y.joined_at limit 1;
        end if;
        if u is null then continue; end if;
        select * into x from public.world_gw_members where fight_id = p_fight and owner_id = u;
        c := public.world_bot_mb_go(rb, b, x.pos, t);
        if c = t and (hz ->> 'left')::int <= 0 then
          plan := plan || jsonb_build_object(u::text, jsonb_build_object('a', 'press', 'need', true, 'miss', jsonb_build_object('a', 'attack')) || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
        else
          if c = t and exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'type' in ('zone', 'line') and (e ->> 'left')::int <= 0 and e -> 'cells' @> to_jsonb(c)) then
            select z0 into z from unnest(public.world_mb_nb(rb, b, c)) z0 where public.world_mb_kind(rb, b, z0) = 'floor'
              and not exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'type' in ('zone', 'line') and (e ->> 'left')::int <= 0 and e -> 'cells' @> to_jsonb(z0))
              order by z0 limit 1;
            if z is not null then c := z; end if;
          end if;
          plan := plan || jsonb_build_object(u::text, jsonb_build_object('a', case when c = t and exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'type' in ('sweep', 'tank') and (e ->> 'left')::int <= 0
              and (e ->> 'type' = 'sweep' or e ->> 't' = x.owner_id::text)) then 'brace' else 'attack' end, 'need', true, 'miss', jsonb_build_object('a', 'attack'))
            || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
        end if;
        done_u := done_u || u;
      end loop;
    end loop;
  end loop;
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos > base and not (y.owner_id = any (done_u)) and (p_all or y.bot is not null) loop
    if coalesce((rb -> 'sub' ->> 'open')::boolean, false) then
      select gz::int into tr from jsonb_array_elements_text(rb -> 'sub' -> 'gates') gz order by public.world_mb_dist(rb, x.pos, gz::int) limit 1;
    else
      select g0 into tr from (select gz::int g0, (select min(r0) from generate_series(f.round + greatest(0, public.world_mb_dist(rb, x.pos, gz::int) - 1), f.round + 20) r0
          where (rb -> 'sub' -> 'gates' ->> ((r0 / coalesce((rb -> 'sub' ->> 'gate_every')::int, 3)) % jsonb_array_length(rb -> 'sub' -> 'gates')))::int = gz::int) arr
        from jsonb_array_elements_text(coalesce(rb -> 'sub' -> 'gates', '[]'::jsonb)) gz) q0 order by arr nulls last limit 1;
    end if;
    c := case when tr is not null then public.world_bot_mb_go(rb, b, x.pos, tr) when gate is not null then public.world_bot_mb_go(rb, b, x.pos, gate) else x.pos end;
    plan := plan || jsonb_build_object(x.owner_id::text, jsonb_build_object('a', 'attack', 'need', true, 'miss', '{}'::jsonb) || case when c <> x.pos then jsonb_build_object('m', c) else '{}'::jsonb end);
    done_u := done_u || x.owner_id;
  end loop;
  if jsonb_typeof(rb -> 'sides') = 'object' then
    select count(*) filter (where rb -> 'sides' -> 'a' @> to_jsonb(y.pos)), count(*) filter (where rb -> 'sides' -> 'b' @> to_jsonb(y.pos)) into side_a, side_b
      from public.world_gw_members y where y.fight_id = p_fight and (y.owner_id = any (done_u) or (not p_all and y.bot is null)) and y.pos is not null;
  end if;
  soon := f.mode = 'ultimate' and rb ? 'wipe' and coalesce(b ->> 'wipe', '') = '' and f.hp * 100 <= f.max_hp * 30;
  if soon then
    select y.owner_id into diver from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and not (y.owner_id = any (done_u))
      and (p_all or y.bot is not null) order by y.joined_at desc limit 1;
    select count(*) filter (where pos in (7, 8, 9)), count(*) filter (where pos in (17, 18, 19)) into s8, s18 from public.world_gw_members y where y.fight_id = p_fight and y.owner_id = any (done_u);
  end if;
  for x in select * from public.world_gw_members y where y.fight_id = p_fight and y.out_rounds = 0 and y.pos is not null and not (y.owner_id = any (done_u)) and (p_all or y.bot is not null) order by y.joined_at loop
    bs := -1e9; bc := x.pos; bbr := false;
    foreach c in array array[x.pos::int] || array(select z0 from unnest(public.world_mb_nb(rb, b, x.pos)) z0 where public.world_mb_kind(rb, b, z0) = 'floor') loop
      for k in 0 .. 1 loop
        s := case when k = 0 then 10 else 0 end - case when c <> x.pos then 0.5 else 0 end;
        if k = 0 and jsonb_typeof(rb -> 'far') = 'object' and rb -> 'far' -> 'cells' @> to_jsonb(c) then s := s - 5; end if;
        if k = 0 and jsonb_typeof(rb -> 'sides') = 'object' and (rb -> 'sides' ->> 'mul')::numeric < 1 then
          if rb -> 'sides' -> 'a' @> to_jsonb(c) then s := s + case when side_a <= side_b then 3 else 0 end; end if;
          if rb -> 'sides' -> 'b' @> to_jsonb(c) then s := s + case when side_b < side_a then 3 else 0 end; end if;
        end if;
        if c <> x.pos and coalesce(b -> 'heave', '[]'::jsonb) @> to_jsonb(c) then s := s - 30; end if;
        if coalesce((b -> 'mark' ->> c::text)::int, -1) >= f.round then s := s - 8; end if;
        if b -> 'pin' ? x.owner_id::text and c <> x.pos then s := s - 1e6; end if;
        if soon and jsonb_typeof(rb -> 'sides') = 'object' then
          s := s - 2 * public.world_mb_dist(rb, c, case when s8 <= s18 then 8 else 18 end);
        elsif soon and rb ? 'sub' then
          if x.owner_id = diver then
            free_m := array(select jsonb_array_elements_text(rb -> 'fall' -> 'beyond' -> 'cells')::int) || array(select jsonb_array_elements_text(coalesce(b -> 'gone', '[]'::jsonb))::int);
            s := s - 2 * (select min(coalesce((public.world_bot_mb_bfs(rb, b, e) ->> c::text)::int, 99)) from unnest(free_m) e);
          else s := s - 2 * (select min(public.world_mb_dist(rb, c, z0::int)) from jsonb_array_elements_text(coalesce(rb -> 'front_w', '[]'::jsonb)) z0); end if;
        end if;
        if exists (select 1 from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) e where e ->> 'type' = 'check' and (e ->> 'left')::int <= 3) then
          s := s - 15 * coalesce((select min(public.world_mb_dist(rb, c, z0::int)) from jsonb_array_elements_text(rb -> (rb -> 'mechs' -> 'wipe_check' ->> 'cells')) z0), 0);
        end if;
        for hz in select * from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) loop
          sp := rb -> 'mechs' -> (hz ->> 'key');
          if hz ->> 'type' = 'gone' and (hz ->> 'left')::int <= 1 and hz -> 'cells' @> to_jsonb(c) then
            s := s - 1000;
          elsif hz ->> 'type' in ('zone', 'line') and (hz ->> 'left')::int <= 1 and hz -> 'cells' @> to_jsonb(c) then
            s := s - case when (hz ->> 'left')::int = 0 then case when k = 1 then 20 else 40 end else 5 end;
          elsif hz ->> 'type' = 'pair' and (hz ->> 'left')::int <= 1 and x.owner_id::text in (hz ->> 'a', hz ->> 'b') then
            select pos into partner from public.world_gw_members where fight_id = p_fight and owner_id::text = case when x.owner_id::text = hz ->> 'a' then hz ->> 'b' else hz ->> 'a' end;
            if sp ->> 'mode' = 'split' then
              uk := case when rb -> 'sides' -> 'a' @> to_jsonb(partner) then 'b' when rb -> 'sides' -> 'b' @> to_jsonb(partner) then 'a' when x.owner_id::text = hz ->> 'a' then 'a' else 'b' end;
              if not (rb -> 'sides' -> uk @> to_jsonb(c)) then s := s - 40; end if;
            elsif public.world_mb_dist(rb, c, partner) <= (sp ->> 'dist')::int + 1 then s := s - 40; end if;
          elsif hz ->> 'type' = 'tank' and (hz ->> 'left')::int = 0 and hz ->> 't' = x.owner_id::text then
            if k = 0 then s := s - 25; end if;
            fin := public.world_bot_mb_after(rb, b, c, sp ->> 'push', case when k = 1 then 0 else 1 end);
            if fin = -1 then s := s - 1000; end if;
          elsif hz ->> 'type' = 'sweep' and (hz ->> 'left')::int <= 0 then
            if sp ->> 'safe' is not null and rb -> (sp ->> 'safe') @> to_jsonb(c) then continue; end if;
            fin := public.world_bot_mb_after(rb, b, c, hz ->> 'dir', coalesce((sp ->> 'n')::int, 1) + coalesce((b ->> 'boost')::int, 0) - k);
            if fin = -1 then s := s - 1000;
            elsif sp ->> 'eat' is not null and hard and coalesce((b ->> 'seq')::int, 0) >= (sp ->> 'eat_from')::int and rb -> (sp ->> 'eat') @> to_jsonb(fin) then s := s - 1000; end if;
          end if;
        end loop;
        if s > bs then bs := s; bc := c; bbr := k = 1; end if;
      end loop;
    end loop;
    if soon then if bc in (7, 8, 9) then s8 := s8 + 1; elsif bc in (17, 18, 19) then s18 := s18 + 1; end if; end if;
    if not bbr and jsonb_typeof(rb -> 'sides') = 'object' then
      if rb -> 'sides' -> 'a' @> to_jsonb(bc) then side_a := side_a + 1; elsif rb -> 'sides' -> 'b' @> to_jsonb(bc) then side_b := side_b + 1; end if;
    end if;
    plan := plan || jsonb_build_object(x.owner_id::text, case when bbr then jsonb_build_object('a', 'brace', 'need', true, 'miss', jsonb_build_object('a', 'attack')) else jsonb_build_object('need', false, 'base', true) end
      || case when bc <> x.pos then jsonb_build_object('m', bc) else '{}'::jsonb end);
  end loop;
  return plan;
end $f$;
select pg_temp.yh_share('public.world_bot_mb_plan(uuid, boolean)');

create or replace function public.world_bot_mech_mb(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare p jsonb := public.world_bot_mb_plan(p_fight, false) -> p_uid::text;
begin
  if p is null then return null; end if;
  return jsonb_build_object('need', coalesce((p ->> 'need')::boolean, false), 'act', p - 'need' - 'miss' - 'base',
    'miss', coalesce(p -> 'miss', '{}'::jsonb), 'noatk', false);
end $f$;
select pg_temp.yh_share('public.world_bot_mech_mb(uuid, uuid)');

select pg_temp.yh_patch('public.world_bot_mech(uuid,uuid)',
  $q$    when 'ttangul' then public.world_bot_mech_ttangul(p_fight, p_uid)
    else null end;$q$,
  $q$    when 'ttangul' then public.world_bot_mech_ttangul(p_fight, p_uid)
    else case when public.world_mb_on(b) then public.world_bot_mech_mb(p_fight, p_uid) end end;$q$);

do $$
begin
  execute format('create or replace function public.world_bot_rules() returns jsonb language plpgsql immutable set search_path = '''' as $g$ begin return %L::jsonb; end $g$',
    jsonb_set(public.world_bot_rules(), '{bosses}', (select jsonb_agg(distinct e) from jsonb_array_elements_text((public.world_bot_rules() -> 'bosses') || '["cheonhyeong", "sugyeja"]'::jsonb) e)));
end $$;
