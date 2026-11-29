create or replace function public.world_bot_du_geo() returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare cells jsonb := public.world_boss_rules() -> 'ttangul' -> 'board' -> 'cells'; idx jsonb := '{}'; g jsonb := '{}'; i int; q int; r int; d int; dv int[]; st jsonb; nb jsonb; o int; ov numeric[]; bv numeric[]; nq int; nr int; z int;
begin
  for i in 1 .. jsonb_array_length(cells) loop
    idx := idx || jsonb_build_object((cells -> (i - 1) ->> 0) || ',' || (cells -> (i - 1) ->> 1), i);
  end loop;
  for i in 1 .. jsonb_array_length(cells) loop
    q := (cells -> (i - 1) ->> 0)::int; r := (cells -> (i - 1) ->> 1)::int;
    st := '[]'; nb := '[]'; o := null; bv := null;
    for d in 0 .. 5 loop
      dv := public.world_du_dir(d);
      nq := q + dv[1][1]; nr := r + dv[1][2];
      z := (idx ->> (nq || ',' || nr))::int;
      st := st || coalesce(to_jsonb(z), 'null'::jsonb);
      ov := array[greatest(abs(nq), abs(nr), abs(nq + nr)), abs(q * dv[1][1] + r * dv[1][2])];
      if bv is null or ov[1] > bv[1] or (ov[1] = bv[1] and ov[2] > bv[2]) then bv := ov; o := d; end if;
    end loop;
    nb := coalesce((select jsonb_agg(v order by v::int) from jsonb_array_elements(st) v where v <> 'null'::jsonb and v::int <> 10), '[]');
    g := g || jsonb_build_object(i::text, jsonb_build_object('ring', greatest(abs(q), abs(r), abs(q + r)), 'out', o, 's', st, 'nb', nb));
  end loop;
  return g;
end $f$;
select pg_temp.yh_share('public.world_bot_du_geo()');

create or replace function public.world_bot_du_nbg(g jsonb, c int) returns int[]
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select coalesce(array(select jsonb_array_elements_text(g -> c::text -> 'nb')::int), '{}') $f$;
select pg_temp.yh_share('public.world_bot_du_nbg(jsonb, int)');

create or replace function public.world_bot_du_ringg(g jsonb, c int) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select (g -> c::text ->> 'ring')::int $f$;
select pg_temp.yh_share('public.world_bot_du_ringg(jsonb, int)');

create or replace function public.world_bot_du_stepg(g jsonb, c int, d int) returns int
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select (g -> c::text -> 's' ->> (((d % 6) + 6) % 6))::int $f$;
select pg_temp.yh_share('public.world_bot_du_stepg(jsonb, int, int)');

create or replace function public.world_bot_du_open(g jsonb, b jsonb, c int) returns boolean
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$
  select c is not null and c <> 10 and g ? c::text and not (coalesce((b ->> 'gone')::boolean, false) and public.world_bot_du_ringg(g, c) = 2) and not (coalesce(b -> 'holes', '{}'::jsonb) ? c::text)
$f$;
select pg_temp.yh_share('public.world_bot_du_open(jsonb, jsonb, int)');

create or replace function public.world_bot_du_ddb(g jsonb, b jsonb, a int, t int) returns int
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare seen int[] := array[a]; fr int[] := array[a]; nx int[]; d int := 0; c int; z int;
begin
  if a is null or t is null then return 99; end if;
  while d < 20 loop
    if t = any (fr) then return d; end if;
    nx := '{}';
    foreach c in array fr loop foreach z in array public.world_bot_du_nbg(g, c) loop
      if not z = any (seen) and (z = t or public.world_bot_du_open(g, b, z)) then seen := seen || z; nx := nx || z; end if;
    end loop; end loop;
    exit when cardinality(nx) = 0;
    fr := nx; d := d + 1;
  end loop;
  return 99;
end $f$;
select pg_temp.yh_share('public.world_bot_du_ddb(jsonb, jsonb, int, int)');

create or replace function public.world_bot_du_push(g jsonb, b jsonb, c int, d int, n int) returns int
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare i int; nx int; dd int;
begin
  for i in 1 .. greatest(0, n) loop
    dd := coalesce(d, (g -> c::text ->> 'out')::int);
    nx := public.world_bot_du_stepg(g, c, dd);
    if nx = 10 then exit; end if;
    if nx is null or not public.world_bot_du_open(g, b, nx) then return null; end if;
    c := nx;
  end loop;
  return c;
end $f$;
select pg_temp.yh_share('public.world_bot_du_push(jsonb, jsonb, int, int, int)');

create or replace function public.world_bot_du_cell(g jsonb, b jsonb, rb jsonb, uid uuid, c int, brace boolean) returns jsonb
 language plpgsql immutable set search_path to 'pg_catalog', 'public'
as $f$
declare h jsonb; sc numeric := 0; cells int[]; p int; l int; br int := case when brace then 1 else 0 end;
begin
  if not public.world_bot_du_open(g, b, c) then return jsonb_build_object('s', -5000, 'p', c, 'fell', true); end if;
  if public.world_bot_du_ringg(g, c) = 1 then sc := sc + 2; end if;
  sc := sc - 3 * (6 - (select count(*) from unnest(public.world_bot_du_nbg(g, c)) z where public.world_bot_du_open(g, b, z)) - case when public.world_bot_du_ringg(g, c) = 2 then 3 else 0 end);
  p := c;
  for h in select e from jsonb_array_elements(coalesce(b -> 'hz', '[]'::jsonb)) with ordinality q(e, o) order by case e ->> 'k' when 'weight' then 2 when 'shave' then 3 else 1 end, o loop
    l := (h ->> 'left')::int;
    cells := case when h ->> 'k' in ('weight', 'boulder', 'slide') then array(select jsonb_array_elements_text(h -> 'cells')::int) else '{}'::int[] end;
    if h ->> 'k' = 'pull' then continue; end if;
    if l > 0 then
      if h ->> 'k' = 'fist' and (h ->> 't')::uuid = uid and public.world_bot_du_ringg(g, c) = 2 then sc := sc - 8 / l; end if;
      if h ->> 'k' = 'shave' and public.world_bot_du_ringg(g, c) = 2 then sc := sc - 300 / l; end if;
      if h ->> 'k' = 'weight' and c = any (cells) then sc := sc - 60 / l; end if;
      if h ->> 'k' in ('slide', 'boulder') and c = any (cells) and l <= 1 then sc := sc - 15; end if;
      continue;
    end if;
    if h ->> 'k' = 'fist' then
      continue when (h ->> 't')::uuid <> uid;
      sc := sc - case when brace then 5 else 20 end;
      p := public.world_bot_du_push(g, b, p, null, coalesce((rb -> 'fist' ->> 'push')::int, 1) - br);
    elsif h ->> 'k' = 'slide' and p = any (cells) then
      sc := sc - 30; p := public.world_bot_du_push(g, b, p, null, coalesce((rb -> 'slide' ->> 'push')::int, 1) - br);
    elsif h ->> 'k' = 'boulder' and p = any (cells) then
      sc := sc - 35; p := public.world_bot_du_push(g, b, p, (h ->> 'dir')::int, coalesce((rb -> 'boulder' ->> 'push')::int, 1) - br);
    elsif h ->> 'k' = 'tilt' then
      p := public.world_bot_du_push(g, b, p, (h ->> 'dir')::int, coalesce((rb -> 'final' ->> 'push')::int, 1) - br);
    elsif h ->> 'k' = 'weight' and p = any (cells) then p := null;
    elsif h ->> 'k' = 'shave' and public.world_bot_du_ringg(g, p) = 2 then p := null;
    end if;
    if p is null then return jsonb_build_object('s', -5000, 'p', c, 'fell', true); end if;
  end loop;
  return jsonb_build_object('s', sc, 'p', p);
end $f$;
select pg_temp.yh_share('public.world_bot_du_cell(jsonb, jsonb, jsonb, uuid, int, boolean)');

create or replace function public.world_bot_du_plan(p_fight uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; rb jsonb; x public.world_gw_members; pull jsonb; pc int; pl int; carriers uuid[] := '{}'; picker uuid; w int;
  c int; z int; tr jsonb; s numeric; o jsonb; opts jsonb := '{}'; ch jsonb := '{}'; g jsonb; dd int; pickers jsonb := '{}';
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.boss_id <> 'ttangul' or f.status <> 'fight' then return null; end if;
  rb := public.world_boss_fight_rules(p_fight) -> 'board';
  g := public.world_bot_du_geo();
  select e into pull from jsonb_array_elements(coalesce(f.board -> 'hz', '[]'::jsonb)) e where e ->> 'k' = 'pull' and not coalesce((e ->> 'wm')::boolean, false) and public.world_bot_du_open(g, f.board, (e ->> 'c')::int) order by (e ->> 'left')::int, (e ->> 'c')::int limit 1;
  pc := (pull ->> 'c')::int; pl := (pull ->> 'left')::int;
  if pull is not null or (coalesce(f.mech -> 'mechs', '[]'::jsonb) ? 'pull' and not coalesce((f.board ->> 'gone')::boolean, false)) then
    carriers := array(select owner_id from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and bot is not null and pos is not null and coalesce(gval, 0) > 0 order by joined_at);
    while cardinality(carriers) + (select count(*) from jsonb_object_keys(pickers))::int < 2 loop
      select y.owner_id, (w2)::int into picker, w from public.world_gw_members y, jsonb_array_elements_text(coalesce(f.board -> 'wedges', '[]'::jsonb)) w2
        where y.fight_id = p_fight and y.out_rounds = 0 and y.bot is not null and y.pos is not null and y.pos <> (w2)::int and coalesce(y.gval, 0) = 0
          and not pickers ? y.owner_id::text and not exists (select 1 from jsonb_each_text(pickers) pk where pk.value = w2)
        order by public.world_bot_du_ddb(g, f.board, y.pos, (w2)::int) + case when pc is not null then public.world_bot_du_ddb(g, f.board, (w2)::int, pc) else 0 end
          + case when y.job_key in ('artificer', 'bloodknight') then 1 else 0 end, y.joined_at, (w2)::int limit 1;
      exit when picker is null;
      pickers := pickers || jsonb_build_object(picker::text, w);
      picker := null; w := null;
    end loop;
  end if;
  for x in select * from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and bot is not null and pos is not null order by joined_at loop
    o := '[]';
    foreach c in array array[x.pos] || public.world_bot_du_nbg(g, x.pos) loop
      for z in 0 .. 1 loop
        tr := public.world_bot_du_cell(g, f.board, rb, x.owner_id, c, z = 1);
        s := (tr ->> 's')::numeric - case when z = 1 then 6 else 0 end - case when c = x.pos then 0 else 0.5 end;
        if x.owner_id = any (carriers) and pc is not null then
          if pl = 0 then s := s + case when c = pc and z = 0 then 400 else 0 end;
          else dd := least(8, public.world_bot_du_ddb(g, f.board, coalesce((tr ->> 'p')::int, c), pc)); s := s - 60 * greatest(0, dd - greatest(0, pl - 1)) - 35 * dd; end if;
        elsif pickers ? x.owner_id::text then
          w := (pickers ->> x.owner_id::text)::int;
          s := s + case when c = w and c <> x.pos then 250 else -40 * least(8, public.world_bot_du_ddb(g, f.board, c, w)) end;
        end if;
        o := o || jsonb_build_array(tr || jsonb_build_object('s', s, 'c', c, 'br', z = 1));
      end loop;
    end loop;
    opts := opts || jsonb_build_object(x.owner_id::text, o);
    ch := ch || jsonb_build_object(x.owner_id::text, (select e from jsonb_array_elements(o) e order by (e ->> 's')::numeric desc, (e ->> 'c')::int = x.pos desc limit 1));
  end loop;
  return jsonb_build_object('round', f.round, 'pc', pc, 'pl', pl, 'carriers', to_jsonb(carriers), 'pickers', pickers, 'opts', opts, 'ch', ch);
end $f$;
select pg_temp.yh_share('public.world_bot_du_plan(uuid)');

create or replace function public.world_bot_mech_ttangul(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; pl jsonb; o jsonb; opt jsonb; stay jsonb; alt jsonb; best int; br boolean;
  pc int; carrier boolean; aoe boolean; act jsonb; miss jsonb; mv jsonb; gap numeric;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if not found or f.boss_id <> 'ttangul' or f.status <> 'fight' then return null; end if;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if not found or me.out_rounds > 0 or me.pos is null then return null; end if;
  pl := public.world_bot_du_plan(p_fight);
  o := pl -> 'ch' -> p_uid::text;
  if o is null then return null; end if;
  opt := pl -> 'opts' -> p_uid::text;
  best := (o ->> 'c')::int; br := coalesce((o ->> 'br')::boolean, false);
  pc := (pl ->> 'pc')::int;
  carrier := coalesce(pl -> 'carriers' @> to_jsonb(p_uid::text), false);
  aoe := coalesce((f.mech ->> 'aoe')::boolean, false);
  mv := case when best is distinct from me.pos then jsonb_build_object('m', best) else '{}'::jsonb end;
  select e into stay from jsonb_array_elements(opt) e where (e ->> 'c')::int = me.pos and not (e ->> 'br')::boolean limit 1;
  if carrier and (pl ->> 'pl')::int = 0 and best = pc and not br and coalesce(me.gval, 0) > 0 then
    act := jsonb_build_object('a', 'stop') || mv;
    miss := case when best is distinct from me.pos and coalesce((stay ->> 's')::numeric, -9999) > -4000 then jsonb_build_object('a', 'stop') else jsonb_build_object('a', 'attack') || mv end;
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
select pg_temp.yh_share('public.world_bot_mech_ttangul(uuid, uuid)');
