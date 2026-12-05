create table if not exists public.world_raid_regrows (
  raid_id uuid primary key references public.world_raids(raid_id) on delete cascade,
  pct numeric not null default 0
);
alter table public.world_raid_regrows enable row level security;
revoke all on public.world_raid_regrows from public, anon, authenticated;

create or replace function public.world_raid_regrow_take(p_raid uuid, p_pct numeric)
 returns integer language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare mx int; cap numeric := (public.world_raid_boss_rules(p_raid) -> 'mk2' -> 'miss' ->> 'cap')::numeric; used numeric; take numeric;
begin
  select max_hp into mx from public.world_raids where raid_id = p_raid;
  if mx is null or coalesce(p_pct, 0) <= 0 then return 0; end if;
  if cap is null then return ceil(mx * p_pct / 100.0)::int; end if;
  insert into public.world_raid_regrows(raid_id) values (p_raid) on conflict do nothing;
  select pct into used from public.world_raid_regrows where raid_id = p_raid for update;
  take := least(p_pct, greatest(cap - used, 0));
  if take <= 0 then return 0; end if;
  update public.world_raid_regrows set pct = pct + take where raid_id = p_raid;
  return ceil(mx * take / 100.0)::int;
end $f$;
revoke all on function public.world_raid_regrow_take(uuid, numeric) from public, anon, authenticated;

do $m$
declare d text;
  a1 text := $a$n := ceil(rd.max_hp * pct / 100.0)::int;$a$;
  a2 text := $a$'(체력 +' || pct::text || '%'$a$;
  r1 text := $a$elsif tick and rd.phase = 3 and bt % 11 = 0 then$a$;
  r2 text := $a$elsif tick and bt % 7 = 0 then$a$;
  r3 text := $a$elsif tick and rd.phase >= 2 and bt % 5 = 0 then$a$;
  r4 text := $a$rd.hp := least(rd.max_hp, rd.hp + coalesce((rfx ->> '_hp')::int, 0)); rfx := rfx - '_hp';$a$;
  sw text;
begin
  d := pg_get_functiondef('public.world_raid_regrow_say(uuid, boolean)'::regprocedure);
  if position(a1 in d) = 0 or position(a2 in d) = 0 then raise exception 'world_raid_regrow_say shape changed'; end if;
  d := replace(d, a1, $a$n := public.world_raid_regrow_take(p_raid, pct);$a$);
  d := replace(d, a2, $a$'(체력 +' || round(n * 100.0 / rd.max_hp, 1)::text || '%'$a$);
  execute d;

  d := pg_get_functiondef('public.world_raid_action(uuid, text, text, uuid, text)'::regprocedure);
  if position(r1 in d) = 0 or position(r2 in d) = 0 or position(r3 in d) = 0 or position(r4 in d) = 0
     or (length(d) - length(replace(d, r2, ''))) / length(r2) <> 1 then raise exception 'world_raid_action shape changed'; end if;
  sw := substr(d, position(r2 in d) + length(r2), position(r3 in d) - position(r2 in d) - length(r2));
  d := replace(d, r1, $a$elsif tick and rd.phase = 3 and bt % 11 = 0 and rd.boss_key is distinct from 'neol' then$a$);
  d := replace(d, r2, $a$elsif tick and bt % 7 = 0 and rd.boss_key is distinct from 'neol' then$a$);
  d := replace(d, r4, r4 || E'\n    if rfx ? ''_swing'' then\n      rfx := rfx - ''_swing'';' || sw || E'    end if;');
  execute d;
end $m$;

create or replace function public.world_neol_beat(p_raid uuid, p_fx jsonb, p_tick boolean, p_bt integer, p_now numeric, p_ph numeric, p_phase integer)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $function$
declare mk jsonb := public.world_neol_rules() -> 'mk2'; bf jsonb := p_fx; m record; pick uuid; nm text; t0 numeric; n numeric; ppl int; tot numeric; d int;
  tanks jsonb := public.world_shadow_rules() -> 'tank_pres' -> 'jobs'; w jsonb := mk -> 'weight'; ti jsonb := mk -> 'tide'; dr jsonb := mk -> 'dry'; co jsonb := mk -> 'core';
  one jsonb := mk -> 'one'; gap numeric := coalesce((mk -> 'one' ->> 'gap')::numeric, 2); q jsonb := coalesce(p_fx -> 'q', '[]'::jsonb); nk text; bname text;
  hpadd int := 0; need numeric; maxhp int; g boolean; cnt int; tall uuid[]; tms uuid[]; tn int; pc numeric := coalesce((mk -> 'miss' ->> 'pierce')::numeric, 0);
begin
  select max_hp, boss_name into maxhp, bname from public.world_raids where raid_id = p_raid;
  if bf ? 'nopen' and p_now >= (bf -> 'nopen' ->> 'until')::numeric then bf := bf - 'nopen'; end if;

  if bf ? 'nw' and p_now >= (bf -> 'nw' ->> 'at')::numeric then
    t0 := (bf -> 'nw' ->> 'at')::numeric;
    update public.world_raid_members set fx = fx - 'nw' where raid_id = p_raid and fx ? 'nw';
    select a.owner_id, a.name into pick, nm from public.world_neol_active(p_raid) a where a.owner_id = (bf -> 'nw' ->> 'tgt')::uuid;
    if pick is null then select a.owner_id, a.name into pick, nm from public.world_neol_active(p_raid) a order by a.pres desc, random() limit 1; end if;
    if pick is not null then
      select coalesce(sum(case when tanks ? a.job_key then (w ->> 'tank_n')::numeric else 1 end), 0), count(*) into n, ppl
        from public.world_neol_active(p_raid) a where a.owner_id = pick or coalesce((a.ng ->> 't')::numeric, 0) >= t0 - (w ->> 'window')::numeric;
      tn := least((w ->> 'team')::int, (select count(*)::int from public.world_neol_active(p_raid)));
      perform public.world_raid_say(p_raid, 'boss', '고인 무게가 ' || nm || '에게 떨어집니다' || case when ppl > 1 then '(' || ppl || '명이 나눠 짐)' else '(혼자 받음)' end || '!');
      for m in select a.owner_id, a.level, a.job_key, coalesce((a.ng ->> 't')::numeric, 0) >= t0 - (w ->> 'window')::numeric as gd
                 from public.world_neol_active(p_raid) a where a.owner_id = pick or coalesce((a.ng ->> 't')::numeric, 0) >= t0 - (w ->> 'window')::numeric
                 order by a.owner_id loop
        tot := public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (w ->> 'mul')::numeric * coalesce((bf -> 'nw' ->> 'mul')::numeric, 1)
             * case when ppl = 1 then (w ->> 'solo')::numeric else 1 end * case when tanks ? m.job_key then (w ->> 'tank_n')::numeric else 1 end / greatest(1, n);
        if m.gd then update public.world_raid_members set fx = fx || '{"guard": 1}'::jsonb where raid_id = p_raid and owner_id = m.owner_id; end if;
        d := public.world_raid_hit(p_raid, m.owner_id, tot, 'weight', case when ppl < tn then pc else 0 end);
        if m.gd and d > 0 then perform public.world_raid_credit(p_raid, m.owner_id, d * case when ppl = 1 then (w ->> 'hold')::numeric else 1 end, 'guard'); end if;
        if ppl >= tn then perform public.world_neol_cnt(p_raid, m.owner_id, 'w'); end if;
      end loop;
      if ppl < tn then hpadd := hpadd + public.world_raid_regrow_say(p_raid, ppl <= 1); end if;
    end if;
    bf := bf - 'nw';
  end if;

  if bf ? 'nt' then
    if bf -> 'nt' ->> 's' = 'tell' and p_now >= (bf -> 'nt' ->> 'at')::numeric then
      perform public.world_raid_say(p_raid, 'boss', '첫 물이 덮칩니다! 곧 되밀려 옵니다 — 이번엔 방어를 푸세요!');
      tall := '{}'; tms := '{}';
      for m in select a.owner_id, a.level, coalesce((a.ng ->> 'on')::boolean, false) as on_g from public.world_neol_active(p_raid) a order by a.owner_id loop
        tall := tall || m.owner_id;
        if not m.on_g then tms := tms || m.owner_id; end if;
        perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (ti ->> 'first')::numeric, 'slam', case when m.on_g then 0 else pc end);
      end loop;
      bf := bf || jsonb_build_object('nt', jsonb_build_object('s', 'ebb', 'at', round(p_now + (ti ->> 'gap')::numeric, 2), 't1', round(p_now, 2), 'all', to_jsonb(tall), 'ms', to_jsonb(tms)));
    elsif bf -> 'nt' ->> 's' = 'ebb' and p_now >= (bf -> 'nt' ->> 'at')::numeric then
      cnt := 0;
      tall := array(select jsonb_array_elements_text(coalesce(bf -> 'nt' -> 'all', '[]'::jsonb))::uuid);
      tms := array(select jsonb_array_elements_text(coalesce(bf -> 'nt' -> 'ms', '[]'::jsonb))::uuid);
      for m in select a.owner_id, a.level, coalesce((a.ng ->> 'on')::boolean, false) as on_g, a.acted from public.world_neol_active(p_raid) a order by a.owner_id loop
        tall := tall || m.owner_id;
        if m.on_g then
          tms := tms || m.owner_id;
          update public.world_raid_members set fx = fx - 'guard' where raid_id = p_raid and owner_id = m.owner_id;
          perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (ti ->> 'first')::numeric * (ti ->> 'ebb')::numeric, 'ebb', pc);
          cnt := cnt + 1;
        elsif extract(epoch from m.acted) >= (bf -> 'nt' ->> 't1')::numeric then
          perform public.world_neol_cnt(p_raid, m.owner_id, 'e');
        end if;
      end loop;
      perform public.world_raid_say(p_raid, case when cnt > 0 then 'boss' else 'good' end, '물이 거꾸로 되밀려 옵니다' || case when cnt > 0 then ' — 방어하던 ' || cnt || '명이 휩쓸렸습니다.' when cardinality(tms) > 0 then ' — 되밀린 물은 모두 비켜섰습니다.' else ' — 모두 비켜섰습니다.' end);
      if cardinality(tms) > 0 then
        hpadd := hpadd + public.world_raid_regrow_say(p_raid, (select count(distinct x) from unnest(tms) x) >= (select count(distinct x) from unnest(tall) x));
      end if;
      bf := bf - 'nt';
    end if;
  end if;

  if p_tick then
    for m in select x.owner_id, x.name, (x.fx -> 'dry' ->> 'n')::int as n from public.world_raid_members x
              where x.raid_id = p_raid and x.fx ? 'dry' and x.out_until is null and x.left_at is null and coalesce((x.fx -> 'dry' ->> 'b')::int, -1) < p_bt order by x.owner_id loop
      perform public.world_raid_hit(p_raid, m.owner_id, (dr ->> 'dmg')::numeric, 'dry');
      if m.n <= 1 then
        update public.world_raid_members set fx = (fx - 'dry') || jsonb_build_object('stiff', jsonb_build_object('n', least((dr ->> 'stiff_cap')::int, coalesce((fx -> 'stiff' ->> 'n')::int, 0) + 1), 'pct', (dr ->> 'stiff')::numeric, 'lo', true, 't', coalesce((fx -> 'stiff' ->> 't')::numeric, round(extract(epoch from now())::numeric + coalesce((dr ->> 'stiff_s')::numeric, 60), 2))))
         where raid_id = p_raid and owner_id = m.owner_id;
        perform public.world_raid_say(p_raid, 'boss', m.name || ' — 끝내 마른 몸이 굳었습니다(주는 피해 −' || (dr ->> 'stiff') || '%, 겹침 · ' || coalesce(dr ->> 'stiff_s', '60') || '초가 지나거나 체력을 다시 ' || (dr ->> 'line') || ' 넘게 채우면 한 겹씩 풀림).');
      else
        update public.world_raid_members set fx = jsonb_set(fx, '{dry}', jsonb_build_object('n', m.n - 1, 'b', p_bt)) where raid_id = p_raid and owner_id = m.owner_id and fx ? 'dry';
      end if;
    end loop;
  end if;

  if bf ? 'nc' and p_now >= (bf -> 'nc' ->> 'until')::numeric then
    hpadd := hpadd + public.world_raid_regrow_take(p_raid, (co ->> 'regrow')::numeric);
    bf := (bf - 'nc') || jsonb_build_object('relock', (co ->> 'relock')::numeric);
    perform public.world_raid_say(p_raid, 'boss', '고임 심을 트지 못했습니다. 물이 다시 고여 너울이 되살아납니다(체력 +' || (co ->> 'regrow') || '%) — 다음 고임 무게가 더 무겁습니다.');
  end if;

  if bf ? 'cur' and not bf ? (bf ->> 'cur') then
    bf := (bf - 'cur') || jsonb_build_object('free', round(p_now + gap, 2));
  end if;

  if p_tick then
    if p_bt % (case when p_phase >= 3 then w ->> 'every3' else w ->> 'every' end)::int = (w ->> 'off')::int and not q ? 'nw' then q := q || '["nw"]'::jsonb; end if;
    if p_bt % (ti ->> 'every')::int = (ti ->> 'off')::int and not q ? 'nt' then q := q || '["nt"]'::jsonb; end if;
    if p_phase >= (co ->> 'from_phase')::int and p_bt % (co ->> 'every')::int = (co ->> 'off')::int and not q ? 'nc' then q := q || '["nc"]'::jsonb; end if;
    if p_phase >= 3 and p_bt % (one ->> 'charge')::int = 0 and not q ? 'charge' then q := q || '["charge"]'::jsonb; end if;
    if p_bt % (one ->> 'swing')::int = 0 and not q ? 'swing' then q := q || '["swing"]'::jsonb; end if;

    if not (bf ?| array['nw', 'nt', 'nc', 'charge']) and p_now >= coalesce((bf ->> 'free')::numeric, 0) then
      if q ? 'swing' then bf := bf || '{"_swing": true}'::jsonb; q := q - 'swing'; end if;
      select x into nk from jsonb_array_elements_text(q) with ordinality t(x, i) where x <> 'swing' order by i limit 1;
      if nk is not null then
        q := q - nk;
        if nk = 'nw' then
          select a.owner_id, a.name into pick, nm from public.world_neol_active(p_raid) a order by a.pres desc, random() limit 1;
          if pick is not null then
            bf := bf || jsonb_build_object('nw', jsonb_build_object('at', round(p_now + (w ->> 'delay')::numeric, 2), 'tgt', pick, 'mul', coalesce((bf ->> 'relock')::numeric, 1))) - 'relock';
            update public.world_raid_members set fx = fx || '{"nw": true}'::jsonb where raid_id = p_raid and owner_id = pick;
            perform public.world_raid_say(p_raid, 'boss', nm || '의 머리 위로 물이 고여 무거워집니다. ' || (w ->> 'delay') || '초 뒤 떨어집니다 — 곁에서 방어해 함께 지세요!');
          end if;
        elsif nk = 'nt' then
          bf := bf || jsonb_build_object('nt', jsonb_build_object('s', 'tell', 'at', round(p_now + (ti ->> 'tell')::numeric, 2)));
          perform public.world_raid_say(p_raid, 'boss', '물이 빠져 나갑니다. ' || (ti ->> 'tell') || '초 뒤 해일 — 첫 물은 방어, 되밀려 오는 물은 방어를 푸세요!');
        elsif nk = 'nc' then
          select coalesce(sum(greatest(1, coalesce((x.stats ->> 'attack')::numeric, 0))), 0) into need
            from public.world_raid_members x join public.world_neol_active(p_raid) a on a.owner_id = x.owner_id where x.raid_id = p_raid;
          need := greatest((co ->> 'min')::numeric, round(need * (co ->> 'mul')::numeric));
          bf := bf || jsonb_build_object('nc', jsonb_build_object('until', round(p_now + (co ->> 'secs')::numeric, 2), 'need', need, 'got', 0, 'by', '{}'::jsonb));
          perform public.world_raid_say(p_raid, 'boss', '너울이 고임 심을 드러냅니다! ' || (co ->> 'secs') || '초 안에 ' || (co ->> 'hits') || '명 넘게 함께 ' || need || ' 넘게 몰아쳐 물길을 트세요!');
        elsif nk = 'charge' then
          need := public.world_raid_charge_need(p_raid, 'world', maxhp);
          bf := bf || jsonb_build_object('charge', jsonb_build_object('left', 4, 'until', round(extract(epoch from now())::numeric + 8, 2), 'need', need, 'got', 0));
          perform public.world_raid_say(p_raid, 'boss', bname || '이(가) 기운을 모읍니다. ' || need || ' 넘게 몰아쳐 끊거나, 방어하세요!');
        end if;
        if bf ? nk then bf := bf || jsonb_build_object('cur', nk); end if;
      end if;
    end if;
  end if;

  bf := case when jsonb_array_length(q) > 0 then bf || jsonb_build_object('q', q) else bf - 'q' end;
  if hpadd > 0 then bf := bf || jsonb_build_object('_hp', hpadd); end if;
  return bf;
end $function$;

do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_neol_rules()'::regprocedure);
  if position('"miss": {"pierce": 0.25, "regrow": 1, "regrow_none": 2}' in d) = 0 or position('"regrow": 3, "relock"' in d) = 0 or position('"counter_mul": 2,' in d) = 0 then raise exception 'world_neol_rules shape changed'; end if;
  d := replace(d, '"miss": {"pierce": 0.25, "regrow": 1, "regrow_none": 2}', '"miss": {"pierce": 0.25, "regrow": 0.2, "regrow_none": 0.5, "cap": 30}, "one": {"gap": 2, "charge": 11, "swing": 7}');
  d := replace(d, '"regrow": 3, "relock"', '"regrow": 1, "relock"');
  if position('"gil_cap": 1800' in d) = 0 then raise exception 'world_neol_rules gil_cap missing'; end if;
  d := replace(d, '"gil_cap": 1800', '"hp_mul": 250, "gil_cap": 1800');
  execute d;
end $m$;

do $c$ begin
  if (public.world_raid_boss_key_rules('neol') ->> 'hp_mul') is distinct from '250'
     or (public.world_raid_boss_key_rules('neol') -> 'mk2' -> 'miss' ->> 'cap') is distinct from '30'
     or (public.world_raid_boss_key_rules('neol') -> 'mk2' -> 'core' ->> 'regrow') is distinct from '1'
     or (public.world_raid_boss_key_rules('neol') -> 'mk2' -> 'one' ->> 'gap') is distinct from '2'
     or (public.world_raid_boss_key_rules('shadow') ->> 'hp_mul') is distinct from '450'
     or (public.world_raid_boss_key_rules('shadow') -> 'mk2' -> 'miss' ->> 'regrow') is distinct from '1' then
    raise exception 'neol rules not applied';
  end if;
end $m$;

update public.world_patch_notes set body = body || $pn$
- [엉긴 너울] 수법이 한 번에 하나씩만 옵니다. 엇박 해일·고임 무게·고임 심·기운 모으기는 앞 수법이 끝나고 2초 뒤에야 다음 것이 시작되고, 크게 휘두르기도 수법이 걸려 있는 동안은 미뤘다가 칩니다.
- [엉긴 너울] 체력을 낮췄습니다(참가자 공격력 합 × 450 → × 250).
- [엉긴 너울] 수법을 놓쳐 되살아나는 몫을 줄였습니다 — 놓침 0.2%, 아무도 받아 내지 못함 0.5%, 고임 심을 못 틈 1%. 한 판에 되살아나는 몫은 모두 합쳐 최대 체력의 30%까지입니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205180000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
