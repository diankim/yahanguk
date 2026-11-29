create or replace function public.world_bot_frac(p_uid uuid, p_salt text) returns numeric language sql immutable as $f$
  select ('x' || substr(md5(p_uid::text || ':' || p_salt), 1, 8))::bit(32)::bigint / 4294967296.0
$f$;
select pg_temp.yh_share('public.world_bot_frac(uuid, text)');

create or replace function public.world_bot_mech(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare b text := (select boss_id from public.world_gw_fights where fight_id = p_fight);
begin
  return case b
    when 'gwiheo' then public.world_bot_mech_gwiheo(p_fight, p_uid)
    when 'mukjeok' then public.world_bot_mech_mukjeok(p_fight, p_uid)
    when 'gapgwi' then public.world_bot_mech_gapgwi(p_fight, p_uid)
    when 'baekya' then public.world_bot_mech_baekya(p_fight, p_uid)
    when 'dohaesu' then public.world_bot_mech_dohaesu(p_fight, p_uid)
    when 'ttangul' then public.world_bot_mech_ttangul(p_fight, p_uid)
    else null end;
end $f$;
select pg_temp.yh_share('public.world_bot_mech(uuid, uuid)');

create or replace function public.world_bot_coop(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_bot_rules(); f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; sk record; best text; tgt uuid;
  ph int; w numeric; tot numeric := 0; pick numeric; opts jsonb := '[]'; o jsonb; main text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  ph := case when f.hp * 4 > f.max_hp * 3 then 1 when f.hp * 2 > f.max_hp then 2 when f.hp * 4 > f.max_hp then 3 else 4 end;
  main := r -> 'main' ->> me.job_key;
  for sk in select s.* from public.world_coop_skills s where s.job_key = me.job_key and coalesce((me.cds ->> s.skill_id)::int, 0) <= f.round order by s.unlock_rank loop
    if f.boss_id = 'baekya' and f.board ? 'wn' and coalesce((sk.effect ->> 'strike')::boolean, false) then continue; end if;
    tgt := null;
    if sk.target = 'ally' then
      if sk.effect ->> 'type' = 'revive' then
        select owner_id into tgt from public.world_gw_members where fight_id = p_fight and out_rounds > 0 order by bot nulls first, joined_at limit 1;
        continue when tgt is null;
      elsif sk.effect ->> 'type' in ('heal', 'cleanse_heal', 'shield', 'ward', 'evade', 'cover') then
        select owner_id into tgt from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest and (sk.effect ->> 'type' <> 'cover' or owner_id <> p_uid)
          order by hp + case when bot is null then -10 else 0 end, joined_at limit 1;
        continue when tgt is null;
        continue when sk.effect ->> 'type' in ('heal', 'cleanse_heal') and (select hp from public.world_gw_members where fight_id = p_fight and owner_id = tgt) > 60;
      else
        select owner_id into tgt from public.world_gw_members where fight_id = p_fight and out_rounds = 0 and not rest order by bot nulls first, (stats ->> 'attack')::numeric desc limit 1;
      end if;
    end if;
    continue when sk.effect ->> 'type' = 'heal_all' and (select avg(hp) from public.world_gw_members where fight_id = p_fight and out_rounds = 0) > 65;
    w := case when sk.skill_id = main then (r ->> 'main_p')::numeric else (1 - (r ->> 'main_p')::numeric) / 3 end;
    if sk.skill_id = any (array(select jsonb_array_elements_text(r -> 'early'))) then w := w * case when ph = 1 then 2 else 0.4 end; end if;
    opts := opts || jsonb_build_array(jsonb_build_object('s', sk.skill_id, 't', tgt, 'w', w));
    tot := tot + w;
  end loop;
  if tot <= 0 then return null; end if;
  pick := random() * tot;
  for o in select * from jsonb_array_elements(opts) loop
    pick := pick - (o ->> 'w')::numeric;
    if pick <= 0 then
      return jsonb_build_object('a', 'coop', 's', o ->> 's') || case when o ->> 't' is not null then jsonb_build_object('t', o ->> 't') else '{}'::jsonb end;
    end if;
  end loop;
  return null;
end $f$;
select pg_temp.yh_share('public.world_bot_coop(uuid, uuid)');

create or replace function public.world_bot_pick(p_fight uuid) returns void
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_bot_rules(); f public.world_gw_fights%rowtype; b public.world_gw_members%rowtype; mech jsonb; a jsonb; g jsonb; ph int;
  quirk numeric; cr numeric; br numeric; ok boolean; noatk boolean;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  if f.status <> 'fight' or f.mode <> 'hard' or coalesce(f.mech ->> 'k', '') = 'rest' then return; end if;
  if not exists (select 1 from public.world_gw_members where fight_id = p_fight and bot is not null and act is null and out_rounds = 0) then return; end if;
  ph := case when f.hp * 4 > f.max_hp * 3 then 1 when f.hp * 2 > f.max_hp then 2 when f.hp * 4 > f.max_hp then 3 else 4 end;
  for b in select * from public.world_gw_members where fight_id = p_fight and bot is not null and act is null and out_rounds = 0 order by joined_at loop
    quirk := 1 + (r ->> 'jitter')::numeric * (2 * public.world_bot_frac(b.owner_id, 'q') - 1);
    mech := public.world_bot_mech(p_fight, b.owner_id);
    noatk := coalesce((mech ->> 'noatk')::boolean, false);
    a := null;
    if mech ? 'act' and coalesce((mech ->> 'need')::boolean, true) then
      ok := random() < least(0.97, (r ->> 'mech_ok')::numeric * (1 + 0.05 * (2 * public.world_bot_frac(b.owner_id, 'm') - 1)));
      a := case when ok then mech -> 'act' else coalesce(mech -> 'miss', jsonb_build_object('a', 'attack')) end;
      if not (a ? 'a') then a := null; g := case when ok then mech -> 'act' else coalesce(mech -> 'miss', '{}'::jsonb) end; else g := null; end if;
    else
      g := coalesce(mech -> 'act', '{}'::jsonb);
    end if;
    if a is null then
      if b.hp < (r ->> 'heal_at')::int and b.items_used < (r ->> 'items')::int and random() < (r ->> 'heal_p')::numeric then
        a := jsonb_build_object('a', 'item', 'i', r ->> 'heal_item', 't', b.owner_id);
      else
        cr := coalesce((r -> 'coop' ->> b.job_key)::numeric, 0.08) * quirk * case when ph = 4 then (r ->> 'late_mul')::numeric else 1 end;
        br := coalesce((r -> 'brace' ->> b.job_key)::numeric, 0.03) * quirk;
        if random() < cr then a := public.world_bot_coop(p_fight, b.owner_id); end if;
        if a is null and (noatk or random() < br) then a := jsonb_build_object('a', case when noatk then 'guard' else 'brace' end); end if;
        if a is null then a := jsonb_build_object('a', 'attack'); end if;
      end if;
      a := a || coalesce(g, '{}'::jsonb);
    end if;
    if f.boss_id = 'baekya' and (coalesce((f.board -> 'stun' ->> b.owner_id::text)::int = f.round, false)
        or (f.board ? 'wn' and (a ->> 'a' = 'attack' or (a ->> 'a' = 'coop' and coalesce((select (s.effect ->> 'strike')::boolean from public.world_coop_skills s where s.skill_id = a ->> 's'), false))))) then
      a := jsonb_build_object('a', 'guard');
    end if;
    update public.world_gw_members set act = a, rest = false where fight_id = p_fight and owner_id = b.owner_id;
  end loop;
end $f$;
select pg_temp.yh_share('public.world_bot_pick(uuid)');

create or replace function public.world_bot_mech_gwiheo(p_fight uuid, p_uid uuid) returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare f public.world_gw_fights%rowtype; me public.world_gw_members%rowtype; k text; phys boolean; t uuid; col text; glow text;
begin
  select * into f from public.world_gw_fights where fight_id = p_fight;
  select * into me from public.world_gw_members where fight_id = p_fight and owner_id = p_uid;
  k := f.mech ->> 'k';
  phys := coalesce(me.stats ->> 'style', 'melee') in ('melee', 'ranged');
  if k = 'chain' then
    col := f.mech -> 'colors' ->> p_uid::text; glow := f.mech ->> 'glow';
    if col is not null and (glow is null or glow = col) then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'chain', 'c', col),
        'miss', jsonb_build_object('a', 'chain', 'c', (select v from jsonb_each_text(f.mech -> 'colors') x(k2, v) where v <> col order by random() limit 1)));
    end if;
    return null;
  end if;
  if k = 'name' then
    t := nullif(f.mech ->> 'target', '')::uuid;
    if t is not null and t <> p_uid and exists (select 1 from public.world_gw_members where fight_id = p_fight and owner_id = t and nameless) then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'call', 't', t), 'miss', jsonb_build_object('a', 'attack'));
    end if;
    if me.nameless then return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard'), 'miss', jsonb_build_object('a', 'call', 't', p_uid)); end if;
    return null;
  end if;
  if k = 'vortex' then
    if f.mech ->> 'tank' = p_uid::text then
      return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'brace'), 'miss', jsonb_build_object('a', 'attack'));
    end if;
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'attack'), 'miss', jsonb_build_object('a', 'guard'));
  end if;
  if k = 'face' and ((f.mech ->> 'face' = 'human') <> phys) then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard'), 'miss', jsonb_build_object('a', 'attack'), 'noatk', true);
  end if;
  if coalesce((f.mech ->> 'aoe')::boolean, false) then
    return jsonb_build_object('need', true, 'act', jsonb_build_object('a', 'guard'), 'miss', jsonb_build_object('a', 'attack'));
  end if;
  return null;
end $f$;
select pg_temp.yh_share('public.world_bot_mech_gwiheo(uuid, uuid)');

do $d$ declare b text; begin
  foreach b in array array['mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul'] loop
    if not exists (select 1 from pg_proc where proname = 'world_bot_mech_' || b and pronamespace = 'public'::regnamespace) then
      execute format('create function public.world_bot_mech_%s(p_fight uuid, p_uid uuid) returns jsonb language sql stable set search_path to %L as $s$ select null::jsonb $s$', b, '');
      perform pg_temp.yh_share(format('public.world_bot_mech_%s(uuid, uuid)', b));
    end if;
  end loop;
end $d$;
