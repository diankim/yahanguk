create or replace function public.world_contrib_rules()
 returns jsonb
 language sql
 immutable
as $function$ select '{"deal": 0.6, "heal": 0.05, "hold": 0.2, "boost": 0.1, "press": 1, "result": 0.3, "eff_cap": 2, "job_mul": {"medic": 0.98, "scout": 1.0, "tamer": 0.95, "analyst": 1.25, "exorcist": 1.15, "spearman": 1.0, "artificer": 0.98, "formation": 1.0, "sealmaster": 1.0, "bloodknight": 1.1}, "guard_mul": {"formation": 0.6}, "hit1_mul": 5, "leech_mul": {"bloodknight": 10}, "heal_need": 0.25, "boost_need": 0.1, "act": 0.2}'::jsonb $function$;

create or replace function public.world_contrib_shares(p_rows jsonb)
 returns jsonb
 language plpgsql
 immutable
 set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_contrib_rules(); res jsonb;
begin
  with m0 as (
    select x, x ->> 'id' id, coalesce(x ->> 'job', (select c.job_key from public.world_characters c where c.owner_id::text = x ->> 'id')) job
      from jsonb_array_elements(coalesce(p_rows, '[]'::jsonb)) x),
  m as (
    select m0.id, m0.job, nullif((x ->> 'jm')::numeric, 0) jm,
        coalesce((x -> 'cr' ->> 'dmg')::numeric, 0) dmg,
        coalesce((x -> 'cr' ->> 'boost')::numeric, 0) boost,
        coalesce((x -> 'cr' ->> 'heal')::numeric, 0) heal,
        coalesce((x -> 'cr' ->> 'taken')::numeric, 0) taken,
        coalesce((x -> 'cr' ->> 'guard')::numeric, 0) guard,
        coalesce((x -> 'cr' ->> 'guard')::numeric, 0) + coalesce((x -> 'cr' ->> 'hit1')::numeric, 0) * coalesce((r ->> 'hit1_mul')::numeric, 1)
          + coalesce((x -> 'cr' ->> 'heal_self')::numeric, 0) * coalesce((r -> 'leech_mul' ->> m0.job)::numeric, 0) hold,
        nullif((x ->> 'atk')::numeric, 0) atk,
        coalesce(x -> 'cr', '{}'::jsonb) <> '{}'::jsonb active
      from m0),
  a as (select coalesce(avg(atk), 1) aa, greatest(1, count(*) filter (where active)) n from m),
  e as (select m.*, m.dmg / greatest(coalesce(m.atk, a.aa), a.aa / (r ->> 'eff_cap')::numeric, 1) eff from m, a),
  t as (select sum(dmg) d, sum(eff) ef, sum(hold) h, sum(heal) hl, sum(boost) b, sum(taken) tk, sum(taken + guard) pr from e),
  w as (select (r ->> 'deal')::numeric * (t.d > 0)::int wd,
        (r ->> 'hold')::numeric * (t.h > 0)::int * least(1, t.pr / (a.n * 100 * (r ->> 'press')::numeric)) wh,
        (r ->> 'heal')::numeric * (t.hl > 0)::int * least(1, t.pr / (a.n * 100 * (r ->> 'press')::numeric))
        * least(1, t.hl / greatest(1, (r ->> 'heal_need')::numeric * t.tk)) whl,
        (r ->> 'boost')::numeric * (t.b > 0)::int * least(1, t.b / greatest(1, (r ->> 'boost_need')::numeric * t.d)) wb
        from t, a),
  s as (select e.id,
        w.wd * case when t.d > 0 then (r ->> 'result')::numeric * e.dmg / t.d + (1 - (r ->> 'result')::numeric) * e.eff / t.ef else 0 end
        + w.wh * case when t.h > 0 then e.hold / t.h else 0 end
        + w.whl * case when t.hl > 0 then e.heal / t.hl else 0 end
        + w.wb * case when t.b > 0 then e.boost / t.b else 0 end v
        from e, t, w)
  select coalesce(jsonb_object_agg(s.id, case when z.tot > 0 then round(s.v / z.tot * 100, 1) else 0 end), '{}'::jsonb) into res
    from (select s.id, s.v * coalesce(e.jm, (r -> 'job_mul' ->> e.job)::numeric, 1) v from s join e using (id)) s,
         (select sum(s.v * coalesce(e.jm, (r -> 'job_mul' ->> e.job)::numeric, 1)) tot from s join e using (id)) z;
  if coalesce((r ->> 'act')::numeric, 0) > 0 and exists (select 1 from jsonb_array_elements(coalesce(p_rows, '[]'::jsonb)) x where x ? 'acts') then
    with q as (select x ->> 'id' id, greatest(0, coalesce((x ->> 'acts')::numeric, 0)) n from jsonb_array_elements(p_rows) x),
      qt as (select sum(n) tn from q)
    select coalesce(jsonb_object_agg(q.id, round(coalesce((res ->> q.id)::numeric, 0) * (1 - (r ->> 'act')::numeric)
        + case when qt.tn > 0 then q.n / qt.tn * 100 else 0 end * (r ->> 'act')::numeric, 1)), '{}'::jsonb) into res
      from q, qt;
  end if;
  return res;
end $function$;

create or replace function public.world_ui_prefs_set(p_prefs jsonb) returns jsonb
language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); p jsonb; t timestamptz := now();
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_prefs is null or jsonb_typeof(p_prefs) <> 'object' then raise exception '설정 형식이 맞지 않습니다.'; end if;
  select coalesce(jsonb_object_agg(k, v), '{}'::jsonb) into p from jsonb_each(p_prefs) e(k, v) where k in ('theme', 'custom', 'fz', 'sound', 'party', 'hotbar', 'keys');
  if octet_length(p::text) > 8000 then raise exception '설정이 너무 큽니다.'; end if;
  insert into public.world_ui_prefs (owner_id, prefs, updated_at) values (uid, p, t)
  on conflict (owner_id) do update set prefs = excluded.prefs, updated_at = t;
  return jsonb_build_object('ok', true, 'at', t);
end $f$;

alter table public.world_raid_members add column if not exists zone smallint;

create or replace function public.world_raid_map_rules() returns jsonb
language plpgsql immutable as $f$
begin return '{"zones": 4, "names": ["북", "동", "남", "서"], "swing": {"every": 7, "mul": 2, "warn": 2}, "brand": {"splash": 0.25}}'::jsonb; end $f$;

create or replace function public.world_raid_zone_of(p_raid uuid, p_uid uuid) returns int
language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select coalesce((select x.zone::int from public.world_raid_members x where x.raid_id = p_raid and x.owner_id = p_uid), 1 + abs(hashtext(p_uid::text)) % 4)
$f$;

create or replace function public.world_raid_swing_zone(p_raid uuid, p_bt int) returns int
language sql immutable as $f$ select 1 + abs(hashtext(p_raid::text || ':' || p_bt)) % 4 $f$;

create or replace function public.world_raid_move(p_raid uuid, p_zone int) returns jsonb
language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); rd public.world_raids%rowtype; mb public.world_raid_members%rowtype; c public.world_characters%rowtype; cur int; here text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if p_zone is null or p_zone not between 1 and 4 then raise exception '알 수 없는 구역입니다.'; end if;
  perform public.world_rate_check('raid', uid, p_raid);
  select * into rd from public.world_raids where raid_id = p_raid;
  if not found or rd.status <> 'fight' or rd.kind <> 'world' then raise exception '지금은 옮겨 설 수 없습니다.'; end if;
  select * into mb from public.world_raid_members where raid_id = p_raid and owner_id = uid for update;
  if not found then raise exception '참가 신청한 조사원만 옮겨 설 수 있습니다.'; end if;
  if mb.left_at is not null then raise exception '토벌에서 나왔습니다.'; end if;
  if mb.last_action_at is not null and mb.last_action_at > now() - interval '1 second' then raise exception '숨을 고르는 중입니다. 잠시 후 다시 행동하세요.' using hint = 'rate'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if c.downed_at is not null or c.health <= 0 then raise exception '전투불능 상태입니다.'; end if;
  select region_id into here from public.world_map_regions where region_name = c.location;
  if here is distinct from rd.region_id then raise exception '토벌이 벌어진 곳에 있어야 합니다.'; end if;
  cur := coalesce(mb.zone::int, 1 + abs(hashtext(uid::text)) % 4);
  if (p_zone - cur + 4) % 4 not in (1, 3) then raise exception '이웃한 구역으로만 옮겨 설 수 있습니다.' using hint = 'zone'; end if;
  update public.world_raid_members set zone = p_zone, last_action_at = now() where raid_id = p_raid and owner_id = uid;
  return public.world_raid_snapshot(p_raid);
end $f$;

create or replace function public.world_raid_map_view(p_raid uuid) returns jsonb
language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare rd public.world_raids%rowtype; r jsonb := public.world_raid_map_rules(); bt int; nb int; sw int; lft numeric; out jsonb; nt jsonb; nw jsonb;
begin
  select * into rd from public.world_raids where raid_id = p_raid;
  if not found or rd.kind <> 'world' or rd.status <> 'fight' then return null; end if;
  out := jsonb_build_object('names', r -> 'names', 'me', public.world_raid_zone_of(p_raid, auth.uid()),
    'zones', coalesce((select jsonb_object_agg(x.owner_id, public.world_raid_zone_of(p_raid, x.owner_id)) from public.world_raid_members x where x.raid_id = p_raid and x.left_at is null), '{}'::jsonb));
  bt := coalesce((rd.fx ->> 'beat')::int, 0);
  if rd.boss_key is distinct from 'neol' and not (rd.fx ?| array['charge', 'stagger']) then
    nb := ((bt / (r -> 'swing' ->> 'every')::int) + 1) * (r -> 'swing' ->> 'every')::int;
    if nb - bt <= (r -> 'swing' ->> 'warn')::int then
      lft := greatest(0, (nb - bt - 1) * 2 + coalesce((rd.fx ->> 'beat_at')::numeric, extract(epoch from now())) + 2 - extract(epoch from now()));
      out := out || jsonb_build_object('swing', jsonb_build_object('z', public.world_raid_swing_zone(p_raid, nb), 'secs', round(lft, 1), 'mul', r -> 'swing' -> 'mul'));
    end if;
  end if;
  if rd.fx ? 'brand' then
    out := out || coalesce((select jsonb_build_object('brand', jsonb_build_object('z', public.world_raid_zone_of(p_raid, x.owner_id), 'tgt', x.owner_id, 'secs', round(greatest(0, (rd.fx -> 'brand' ->> 'at')::numeric - extract(epoch from now())), 1)))
      from public.world_raid_members x where x.raid_id = p_raid and x.fx ? 'brand' limit 1), '{}'::jsonb);
  end if;
  if rd.boss_key = 'neol' then
    nt := rd.fx -> 'nt';
    if nt is not null and nt ? 'z' then out := out || jsonb_build_object('tide', jsonb_build_object('s', nt ->> 's', 'z', (nt ->> 'z')::int, 'secs', round(greatest(0, (nt ->> 'at')::numeric - extract(epoch from now())), 1))); end if;
    nw := rd.fx -> 'nw';
    if nw is not null then out := out || jsonb_build_object('weight', jsonb_build_object('z', public.world_raid_zone_of(p_raid, (nw ->> 'tgt')::uuid), 'tgt', nw ->> 'tgt')); end if;
  end if;
  return out;
end $f$;


create or replace function public.world_neol_in_pair(p_zone int, p_z int, p_wave int) returns boolean
language sql immutable as $f$ select case when p_wave = 1 then p_zone in (p_z, p_z % 4 + 1) else p_zone not in (p_z, p_z % 4 + 1) end $f$;
create or replace function public.world_neol_pair(p_z int, p_wave int) returns text
language sql immutable as $f$
  select string_agg(n, '·' order by z) from (select z, (public.world_raid_map_rules() -> 'names' ->> (z - 1)) as n from generate_series(1, 4) z where public.world_neol_in_pair(z, p_z, p_wave)) t
$f$;

CREATE OR REPLACE FUNCTION public.world_raid_action(p_raid uuid, p_action text, p_skill text DEFAULT NULL::text, p_target uuid DEFAULT NULL::uuid, p_item text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; rd public.world_raids%rowtype; mb public.world_raid_members%rowtype;
  tm public.world_raid_members%rowtype; sk public.world_coop_skills%rowtype; st jsonb; f jsonb; rfx jsonb; act text := lower(coalesce(p_action, ''));
  here text; sp int; inv jsonb; ammo text; mul numeric := 1; dmg int := 0; crit boolean := false; credit numeric := 0; h0 int; h1 int; amt int; v_lh int := 0;
  n_act int; pick uuid; lv int; raw numeric; ph_mul numeric; k text; v jsonb; tgt uuid; nm text; newp int; tot numeric; acc numeric; rnd numeric; m record;
  bm text; bp numeric := 0; be text; bep numeric := 0; bc text; bcp numeric := 0; bcn text; ex numeric;
  bt int; mk jsonb; gx int; tick boolean := true; bnow numeric; cbr jsonb; cbc jsonb; pk jsonb; pd int; psolo numeric := 1; nl0 int; mg boolean; mgn int; mgt int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if act not in ('attack', 'guard', 'item', 'coop') then raise exception '알 수 없는 행동입니다.'; end if;
  perform public.world_rate_check('raid', uid, p_raid);
  select * into rd from public.world_raids where raid_id = p_raid for update;
  if not found then raise exception '알 수 없는 토벌입니다.'; end if;
  if rd.status <> 'fight' then raise exception '지금은 싸울 수 없습니다.'; end if;
  if rd.ends_at <= now() then perform public.world_raid_settle(p_raid, false); return public.world_raid_snapshot(p_raid); end if;
  select * into mb from public.world_raid_members where raid_id = p_raid and owner_id = uid for update;
  if not found then raise exception '참가 신청한 조사원만 싸울 수 있습니다. 진행은 관전으로 볼 수 있습니다.'; end if;
  if mb.last_action_at is not null and mb.last_action_at > now() - interval '1 second' then raise exception '숨을 고르는 중입니다. 잠시 후 다시 행동하세요.'; end if;
  if mb.left_at is not null then raise exception '토벌에서 나왔습니다. 「다시 참가」하면 이어서 싸울 수 있습니다.'; end if;
  if mb.out_until is not null and mb.out_until > now() then
    raise exception '물러나 숨을 고르는 중입니다(%초 뒤 돌아옴).', ceil(extract(epoch from mb.out_until - now())); end if;
  select * into c from public.world_characters where owner_id = uid for update;
  if c.downed_at is not null or c.health <= 0 then raise exception '전투불능 상태입니다.'; end if;
  select region_id into here from public.world_map_regions where region_name = c.location;
  if here is distinct from rd.region_id then raise exception '토벌이 벌어진 곳에 있어야 합니다.'; end if;
  if exists (select 1 from public.world_expeditions where owner_id = uid and status = 'active') then raise exception '원정 중에는 싸울 수 없습니다.'; end if;
  if c.travel_destination is not null then raise exception '이동 중에는 싸울 수 없습니다.'; end if;
  if exists (select 1 from public.world_idle_activities where owner_id = uid and status = 'active') then raise exception '자율 활동 중에는 싸울 수 없습니다.'; end if;
  if exists (select 1 from public.world_active_encounters a where a.owner_id = uid and not a.defeated and not coalesce(a.fled, false) and a.mlevel is not null) then
    raise exception '진행 중인 요괴 전투를 먼저 끝내세요.'; end if;

  st := public.world_raid_stats_lv(uid, public.world_lv_sync_lv(rd.kind, null, null)); nl0 := mb.heal;
  f := mb.fx; rfx := rd.fx; sp := c.spiritual_power; inv := coalesce(c.inventory, '{}'::jsonb);
  if mb.out_until is not null then mb.out_until := null;
    if rd.kind = 'final' and c.health < 30 then c.health := 30; update public.world_characters set health = 30, updated_at = now() where owner_id = uid; end if;
  end if;

  if act = 'coop' then
    select * into sk from public.world_coop_skills where skill_id = p_skill;
    if found and sk.job_key = c.job_key and coalesce((sk.effect ->> 'strike')::boolean, false) then
      if coalesce(c.combat_rank, 1) < sk.unlock_rank then raise exception '전투 숙련 %단계에 열리는 기술입니다.', sk.unlock_rank; end if;
      if mb.cd ? sk.skill_id and (mb.cd ->> sk.skill_id)::timestamptz > now() then
        raise exception '%은(는) %초 뒤에 다시 쓸 수 있습니다.', sk.skill_name, ceil(extract(epoch from (mb.cd ->> sk.skill_id)::timestamptz - now())); end if;
      if sp < sk.cost then raise exception '영력이 모자랍니다(필요 %).', sk.cost; end if;
      sp := sp - sk.cost;
      mb.cd := mb.cd || jsonb_build_object(sk.skill_id, now() + make_interval(secs => sk.cooldown_s));
      mb.coop := mb.coop + 1;
      f := f || public.world_cb_buff(coalesce(sk.effect ->> 'type', 'crit_next'), sk.effect, uid);
      perform public.world_raid_say(p_raid, 'coop', mb.name || ' — [' || sk.skill_name || '] ' || sk.exp_text || '.');
      act := 'attack';
    end if;
  end if;
  if c.job_key = 'spearman' and act not in ('attack', 'coop') then f := f || jsonb_build_object('spch', greatest(0, coalesce((f ->> 'spch')::int, 0) - (public.world_spear_rules() ->> 'drop')::int)); end if;
  if act = 'attack' then
    if st ->> 'style' = 'magic' then if sp >= 2 then if not public.world_sp_save(uid) then sp := sp - 2; end if; else mul := mul * 0.5; end if;
    else if sp >= 2 then if not public.world_sp_save(uid) then sp := sp - 2; end if; else mul := mul * 0.5; end if; end if;
    cbr := public.world_cb_attack(st, f, rfx, 0.85, 0.3);
    f := cbr -> 'fx'; rfx := cbr -> 'bfx'; crit := (cbr ->> 'crit')::boolean;
    if rd.kind = 'final' and (select count(*) from public.world_raid_members where raid_id = p_raid) = 1 then
      psolo := (1 + coalesce((public.world_solo_aid(c.job_key) ->> 'final_dmg')::numeric, (public.world_solo_aid(c.job_key) ->> 'solo_dmg')::numeric, 0) / 100.0);
    elsif rd.kind = 'final' then psolo := (1 + coalesce((public.world_solo_aid(c.job_key) ->> 'final_all')::numeric, 0) / 100.0); end if;
    mul := mul * psolo;
    if f ? 'stiff' then mul := mul * (1 - least(2, coalesce((f -> 'stiff' ->> 'n')::int, 0)) * coalesce((f -> 'stiff' ->> 'pct')::numeric, 0) / 100.0); end if;
    if rd.boss_key = 'neol' and rfx ? 'nopen' and (rfx -> 'nopen' ->> 'until')::numeric > extract(epoch from now()) then mul := mul * (1 + (rfx -> 'nopen' ->> 'pct')::numeric / 100.0); end if;
    if f ? 'grip' then mul := mul * 0.5; end if;
    if c.job_key = 'spearman' and st ->> 'style' = 'melee' then
      mul := mul * public.world_spear_mul(uid, coalesce((f ->> 'spch')::int, 0), rd.hp, rd.max_hp);
      f := f || jsonb_build_object('spch', least((public.world_spear_rules() ->> 'max')::int, coalesce((f ->> 'spch')::int, 0) + 1));
    end if;
    dmg := greatest(1, round((cbr ->> 'd')::numeric * mul))::int;
    rd.hp := greatest(case when rd.fx ? 'last_night' then ceil(rd.max_hp * 0.03)::int else 0 end, rd.hp - dmg); mb.dmg := mb.dmg + dmg; credit := 0;
    if c.job_key = 'bloodknight' and dmg > 0 then
      perform set_config('yh.leech', public.world_leech_of(uid, dmg)::text, true);
    end if;
    for cbc in select * from jsonb_array_elements(public.world_cb_boost_credits(dmg, crit, cbr -> 'src', uid, (st ->> 'crit')::numeric)) loop
      if cbc ->> 2 = 'dmg' then credit := (cbc ->> 1)::numeric; else perform public.world_raid_credit(p_raid, (cbc ->> 0)::uuid, (cbc ->> 1)::numeric, 'boost'); end if;
    end loop;
    if rfx ? 'charge' then rfx := jsonb_set(rfx, '{charge,got}', to_jsonb((rfx -> 'charge' ->> 'got')::int + dmg)); end if;
    perform public.world_raid_say_n(p_raid, case when crit then 'crit' else 'atk' end, mb.name || ' — ' || dmg || '의 피해' || case when crit then '(치명타)' else '' end || '.', mb.name, dmg);
    pk := public.world_cb_pet_strike(st, f, rfx, uid, false);
    if pk is not null and rd.hp > 0 then
      f := pk -> 'fx'; rfx := pk -> 'bfx';
      pd := greatest(1, round((pk ->> 'd')::numeric * psolo))::int;
      rd.hp := greatest(case when rd.fx ? 'last_night' then ceil(rd.max_hp * 0.03)::int else 0 end, rd.hp - pd); mb.dmg := mb.dmg + pd; credit := credit + pd;
      if rfx ? 'charge' then rfx := jsonb_set(rfx, '{charge,got}', to_jsonb((rfx -> 'charge' ->> 'got')::int + pd * case when (pk ->> 'charm')::boolean then 2 else 1 end)); end if;
      perform public.world_raid_say_n(p_raid, 'atk', mb.name || ' — [동무] ' || (pk ->> 'line') || ': ' || pd || '의 피해.', mb.name, pd);
    end if;
    if rd.boss_key = 'neol' and rfx ? 'nc' then rfx := public.world_neol_core_add(p_raid, rfx, uid, dmg + coalesce(pd, 0)); end if;
  elsif act = 'guard' then
    f := f || jsonb_build_object('guard', 1); mb.guarded := mb.guarded + 1;
    perform public.world_raid_say(p_raid, 'guard', mb.name || ' — 방어 태세를 갖췄습니다.');
  elsif act = 'item' then
    update public.world_characters set spiritual_power = sp where owner_id = uid;
    h0 := c.health;
    perform set_config('yh.raid_item', '1', true);
    perform public.world_use_item(p_item);
    perform set_config('yh.raid_item', '', true);
    select * into c from public.world_characters where owner_id = uid;
    sp := c.spiritual_power; inv := coalesce(c.inventory, '{}'::jsonb); h1 := c.health;
    if rd.kind = 'final' and h1 > h0 then
      if mb.items_used >= 5 then raise exception '결전에서는 체력 회복품을 한 싸움에 다섯 개까지만 쓸 수 있습니다.'; end if;
      mb.items_used := mb.items_used + 1;
    end if;
    mb.heal := mb.heal + greatest(0, h1 - h0); credit := greatest(0, h1 - h0);
    if h1 > h0 and f ? 'ink' then perform public.world_raid_credit(p_raid, uid, coalesce((f -> 'ink' ->> 'n')::int, 0) * (public.world_shadow_rules() -> 'mk2' -> 'ink' ->> 'dmg')::numeric, 'heal_self'); f := f - 'ink'; end if;
    perform public.world_raid_say(p_raid, 'item', mb.name || ' — ' || coalesce((select item_name from public.world_item_catalog where item_id = p_item), '물품') || '을(를) 썼습니다' || case when h1 > h0 then '(체력 +' || (h1 - h0) || ')' else '' end || '.');
  else
    select * into sk from public.world_coop_skills where skill_id = p_skill;
    if not found or sk.job_key <> c.job_key then raise exception '쓸 수 없는 협동 기술입니다.'; end if;
    if coalesce(c.combat_rank, 1) < sk.unlock_rank then raise exception '전투 숙련 %단계에 열리는 기술입니다.', sk.unlock_rank; end if;
    if mb.cd ? sk.skill_id and (mb.cd ->> sk.skill_id)::timestamptz > now() then
      raise exception '%은(는) %초 뒤에 다시 쓸 수 있습니다.', sk.skill_name, ceil(extract(epoch from (mb.cd ->> sk.skill_id)::timestamptz - now())); end if;
    if sp < sk.cost then raise exception '영력이 모자랍니다(필요 %).', sk.cost; end if;
    tgt := case when sk.target = 'self' then uid else coalesce(p_target, uid) end;
    if sk.target = 'ally' then
      select * into tm from public.world_raid_members where raid_id = p_raid and owner_id = tgt for update;
      if not found then raise exception '이 토벌에 참가한 동료에게만 쓸 수 있습니다.'; end if;
      if sk.effect ->> 'type' = 'revive' then
        if tm.out_until is null then raise exception '물러난 동료에게만 쓸 수 있습니다.'; end if;
        if tm.left_at is not null then raise exception '토벌에서 나간 동료입니다.'; end if;
      elsif tm.out_until is not null and tm.out_until > now() then raise exception '물러난 동료에게는 쓸 수 없습니다.'; end if;
    end if;
    sp := sp - sk.cost;
    mb.cd := mb.cd || jsonb_build_object(sk.skill_id, now() + make_interval(secs => sk.cooldown_s));
    mb.coop := mb.coop + 1; credit := 0;
    k := sk.effect ->> 'type'; v := sk.effect;
    if k in ('shield', 'shield_all') and v ? 'amt' then v := v || jsonb_build_object('amt', public.world_shield_amt(uid, (v ->> 'amt')::numeric)); end if;
    if c.job_key = 'tamer' and v ? 'pct' then
      v := v || jsonb_build_object('pct', round((v ->> 'pct')::numeric * ((public.world_pet_partner_rules() ->> 'coop_base')::numeric + (public.world_pet_partner_rules() ->> 'coop_k')::numeric * coalesce((st -> 'pet' ->> 'pow')::numeric, 0))));
    end if;
    if rd.kind = 'world' and rd.boss_key = 'shadow' then
      mk := public.world_shadow_rules() -> 'mk2';
      if k in ('heal', 'cleanse_heal') then
        select coalesce((x.fx -> 'ink' ->> 'n')::int, 0) into gx from public.world_raid_members x where x.raid_id = p_raid and x.owner_id = tgt;
        if coalesce(gx, 0) > 0 then perform public.world_raid_credit(p_raid, uid, gx * (mk -> 'ink' ->> 'dmg')::numeric, case when tgt = uid then 'heal_self' else 'heal' end);
          if tgt = uid then f := f - 'ink'; else update public.world_raid_members set fx = fx - 'ink' where raid_id = p_raid and owner_id = tgt; end if; end if;
      elsif k = 'heal_all' then
        select coalesce(sum((x.fx -> 'ink' ->> 'n')::int), 0) into gx from public.world_raid_members x where x.raid_id = p_raid and x.fx ? 'ink' and x.out_until is null;
        if gx > 0 then perform public.world_raid_credit(p_raid, uid, gx * (mk -> 'ink' ->> 'dmg')::numeric, 'heal'); end if;
        update public.world_raid_members set fx = fx - 'ink' where raid_id = p_raid and owner_id <> uid and fx ? 'ink' and out_until is null; f := f - 'ink';
      end if;
      if rfx ? 'grip' and ((k in ('cover', 'cleanse_heal') and tgt::text = rfx -> 'grip' ->> 'tgt') or (k = 'taunt' and c.job_key in ('artificer', 'bloodknight'))) then
        select coalesce((x.fx -> 'grip' ->> 'left')::int, 0) into gx from public.world_raid_members x where x.raid_id = p_raid and x.owner_id = (rfx -> 'grip' ->> 'tgt')::uuid;
        perform public.world_raid_credit(p_raid, uid, coalesce(gx, 0) * (mk -> 'grip' ->> 'dmg')::numeric, 'guard');
        if (rfx -> 'grip' ->> 'tgt')::uuid = uid then f := f - 'grip'; else update public.world_raid_members set fx = fx - 'grip' where raid_id = p_raid and owner_id = (rfx -> 'grip' ->> 'tgt')::uuid; end if;
        perform public.world_raid_say(p_raid, 'good', mb.name || ' — 그림자 손아귀를 떼어 냈습니다.');
        rfx := rfx - 'grip';
      end if;
    end if;
    if sk.target in ('ally', 'self') and tgt = uid then
      if k in ('ward', 'might', 'evade', 'gward', 'crit_next') then f := f || public.world_cb_buff(k, v, uid);
      elsif k = 'shield' then f := f || jsonb_build_object('shield', coalesce((f ->> 'shield')::int, 0) + (v ->> 'amt')::int, 'shield_by', uid);
      elsif k = 'cleanse_heal' then f := f - 'bound';
      elsif k = 'cover' then raise exception '자기 자신은 대신 막을 수 없습니다.';
      end if;
    elsif sk.target = 'ally' then
      update public.world_raid_members set fx = case
        when k in ('ward', 'might', 'evade', 'gward', 'crit_next') then fx || public.world_cb_buff(k, v, uid)
        when k = 'shield' then fx || jsonb_build_object('shield', coalesce((fx ->> 'shield')::int, 0) + (v ->> 'amt')::int, 'shield_by', uid)
        when k = 'cleanse_heal' then fx - 'bound'
        when k = 'cover' then fx || jsonb_build_object('cover', jsonb_build_object('by', uid, 'until', now() + make_interval(secs => (v ->> 'secs')::int)))
        else fx end,
        out_until = case when k = 'revive' then least(out_until, now()) else out_until end
       where raid_id = p_raid and owner_id = tgt;
    end if;
    if k in ('heal', 'cleanse_heal', 'revive', 'sp', 'gward') then
      amt := case k when 'revive' then (v ->> 'hp')::int when 'sp' then 0 when 'gward' then 0
        else round((v ->> 'amt')::int * (1 + coalesce((c.skill_progress -> 'first_aid' ->> 'rank')::int, 0) / 100.0)) end;
      if rd.kind = 'final' and k in ('heal', 'cleanse_heal') then amt := ceil(amt * 0.5); end if;
      if k = 'revive' then
        select health into h1 from public.world_characters where owner_id = tgt;
        update public.world_characters set health = greatest(health, amt), updated_at = now() where owner_id = tgt;
        amt := greatest(0, amt - coalesce(h1, 0));
      elsif k = 'sp' then
        if tgt <> uid then perform public.world_raid_credit(p_raid, uid, (select greatest(0, least((v ->> 'amt')::int, 100 - x.spiritual_power)) from public.world_characters x where x.owner_id = tgt) * coalesce((st ->> 'attack')::numeric, 0) * 0.05, 'boost'); end if;
        update public.world_characters set spiritual_power = least(100, spiritual_power + (v ->> 'amt')::int), updated_at = now() where owner_id = tgt and owner_id <> uid;
        if tgt = uid then sp := least(100, sp + (v ->> 'amt')::int); end if;
      elsif k = 'gward' then
        update public.world_characters set mental = least(100, mental + coalesce((v ->> 'mind')::int, 0)), updated_at = now() where owner_id = tgt;
      else
        if tgt = uid then
        select health into h0 from public.world_characters where owner_id = uid;
        end if;
        select health into h1 from public.world_characters where owner_id = tgt;
        update public.world_characters set health = least(100, health + amt), updated_at = now() where owner_id = tgt and health > 0;
        amt := case when coalesce(h1, 0) > 0 then greatest(0, least(100, h1 + amt) - h1) else 0 end;
      end if;
      if amt > 0 then mb.heal := mb.heal + amt; perform public.world_raid_credit(p_raid, uid, amt, case when tgt = uid then 'heal_self' else 'heal' end); end if;
    end if;
    if k = 'heal_all' then
      amt := round((v ->> 'amt')::int * (1 + coalesce((c.skill_progress -> 'first_aid' ->> 'rank')::int, 0) / 100.0));
      if rd.kind = 'final' then amt := ceil(amt * 0.5); end if; -- heal_all final half
      select sum(greatest(0, least(100, ch.health + amt) - ch.health)) into acc from public.world_characters ch join public.world_raid_members x on x.owner_id = ch.owner_id
       where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and ch.health > 0;
      update public.world_characters ch set health = least(100, ch.health + amt), updated_at = now()
        from public.world_raid_members x where x.raid_id = p_raid and x.owner_id = ch.owner_id and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and ch.health > 0;
      get diagnostics n_act = row_count;
      mb.heal := mb.heal + coalesce(acc, 0)::int; perform public.world_raid_credit(p_raid, uid, coalesce(acc, 0), 'heal');
    elsif k in ('ward_all', 'might_all', 'crit_all', 'rally', 'resonance') then
      if k in ('crit_all', 'rally') then
        select count(*) + 1 into n_act from public.world_raid_members x where x.raid_id = p_raid and x.owner_id <> uid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id);
        v := v || jsonb_build_object('pct', round((v ->> 'pct')::numeric * least(1, power((public.world_coop_rules() ->> 'all_full')::numeric / n_act, (public.world_coop_rules() ->> 'all_pow')::numeric)), 1));
      end if;
      update public.world_raid_members x set fx = x.fx || public.world_cb_buff(k, v, uid)
       where x.raid_id = p_raid and x.owner_id <> uid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id);
      f := f || public.world_cb_buff(k, v, uid);
    elsif k = 'shield_all' then
      update public.world_raid_members x set fx = x.fx || jsonb_build_object('shield', coalesce((x.fx ->> 'shield')::int, 0) + (v ->> 'amt')::int, 'shield_by', uid)
       where x.raid_id = p_raid and x.owner_id <> uid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id);
      f := f || jsonb_build_object('shield', coalesce((f ->> 'shield')::int, 0) + (v ->> 'amt')::int, 'shield_by', uid);
    elsif k = 'taunt' then
      f := f || public.world_cb_buff('taunt', v, uid);
    elsif k = 'expose' then
      rfx := rfx || jsonb_build_object('expose', jsonb_build_object('pct', v -> 'pct', 'n', case when rd.kind = 'world' then ceil((v ->> 'n')::int * greatest(1, (select count(*) from public.world_raid_members x where x.raid_id = p_raid and x.out_until is null and x.last_action_at > now() - interval '120 seconds') / (public.world_coop_rules() ->> 'expose_per')::numeric))::int else (v ->> 'n')::int end, 'by', uid), 'stagger', coalesce((rfx ->> 'stagger')::int, 0) + coalesce((v ->> 'stagger')::int, 0), 'stagger_by', uid);
    elsif k = 'delay' then
      rfx := rfx || jsonb_build_object('stagger', coalesce((rfx ->> 'stagger')::int, 0) + (v ->> 'n')::int, 'stagger_by', uid);
      if rfx ? 'charge' then rfx := jsonb_set(rfx, '{charge,left}', to_jsonb((rfx -> 'charge' ->> 'left')::int + 3));
        if (rfx -> 'charge' ->> 'until') is not null then rfx := jsonb_set(rfx, '{charge,until}', to_jsonb((rfx -> 'charge' ->> 'until')::numeric + 6)); end if; end if;
    elsif k = 'smoke' then
      rfx := rfx || jsonb_build_object('smoke', jsonb_build_object('miss', v -> 'miss', 'n', v -> 'n', 'by', uid));
    elsif k = 'break' then
      rfx := rfx || jsonb_build_object('break', v -> 'pct', 'break_by', uid);
    end if;
    select name into nm from public.world_raid_members where raid_id = p_raid and owner_id = tgt;
    perform public.world_raid_say(p_raid, 'coop', mb.name || ' — [' || sk.skill_name || '] ' ||
      case when sk.target = 'ally' and tgt <> uid then nm || '에게 · ' else '' end || sk.exp_text || '.');
  end if;

  v_lh := coalesce(nullif(current_setting('yh.leech', true), '')::int, 0);
  if v_lh > 0 then select greatest(0, least(100 - x.health, v_lh)) into v_lh from public.world_characters x where x.owner_id = uid and x.health > 0; v_lh := coalesce(v_lh, 0); end if;
  update public.world_characters set spiritual_power = sp, inventory = inv,
    health = case when health > 0 then least(100, health + coalesce(nullif(current_setting('yh.leech', true), '')::int, 0)) else health end, updated_at = now() where owner_id = uid;
  if v_lh > 0 then mb.heal := mb.heal + v_lh; perform public.world_raid_credit(p_raid, uid, v_lh, 'heal_self'); end if;
  perform set_config('yh.leech', '', true);
  mb.acts := mb.acts + 1; mb.last_action_at := now();
  mb.contrib := mb.contrib + credit;
  update public.world_raid_members set fx = f, cd = mb.cd, dmg = mb.dmg, heal = mb.heal, coop = mb.coop, guarded = mb.guarded, acts = mb.acts,
    contrib = mb.contrib, last_action_at = mb.last_action_at, out_until = mb.out_until, stats = case when rd.kind = 'final' and (select count(*) from public.world_raid_members where raid_id = p_raid) = 1 then st || (public.world_solo_aid(c.job_key) - 'solo_guard' - 'final_guard') || jsonb_build_object('solo_guard', coalesce(public.world_solo_aid(c.job_key) -> 'final_guard', '0'::jsonb)) else st end, items_used = mb.items_used where raid_id = p_raid and owner_id = uid;
  perform public.world_raid_credit(p_raid, uid, credit, case act when 'attack' then 'dmg' when 'item' then 'heal_self' end);
  if act = 'coop' then perform public.world_raid_credit(p_raid, uid, 1, 'skill'); end if;
  if rd.boss_key = 'neol' then perform public.world_neol_after(p_raid, uid, act, mb.heal > nl0); end if;

  rd.turn := rd.turn + 1;
  if rd.hp <= 0 then
    update public.world_raids set hp = 0, turn = rd.turn, fx = rfx, updated_at = now() where raid_id = p_raid;
    perform public.world_raid_say(p_raid, 'win', mb.name || '의 일격에 ' || rd.boss_name || case when rd.boss_key = 'neol' then '이(가) 흩어졌습니다. 고였던 물이 땅과 물로 돌아갑니다.' else '이(가) 무너졌습니다.' end);
    perform public.world_raid_settle(p_raid, true);
    return public.world_raid_snapshot(p_raid);
  end if;
  newp := case when rd.hp * 100 <= rd.max_hp * 40 then 3 when rd.hp * 100 <= rd.max_hp * 70 then 2 else 1 end;
  if newp > rd.phase then
    rd.phase := newp;
    perform public.world_raid_say(p_raid, 'phase', case when rd.boss_key = 'neol' then public.world_neol_phase_line(rd.boss_name, newp) when newp = 2 then rd.boss_name || '의 사슬이 풀리며 움직임이 사나워집니다(2단계).'
        else rd.boss_name || '이(가) 봉연의 기운을 끌어모으기 시작합니다(3단계).' end);
  end if;
  ph_mul := case rd.phase when 1 then 1 when 2 then 1.15 else 1.3 end * case when rd.kind = 'final' then 1.1 else 1 end;
  select count(*) into n_act from public.world_raid_members x join public.world_characters ch on ch.owner_id = x.owner_id
   where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' and ch.health > 1;

  if rd.kind = 'world' then
    bnow := extract(epoch from now()); tick := false;
    if not (rfx ? 'beat_at') then rfx := rfx || jsonb_build_object('beat', 0, 'beat_at', bnow);
    elsif bnow >= (rfx ->> 'beat_at')::numeric + 2 then
      rfx := rfx || jsonb_build_object('beat', (rfx ->> 'beat')::int + 1, 'beat_at', bnow); tick := true;
    end if;
    bt := (rfx ->> 'beat')::int;
  else bt := rd.turn; end if;

  if coalesce((rfx ->> 'stagger')::int, 0) > 0 then
    rfx := case when (rfx ->> 'stagger')::int <= 1 then rfx - 'stagger' else jsonb_set(rfx, '{stagger}', to_jsonb((rfx ->> 'stagger')::int - 1)) end;
    if rfx ? 'stagger_by' then perform public.world_raid_credit(p_raid, (rfx ->> 'stagger_by')::uuid, public.world_raid_boss_base(p_raid, rd.kind, c.level) * ph_mul * 0.7 * (least(0.4, 0.8 / greatest(1, n_act)) + 0.8 * greatest(1, n_act) / 7.0), 'guard'); end if;
    perform public.world_raid_say(p_raid, 'boss', rd.boss_name || '이(가) 휘청여 반격하지 못합니다.');
  elsif rfx ? 'charge' then
    rfx := jsonb_set(rfx, '{charge,left}', to_jsonb((rfx -> 'charge' ->> 'left')::int - case when tick then 1 else 0 end));
    if (rfx -> 'charge' ->> 'got')::int >= (rfx -> 'charge' ->> 'need')::int then
      rfx := rfx - 'charge';
      perform public.world_raid_say(p_raid, 'boss', '몰아친 공격에 ' || rd.boss_name || '의 기운 모으기가 끊겼습니다.');
    elsif (case when (rfx -> 'charge' ->> 'until') is not null then extract(epoch from now()) >= (rfx -> 'charge' ->> 'until')::numeric else (rfx -> 'charge' ->> 'left')::int <= 0 end) then
      rfx := rfx - 'charge';
      perform public.world_raid_say(p_raid, 'boss', rd.boss_name || '이(가) 모은 ' || case when rd.boss_key = 'neol' then '' else '봉연의 ' end || '기운을 터뜨립니다!');
      mgn := 0; mgt := 0;
      for m in select x.owner_id, x.level, coalesce((x.fx ->> 'guard')::int, 0) > 0 as gd from public.world_raid_members x where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' loop
        raw := public.world_raid_boss_base(p_raid, rd.kind, m.level) * ph_mul * 2.2 * case when rfx ? 'break' then (1 - (rfx ->> 'break')::numeric / 100.0) else 1 end;
        mgt := mgt + 1; if not m.gd then mgn := mgn + 1; end if;
        perform public.world_raid_hit(p_raid, m.owner_id, raw, 'burst', case when rd.kind = 'world' and not m.gd then public.world_raid_pierce(p_raid) else 0 end);
      end loop;
      if rd.kind = 'world' and mgn > 0 then rd.hp := least(rd.max_hp, rd.hp + public.world_raid_regrow_say(p_raid, mgn >= mgt)); end if;
      if rfx ? 'break_by' then perform public.world_raid_credit(p_raid, (rfx ->> 'break_by')::uuid, public.world_raid_boss_base(p_raid, rd.kind, c.level) * ph_mul * 2.2 * (rfx ->> 'break')::numeric / 100.0 * 0.7 * greatest(1, n_act), 'guard'); end if;
      rfx := rfx - 'break' - 'break_by';
    end if;
  elsif tick and rd.phase = 3 and bt % 11 = 0 and rd.boss_key is distinct from 'neol' then
    rfx := rfx || jsonb_build_object('charge', jsonb_build_object('left', case when rd.kind = 'world' then 4 else 5 + greatest(1, n_act) end, 'until', case when rd.kind = 'world' then round(extract(epoch from now())::numeric + 8, 2) end, 'need', public.world_raid_charge_need(p_raid, rd.kind, rd.max_hp), 'got', 0));
    perform public.world_raid_say(p_raid, 'boss', rd.boss_name || '이(가) 기운을 모읍니다. ' || public.world_raid_charge_need(p_raid, rd.kind, rd.max_hp) || ' 넘게 몰아쳐 끊거나, 방어하세요!');
  elsif tick and bt % 7 = 0 and rd.boss_key is distinct from 'neol' then
    perform public.world_raid_say(p_raid, 'boss', rd.boss_name || '이(가) 크게 휘둘러 모두를 덮칩니다.');
    gx := case when rd.kind = 'world' then public.world_raid_swing_zone(p_raid, bt) end;
    if gx is not null then perform public.world_raid_say(p_raid, 'boss', (public.world_raid_map_rules() -> 'names' ->> (gx - 1)) || '쪽 구역에 서 있던 이들은 정면으로 맞습니다.'); end if;
    for m in select x.owner_id, x.level from public.world_raid_members x where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' loop
      raw := public.world_raid_boss_base(p_raid, rd.kind, m.level) * ph_mul * 0.8 * case when rfx ? 'break' then (1 - (rfx ->> 'break')::numeric / 100.0) else 1 end
        * case when gx is not null and public.world_raid_zone_of(p_raid, m.owner_id) = gx then (public.world_raid_map_rules() -> 'swing' ->> 'mul')::numeric else 1 end;
      perform public.world_raid_hit(p_raid, m.owner_id, raw, 'slam');
      if rd.kind = 'world' and rd.boss_key = 'shadow' then update public.world_raid_members set fx = fx || jsonb_build_object('ink', jsonb_build_object('n', (public.world_shadow_rules() -> 'mk2' -> 'ink' ->> 'beats')::int, 'b', bt)) where raid_id = p_raid and owner_id = m.owner_id and out_until is null; end if;
    end loop;
    if rd.boss_key = 'neol' and rd.phase >= (public.world_neol_rules() -> 'mk2' -> 'dry' ->> 'from_phase')::int then perform public.world_neol_dry_on(p_raid, bt); end if;
    if rfx ? 'break_by' then perform public.world_raid_credit(p_raid, (rfx ->> 'break_by')::uuid, public.world_raid_boss_base(p_raid, rd.kind, c.level) * ph_mul * 0.8 * (rfx ->> 'break')::numeric / 100.0 * 0.7 * greatest(1, n_act), 'guard'); end if;
    rfx := rfx - 'break' - 'break_by';
  elsif tick and rd.phase >= 2 and bt % 5 = 0 then
    select x.owner_id, x.name into pick, nm from public.world_raid_members x where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) order by random() limit 1;
    if pick is not null then
      update public.world_raid_members set fx = fx || '{"bound":1}'::jsonb where raid_id = p_raid and owner_id = pick;
      perform public.world_raid_say(p_raid, 'boss', case when rd.boss_key = 'neol' then '굳은 물살이 ' else '봉연의 사슬이 ' end || nm || '을(를) 휘감습니다(다음 공격 절반).');
    end if;
  elsif random() < least(0.4, 0.8 / greatest(1, n_act)) then
    select x.owner_id, x.level into pick, lv from public.world_raid_members x
     where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds'
     order by public.world_cb_pick_key(public.world_shadow_pres(rd.kind, x.job_key, x.stats, x.fx)) limit 1;
    if pick is not null then
      if rfx ? 'smoke' and random() * 100 < (rfx -> 'smoke' ->> 'miss')::numeric then
        perform public.world_raid_credit(p_raid, nullif(rfx -> 'smoke' ->> 'by', '')::uuid, public.world_raid_boss_base(p_raid, rd.kind, lv) * ph_mul * 0.7, 'guard');
        perform public.world_raid_say(p_raid, 'miss', '연막 속에서 ' || rd.boss_name || '의 공격이 빗나갔습니다.');
      else
        perform public.world_raid_hit(p_raid, pick, public.world_raid_boss_base(p_raid, rd.kind, lv) * ph_mul * case when rd.kind = 'world' then (public.world_raid_boss_rules(p_raid) -> 'mk2' ->> 'counter_mul')::numeric else 1 end, 'single');
      end if;
      if rfx ? 'smoke' then rfx := case when (rfx -> 'smoke' ->> 'n')::int <= 1 then rfx - 'smoke' else jsonb_set(rfx, '{smoke,n}', to_jsonb((rfx -> 'smoke' ->> 'n')::int - 1)) end; end if;
    end if;
  end if;

  if rd.kind = 'world' and rd.boss_key = 'neol' then
    rfx := public.world_neol_beat(p_raid, rfx, tick, bt, bnow, ph_mul, rd.phase);
    rd.hp := least(rd.max_hp, rd.hp + coalesce((rfx ->> '_hp')::int, 0)); rfx := rfx - '_hp';
    if rfx ? '_swing' then
      rfx := rfx - '_swing';
    perform public.world_raid_say(p_raid, 'boss', rd.boss_name || '이(가) 크게 휘둘러 모두를 덮칩니다.');
    for m in select x.owner_id, x.level from public.world_raid_members x where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' loop
      raw := public.world_raid_boss_base(p_raid, rd.kind, m.level) * ph_mul * 0.8 * case when rfx ? 'break' then (1 - (rfx ->> 'break')::numeric / 100.0) else 1 end;
      perform public.world_raid_hit(p_raid, m.owner_id, raw, 'slam');
      if rd.kind = 'world' and rd.boss_key = 'shadow' then update public.world_raid_members set fx = fx || jsonb_build_object('ink', jsonb_build_object('n', (public.world_shadow_rules() -> 'mk2' -> 'ink' ->> 'beats')::int, 'b', bt)) where raid_id = p_raid and owner_id = m.owner_id and out_until is null; end if;
    end loop;
    if rd.boss_key = 'neol' and rd.phase >= (public.world_neol_rules() -> 'mk2' -> 'dry' ->> 'from_phase')::int then perform public.world_neol_dry_on(p_raid, bt); end if;
    if rfx ? 'break_by' then perform public.world_raid_credit(p_raid, (rfx ->> 'break_by')::uuid, public.world_raid_boss_base(p_raid, rd.kind, c.level) * ph_mul * 0.8 * (rfx ->> 'break')::numeric / 100.0 * 0.7 * greatest(1, n_act), 'guard'); end if;
    rfx := rfx - 'break' - 'break_by';
      end if;
  elsif rd.kind = 'world' then
    mk := public.world_shadow_rules() -> 'mk2';
    if rfx ? 'brand' and bnow >= (rfx -> 'brand' ->> 'at')::numeric then
      select x.owner_id, x.level, x.name, coalesce((x.fx ->> 'guard')::int, 0) > 0 into pick, lv, nm, mg from public.world_raid_members x join public.world_characters ch on ch.owner_id = x.owner_id
       where x.raid_id = p_raid and x.out_until is null and x.left_at is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' and ch.health > 1
       order by public.world_shadow_pres(rd.kind, x.job_key, x.stats, x.fx) desc, random() limit 1;
      update public.world_raid_members set fx = fx - 'brand' where raid_id = p_raid and fx ? 'brand';
      if pick is not null then
        gx := case when pick::text = rfx ->> 'brand_last' then least((mk -> 'brand' ->> 'cap')::int, coalesce((rfx ->> 'brand_streak')::int, 0) + 1) else 0 end;
        perform public.world_raid_say(p_raid, 'boss', '검은 낙인이 ' || nm || '에게 내리꽂힙니다' || case when gx > 0 then '(잇달아 받아 더 아픕니다)' else '' end || '!');
        raw := public.world_raid_boss_base(p_raid, rd.kind, lv) * ph_mul * (mk -> 'brand' ->> 'mul')::numeric * (1 + (mk -> 'brand' ->> 'streak')::numeric * gx);
        perform public.world_raid_hit(p_raid, pick, raw, 'buster', case when mg then 0 else public.world_raid_pierce(p_raid) end);
        for m in select x.owner_id from public.world_raid_members x join public.world_characters ch on ch.owner_id = x.owner_id
          where x.raid_id = p_raid and x.owner_id <> pick and x.out_until is null and x.left_at is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' and ch.health > 1
            and public.world_raid_zone_of(p_raid, x.owner_id) = public.world_raid_zone_of(p_raid, pick) loop
          perform public.world_raid_hit(p_raid, m.owner_id, raw * (public.world_raid_map_rules() -> 'brand' ->> 'splash')::numeric, 'slam');
        end loop;
        if not mg then rd.hp := least(rd.max_hp, rd.hp + public.world_raid_regrow_say(p_raid, false)); end if;
        rfx := rfx || jsonb_build_object('brand_last', pick, 'brand_streak', gx);
      end if;
      rfx := rfx - 'brand';
    elsif tick and not (rfx ? 'brand') and bt % (mk -> 'brand' ->> 'every')::int = (mk -> 'brand' ->> 'off')::int then
      select x.owner_id, x.name into pick, nm from public.world_raid_members x join public.world_characters ch on ch.owner_id = x.owner_id
       where x.raid_id = p_raid and x.out_until is null and x.left_at is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' and ch.health > 1
       order by public.world_shadow_pres(rd.kind, x.job_key, x.stats, x.fx) desc, random() limit 1;
      if pick is not null then
        rfx := rfx || jsonb_build_object('brand', jsonb_build_object('at', round(bnow + (mk -> 'brand' ->> 'delay')::numeric, 2), 'tgt', pick));
        update public.world_raid_members set fx = fx || '{"brand": true}'::jsonb where raid_id = p_raid and owner_id = pick;
        perform public.world_raid_say(p_raid, 'boss', '검은 낙인이 ' || nm || '에게 새겨집니다. ' || (mk -> 'brand' ->> 'delay') || '초 뒤 그때 이목이 가장 높은 이에게 내리꽂힙니다. 방어하고, 받을 이는 빈 구역으로 비켜서세요!');
      end if;
    end if;
    if tick then
      for m in select x.owner_id from public.world_raid_members x where x.raid_id = p_raid and x.fx ? 'ink' and x.out_until is null and coalesce((x.fx -> 'ink' ->> 'b')::int, -1) < bt loop
        perform public.world_raid_hit(p_raid, m.owner_id, (mk -> 'ink' ->> 'dmg')::numeric, 'ink');
        update public.world_raid_members set fx = case when coalesce((fx -> 'ink' ->> 'n')::int, 1) <= 1 then fx - 'ink' else jsonb_set(fx, '{ink,n}', to_jsonb((fx -> 'ink' ->> 'n')::int - 1)) end
         where raid_id = p_raid and owner_id = m.owner_id and fx ? 'ink';
      end loop;
      if rfx ? 'grip' then
        select x.owner_id, coalesce((x.fx -> 'grip' ->> 'left')::int, 0) into pick, gx from public.world_raid_members x where x.raid_id = p_raid and x.owner_id = (rfx -> 'grip' ->> 'tgt')::uuid and x.fx ? 'grip' and x.out_until is null;
        if pick is null or gx <= 0 then
          update public.world_raid_members set fx = fx - 'grip' where raid_id = p_raid and fx ? 'grip';
          rfx := rfx - 'grip';
        else
          perform public.world_raid_hit(p_raid, pick, (mk -> 'grip' ->> 'dmg')::numeric, 'grip');
          update public.world_raid_members set fx = case when gx <= 1 or out_until is not null then fx - 'grip' else jsonb_set(fx, '{grip,left}', to_jsonb(gx - 1)) end where raid_id = p_raid and owner_id = pick;
          if gx <= 1 then rfx := rfx - 'grip'; end if;
        end if;
      elsif bt % (mk -> 'grip' ->> 'every')::int = (mk -> 'grip' ->> 'off')::int then
        select z.owner_id, z.name into pick, nm from (select x.owner_id, x.name from public.world_raid_members x join public.world_characters ch on ch.owner_id = x.owner_id
           where x.raid_id = p_raid and x.out_until is null and x.left_at is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' and ch.health > 1
           order by public.world_shadow_pres(rd.kind, x.job_key, x.stats, x.fx) asc, random() limit (mk -> 'grip' ->> 'pick')::int) z order by random() limit 1;
        if pick is not null then
          rfx := rfx || jsonb_build_object('grip', jsonb_build_object('tgt', pick));
          update public.world_raid_members set fx = fx || jsonb_build_object('grip', jsonb_build_object('left', (mk -> 'grip' ->> 'beats')::int)) where raid_id = p_raid and owner_id = pick;
          perform public.world_raid_say(p_raid, 'boss', '그림자 손아귀가 ' || nm || '을(를) 움켜쥡니다(2초마다 체력 −' || (mk -> 'grip' ->> 'dmg') || '·공격 절반). 대신 막기·철벽 수호·꺾이지 않는 몸이나 해독 침으로 떼어 내세요!');
        end if;
      end if;
    end if;
  end if;
  if rd.kind = 'final' and not exists (select 1 from public.world_raid_members x where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id)) then
    rd.hp := least(rd.max_hp, rd.hp + round(rd.max_hp * 0.015));
    perform public.world_raid_say(p_raid, 'boss', '모두 물러난 사이 ' || rd.boss_name || '이(가) 기운을 되찾습니다(체력 +1.5%).');
  end if;
  rd.intent := coalesce(case when rd.boss_key = 'neol' then public.world_neol_intent(p_raid, rfx) end, case when rfx ? 'charge' then '기운을 모으는 중 — ' || case when rd.kind = 'world' then greatest(0, ceil(coalesce((rfx -> 'charge' ->> 'until')::numeric, extract(epoch from now()) + (rfx -> 'charge' ->> 'left')::int * 2) - extract(epoch from now())))::int || '초' else '남은 ' || (rfx -> 'charge' ->> 'left') || '번' end || ' 안에 ' || greatest(0, (rfx -> 'charge' ->> 'need')::int - (rfx -> 'charge' ->> 'got')::int) || ' 더 몰아치면 끊긴다'
        when rfx ? 'brand' then '검은 낙인 — ' || greatest(0, ceil((rfx -> 'brand' ->> 'at')::numeric - extract(epoch from now())))::int || '초 뒤 이목이 가장 높은 이에게 내리꽂힌다' 
        when (bt + 1) % 7 = 0 then '크게 휘두를 낌새가 보인다 — 방어하라'
        when rd.phase >= 2 and (bt + 1) % 5 = 0 then '사슬이 꿈틀거린다'
        else null end);
  update public.world_raids set hp = rd.hp, turn = rd.turn, phase = rd.phase, fx = rfx, intent = rd.intent, updated_at = now() where raid_id = p_raid;
  return public.world_raid_snapshot(p_raid);
end $function$;

CREATE OR REPLACE FUNCTION public.world_neol_beat(p_raid uuid, p_fx jsonb, p_tick boolean, p_bt integer, p_now numeric, p_ph numeric, p_phase integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare gx int; mk jsonb := public.world_neol_rules() -> 'mk2'; bf jsonb := p_fx; m record; pick uuid; nm text; t0 numeric; n numeric; ppl int; tot numeric; d int;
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
        from public.world_neol_active(p_raid) a where a.owner_id = pick or public.world_raid_zone_of(p_raid, a.owner_id) = public.world_raid_zone_of(p_raid, pick);
      tn := least((w ->> 'team')::int, (select count(*)::int from public.world_neol_active(p_raid)));
      perform public.world_raid_say(p_raid, 'boss', '고인 무게가 ' || nm || '에게 떨어집니다' || case when ppl > 1 then '(' || ppl || '명이 나눠 짐)' else '(혼자 받음)' end || '!');
      for m in select a.owner_id, a.level, a.job_key, (a.owner_id <> pick or coalesce((a.ng ->> 't')::numeric, 0) >= t0 - (w ->> 'window')::numeric) as gd
                 from public.world_neol_active(p_raid) a where a.owner_id = pick or public.world_raid_zone_of(p_raid, a.owner_id) = public.world_raid_zone_of(p_raid, pick)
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
      perform public.world_raid_say(p_raid, 'boss', '첫 물이 ' || public.world_neol_pair((bf -> 'nt' ->> 'z')::int, 1) || ' 구역을 덮칩니다! 곧 ' || public.world_neol_pair((bf -> 'nt' ->> 'z')::int, 2) || ' 구역으로 되밀려 옵니다 — 물이 지나간 쪽으로 옮겨 서세요!');
      tall := '{}'; tms := '{}';
      for m in select a.owner_id, a.level, public.world_neol_in_pair(public.world_raid_zone_of(p_raid, a.owner_id), (bf -> 'nt' ->> 'z')::int, 1) as wet from public.world_neol_active(p_raid) a order by a.owner_id loop
        tall := tall || m.owner_id;
        if m.wet then tms := tms || m.owner_id;
          perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (ti ->> 'first')::numeric, 'slam', pc); end if;
      end loop;
      bf := bf || jsonb_build_object('nt', jsonb_build_object('s', 'ebb', 'z', (bf -> 'nt' ->> 'z')::int, 'at', round(p_now + (ti ->> 'gap')::numeric, 2), 't1', round(p_now, 2), 'all', to_jsonb(tall), 'ms', to_jsonb(tms)));
    elsif bf -> 'nt' ->> 's' = 'ebb' and p_now >= (bf -> 'nt' ->> 'at')::numeric then
      cnt := 0;
      tall := array(select jsonb_array_elements_text(coalesce(bf -> 'nt' -> 'all', '[]'::jsonb))::uuid);
      tms := array(select jsonb_array_elements_text(coalesce(bf -> 'nt' -> 'ms', '[]'::jsonb))::uuid);
      for m in select a.owner_id, a.level, public.world_neol_in_pair(public.world_raid_zone_of(p_raid, a.owner_id), (bf -> 'nt' ->> 'z')::int, 2) as on_g, a.acted from public.world_neol_active(p_raid) a order by a.owner_id loop
        tall := tall || m.owner_id;
        if m.on_g then
          tms := tms || m.owner_id;
          perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (ti ->> 'first')::numeric * (ti ->> 'ebb')::numeric, 'ebb', pc);
          cnt := cnt + 1;
        elsif not (m.owner_id = any (tms)) then
          perform public.world_neol_cnt(p_raid, m.owner_id, 'e');
        end if;
      end loop;
      perform public.world_raid_say(p_raid, case when cnt > 0 then 'boss' else 'good' end, '물이 거꾸로 되밀려 옵니다' || case when cnt > 0 then ' — 그 구역에 남아 있던 ' || cnt || '명이 휩쓸렸습니다.' when cardinality(tms) > 0 then ' — 되밀린 물은 모두 비켜섰습니다.' else ' — 모두 비켜섰습니다.' end);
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
            perform public.world_raid_say(p_raid, 'boss', nm || '의 머리 위로 물이 고여 무거워집니다. ' || (w ->> 'delay') || '초 뒤 떨어집니다 — ' || nm || '이(가) 선 구역으로 모여 함께 지세요!');
          end if;
        elsif nk = 'nt' then
          gx := 1 + floor(random() * 4)::int;
          bf := bf || jsonb_build_object('nt', jsonb_build_object('s', 'tell', 'z', gx, 'at', round(p_now + (ti ->> 'tell')::numeric, 2)));
          perform public.world_raid_say(p_raid, 'boss', '물이 빠져 나갑니다. ' || (ti ->> 'tell') || '초 뒤 해일 — 첫 물은 ' || public.world_neol_pair(gx, 1) || ', 되밀려 오는 물은 ' || public.world_neol_pair(gx, 2) || ' 구역을 덮칩니다!');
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

CREATE OR REPLACE FUNCTION public.world_raid_snapshot(p_raid uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare s jsonb; rid uuid; v public.world_raid_votes%rowtype; need int;
begin
  s := public.world_raid_snapshot_core(p_raid);
  rid := nullif(s #>> '{raid,id}', '')::uuid;
  if rid is not null and (s #>> '{raid,status}') = 'signup' then
    s := s || jsonb_build_object('folks', public.world_scene_folks(coalesce((select jsonb_agg(jsonb_build_object('id', m.owner_id, 'n', jsonb_build_object('join', 1)) order by (m.owner_id = auth.uid()) desc, m.joined_at)
      from public.world_raid_members m where m.raid_id = rid and m.left_at is null), '[]'::jsonb)));
  end if;
  if rid is not null and (s #>> '{raid,status}') = 'fight' then s := s || jsonb_build_object('map', public.world_raid_map_view(rid)); end if;
  if rid is null or (s #>> '{raid,status}') not in ('signup', 'fight') then return s; end if;
  select * into v from public.world_raid_votes where raid_id = rid and expires_at > now();
  if not found then return s; end if;
  select count(*) into need from public.world_raid_members where raid_id = rid;
  return s || jsonb_build_object('vote', jsonb_build_object(
    'by', (select name from public.world_raid_members where raid_id = rid and owner_id = v.proposer),
    'by_me', v.proposer = auth.uid(), 'mine', auth.uid() = any (v.yes),
    'yes', cardinality(v.yes), 'need', need, 'until', v.expires_at));
end
$function$;


revoke all on function public.world_raid_map_rules(), public.world_raid_zone_of(uuid, uuid), public.world_raid_swing_zone(uuid, int), public.world_raid_map_view(uuid), public.world_neol_in_pair(int, int, int), public.world_neol_pair(int, int) from public, anon, authenticated;
revoke all on function public.world_raid_move(uuid, int) from public, anon;
grant execute on function public.world_raid_move(uuid, int) to authenticated;
grant execute on function public.world_raid_map_rules(), public.world_raid_zone_of(uuid, uuid), public.world_raid_swing_zone(uuid, int) to fn_owner_field;

update public.world_quest_steps set
  lines = replace(replace(replace(lines::text,
    '그런데 짐에 생강을 깜빡했어요. 잿길 음식은 생강이 없으면 매운맛이 혀에서 겉돌거든요. 숙소 뒤 바위틈에 들생강이 났다던데 다섯 뿌리만 캐다 주실래요?',
    '그런데 짐에 향신 꼬투리를 깜빡했어요. 잿길 음식은 붉은 꼬투리가 없으면 매운맛이 혀에서 겉돌거든요. 숙소 곳곳에 무너진 짐 자루가 많던데, 아직 덜 썩은 꼬투리가 남았을 거예요. 다섯 개만 골라다 주실래요?'),
    '생강 다섯 뿌리를 내밀자 모래내가 하나를 집어 손톱으로 껍질을 긁었다.', '붉은 꼬투리 다섯 개를 내밀자 모래내가 하나를 집어 손톱으로 껍질을 갈랐다.'),
    '와, 잿땅에서 자라서 그런가 향이 더 세네요!', '와, 잿바람을 맞고도 향이 살아 있네요!')::jsonb
  where quest_id = 'hws_caravan_hearth' and step in (1, 2);
update public.world_quest_steps set title = '꼬투리를 골라 넘긴다', goal = '꼬투리를 골라 넘긴다',
  need = '{"at": ["dm_caravan"], "give": {"red_spice_pod": 5}, "tasks": [{"n": 5, "r": ["dm_caravan"], "t": "gather", "items": ["red_spice_pod"]}]}'::jsonb
  where quest_id = 'hws_caravan_hearth' and step = 2;
do $$ begin
  if exists (select 1 from public.world_quest_steps where quest_id = 'hws_caravan_hearth' and (lines::text like '%생강%' or need::text like '%fd_ginger%')) then raise exception 'caravan_hearth ginger left'; end if;
end $$;
select public.world_quest_label_refresh();

do $yh$
declare d text;
begin
  d := pg_get_functiondef('public.world_job_change_rules()'::regprocedure);
  if position('''cd_min'', 15' in d) = 0 then raise exception 'job rules: cd_min 15 not found'; end if;
  execute replace(d, '''cd_min'', 15', '''cd_min'', 1');

  d := pg_get_functiondef('public.world_reset_identity(text,text)'::regprocedure);
  if position('if coalesce((c.inventory ->> ''reset_identity'')::int, 0) < 1 then raise exception ''환골탈태 서첩이 없습니다.''; end if;' in d) = 0 then raise exception 'reset_identity: item check not found'; end if;
  d := replace(d, '  if coalesce((c.inventory ->> ''reset_identity'')::int, 0) < 1 then raise exception ''환골탈태 서첩이 없습니다.''; end if;' || chr(10), '  perform public.world_travel_guard(''직업 바꾸기'');' || chr(10));
  if position('         inventory = case when (inventory ->> ''reset_identity'')::int <= 1 then inventory - ''reset_identity'' else jsonb_set(inventory, ''{reset_identity}'', to_jsonb((inventory ->> ''reset_identity'')::int - 1)) end,' || chr(10) in d) = 0 then raise exception 'reset_identity: item take not found'; end if;
  d := replace(d, '         inventory = case when (inventory ->> ''reset_identity'')::int <= 1 then inventory - ''reset_identity'' else jsonb_set(inventory, ''{reset_identity}'', to_jsonb((inventory ->> ''reset_identity'')::int - 1)) end,' || chr(10), '');
  d := replace(d, '상태에서는 쓸 수 없습니다.', '상태에서는 직업을 바꿀 수 없습니다.');
  d := replace(d, '원정 중에는 쓸 수 없습니다.', '원정 중에는 직업을 바꿀 수 없습니다.');
  d := replace(d, '%분 뒤에 다시 쓸 수 있습니다.', '%분 뒤에 다시 바꿀 수 있습니다.');
  execute d;

  d := pg_get_functiondef('public.world_shop_refresh(text)'::regprocedure);
  if position('''ore_pick'', ''reset_identity'',' in d) = 0 then raise exception 'shop_refresh: staple not found'; end if;
  execute replace(d, '''ore_pick'', ''reset_identity'',', '''ore_pick'', ''reset_stats'',');

  d := pg_get_functiondef('public.world_shop_buy(text,integer)'::regprocedure);
  if position('if p_item_id = ''reset_identity'' then s.unit_price := (public.world_job_change_rules() ->> ''price_base'')::int + (public.world_job_change_rules() ->> ''price_lv'')::int * c.level; end if;' in d) = 0 then raise exception 'shop_buy: price not found'; end if;
  execute replace(d, 'if p_item_id = ''reset_identity'' then s.unit_price := (public.world_job_change_rules() ->> ''price_base'')::int + (public.world_job_change_rules() ->> ''price_lv'')::int * c.level; end if;', 'if p_item_id = ''reset_stats'' then s.unit_price := (public.world_job_change_rules() ->> ''price_base'')::int; end if;');

  d := pg_get_functiondef('public.world_shop_snapshot()'::regprocedure);
  if position('case when ss.item_id = ''reset_identity'' then (public.world_job_change_rules() ->> ''price_base'')::int + (public.world_job_change_rules() ->> ''price_lv'')::int * coalesce((select x.level from public.world_characters x where x.owner_id = public.fn_owner_auth_uid()), 1) else ss.unit_price end' in d) = 0 then raise exception 'shop_snapshot: price not found'; end if;
  execute replace(d, 'case when ss.item_id = ''reset_identity'' then (public.world_job_change_rules() ->> ''price_base'')::int + (public.world_job_change_rules() ->> ''price_lv'')::int * coalesce((select x.level from public.world_characters x where x.owner_id = public.fn_owner_auth_uid()), 1) else ss.unit_price end', 'case when ss.item_id = ''reset_stats'' then (public.world_job_change_rules() ->> ''price_base'')::int else ss.unit_price end');
end
$yh$;

insert into public.world_shop_catalog(shop_id, item_id, base_price)
select shop_id, 'reset_stats', 500 from public.world_shop_catalog where item_id = 'reset_identity'
on conflict do nothing;
delete from public.world_shop_stock where item_id = 'reset_identity';
insert into public.world_shop_stock(shop_id, item_id, stock, unit_price, refreshed_at)
select c.shop_id, 'reset_stats', 1, 500, now() from public.world_shop_catalog c where c.item_id = 'reset_stats'
  and exists (select 1 from public.world_shop_stock s where s.shop_id = c.shop_id)
on conflict (shop_id, item_id) do update set stock = 1, unit_price = 500;
delete from public.world_shop_catalog where item_id = 'reset_identity';
delete from public.world_faction_vault where item_id = 'reset_stats';

do $yh$
declare x record; n int; v_gil int;
begin
  for x in
    select c.owner_id,
           coalesce((c.inventory ->> 'reset_identity')::int, 0) + coalesce((select (s.items ->> 'reset_identity')::int from public.world_storage s where s.owner_id = c.owner_id), 0)
           + coalesce((select sum(o.qty) from public.world_overflow_items o where o.owner_id = c.owner_id and o.item_id = 'reset_identity'), 0) as k
      from public.world_characters c
  loop
    n := x.k;
    continue when n <= 0;
    v_gil := 500 * n;
    update public.world_characters set inventory = inventory - 'reset_identity', gil = gil + v_gil, updated_at = now() where owner_id = x.owner_id;
    update public.world_storage set items = items - 'reset_identity', updated_at = now() where owner_id = x.owner_id;
    delete from public.world_overflow_items where owner_id = x.owner_id and item_id = 'reset_identity';
    insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details)
    values (x.owner_id, 'job_scroll_refund', v_gil, false, jsonb_build_object('n', n));
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (x.owner_id, 'guide', '환골탈태 서첩을 전으로 돌려드렸습니다',
      '직업은 이제 서첩 없이 캐릭터 › 성장 › 신원에서 값 없이 바꿉니다. 가지고 계시던 환골탈태 서첩 ' || n || '장을 ' || v_gil || '전으로 돌려드렸습니다.',
      jsonb_build_object('tip', 'job_scroll_refund', 'gil', v_gil, 'go', 'char/growth'));
  end loop;
end
$yh$;

create or replace function public.world_fight_guard(p_uid uuid, p_what text)
 returns void language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
begin
  if public.world_my_fight(p_uid) is not null
     or exists (select 1 from public.world_active_encounters a where a.owner_id = p_uid and not coalesce(a.defeated, false) and not coalesce(a.fled, false) and a.result is null) then
    raise exception '싸우는 중에는 % 수 없습니다. 싸움을 마치거나 나온 뒤에 하세요.', p_what using hint = 'in_fight';
  end if;
end $function$;
revoke all on function public.world_fight_guard(uuid, text) from public, anon, authenticated;

do $yh$
declare d text; o text; f text;
begin
  foreach f in array array['public.world_reset_identity(text,text)', 'public.world_reset_stats()'] loop
    d := pg_get_functiondef(f::regprocedure);
    if position('  if not found then raise exception ''캐릭터를 먼저 만드세요.''; end if;' || chr(10) in d) = 0 then raise exception 'fight guard anchor not found: %', f; end if;
    d := replace(d, '  if not found then raise exception ''캐릭터를 먼저 만드세요.''; end if;' || chr(10),
      '  if not found then raise exception ''캐릭터를 먼저 만드세요.''; end if;' || chr(10) || '  perform public.world_fight_guard(uid, ' || case when f like '%identity%' then '''직업을 바꿀''' else '''세심단을 쓸''' end || ');' || chr(10));
    execute d;
    select pg_get_userbyid(proowner) into o from pg_proc where oid = f::regprocedure;
    execute format('grant execute on function public.world_fight_guard(uuid, text) to %I', o);
  end loop;
end
$yh$;

create table if not exists public.world_job_stats (
  owner_id uuid not null references auth.users(id) on delete cascade,
  job_key text not null,
  stats jsonb not null,
  saved_at timestamptz not null default now(),
  primary key (owner_id, job_key)
);
alter table public.world_job_stats enable row level security;
revoke all on public.world_job_stats from anon, authenticated;

do $yh$
declare d text; o text; old_loop text; new_loop text;
begin
  d := pg_get_functiondef('public.world_reset_identity(text,text)'::regprocedure);
  old_loop := '  for st in select jsonb_array_elements_text(r -> ''alloc'' -> p_job) loop
    exit when pts <= 0;
    cur := (vals ->> st)::int;
    cap := public.world_stat_cap_of(p_job, st, c.level);
    add := greatest(0, least(pts, cap - cur));
    vals := jsonb_set(vals, array[st], to_jsonb(cur + add));
    pts := pts - add;
  end loop;';
  if position(old_loop in d) = 0 then raise exception 'reset_identity: alloc loop not found'; end if;
  new_loop := '  insert into public.world_job_stats(owner_id, job_key, stats, saved_at)
  values (uid, c.job_key, jsonb_build_object(''strength'', c.strength, ''agility'', c.agility, ''vitality'', c.vitality, ''perception'', c.perception, ''willpower'', c.willpower, ''spirit_affinity'', c.spirit_affinity), now())
  on conflict (owner_id, job_key) do update set stats = excluded.stats, saved_at = excluded.saved_at;
  select s.stats into mem from public.world_job_stats s where s.owner_id = uid and s.job_key = p_job;
  if mem is not null then
    for st in select unnest(array[''strength'', ''agility'', ''vitality'', ''perception'', ''willpower'', ''spirit_affinity'']) loop
      exit when pts <= 0;
      cur := (vals ->> st)::int;
      cap := public.world_stat_cap_of(p_job, st, c.level);
      add := least(pts, greatest(0, least(coalesce((mem ->> st)::int, cur), cap) - cur));
      vals := jsonb_set(vals, array[st], to_jsonb(cur + add));
      pts := pts - add;
    end loop;
  else
' || replace(old_loop, chr(10) || '  ', chr(10) || '    ') || '
  end if;';
  d := replace(d, old_loop, '  ' || new_loop);
  d := replace(d, 'wpn text; got_wpn boolean := false;', 'wpn text; got_wpn boolean := false; mem jsonb;');
  if position('mem jsonb;' in d) = 0 then raise exception 'reset_identity: declare not found'; end if;
  d := replace(d, '''content'', format(''%s(으)로 새 길을 걷습니다. 레벨로 받은 능력치를 새 직업에 맞게 다시 놓았습니다.%s%s%s'', job_label,',
                  '''remembered'', mem is not null, ''content'', format(''%s(으)로 새 길을 걷습니다. %s%s%s%s'', job_label, case when mem is not null then ''그 직업에서 마지막으로 찍어 둔 능력치를 되살렸습니다.'' else ''레벨로 받은 능력치를 새 직업에 맞게 다시 놓았습니다.'' end,');
  if position('''remembered''' in d) = 0 then raise exception 'reset_identity: content not found'; end if;
  d := replace(d, 'case when pts > 0 then '' 주 능력치가 상한에 닿아 남은 '' || pts || ''점은 캐릭터 › 성장에서 직접 나누세요.'' else '''' end',
                  'case when pts > 0 then '' 남은 '' || pts || ''점은 캐릭터 › 성장에서 직접 나누세요.'' else '''' end');
  execute d;
  select pg_get_userbyid(proowner) into o from pg_proc where oid = 'public.world_reset_identity(text,text)'::regprocedure;
  execute format('grant select, insert, update on public.world_job_stats to %I', o);
  execute format('grant execute on function public.world_travel_guard(text) to %I', o);

  d := pg_get_functiondef('public.world_character_purge(uuid)'::regprocedure);
  if position('  delete from public.world_job_changes where owner_id = p_uid;' in d) = 0 then raise exception 'purge anchor not found'; end if;
  execute replace(d, '  delete from public.world_job_changes where owner_id = p_uid;', '  delete from public.world_job_changes where owner_id = p_uid;' || chr(10) || '  delete from public.world_job_stats where owner_id = p_uid;');
  select pg_get_userbyid(proowner) into o from pg_proc where oid = 'public.world_character_purge(uuid)'::regprocedure;
  execute format('grant select, delete on public.world_job_stats to %I', o);
end
$yh$;

update public.world_patch_notes set body = body || E'\n## 12월 14일 업데이트\n- [싸움 화면] 보스 싸움 화면을 게임처럼 새로 짰습니다. 보스 판(이야기판·깊은 판·무용담)·서버 보스·결전이 모두 이 화면을 쓰고, 파티 현장 토벌 화면은 그대로입니다.\n- [싸움 화면] PC는 판을 가운데 크게 두고 왼쪽에 함께 선 이와 피해 기록판, 오른쪽에 통신망(전투 기록은 「전투」 탭), 아래에 단축 막대를 둡니다. 라운드·수법·남은 시간은 판 위 띠에, 보스 체력과 단계는 맨 위 막대 안에 모았습니다.\n- [싸움 화면] 휴대폰은 싸우는 동안 위·아래 막대를 걷고 단축 막대를 오른손 엄지 쪽에 둡니다. 보스 이름 왼쪽 단추로 가로·세로를 바꿉니다.\n- [싸움 화면] 함께 선 이는 이름이 체력 막대에 겹친 한 줄로 보이고, 고른 행동은 오른쪽 위 표시로 보입니다. 위험한 약화는 이름 옆 붉은 기호로 붙고, 누르면 설명이 뜹니다.\n- [싸움 화면] 판의 말과 직업 문양은 판 크기에 맞춰 커지고, 맵 우두머리 자리에 요괴 표식과 이름이 뜹니다. 귀허의 주인 싸움에도 간단한 판을 더했습니다.\n- [싸움 화면] PC 넓은 화면에서 왼쪽 파티·피해 기록판과 오른쪽 칸의 너비, 파티와 기록판의 높이, 위·아래 여백을 끌어서 바꾸고, 파티와 기록판 자리를 맞바꿀 수 있습니다. 이 배치는 기기에만 저장됩니다.\n- [싸움 화면] 함께 선 이 칸 오른쪽 아래 톱니바퀴나 싸움 대기실의 「파티원 정렬」에서 명단 순서를 사람마다 위·아래로 옮깁니다. 나는 늘 맨 위이고, 파티원 고르기 키도 이 차례를 따릅니다. 이 기기에 저장됩니다.\n- [싸움 화면] 전투 기록은 늘 최신 줄이 보이고, 위로 올려 읽는 동안에는 「최신 기록으로」 단추가 뜹니다.\n- [단축 막대] 칸 배치는 직업마다, PC와 휴대폰 따로 정합니다. 물품은 가방에서 골라 넣고, 그 물품을 쓸 수 있는 싸움에서만 눌립니다.\n- [설정] 설정 › 테마에 「싸움 단축키」를 더했습니다. PC 키와 칸, 휴대폰 칸 배치를 화면 그대로 보며 바꾸고, 다른 직업에 저장해 둔 배치를 불러올 수도 있습니다. 함께 선 이를 고르는 키(처음엔 F1~F8, 명단 위에서부터)도 여기서 바꿉니다. 배치와 단축키는 계정에 저장됩니다.\n- [직업 색] 직업 색을 역할별로 나눴습니다. 방패는 파랑, 치유는 초록, 공격은 붉은 계열(근접·원거리·술법끼리 비슷한 빛)입니다.\n- [서버 보스] 사슬 벗은 그림자·엉긴 너울 싸움에 보스를 둘러싼 네 구역을 더했습니다. 맵에서 이웃한 구역을 눌러 옮겨 섭니다.\n- [그림자] 크게 휘두르기는 한 구역을 정면으로 쳐 그 구역에 선 사람이 더 아프게 맞고, 맵에 미리 뜹니다. 검은 낙인은 받는 이와 같은 구역에 선 사람도 조금 맞습니다.\n- [너울] 엇박 해일은 방어가 아니라 자리로 피합니다. 첫 물은 이웃한 두 구역, 되밀린 물은 나머지 두 구역을 덮칩니다. 고임 무게는 표적과 같은 구역에 선 사람이 함께 나눠 집니다.\n- [도움말] 도움말을 패치노트처럼 바꿨습니다. 묶음을 고르면 위에 그 묶음의 글 목록이 여섯 개씩 쪽을 넘기며 뜨고, 고른 글 하나만 아래에 펼쳐집니다. 찾기는 맞는 글을 목록으로 모아 보여 줍니다.\n- [직업] 환골탈태 서첩을 없애고, 직업은 캐릭터 › 성장 › 신원의 「직업 바꾸기」에서 값 없이 바꿉니다. 바꾼 뒤 1분 동안은 다시 바꿀 수 없고, 싸우는 동안에는 바꿀 수 없습니다. 가지고 계시던 서첩은 한 장에 500전으로 돌려드렸습니다. 예전에 해 본 직업으로 돌아가면 그 직업에서 마지막으로 찍어 둔 능력치를 되살리고, 그 뒤 레벨이 올라 생긴 포인트는 남겨 두어 직접 나눕니다.\n- [세심단] 세력 비고에서 빼고, 모든 안전지대 상점에서 500전에 늘 팝니다. 싸우는 동안에는 쓸 수 없습니다.\n- [기여도] 혈기사가 피흡으로 채운 체력을 기여도의 버팀 갈래에 셉니다. 맞고 피흡으로 버티는 혈기사의 방패 몫이 제대로 잡힙니다.\n- [퀘스트] 「다시 지피는 큰 부엌」이 잿길 대상 숙소에서 나오지 않는 재료를 모으라고 하던 것을, 숙소에서 나는 붉은 향신 꼬투리로 고쳤습니다.\n'
  where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261214000000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
