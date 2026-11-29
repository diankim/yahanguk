create or replace function public.world_bot_mk_held(p_fight uuid, p_uid uuid) returns boolean
 language sql stable set search_path to 'pg_catalog', 'public'
as $f$
  select coalesce((select (f.board -> 'held' ->> p_uid::text)::int = f.round - 1 from public.world_gw_fights f where f.fight_id = p_fight), false)
$f$;
select pg_temp.yh_share('public.world_bot_mk_held(uuid, uuid)');

create or replace function public.world_bot_mk_keeper(p_fight uuid) returns uuid
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare lm jsonb := public.world_mk_lines(); h uuid; b uuid;
begin
  select x.owner_id into h from public.world_gw_members x where x.fight_id = p_fight and x.bot is null and x.out_rounds = 0 and not x.rest
    and x.act ->> 'a' = 'brace' and coalesce((x.act ->> 'm')::int, x.pos) = 5 order by x.joined_at limit 1;
  if h is not null then return h; end if;
  select x.owner_id into b from public.world_gw_members x where x.fight_id = p_fight and x.bot is not null and x.out_rounds = 0
    order by (x.pos = 5) desc,
      (x.pos is not null and (lm -> 'nb' -> '5') @> to_jsonb(x.pos::int) and not public.world_bot_mk_held(p_fight, x.owner_id)) desc,
      coalesce((x.stats ->> 'pres')::numeric, 30) desc, x.joined_at, x.owner_id limit 1;
  return b;
end $f$;
select pg_temp.yh_share('public.world_bot_mk_keeper(uuid)');

create or replace function public.world_bot_mech_mukjeok(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; lm jsonb := public.world_mk_lines();
  k text; ph int; cells int[] := '{}'; lit int[]; claimed int[]; held boolean; kp uuid; warden boolean; keep boolean; need_keep boolean;
  aoe boolean; mim text; cand int; s numeric; rec boolean; best int; bs numeric := -1e9; brec boolean := false; nb5 int[] := array[9, 3, 7, 1];
  mv jsonb := '{}'::jsonb; must_move boolean;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  if f.status <> 'fight' or f.mode <> 'hard' or me.owner_id is null or me.out_rounds > 0 or me.pos is null then return null; end if;
  k := coalesce(f.mech ->> 'k', 'normal'); ph := f.phase;
  aoe := coalesce((f.mech ->> 'aoe')::boolean, false); mim := f.mech ->> 'mimic';
  if k = 'line' then cells := array(select jsonb_array_elements_text(f.mech -> 'cells')::int); end if;
  lit := array(select jsonb_array_elements_text(coalesce(f.board -> 'lit', '[]'::jsonb))::int);
  claimed := array(select coalesce((x.act ->> 'm')::int, x.pos) from public.world_gw_members x
    where x.fight_id = p_fight and x.owner_id <> p_uid and x.act ->> 'a' = 'recall');
  held := public.world_bot_mk_held(p_fight, p_uid);
  kp := public.world_bot_mk_keeper(p_fight);
  warden := kp = p_uid;
  need_keep := k = 'erase' or (k = 'line' and 5 = any (cells));
  keep := warden and need_keep;
  for cand in select c from unnest(array[me.pos::int] || case when held then '{}'::int[] else array(select jsonb_array_elements_text(lm -> 'nb' -> me.pos::text)::int) end) c loop
    s := 0; rec := false;
    if cand = any (cells) and not (keep and cand = 5) then s := s - 100; end if;
    if ph = 3 and cand = me.pos and me.pos <> 5 and not held then s := s - 50; end if;
    if cand = 5 then s := s + case when warden and (keep or ph = 3) then 30 when warden then 12 else -15 end; end if;
    if warden and cand = any (nb5) then s := s + 10; end if;
    if not warden and ph = 3 and cand = any (nb5) then s := s - 2; end if;
    if cand <> me.pos then s := s - 1; end if;
    if (not warden or (cand = any (nb5) and ph <> 3 and not need_keep)) and cand <> 5 and not (cand = any (lit)) and not (cand = any (claimed)) and k <> 'erase' and not aoe
       and coalesce(mim, '') <> 'attack' and not (cand = any (cells)) then
      s := s + 5; rec := true;
    end if;
    s := s + 0.01 * public.world_bot_frac(p_uid, f.round::text || ':' || cand::text);
    if s > bs then bs := s; best := cand; brec := rec; end if;
  end loop;
  if best is distinct from me.pos then mv := jsonb_build_object('m', best); end if;
  must_move := (me.pos = any (cells) and not (keep and me.pos = 5)) or (ph = 3 and me.pos <> 5 and not held);
  if k = 'erase' then
    if warden and best = 5 then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'brace') || mv, 'miss', jsonb_build_object('a', 'guard') || mv, 'noatk', true);
    end if;
    if kp is not null and not warden then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'call', 't', kp) || mv, 'miss', jsonb_build_object('a', 'call', 't', p_uid) || mv, 'noatk', true);
    end if;
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv, 'noatk', true);
  end if;
  if keep and best = 5 then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'brace') || mv, 'miss', jsonb_build_object('a', 'guard') || mv, 'noatk', true);
  end if;
  if best = any (cells) and not (keep and best = 5) then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv, 'noatk', true);
  end if;
  if brec then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'recall') || mv, 'miss', jsonb_build_object('a', 'attack') || mv);
  end if;
  if aoe then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv, 'noatk', true);
  end if;
  if ph = 2 and mim = 'attack' then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard') || mv, 'miss', jsonb_build_object('a', 'attack') || mv, 'noatk', true);
  end if;
  if must_move and mv <> '{}'::jsonb then
    return jsonb_build_object('need', true, 'act', mv, 'miss', '{}'::jsonb);
  end if;
  if mv <> '{}'::jsonb then
    return jsonb_build_object('need', false, 'act', mv);
  end if;
  return null;
end $f$;
select pg_temp.yh_share('public.world_bot_mech_mukjeok(uuid, uuid)');
