create or replace function public.world_raid_lock_until(p_key text, p_nxt timestamptz)
 returns timestamptz language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare rr jsonb := public.world_raid_rotation_rules(); ord text[] := array(select jsonb_array_elements_text(rr -> 'order')); nk text; d int; n int;
begin
  n := array_length(ord, 1);
  select r.boss_key into nk from public.world_raids r where r.kind = 'world' and r.boss_key not like 'isle\_%' and r.status in ('announced', 'signup', 'fight') order by r.spawn_at limit 1;
  d := ((coalesce(array_position(ord, p_key), 1) - coalesce(array_position(ord, nk), 1)) % n + n) % n;
  return p_nxt + make_interval(hours => (rr ->> 'lock_pad_h')::int)
       + d * make_interval(mins => ((rr ->> 'gap_h')::int * 60 + (rr ->> 'jitter_h')::int * 30));
end $f$;

create or replace function public.world_pasu_beat(p_raid uuid, p_fx jsonb, p_tick boolean, p_bt int, p_now numeric, p_ph numeric, p_phase int)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare mk jsonb := public.world_pasu_rules() -> 'mk2'; bf jsonb := p_fx; wd jsonb := mk -> 'ward'; bl jsonb := mk -> 'bell'; ec jsonb := mk -> 'echo';
  wk jsonb := mk -> 'wake'; ly jsonb := mk -> 'layer'; one jsonb := mk -> 'one'; q jsonb := coalesce(p_fx -> 'q', '[]'::jsonb);
  hp int; maxhp int; pat text; sym text; pm numeric; nl int := coalesce((p_fx -> 'ly' ->> 'n')::int, 0); m record; seq int[]; i int; ln int; who uuid; nm text; got int;
  busy boolean; act text; need int;
begin
  select r.hp, r.max_hp into hp, maxhp from public.world_raids r where r.raid_id = p_raid;
  if not (bf ? 'wk_done') and hp * 100 <= maxhp * (wk ->> 'at_pct')::numeric then
    bf := bf || jsonb_build_object('wk', jsonb_build_object('until', round(p_now + (wk ->> 'secs')::numeric, 2)), 'wk_done', true, 'beat_s', (wk ->> 'beat_s')::numeric);
    perform public.world_raid_say(p_raid, 'boss', '긴 잠의 끝 — 파수꾼이 눈을 크게 뜹니다! ' || (wk ->> 'secs') || '초 동안 박자가 두 배로 빨라집니다.');
  elsif bf ? 'wk' and p_now >= (bf -> 'wk' ->> 'until')::numeric then
    bf := bf - 'wk' - 'beat_s';
    perform public.world_raid_say(p_raid, 'good', '파수꾼의 눈꺼풀이 다시 무거워집니다. 박자가 제 빠르기로 돌아왔습니다.');
  end if;

  if nl > 0 and p_now >= coalesce((bf -> 'ly' ->> 't')::numeric, 0) + (ly ->> 'decay_s')::numeric then
    nl := nl - 1; bf := bf || jsonb_build_object('ly', jsonb_build_object('n', nl, 't', round(p_now, 2)));
  end if;

  busy := bf ?| array['pb', 'pe', 'charge'];
  pat := wd -> 'phases' -> least(3, p_phase)::text ->> 'pat';
  sym := case when busy then 'O' else substr(pat, (p_bt % length(pat)) + 1, 1) end;
  pm := case sym when 'S' then (wd ->> 'shut_mul')::numeric when 'H' then (wd ->> 'half_mul')::numeric
             else (wd -> 'phases' -> least(3, p_phase)::text ->> 'open_mul')::numeric + case when bf ? 'pob' then (bl ->> 'clear_bonus')::numeric else 0 end end;
  if sym = 'O' and bf ? 'pob' and p_tick then bf := bf - 'pob'; end if;
  bf := bf || jsonb_build_object('ps', sym, 'pm', round(pm * (1 - nl * (ly ->> 'pct')::numeric / 100.0), 3));

  if p_tick and sym = 'O' and nl > 0 then
    select count(*) into got from public.world_neol_active(p_raid) a where a.fx -> 'pa' ->> 'a' = 'attack' and (a.fx -> 'pa' ->> 't')::numeric >= p_now - 2.2;
    need := least((ly ->> 'open_max')::int, greatest((ly ->> 'open_min')::int, ceil((select count(*) from public.world_neol_active(p_raid)) * (ly ->> 'open_frac')::numeric)::int));
    if got >= need then
      nl := nl - 1; bf := bf || jsonb_build_object('ly', jsonb_build_object('n', nl, 't', round(p_now, 2)));
      perform public.world_raid_say(p_raid, 'good', got || '명이 거둔 박자에 몰아쳐 결 한 겹을 벗겼습니다(남은 겹 ' || nl || ').');
    end if;
  end if;

  if bf ? 'pb' then
    if bf -> 'pb' ->> 's' = 'tell' and p_now >= (bf -> 'pb' ->> 'at')::numeric then
      bf := jsonb_set(bf, '{pb}', (bf -> 'pb') || jsonb_build_object('s', 'ring', 'tl', round(p_now, 2)));
      perform public.world_raid_say(p_raid, 'boss', '종소리가 멎었습니다 — 이제 외운 순서대로 한 박자에 하나씩 종을 치세요!');
    elsif bf -> 'pb' ->> 's' = 'ring' and p_tick then
      seq := array(select jsonb_array_elements_text(bf -> 'pb' -> 'seq')::int); i := (bf -> 'pb' ->> 'i')::int; ln := array_length(seq, 1);
      select x.owner_id, x.name, (x.fx -> 'sp' ->> 'n')::int into who, nm, got from public.world_raid_members x
       where x.raid_id = p_raid and x.fx -> 'sp' ->> 'a' = 'bell' and (x.fx -> 'sp' ->> 't')::numeric > (bf -> 'pb' ->> 'tl')::numeric
       order by (x.fx -> 'sp' ->> 't')::numeric limit 1;
      update public.world_raid_members set fx = fx - 'sp' where raid_id = p_raid and fx -> 'sp' ->> 'a' = 'bell';
      if who is not null and got = seq[i + 1] then
        perform public.world_neol_cnt(p_raid, who, 'b');
        perform public.world_raid_say(p_raid, 'good', nm || ' — ' || (i + 1) || '번째 종을 맞게 쳤습니다(' || got || ').');
      else
        if who is not null then
          perform public.world_raid_hit(p_raid, who, (bl ->> 'miss_dmg')::numeric, 'hit', 0);
        end if;
        nl := least((ly ->> 'cap')::int, nl + 1);
        bf := bf || jsonb_build_object('ly', jsonb_build_object('n', nl, 't', round(p_now, 2)), 'lymax', greatest(nl, coalesce((bf ->> 'lymax')::int, 0)));
        bf := jsonb_set(bf, '{pb,miss}', 'true'::jsonb);
        perform public.world_raid_say(p_raid, 'boss', case when who is null then (i + 1) || '번째 종을 아무도 치지 않았습니다' else nm || '이(가) 틀린 종을 쳤습니다' end || ' — 결 한 겹이 덮입니다(' || nl || '겹).');
      end if;
      i := i + 1;
      if i >= ln then
        if not coalesce((bf -> 'pb' ->> 'miss')::boolean, false) then
          nl := greatest(0, nl - 1);
          bf := bf || jsonb_build_object('ly', jsonb_build_object('n', nl, 't', round(p_now, 2)), 'pob', true);
          perform public.world_raid_say(p_raid, 'good', '종 순서를 모두 맞혔습니다! 결 한 겹이 벗겨지고 다음 거둔 박자가 더 크게 열립니다.');
        end if;
        bf := (bf - 'pb') || jsonb_build_object('free', round(p_now + (one ->> 'gap')::numeric * 2, 2));
      else
        bf := jsonb_set(bf, '{pb}', (bf -> 'pb') || jsonb_build_object('i', i, 'tl', round(p_now, 2)));
      end if;
    end if;
  elsif bf ? 'pe' then
    if bf -> 'pe' ->> 's' = 'tell' and p_now >= (bf -> 'pe' ->> 'at')::numeric then
      select a.fx -> 'pa' ->> 'a' into act from public.world_neol_active(p_raid) a
       where (a.fx -> 'pa' ->> 't')::numeric >= p_now - (ec ->> 'look_s')::numeric and a.fx -> 'pa' ->> 'a' in ('attack', 'guard', 'item', 'coop')
       group by 1 order by count(*) desc, (a.fx -> 'pa' ->> 'a') = 'attack' desc limit 1;
      act := coalesce(act, 'attack');
      bf := jsonb_set(bf, '{pe}', jsonb_build_object('s', 'hit', 'act', act, 'left', (ec ->> 'beats')::int, 't0', round(p_now, 2)));
      perform public.world_raid_say(p_raid, 'boss', '되짚는 술 — 파수꾼이 가장 많이 본 행동(' || case act when 'guard' then '방어' when 'item' then '물품' when 'coop' then '협동 기술' else '공격' end || ')을 노립니다! ' || (ec ->> 'beats') || '박자 동안 다른 행동을 고르세요.');
    elsif bf -> 'pe' ->> 's' = 'hit' and p_tick then
      for m in select a.owner_id, a.level from public.world_neol_active(p_raid) a
                where a.fx -> 'pa' ->> 'a' = bf -> 'pe' ->> 'act' and (a.fx -> 'pa' ->> 't')::numeric >= p_now - 2.2 order by a.owner_id loop
        perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (ec ->> 'mul')::numeric, 'hit', 0);
        perform public.world_neol_cnt(p_raid, m.owner_id, 'h');
      end loop;
      if (bf -> 'pe' ->> 'left')::int <= 1 then bf := (bf - 'pe') || jsonb_build_object('free', round(p_now + (one ->> 'gap')::numeric * 2, 2));
      else bf := jsonb_set(bf, '{pe,left}', to_jsonb((bf -> 'pe' ->> 'left')::int - 1)); end if;
    end if;
  elsif p_tick and not (bf ? 'charge') and p_now >= coalesce((bf ->> 'free')::numeric, 0) and not (bf ? 'wk') then
    if p_phase >= (bl ->> 'from_phase')::int and p_bt % (bl ->> 'every')::int = (bl ->> 'off')::int then
      ln := (bl -> 'len' ->> least(3, p_phase)::text)::int;
      seq := array(select g from generate_series(1, 4) g order by random() limit ln);
      bf := bf || jsonb_build_object('pb', jsonb_build_object('s', 'tell', 'at', round(p_now + (bl ->> 'tell')::numeric, 2), 'seq', to_jsonb(seq), 'i', 0));
      perform public.world_raid_say(p_raid, 'boss', '옛 종이 울립니다 — ' || array_to_string(seq, ' · ') || ' — 순서를 외우세요!');
    elsif p_bt % (ec ->> 'every')::int = (ec ->> 'off')::int then
      bf := bf || jsonb_build_object('pe', jsonb_build_object('s', 'tell', 'at', round(p_now + (ec ->> 'tell')::numeric, 2)));
      perform public.world_raid_say(p_raid, 'boss', '파수꾼이 지난 몇 박자를 되짚어 봅니다… ' || (ec ->> 'tell') || '초 뒤, 가장 많이 고른 행동을 노립니다.');
    else
      if p_phase >= 3 and p_bt % (one ->> 'charge')::int = 0 and not q ? 'charge' then q := q || '["charge"]'::jsonb; end if;
      if p_bt % (one ->> 'swing')::int = 0 and not q ? 'swing' then q := q || '["swing"]'::jsonb; end if;
      if q ? 'swing' then bf := bf || '{"_swing": true}'::jsonb; q := q - 'swing';
      elsif q ? 'charge' then
        bf := bf || jsonb_build_object('charge', jsonb_build_object('left', 4, 'until', round(extract(epoch from now())::numeric + 8, 2), 'need', public.world_raid_charge_need(p_raid, 'world', maxhp), 'got', 0));
        q := q - 'charge';
        perform public.world_raid_say(p_raid, 'boss', '파수꾼이 결을 한꺼번에 세우려 기운을 모읍니다. ' || public.world_raid_charge_need(p_raid, 'world', maxhp) || ' 넘게 몰아쳐 끊거나, 방어하세요!');
      end if;
    end if;
  end if;
  return bf || jsonb_build_object('q', q);
end $f$;

create or replace function public.world_pasu_view(p_raid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare rd public.world_raids%rowtype; t numeric := extract(epoch from now()); wd jsonb := public.world_pasu_rules() -> 'mk2' -> 'ward'; pat text; b int; nx text := '';
begin
  select * into rd from public.world_raids where raid_id = p_raid;
  if not found or rd.boss_key <> 'pasu' then return null; end if;
  pat := wd -> 'phases' -> least(3, rd.phase)::text ->> 'pat'; b := coalesce((rd.fx ->> 'beat')::int, 0);
  for i in 0 .. (wd ->> 'preview')::int - 1 loop nx := nx || substr(pat, ((b + i) % length(pat)) + 1, 1); end loop;
  return jsonb_build_object('now', rd.fx ->> 'ps', 'next', nx, 'mul', rd.fx -> 'pm', 'layers', coalesce((rd.fx -> 'ly' ->> 'n')::int, 0),
    'beat_s', coalesce((rd.fx ->> 'beat_s')::numeric, 2),
    'bell', case when rd.fx ? 'pb' then jsonb_build_object('stage', rd.fx -> 'pb' ->> 's', 'i', (rd.fx -> 'pb' ->> 'i')::int,
      'n', jsonb_array_length(rd.fx -> 'pb' -> 'seq'), 'seq', case when rd.fx -> 'pb' ->> 's' = 'tell' then rd.fx -> 'pb' -> 'seq' end,
      'secs', case when rd.fx -> 'pb' ->> 's' = 'tell' then greatest(0, round((rd.fx -> 'pb' ->> 'at')::numeric - t, 1)) end) end,
    'echo', case when rd.fx ? 'pe' then jsonb_build_object('stage', rd.fx -> 'pe' ->> 's', 'act', rd.fx -> 'pe' ->> 'act', 'left', (rd.fx -> 'pe' ->> 'left')::int,
      'secs', case when rd.fx -> 'pe' ->> 's' = 'tell' then greatest(0, round((rd.fx -> 'pe' ->> 'at')::numeric - t, 1)) end) end,
    'wake', case when rd.fx ? 'wk' then jsonb_build_object('secs', greatest(0, round((rd.fx -> 'wk' ->> 'until')::numeric - t, 1))) end);
end $f$;

create or replace function public.world_pasu_after(p_raid uuid, p_won boolean)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare rd public.world_raids%rowtype; pr jsonb := public.world_pasu_rules(); res jsonb; nxt timestamptz; tw text; reg text; twn text; u timestamptz;
begin
  select * into rd from public.world_raids where raid_id = p_raid;
  res := pr -> 'result' -> case when p_won then 'win' else 'fail' end;
  tw := coalesce(pr -> 'pairs' ->> rd.region_id, (select e.key from jsonb_each_text(pr -> 'pairs') e where e.value = rd.region_id limit 1));
  nxt := public.world_raid_schedule_next();
  u := public.world_raid_lock_until('pasu', nxt);
  delete from public.world_raid_locks where kind in ('calm', 'rise');
  insert into public.world_raid_locks(region_id, raid_id, until, kind)
  select z, p_raid, u, res ->> 'kind' from unnest(array_remove(array[rd.region_id, tw], null)) z
  on conflict (region_id, kind) do update set raid_id = excluded.raid_id, until = excluded.until;
  select region_name into reg from public.world_map_regions where region_id = rd.region_id;
  select region_name into twn from public.world_map_regions where region_id = tw;
  perform public.world_raid_chat_k('pasu', replace(replace(replace(pr -> 'notice' ->> case when p_won then 'win' else 'fail' end, '{boss}', rd.boss_name), '{reg}', coalesce(reg, '')), '{twin}', coalesce(twn, reg, '')));
end $f$;

do $$ declare f text; begin
  foreach f in array array['world_pasu_rules()', 'world_raid_rotation_rules()', 'world_raid_lock_until(text, timestamptz)',
    'world_pasu_beat(uuid, jsonb, boolean, integer, numeric, numeric, integer)', 'world_pasu_view(uuid)', 'world_pasu_after(uuid, boolean)'] loop
    perform pg_temp.yh_share('public.' || f);
  end loop;
end $$;
