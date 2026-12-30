import json
import skills_data60 as S

DEV_JOBS = ['banyo', 'monk', 'diviner', 'gunner', 'painter']
ACT_JOBS = ('monk', 'gunner', 'banyo')


def rules():
    J = S.JOBS
    b, m, d, g, p = (J[k]['device'] for k in DEV_JOBS)
    return {
        'banyo': {'name': b['name'], 'pct': b['pct'], 'cap': b['cap'], 'hit_need': b['hit_need'], 'hit_cost': b['hit_cost'], 'hit_pct': b['hit_pct'],
                  'guard_pct': b['guard_pct'], 'full_pct': 35, 'low_hp': 50,
                  'skill': {'name': J['banyo']['skill']['name'], 'x': 0.6, 'per10': 0.3, 'max_x': 1.5, 'max_x13b': 2.1, 'more': 30, 'more13b': 50,
                            'guard': 10, 'guard_per10': 5, 'guard_max': 25, 'guard_max13a': 35, 'turns': 3}},
        'monk': {'name': m['name'], 'per': m['per'], 'max': m['max'], 'gap_min': m['gap_min'], 'keep': {'pfight': 3, 'gw': 2, 'duel': 4},
                 'counter_ms': 1000, 'coop_drop': True, 'drop_after': 2, 'hit13b': 4, 'hit30a': 4, 'extra13b': 25, 'first43a': 10,
                 'skill': {'name': J['monk']['skill']['name'], 'x': 0.6}},
        'diviner': {'name': d['name'], 'n': d['n'], 'skill': {'name': J['diviner']['skill']['name'], 'x': 0.6, 'turns': 3, 'hp': 6, 'block': 1}},
        'gunner': {'name': g['name'], 'per_x': g['per_x'], 'max': g['max'], 'brk': g['brk'], 'per13a': 0.1, 'max30a': 1,
                   'skill': {'name': J['gunner']['skill']['name'], 'x': 1.4, 'def': 0.5, 'm50_load': 2}},
        'painter': {'name': p['name'], 'per_x': p['per_x'], 'max': p['max'], 'dry': p['dry'], 'max13a': 1, 'dry24a': 9, 'per_m50': 0.07, 'el_cap': 12,
                    'skill': {'name': J['painter']['skill']['name'], 'per': 0.3, 'none': 0.4, 'left13b': 2}},
        'exp': {k: {'name': J[k]['exp']['name'], 'p': J[k]['exp']['p']} for k in DEV_JOBS},
    }


def T(s):
    return "'" + str(s).replace("'", "''") + "'"


def helpers(R):
    rj = json.dumps(R, ensure_ascii=False).replace("'", "''")
    out = []
    w = out.append
    w(f"""create or replace function public.world_job_device_rules()
 returns jsonb language plpgsql immutable
as $function$
begin return ('{rj}')::jsonb; end
$function$;""")
    w("""create or replace function public.world_rate_gap(p_kind text, p_uid uuid, p_ref uuid default null)
 returns integer language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare b int := coalesce((public.world_rate_rules() ->> (p_kind || '_ms'))::int, 1000); n int; r jsonb;
begin
  if p_kind = 'battle' then
    select coalesce((x.pfx -> 'gale' ->> 'n')::int, 0) into n from public.world_active_encounters x where x.owner_id = p_uid;
  elsif p_kind = 'raid' then
    select coalesce((x.fx -> 'gale' ->> 'n')::int, 0) into n from public.world_raid_members x where x.raid_id = p_ref and x.owner_id = p_uid;
  end if;
  if coalesce(n, 0) <= 0 then return b; end if;
  r := public.world_job_device_rules() -> 'monk';
  return greatest(round(b * (r ->> 'gap_min')::numeric), round(b * (1 - (r ->> 'per')::numeric / 100.0 * least(n, (r ->> 'max')::int))))::int;
end $function$;""")
    w("""create or replace function public.world_job_dev(p_job text, p_uid uuid, p_fx jsonb, p_act text, p_engine text, p_ctx jsonb default '{}'::jsonb)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_job_device_rules() -> p_job; f jsonb := coalesce(p_fx, '{}'::jsonb); mul numeric := 1; cost int := 0;
  extra boolean := false; xmul numeric := 1; brk numeric := 1; say text; sk text[]; g jsonb; n int; k int; h int; kx int; kk int; mx int; ms int;
  atk boolean := p_act in ('attack', 'skill', 'strike'); clock boolean := p_engine in ('field', 'raid'); sp int := coalesce((p_ctx ->> 'sp')::int, 0); per numeric; pct numeric;
begin
  if r is null then return jsonb_build_object('fx', f, 'mul', 1, 'cost', 0, 'extra', false, 'brk', 1); end if;
  sk := public.world_skill_procs(p_uid);
  if p_job = 'monk' then
    g := coalesce(f -> 'gale', '{}'::jsonb); mx := (r ->> 'max')::int;
    n := coalesce((g ->> 'n')::int, 0); k := coalesce((g ->> 'k')::int, 0); h := coalesce((g ->> 'h')::int, 0); kx := coalesce((g ->> 'x')::int, 1); ms := coalesce((g ->> 'm')::int, 0);
    if f ? 'gale_add' then n := least(mx, n + (f ->> 'gale_add')::int); f := f - 'gale_add'; end if;
    if f ? 'gale_hold' then h := greatest(h, (f ->> 'gale_hold')::int); kx := greatest(1, coalesce((f ->> 'gale_kx')::int, 1)); f := f - 'gale_hold' - 'gale_kx'; end if;
    if atk then
      ms := 0;
      if not coalesce((g ->> 's')::boolean, false) then
        n := greatest(n, case when 'fistcraft_m50' = any (sk) then mx when 'fistcraft_c13a' = any (sk) then 2 else 0 end);
      end if;
      if n >= mx then
        pct := public.world_eff_as(p_uid, 'gale_hit_pct');
        if clock and 'fistcraft_c13b' = any (sk) then pct := pct + (r ->> 'hit13b')::numeric; end if;
        if clock and 'fistcraft_c30a' = any (sk) then pct := pct + (r ->> 'hit30a')::numeric; end if;
        mul := mul * (1 + pct / 100.0);
      end if;
      n := case when p_act = 'skill' then mx else least(mx, n + 1) end;
      if not clock then
        if n >= mx then k := k + case when h > 0 then kx else 1 end + case when p_act = 'skill' then case when 'fistcraft_m50' = any (sk) then 2 else 1 end else 0 end; end if;
        kk := greatest(1, coalesce((r -> 'keep' ->> p_engine)::int, 3) - case when 'fistcraft_c30a' = any (sk) then 1 else 0 end);
        if k >= kk then
          extra := true; k := 0;
          if 'fistcraft_c13b' = any (sk) then xmul := 1 + (r ->> 'extra13b')::numeric / 100.0; end if;
        end if;
      end if;
    elsif p_act = 'move' or (p_act = 'coop' and not coalesce((r ->> 'coop_drop')::boolean, false)) then
      null;
    elsif h > 0 then
      null;
    else
      ms := ms + 1;
      if ms >= coalesce((r ->> 'drop_after')::int, 1) then
        if 'fistcraft_c24a' = any (sk) then n := greatest(0, n - 1); else n := 0; end if;
        k := 0; ms := greatest(0, coalesce((r ->> 'drop_after')::int, 1) - 1);
      end if;
    end if;
    if h > 0 and p_act <> 'move' then h := h - 1; end if;
    f := f || jsonb_build_object('gale', jsonb_build_object('n', n, 'k', k, 'h', h, 'x', case when h > 0 then kx else 1 end, 's', true, 'm', case when n > 0 then ms else 0 end));
  elsif p_job = 'gunner' then
    mx := (r ->> 'max')::int + case when 'gunnery_c30a' = any (sk) then (r ->> 'max30a')::int else 0 end + coalesce(public.world_eff_as(p_uid, 'load_max'), 0)::int;
    n := coalesce((f ->> 'load')::int, 0);
    if f ? 'load_add' then n := least(mx + 1, n + (f ->> 'load_add')::int); f := f - 'load_add'; end if;
    if atk then
      per := (r ->> 'per_x')::numeric + case when 'gunnery_c13a' = any (sk) then (r ->> 'per13a')::numeric else 0 end + coalesce(public.world_eff_as(p_uid, 'load_mul'), 0);
      if p_act = 'skill' then mul := (r -> 'skill' ->> 'x')::numeric + n * per; else mul := 1 + n * per; end if;
      if n > 0 then
        brk := 1 + ((r ->> 'brk')::numeric + coalesce(public.world_eff_as(p_uid, 'charge_break_pct'), 0)) / 100.0;
        say := '「' || (r ->> 'name') || '」 재 둔 ' || n || '발을 몰아 쏘았다.';
      end if;
      n := case when p_act = 'skill' and 'gunnery_m50' = any (sk) then (r -> 'skill' ->> 'm50_load')::int else 0 end;
    elsif p_act in ('other', 'move', 'coop') then
      n := least(mx, n + case when 'gunnery_c30b' = any (sk) and coalesce(p_ctx ->> 'intent', '') like 'g%:%' then 2 else 1 end);
    end if;
    f := case when n > 0 then f || jsonb_build_object('load', n) else f - 'load' end;
  elsif p_job = 'banyo' then
    if f ? 'yogi_w' then
      f := case when coalesce((f -> 'yogi_w' ->> 't')::int, 0) <= 1 then f - 'yogi_w' else jsonb_set(f, '{yogi_w,t}', to_jsonb((f -> 'yogi_w' ->> 't')::int - 1)) end;
    end if;
    if p_act in ('attack', 'strike') and sp >= (r ->> 'hit_need')::int then
      cost := case when 'yogicraft_m50' = any (sk) then 0 else (r ->> 'hit_cost')::int end;
      pct := case when 'yogicraft_c24b' = any (sk) and sp >= 100 then (r ->> 'full_pct')::numeric else (r ->> 'hit_pct')::numeric end + coalesce(public.world_eff_as(p_uid, 'yogi_hit_pct'), 0);
      mul := mul * (1 + pct / 100.0);
      f := f || jsonb_build_object('yogi', jsonb_build_object('pct', (r ->> 'guard_pct')::numeric + coalesce(public.world_eff_as(p_uid, 'yogi_guard_pct'), 0)));
      say := '「요기 실은 한 방」 삼킨 요기를 실어 내리쳤다.';
    end if;
  end if;
  return jsonb_build_object('fx', f, 'mul', round(mul, 4), 'cost', cost, 'extra', extra, 'extra_mul', xmul, 'brk', brk, 'say', say);
end $function$;""")
    w("""create or replace function public.world_sp_drink_of(p_uid uuid, p_dmg numeric, p_hp numeric default null)
 returns integer language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_job_device_rules() -> 'banyo'; sk text[]; pct numeric; cap numeric;
begin
  if coalesce(p_dmg, 0) <= 0 then return 0; end if;
  sk := public.world_skill_procs(p_uid);
  pct := (r ->> 'pct')::numeric + coalesce(public.world_eff_as(p_uid, 'sp_drink_pct'), 0);
  cap := (r ->> 'cap')::numeric + coalesce(public.world_eff_as(p_uid, 'sp_drink_cap'), 0);
  if 'yogicraft_m50' = any (sk) then cap := cap * 2; end if;
  if 'yogicraft_c24a' = any (sk) and p_hp is not null and p_hp < (r ->> 'low_hp')::numeric then pct := pct * 2; end if;
  return least(cap, greatest(1, round(p_dmg * pct / 100.0)))::int;
end $function$;""")
    w("""create or replace function public.world_ink_hit(p_bfx jsonb, p_uid uuid, p_add integer, p_t integer)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_job_device_rules() -> 'painter'; b jsonb := coalesce(p_bfx, '{}'::jsonb); e jsonb; mx int;
begin
  if coalesce(p_add, 0) <= 0 or p_uid is null then return b; end if;
  mx := (r ->> 'max')::int + case when 'paintcraft_c13a' = any (public.world_skill_procs(p_uid)) then (r ->> 'max13a')::int else 0 end;
  e := coalesce(b -> 'ink' -> p_uid::text, jsonb_build_object('n', 0, 'u', p_t));
  e := e || jsonb_build_object('n', least(mx, coalesce((e ->> 'n')::int, 0) + p_add), 't', p_t);
  return b || jsonb_build_object('ink', coalesce(b -> 'ink', '{}'::jsonb) || jsonb_build_object(p_uid::text, e));
end $function$;""")
    w("""create or replace function public.world_ink_tick(p_bfx jsonb, p_uid uuid, p_atk numeric, p_t integer)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_job_device_rules() -> 'painter'; b jsonb := coalesce(p_bfx, '{}'::jsonb); e jsonb := b -> 'ink' -> p_uid::text;
  sk text[]; n int; t int; u int; el int; dry int; per numeric; d int := 0;
begin
  if e is null then return jsonb_build_object('bfx', b, 'd', 0, 'n', 0); end if;
  sk := public.world_skill_procs(p_uid);
  n := coalesce((e ->> 'n')::int, 0); t := coalesce((e ->> 't')::int, p_t); u := coalesce((e ->> 'u')::int, p_t);
  el := least((r ->> 'el_cap')::int, greatest(0, p_t - u));
  per := case when 'paintcraft_m50' = any (sk) then (r ->> 'per_m50')::numeric else (r ->> 'per_x')::numeric end * (1 + coalesce(public.world_eff_as(p_uid, 'ink_dot_pct'), 0) / 100.0);
  if el > 0 and n > 0 then d := greatest(1, round(coalesce(p_atk, 0) * per * n * el))::int; end if;
  dry := case when 'paintcraft_c24a' = any (sk) then (r ->> 'dry24a')::int else (r ->> 'dry')::int end;
  while n > 0 and p_t - t >= dry loop n := n - 1; t := t + dry; end loop;
  if n <= 0 then b := jsonb_set(b, '{ink}', (b -> 'ink') - p_uid::text);
  else b := jsonb_set(b, array['ink', p_uid::text], jsonb_build_object('n', n, 't', t, 'u', p_t)); end if;
  if b -> 'ink' = '{}'::jsonb then b := b - 'ink'; end if;
  return jsonb_build_object('bfx', b, 'd', d, 'n', n);
end $function$;""")
    w("""create or replace function public.world_ink_burst(p_bfx jsonb, p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_job_device_rules() -> 'painter'; b jsonb := coalesce(p_bfx, '{}'::jsonb); e jsonb := b -> 'ink' -> p_uid::text;
  sk text[] := public.world_skill_procs(p_uid); n int := coalesce((e ->> 'n')::int, 0); left_n int := 0; x numeric;
begin
  if n > 0 then x := n * (r -> 'skill' ->> 'per')::numeric * (1 + coalesce(public.world_eff_as(p_uid, 'ink_burst_pct'), 0) / 100.0);
  else x := (r -> 'skill' ->> 'none')::numeric; end if;
  if 'paintcraft_c43a' = any (sk) then left_n := n / 2;
  elsif 'paintcraft_c13b' = any (sk) then left_n := least(n, (r -> 'skill' ->> 'left13b')::int); end if;
  if e is not null then
    if left_n > 0 then b := jsonb_set(b, array['ink', p_uid::text, 'n'], to_jsonb(left_n));
    else b := jsonb_set(b, '{ink}', (b -> 'ink') - p_uid::text); if b -> 'ink' = '{}'::jsonb then b := b - 'ink'; end if; end if;
  end if;
  return jsonb_build_object('bfx', b, 'x', round(x, 3), 'n', n);
end $function$;""")
    w("""create or replace function public.world_regen_tick(p_fx jsonb)
 returns jsonb language plpgsql immutable
as $function$
declare f jsonb := coalesce(p_fx, '{}'::jsonb); n int := coalesce((f -> 'rgn' ->> 'n')::int, 0); hp int := 0;
begin
  if n <= 0 then return jsonb_build_object('fx', f - 'rgn', 'hp', 0, 'by', null); end if;
  hp := coalesce((f -> 'rgn' ->> 'hp')::int, 0);
  f := case when n <= 1 then f - 'rgn' else jsonb_set(f, '{rgn,n}', to_jsonb(n - 1)) end;
  return jsonb_build_object('fx', f, 'hp', hp, 'by', p_fx -> 'rgn' ->> 'by');
end $function$;""")
    w("""create or replace function public.world_job_field_skill(p_job text, p_uid uuid, p_pfx jsonb, p_fx jsonb, p_sp integer)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_job_device_rules() -> p_job -> 'skill'; sk text[] := public.world_skill_procs(p_uid); pf jsonb := coalesce(p_pfx, '{}'::jsonb);
  bf jsonb := coalesce(p_fx, '{}'::jsonb); mul numeric := 1; more int := 0; used int := 0; pct numeric; ln jsonb := '[]'::jsonb; bz jsonb;
begin
  if p_job = 'monk' then mul := (r ->> 'x')::numeric;
  elsif p_job = 'banyo' then
    more := least(greatest(0, coalesce(p_sp, 0)), case when 'yogicraft_c13b' = any (sk) then (r ->> 'more13b')::int else (r ->> 'more')::int end);
    used := more;
    mul := least(case when 'yogicraft_c13b' = any (sk) then (r ->> 'max_x13b')::numeric else (r ->> 'max_x')::numeric end, (r ->> 'x')::numeric + (r ->> 'per10')::numeric * more / 10.0);
    pct := least(case when 'yogicraft_c13a' = any (sk) then (r ->> 'guard_max13a')::numeric else (r ->> 'guard_max')::numeric end, (r ->> 'guard')::numeric + (r ->> 'guard_per10')::numeric * more / 10.0);
    pf := pf || jsonb_build_object('yogi_w', jsonb_build_object('t', (r ->> 'turns')::int + 1, 'pct', pct));
    ln := jsonb_build_array('「' || (r ->> 'name') || '」 요기 ' || more || '을(를) 더 쏟아 냈다. 세 턴 동안 받는 피해 −' || round(pct) || '%');
  elsif p_job = 'diviner' then
    mul := (r ->> 'x')::numeric;
    pf := pf || jsonb_build_object('rgn', jsonb_build_object('n', (r ->> 'turns')::int + (public.world_job_device_rules() -> 'diviner' ->> 'n')::int, 'hp', (r ->> 'hp')::int, 'by', p_uid), 'dv_block', (r ->> 'block')::int);
    ln := jsonb_build_array('「' || (r ->> 'name') || '」 길한 점괘가 나왔다. 턴마다 체력이 차오른다.');
  elsif p_job = 'painter' then
    bz := public.world_ink_burst(bf, p_uid); bf := bz -> 'bfx'; mul := (bz ->> 'x')::numeric;
    ln := jsonb_build_array('「' || (r ->> 'name') || '」 번짐 ' || (bz ->> 'n') || '겹을 한꺼번에 터뜨렸다.');
    if 'paintcraft_m50' = any (sk) then pf := pf || jsonb_build_object('sp_back', public.world_job_skill_cost('painter') / 2); end if;
  end if;
  return jsonb_build_object('mul', round(mul, 4), 'pfx', pf, 'bfx', bf, 'sp', used, 'lines', ln);
end $function$;""")
    return out


BUFF_OLD = "    when 'taunt' then jsonb_build_object('taunt', jsonb_build_object('pres', p_eff -> 'pres', 'pct', p_eff -> 'pct', 'n', p_eff -> 'n'))\n  end"
BUFF_NEW = ("    when 'taunt' then jsonb_build_object('taunt', jsonb_build_object('pres', p_eff -> 'pres', 'pct', p_eff -> 'pct', 'n', p_eff -> 'n'))\n"
            "    when 'gale' then jsonb_build_object('gale_add', coalesce(p_eff -> 'stack', '1'::jsonb))\n"
            "      || case when coalesce((p_eff ->> 'hold')::boolean, false) then jsonb_build_object('gale_hold', coalesce(p_eff -> 'n', '3'::jsonb), 'gale_kx', coalesce(p_eff -> 'keep_x', '1'::jsonb)) else '{}'::jsonb end\n"
            "    when 'load' then jsonb_build_object('load_add', coalesce(p_eff -> 'load', '1'::jsonb))\n"
            "    when 'regen' then jsonb_build_object('rgn', jsonb_build_object('n', coalesce((p_eff ->> 'n')::int, 3) + (public.world_job_device_rules() -> 'diviner' ->> 'n')::int, 'hp', p_eff -> 'hp', 'by', p_by))\n"
            "    when 'regen_all' then jsonb_build_object('rgn', jsonb_build_object('n', coalesce((p_eff ->> 'n')::int, 3) + (public.world_job_device_rules() -> 'diviner' ->> 'n')::int, 'hp', p_eff -> 'hp', 'by', p_by))\n"
            "    when 'ink' then jsonb_build_object('ink_add', coalesce(p_eff -> 'stack', '1'::jsonb))\n"
            "  end")

BA = 'world_battle_action(text,text)'
RA = 'world_raid_action(uuid,text,text,uuid,text)'
GR = 'world_gw_resolve(uuid)'
DR = 'world_duel_run(uuid[],integer[],jsonb[])'
ES = 'world_expedition_settle(uuid,integer)'


def patches(R):
    P = []

    def fx(fn, *pairs):
        P.append((fn, list(pairs)))

    fx('world_rate_check(text,uuid,uuid)',
       "'전투 행동 간격이 너무 짧습니다. 잠시 후 다시 시도하세요.'", "'아직 사용할 수 없습니다. 잠시 후 다시 시도하세요.'",
       "(public.world_rate_rules()->>'battle_ms')::int * interval", "public.world_rate_gap('battle', p_uid) * interval",
       "(public.world_rate_rules()->>'raid_ms')::int * interval", "public.world_rate_gap('raid', p_uid, p_ref) * interval")
    fx('world_cb_buff(text,jsonb,uuid)', BUFF_OLD, BUFF_NEW)
    fx('world_cb_mitigate(numeric,jsonb,jsonb,uuid,boolean,boolean,text,boolean,numeric)',
       "  -- 보호막(먼저 받아 냄)\n",
       "  if f ? 'yogi' then d := d * (1 - coalesce((f -> 'yogi' ->> 'pct')::numeric, 0) / 100.0); f := f - 'yogi'; end if;\n  -- 보호막(먼저 받아 냄)\n")
    fx('world_field_battle_view(uuid)',
       "    'next_action_at', a.last_action_at + interval '1 second',",
       "    'next_action_at', a.last_action_at + public.world_rate_gap('battle', q.o) * interval '1 millisecond', 'gap_ms', public.world_rate_gap('battle', q.o),")
    fx('world_raid_snapshot_core(uuid)',
       "'me', jsonb_build_object('joined', me.owner_id is not null,",
       "'me', jsonb_build_object('gap_ms', public.world_rate_gap('raid', uid, p_raid), 'joined', me.owner_id is not null,")
    fx('world_raid_hit(uuid,uuid,numeric,text,numeric)',
       "  update public.world_characters set health = greatest(1, health - d), updated_at = now() where owner_id = who returning health into hp;",
       "  update public.world_characters set health = greatest(1, health - d), spiritual_power = case when m.job_key = 'banyo' then least(100, spiritual_power + public.world_sp_drink_of(who, d, health)) else spiritual_power end, updated_at = now() where owner_id = who returning health into hp;")
    fx('world_gw_hurt(uuid,uuid,integer,integer,text)',
       "  else\n    update public.world_gw_members set hp = m.hp - d, taken = taken + d where fight_id = p_fight and owner_id = p_uid;",
       "  else\n    update public.world_gw_members set hp = m.hp - d, taken = taken + d where fight_id = p_fight and owner_id = p_uid;\n"
       "    if m.job_key = 'banyo' and m.bot is null then update public.world_characters set spiritual_power = least(100, spiritual_power + public.world_sp_drink_of(p_uid, d, m.hp)), updated_at = now() where owner_id = p_uid; end if;")

    sk_rows = ''.join(f"\n    ELSIF act = 'skill' AND c.job_key = '{j}' THEN style := '{S.JOBS[j]['wtype']}'; skill_name := public.world_job_skill_rules() -> '{j}' ->> 'name';" for j in DEV_JOBS)
    fx('world_guard_repeat_farming()',
       "ELSE '전투 행동 간격이 너무 짧습니다. 잠시 후 다시 시도하세요.' END;", "ELSE '아직 사용할 수 없습니다. 잠시 후 다시 시도하세요.' END;")
    fx(BA,
       "    RAISE EXCEPTION '숨을 고르는 중입니다. 잠시 후 다시 행동하세요.'; END IF;", "    RAISE EXCEPTION '아직 사용할 수 없습니다. 잠시 후 다시 행동하세요.' USING HINT = 'rate'; END IF;",
       "pet_x numeric; pet_eff boolean;", "pet_x numeric; pet_eff boolean; dv jsonb; dvx jsonb; dv_n int;",
       "  IF NOT pf_on AND a.last_action_at IS NOT NULL AND a.last_action_at > now() - interval '1 second' THEN",
       "  IF NOT pf_on AND a.last_action_at IS NOT NULL AND a.last_action_at > now() - public.world_rate_gap('battle', uid) * interval '1 millisecond' THEN",
       "  IF act NOT IN ('attack', 'skill') AND v_pfx ? 'chain' THEN v_pfx := v_pfx || jsonb_build_object('chain', greatest(0, coalesce((v_pfx ->> 'chain')::int, 0) - (public.world_spear_rules() ->> 'drop')::int)); END IF;",
       "  IF act NOT IN ('attack', 'skill') AND v_pfx ? 'chain' THEN v_pfx := v_pfx || jsonb_build_object('chain', greatest(0, coalesce((v_pfx ->> 'chain')::int, 0) - (public.world_spear_rules() ->> 'drop')::int)); END IF;\n"
       "  IF c.job_key IN ('monk', 'gunner', 'banyo') THEN\n"
       "    dv := public.world_job_dev(c.job_key, uid, v_pfx, CASE WHEN act IN ('attack', 'skill') THEN act ELSE 'other' END, CASE WHEN pf_on THEN 'pfight' ELSE 'field' END, jsonb_build_object('sp', sp, 'intent', v_intent));\n"
       "    v_pfx := dv -> 'fx'; sp := greatest(0, sp - coalesce((dv ->> 'cost')::int, 0));\n"
       "  END IF;\n"
       "  IF v_pfx ? 'rgn' THEN\n"
       "    dvx := public.world_regen_tick(v_pfx); v_pfx := dvx -> 'fx'; dv_n := round((dvx ->> 'hp')::int * (1 + public.world_status_effect_total('healing_pct') / 100.0));\n"
       "    IF dv_n > 0 AND hp < 100 THEN hp := least(100, hp + dv_n); lines := lines || jsonb_build_array('「길운」 체력 +' || dv_n); END IF;\n"
       "  END IF;\n"
       "  IF v_pfx ? 'sp_back' THEN sp := least(100, sp + (v_pfx ->> 'sp_back')::int); v_pfx := v_pfx - 'sp_back'; END IF;",
       "    ELSIF act = 'skill' AND c.job_key = 'spearman' THEN style := 'melee'; skill_name := public.world_job_skill_rules() -> 'spearman' ->> 'name';",
       "    ELSIF act = 'skill' AND c.job_key = 'spearman' THEN style := 'melee'; skill_name := public.world_job_skill_rules() -> 'spearman' ->> 'name';" + sk_rows,
       "    ELSIF skill_name = '관통 찌르기' THEN mul := mul * 1.4;",
       "    ELSIF skill_name = '관통 찌르기' THEN mul := mul * 1.4;\n"
       "    ELSIF act = 'skill' AND c.job_key IN ('monk', 'banyo', 'diviner', 'painter') THEN\n"
       "      dvx := public.world_job_field_skill(c.job_key, uid, v_pfx, v_fx, sp);\n"
       "      mul := mul * (dvx ->> 'mul')::numeric; v_pfx := dvx -> 'pfx'; v_fx := dvx -> 'bfx'; sp := greatest(0, sp - coalesce((dvx ->> 'sp')::int, 0));\n"
       "      lines := lines || coalesce(dvx -> 'lines', '[]'::jsonb);",
       "      v_pfx := v_pfx || jsonb_build_object('chain', least((public.world_spear_rules() ->> 'max')::int, coalesce((v_pfx ->> 'chain')::int, 0) + 1));\n    END IF;",
       "      v_pfx := v_pfx || jsonb_build_object('chain', least((public.world_spear_rules() ->> 'max')::int, coalesce((v_pfx ->> 'chain')::int, 0) + 1));\n    END IF;\n"
       "    IF dv IS NOT NULL THEN\n"
       "      mul := mul * coalesce((dv ->> 'mul')::numeric, 1);\n"
       "      IF coalesce((dv ->> 'extra')::boolean, false) THEN mul := mul * (1 + coalesce((dv ->> 'extra_mul')::numeric, 1)); lines := lines || jsonb_build_array('「질풍걸음」 덤 한 방이 이어졌다.'); END IF;\n"
       "      IF dv ->> 'say' IS NOT NULL THEN lines := lines || jsonb_build_array(dv ->> 'say'); END IF;\n"
       "    END IF;",
       "CASE WHEN skill_name = '관통 찌르기' AND 'spear_c43a' = ANY (sk) THEN 0",
       "CASE WHEN skill_name = '화승 일발' AND 'gunnery_c43a' = ANY (sk) THEN 0 WHEN skill_name = '화승 일발' THEN 0.5 WHEN skill_name = '관통 찌르기' AND 'spear_c43a' = ANY (sk) THEN 0",
       "    IF c.job_key = 'bloodknight' AND style = 'melee' AND dmg > 0 THEN\n      extra := public.world_leech_of(uid, dmg);",
       "    IF c.job_key = 'painter' AND style = 'magic' AND dmg > 0 AND act = 'attack' THEN v_fx := public.world_ink_hit(v_fx, uid, 1 + coalesce((v_pfx ->> 'ink_add')::int, 0), turn); v_pfx := v_pfx - 'ink_add'; END IF;\n"
       "    IF c.job_key = 'bloodknight' AND style = 'melee' AND dmg > 0 THEN\n      extra := public.world_leech_of(uid, dmg);",
       "  -- 꿰뚫림(천궁): 매턴 적 최대 체력 4%\n",
       "  IF a.current_hp > 0 AND v_fx -> 'ink' ? uid::text THEN\n"
       "    dvx := public.world_ink_tick(v_fx, uid, coalesce((st ->> 'attack')::numeric, (st ->> 'attack_raw')::numeric), turn); v_fx := dvx -> 'bfx';\n"
       "    IF (dvx ->> 'd')::int > 0 THEN a.current_hp := greatest(0, a.current_hp - (dvx ->> 'd')::int); ex_total := ex_total + (dvx ->> 'd')::int; lines := lines || jsonb_build_array('「먹 번짐」 스민 먹이 ' || (dvx ->> 'd') || ' 피해를 냈다(번짐 ' || (dvx ->> 'n') || '겹).'); END IF;\n"
       "  END IF;\n"
       "  -- 꿰뚫림(천궁): 매턴 적 최대 체력 4%\n",
       "        IF dmg + ex_total + pet_brk + coalesce(",
       "        IF round(dmg * coalesce((dv ->> 'brk')::numeric, 1)) + ex_total + pet_brk + coalesce(",
       "      IF hit > 0 THEN\n        mdmg := round(hit * 100.0 / (100 + defv * 3));",
       "      IF c.job_key = 'monk' AND NOT pf_on AND v_intent = 'strike' AND (v_pfx ->> 'ctr_at') IS NOT NULL\n"
       "         AND now() - (v_pfx ->> 'ctr_at')::timestamptz < (public.world_job_device_rules() -> 'monk' ->> 'counter_ms')::int * interval '1 millisecond' THEN\n"
       "        hit := 0; lines := lines || jsonb_build_array('「질풍걸음」 ' || m.monster_name || '의 반격이 미처 따라오지 못했다.');\n"
       "      END IF;\n"
       "      IF c.job_key = 'monk' AND hit > 0 THEN v_pfx := v_pfx || jsonb_build_object('ctr_at', now()); END IF;\n"
       "      IF hit > 0 THEN\n        mdmg := round(hit * 100.0 / (100 + defv * 3));",
       "        hp := greatest(0, hp - mdmg);",
       "        IF mdmg > 0 AND v_pfx ? 'yogi' THEN mdmg := round(mdmg * (1 - (v_pfx -> 'yogi' ->> 'pct')::numeric / 100.0)); v_pfx := v_pfx - 'yogi'; END IF;\n"
       "        IF mdmg > 0 AND v_pfx ? 'yogi_w' THEN mdmg := round(mdmg * (1 - (v_pfx -> 'yogi_w' ->> 'pct')::numeric / 100.0)); END IF;\n"
       "        IF c.job_key = 'banyo' AND mdmg > 0 THEN dv_n := public.world_sp_drink_of(uid, mdmg, hp); sp := least(100, sp + dv_n); END IF;\n"
       "        hp := greatest(0, hp - mdmg);",
       "  FOREACH k IN ARRAY statuses LOOP PERFORM public.world_field_status(uid, k, 'combat'); END LOOP;",
       "  IF coalesce((v_pfx ->> 'dv_block')::int, 0) > 0 AND cardinality(statuses) > 0 THEN\n"
       "    statuses := statuses[2:cardinality(statuses)]; v_pfx := v_pfx || jsonb_build_object('dv_block', (v_pfx ->> 'dv_block')::int - 1);\n"
       "    lines := lines || jsonb_build_array('「점괘 뽑기」 흉한 기운 하나를 비켜 갔다.');\n"
       "  END IF;\n"
       "  FOREACH k IN ARRAY statuses LOOP PERFORM public.world_field_status(uid, k, 'combat'); END LOOP;",
       "'next_action_at', now() + interval '1 second',",
       "'next_action_at', now() + public.world_rate_gap('battle', uid) * interval '1 millisecond', 'gap_ms', public.world_rate_gap('battle', uid),")

    t_raid = "case when rd.kind = 'world' then coalesce((rfx ->> 'beat')::int, 0) / 2 else rd.turn end"
    fx(RA,
       "raise exception '숨을 고르는 중입니다. 잠시 후 다시 행동하세요.'; end if;", "raise exception '숨을 고르는 중입니다. 잠시 후 다시 행동하세요.' using hint = 'rate'; end if;",
       "mg boolean; mgn int; mgt int;", "mg boolean; mgn int; mgt int; dv jsonb; dvx jsonb;",
       "  if mb.last_action_at is not null and mb.last_action_at > now() - interval '1 second' then",
       "  if mb.last_action_at is not null and mb.last_action_at > now() - public.world_rate_gap('raid', uid, p_raid) * interval '1 millisecond' then",
       "    k := sk.effect ->> 'type'; v := sk.effect;",
       "    k := sk.effect ->> 'type'; v := sk.effect;\n"
       "    if k <> 'load' and v ? 'load' then f := f || jsonb_build_object('load_add', coalesce((f ->> 'load_add')::int, 0) + (v ->> 'load')::int); end if;\n"
       "    if k = 'evade' and v ? 'stack' then f := f || jsonb_build_object('gale_add', (v ->> 'stack')::int); end if;\n"
       "    if k = 'heal_all' and v ? 'regen' then\n"
       "      f := f || public.world_cb_buff('regen_all', v -> 'regen', uid);\n"
       "      update public.world_raid_members set fx = fx || public.world_cb_buff('regen_all', v -> 'regen', uid) where raid_id = p_raid and owner_id <> uid and left_at is null and (out_until is null or out_until <= now());\n"
       "    end if;",
       "  if c.job_key = 'spearman' and act not in ('attack', 'coop') then f := f || jsonb_build_object('spch', greatest(0, coalesce((f ->> 'spch')::int, 0) - (public.world_spear_rules() ->> 'drop')::int)); end if;",
       "  if c.job_key = 'spearman' and act not in ('attack', 'coop') then f := f || jsonb_build_object('spch', greatest(0, coalesce((f ->> 'spch')::int, 0) - (public.world_spear_rules() ->> 'drop')::int)); end if;\n"
       "  if c.job_key in ('monk', 'gunner', 'banyo') then\n"
       "    dv := public.world_job_dev(c.job_key, uid, f, case act when 'attack' then 'attack' when 'coop' then 'coop' else 'other' end, 'raid', jsonb_build_object('sp', sp));\n"
       "    f := dv -> 'fx'; sp := greatest(0, sp - coalesce((dv ->> 'cost')::int, 0));\n"
       "  end if;\n"
       "  if f ? 'rgn' then\n"
       "    dvx := public.world_regen_tick(f); f := dvx -> 'fx';\n"
       "    if (dvx ->> 'hp')::int > 0 then\n"
       "      select health into h0 from public.world_characters where owner_id = uid;\n"
       "      update public.world_characters set health = least(100, health + (dvx ->> 'hp')::int), updated_at = now() where owner_id = uid and health > 0;\n"
       "      amt := greatest(0, least(100, coalesce(h0, 0) + (dvx ->> 'hp')::int) - coalesce(h0, 0));\n"
       "      if amt > 0 and h0 > 0 then perform public.world_raid_credit(p_raid, coalesce((dvx ->> 'by')::uuid, uid), amt, case when (dvx ->> 'by')::uuid is distinct from uid then 'heal' else 'heal_self' end); end if;\n"
       "    end if;\n"
       "  end if;",
       "      f := f || jsonb_build_object('spch', least((public.world_spear_rules() ->> 'max')::int, coalesce((f ->> 'spch')::int, 0) + 1));\n    end if;\n    dmg := greatest(1, round((cbr ->> 'd')::numeric * mul))::int;",
       "      f := f || jsonb_build_object('spch', least((public.world_spear_rules() ->> 'max')::int, coalesce((f ->> 'spch')::int, 0) + 1));\n    end if;\n"
       "    if dv is not null then mul := mul * coalesce((dv ->> 'mul')::numeric, 1); end if;\n"
       "    dmg := greatest(1, round((cbr ->> 'd')::numeric * mul))::int;\n"
       "    if c.job_key = 'painter' and st ->> 'style' = 'magic' then\n"
       f"      dvx := public.world_ink_tick(rfx, uid, (st ->> 'attack')::numeric, {t_raid}); rfx := dvx -> 'bfx';\n"
       "      if (dvx ->> 'd')::int > 0 then dmg := dmg + (dvx ->> 'd')::int; perform public.world_raid_say(p_raid, 'atk', mb.name || ' — 「먹 번짐」 스민 먹이 ' || (dvx ->> 'd') || '의 피해를 더했습니다.'); end if;\n"
       f"      rfx := public.world_ink_hit(rfx, uid, 1 + coalesce((f ->> 'ink_add')::int, 0), {t_raid}); f := f - 'ink_add';\n"
       "    end if;",
       "to_jsonb((rfx -> 'charge' ->> 'got')::int + dmg)); end if;",
       "to_jsonb((rfx -> 'charge' ->> 'got')::int + round(dmg * coalesce((dv ->> 'brk')::numeric, 1))::int)); end if;",
       "      if k in ('ward', 'might', 'evade', 'gward', 'crit_next') then f := f || public.world_cb_buff(k, v, uid);",
       "      if k in ('ward', 'might', 'evade', 'gward', 'crit_next', 'gale', 'load', 'regen') then f := f || public.world_cb_buff(k, v, uid);",
       "        when k in ('ward', 'might', 'evade', 'gward', 'crit_next') then fx || public.world_cb_buff(k, v, uid)",
       "        when k in ('ward', 'might', 'evade', 'gward', 'crit_next', 'regen') then fx || public.world_cb_buff(k, v, uid)",
       "    elsif k in ('ward_all', 'might_all', 'crit_all', 'rally', 'resonance') then",
       "    elsif k in ('ward_all', 'might_all', 'crit_all', 'rally', 'resonance', 'regen_all') then",
       "      rfx := rfx || jsonb_build_object('break', v -> 'pct', 'break_by', uid);",
       "      rfx := rfx || jsonb_build_object('break', v -> 'pct', 'break_by', uid);\n"
       f"    elsif k = 'ink' then rfx := public.world_ink_hit(rfx, uid, coalesce((v ->> 'stack')::int, 1), {t_raid});")

    fx(GR,
       "pk jsonb; pd numeric; v_who text;", "pk jsonb; pd numeric; v_who text; dv jsonb; dvx jsonb;",
       "      else null;\n    end case;",
       "      when 'gale' then update public.world_gw_members set fx = fx || public.world_cb_buff('gale', e, m.owner_id) where fight_id = p_fight and owner_id = m.owner_id;\n"
       "      when 'load' then update public.world_gw_members set fx = fx || public.world_cb_buff('load', e, m.owner_id) where fight_id = p_fight and owner_id = m.owner_id;\n"
       "      when 'regen' then update public.world_gw_members set fx = fx || public.world_cb_buff('regen', e, m.owner_id) where fight_id = p_fight and owner_id = tgt;\n"
       "      when 'regen_all' then update public.world_gw_members set fx = fx || public.world_cb_buff('regen_all', e, m.owner_id) where fight_id = p_fight and out_rounds = 0 and not rest;\n"
       "      when 'ink' then vbfx := public.world_ink_hit(vbfx, m.owner_id, coalesce((e ->> 'stack')::int, 1), r);\n"
       "      else null;\n    end case;\n"
       "    if e ->> 'type' <> 'load' and e ? 'load' then update public.world_gw_members set fx = fx || jsonb_build_object('load_add', coalesce((fx ->> 'load_add')::int, 0) + (e ->> 'load')::int) where fight_id = p_fight and owner_id = m.owner_id; end if;\n"
       "    if e ->> 'type' = 'evade' and e ? 'stack' then update public.world_gw_members set fx = fx || jsonb_build_object('gale_add', (e ->> 'stack')::int) where fight_id = p_fight and owner_id = m.owner_id; end if;\n"
       "    if e ->> 'type' = 'heal_all' and e ? 'regen' then update public.world_gw_members set fx = fx || public.world_cb_buff('regen_all', e -> 'regen', m.owner_id) where fight_id = p_fight and out_rounds = 0 and not rest; end if;",
       "    a := coalesce(m.act, '{\"a\":\"guard\"}'::jsonb); av := a ->> 'a';",
       "    if vbfx -> 'ink' ? m.owner_id::text then\n"
       "      dvx := public.world_ink_tick(vbfx, m.owner_id, coalesce((m.stats ->> 'attack')::numeric, 0), r); vbfx := dvx -> 'bfx';\n"
       "      if (dvx ->> 'd')::numeric > 0 then\n"
       "        boss_dmg := boss_dmg + (dvx ->> 'd')::numeric;\n"
       "        update public.world_gw_members set dmg = dmg + (dvx ->> 'd')::int where fight_id = p_fight and owner_id = m.owner_id;\n"
       "        perform public.world_gw_credit(p_fight, m.owner_id, (dvx ->> 'd')::numeric, 'dmg');\n"
       "        perform public.world_gw_say(p_fight, r, 'atk', m.name || ' — 「먹 번짐」 ' || (dvx ->> 'd') || '의 피해(번짐 ' || (dvx ->> 'n') || '겹).');\n"
       "      end if;\n"
       "    end if;\n"
       "    if m.fx ? 'rgn' then\n"
       "      dvx := public.world_regen_tick(m.fx);\n"
       "      update public.world_gw_members set fx = dvx -> 'fx', hp = least(100, hp + (dvx ->> 'hp')::int), heal = heal + greatest(0, least(100 - hp, (dvx ->> 'hp')::int)) where fight_id = p_fight and owner_id = m.owner_id;\n"
       "      if (dvx ->> 'hp')::int > 0 and m.hp < 100 then perform public.world_gw_credit(p_fight, coalesce((dvx ->> 'by')::uuid, m.owner_id), least(100 - m.hp, (dvx ->> 'hp')::int), case when (dvx ->> 'by')::uuid is distinct from m.owner_id then 'heal' else 'heal_self' end); end if;\n"
       "    end if;\n"
       "    a := coalesce(m.act, '{\"a\":\"guard\"}'::jsonb); av := a ->> 'a';",
       "    end if;\n    if av = 'attack' then\n      cbr := public.world_cb_attack(m.stats, vfx, vbfx, 0.9, 0.2);",
       "    end if;\n"
       "    if m.job_key in ('monk', 'gunner', 'banyo') then\n"
       "      dv := public.world_job_dev(m.job_key, m.owner_id, vfx, case when av = 'attack' then case when m.act ->> 'a' = 'coop' then 'strike' else 'attack' end else 'other' end, 'gw',\n"
       "        jsonb_build_object('sp', case when m.job_key = 'banyo' and m.bot is null then (select x.spiritual_power from public.world_characters x where x.owner_id = m.owner_id) else 0 end));\n"
       "      vfx := dv -> 'fx'; update public.world_gw_members set fx = vfx where fight_id = p_fight and owner_id = m.owner_id;\n"
       "      if coalesce((dv ->> 'cost')::int, 0) > 0 and m.bot is null then update public.world_characters set spiritual_power = greatest(0, spiritual_power - (dv ->> 'cost')::int), updated_at = now() where owner_id = m.owner_id; end if;\n"
       "    else dv := null; end if;\n"
       "    if av = 'attack' then\n      cbr := public.world_cb_attack(m.stats, vfx, vbfx, 0.9, 0.2);",
       "        update public.world_gw_members set fx = vfx where fight_id = p_fight and owner_id = m.owner_id;\n      end if;\n      physical := coalesce(m.stats ->> 'style', 'melee') in ('melee', 'ranged');",
       "        update public.world_gw_members set fx = vfx where fight_id = p_fight and owner_id = m.owner_id;\n      end if;\n"
       "      if dv is not null then\n"
       "        d := d * coalesce((dv ->> 'mul')::numeric, 1);\n"
       "        if coalesce((dv ->> 'extra')::boolean, false) then d := d * (1 + coalesce((dv ->> 'extra_mul')::numeric, 1)); perform public.world_gw_say(p_fight, r, 'good', m.name || ' — 「질풍걸음」 덤 한 방이 이어집니다.'); end if;\n"
       "        if dv ->> 'say' is not null then perform public.world_gw_say(p_fight, r, 'good', m.name || ' — ' || (dv ->> 'say')); end if;\n"
       "      end if;\n"
       "      if m.job_key = 'painter' and coalesce(m.stats ->> 'style', 'melee') = 'magic' then\n"
       "        vbfx := public.world_ink_hit(vbfx, m.owner_id, 1 + coalesce((vfx ->> 'ink_add')::int, 0), r);\n"
       "        if vfx ? 'ink_add' then vfx := vfx - 'ink_add'; update public.world_gw_members set fx = vfx where fight_id = p_fight and owner_id = m.owner_id; end if;\n"
       "      end if;\n"
       "      physical := coalesce(m.stats ->> 'style', 'melee') in ('melee', 'ranged');")

    fx(DR,
       "skl int;", "skl int; galen int[] := '{}'; galek int[] := '{}'; galem int[] := '{}'; gr jsonb := public.world_job_device_rules() -> 'monk';",
       "        it := items[i] ->> 0; items[i] := items[i] - 0;",
       "        it := items[i] ->> 0; items[i] := items[i] - 0; galem[i] := coalesce(galem[i], 0) + 1;\n"
       "        if galem[i] >= coalesce((gr ->> 'drop_after')::int, 1) then galen[i] := 0; galek[i] := 0; galem[i] := 0; end if;",
       "      hp[tgt] := greatest(0, hp[tgt] - dmg); hits[i] := hits[i] + 1; if is_crit then crits[i] := crits[i] + 1; end if;",
       "      hp[tgt] := greatest(0, hp[tgt] - dmg); hits[i] := hits[i] + 1; if is_crit then crits[i] := crits[i] + 1; end if;\n"
       "      if job[i] = 'monk' then\n"
       "        galem[i] := 0;\n"
       "        galen[i] := least((gr ->> 'max')::int, coalesce(galen[i], 0) + 1);\n"
       "        if galen[i] >= (gr ->> 'max')::int then galek[i] := coalesce(galek[i], 0) + 1; end if;\n"
       "        if galek[i] >= (gr -> 'keep' ->> 'duel')::int and hp[tgt] > 0 then\n"
       "          galek[i] := 0; hp[tgt] := greatest(0, hp[tgt] - dmg); hits[i] := hits[i] + 1;\n"
       "          lg := lg || jsonb_build_array(jsonb_build_object('x', x, 'k', 'hit', 'w', side[i], 'd', dmg, 't', nm[i] || '의 「질풍걸음」 한 번 더 파고들어 ' || dmg || ' 피해'));\n"
       "        end if;\n"
       "      end if;")

    E = R['exp']
    fx(ES,
       "'[급소 찌르기] 요괴의 급소를 짚어 단번에 파고듭니다.');\n        end if;",
       "'[급소 찌르기] 요괴의 급소를 짚어 단번에 파고듭니다.');\n        end if;\n"
       f"        if c.job_key = 'monk' and random() < {E['monk']['p']} then\n"
       "          win_p := win_p + 0.1; jobn := jobn + 1;\n"
       f"          seq := seq + 1; jr := jr || jsonb_build_object('at', base_t + make_interval(secs => seq * 2), 'kind', 'skill', 'who', me, 'owner', e.owner_id, 'text', {T('[' + E['monk']['name'] + '] 요괴의 빈틈으로 파고들어 맨손으로 길을 텄습니다.')});\n"
       "        end if;\n"
       f"        if c.job_key = 'gunner' and random() < {E['gunner']['p']} then\n"
       "          win_p := win_p + 0.08; jobn := jobn + 1;\n"
       f"          seq := seq + 1; jr := jr || jsonb_build_object('at', base_t + make_interval(secs => seq * 2), 'kind', 'skill', 'who', me, 'owner', e.owner_id, 'text', {T('[' + E['gunner']['name'] + '] 첫 총성에 요괴가 움찔 물러섰습니다.')});\n"
       "        end if;",
       "'[길흉 셈] 미리 셈해 둔 자리로 비켜서 피해를 덜었습니다.');\n        end if;",
       "'[길흉 셈] 미리 셈해 둔 자리로 비켜서 피해를 덜었습니다.');\n        end if;\n"
       f"        if c.job_key = 'banyo' and my_taken > 0 and random() < {E['banyo']['p']} then\n"
       "          my_taken := round(my_taken * 0.7)::int; er := greatest(0, er - 1); jobn := jobn + 1;\n"
       f"          seq := seq + 1; jr := jr || jsonb_build_object('at', base_t + make_interval(secs => seq * 2), 'kind', 'skill', 'who', me, 'owner', e.owner_id, 'text', {T('[' + E['banyo']['name'] + '] 요괴의 요기를 몸으로 삼켜 받아 냈습니다.')});\n"
       "        end if;\n"
       f"        if c.job_key = 'painter' and my_taken > 0 and random() < {E['painter']['p']} then\n"
       "          my_taken := round(my_taken * 0.5)::int; jobn := jobn + 1;\n"
       f"          seq := seq + 1; jr := jr || jsonb_build_object('at', base_t + make_interval(secs => seq * 2), 'kind', 'skill', 'who', me, 'owner', e.owner_id, 'text', {T('[' + E['painter']['name'] + '] 번진 먹이 안개처럼 퍼져 요괴의 눈을 가렸습니다.')});\n"
       "        end if;",
       "        mn := mn - round((case when spirit_mech then 3 else 1 end) * greatest(0, 1 + g_ml / 100.0))::int;",
       f"        mn := mn - round((case when spirit_mech then 3 else 1 end) * greatest(0, 1 + g_ml / 100.0) * case when c.job_key = 'diviner' and random() < {E['diviner']['p']} then 0.7 else 1 end)::int;")
    return P


def yh_fix_sql(fn, pairs):
    arr = ', '.join('$q$' + p + '$q$' for p in pairs)
    return f"select pg_temp.yh_fix('{fn}', array[{arr}]);"


def check_sql(P):
    rows = []
    for fn, pairs in P:
        for i in range(0, len(pairs), 2):
            rows.append(f"select '{fn}' f, {i // 2 + 1} i, (length(d) - length(replace(d, $q${pairs[i]}$q$, ''))) / length($q${pairs[i]}$q$) n from (select pg_get_functiondef('public.{fn}'::regprocedure) d) z")
    return '\nunion all\n'.join(rows) + '\norder by 1, 2;'


def grants():
    fns = ['world_job_device_rules()', 'world_rate_gap(text,uuid,uuid)', 'world_job_dev(text,uuid,jsonb,text,text,jsonb)', 'world_sp_drink_of(uuid,numeric,numeric)',
           'world_ink_hit(jsonb,uuid,integer,integer)', 'world_ink_tick(jsonb,uuid,numeric,integer)', 'world_ink_burst(jsonb,uuid)', 'world_regen_tick(jsonb)',
           'world_job_field_skill(text,uuid,jsonb,jsonb,integer)']
    return [f"select pg_temp.yh_share('public.{f}');" for f in fns]
