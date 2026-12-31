create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

alter table public.world_pfight_members add column if not exists target uuid, add column if not exists aheal integer not null default 0;

create or replace function public.world_pf_ally_job(p_job text) returns boolean
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select coalesce(p_job in ('medic', 'formation'), false) $f$;
revoke all on function public.world_pf_ally_job(text) from public, anon, authenticated;
grant execute on function public.world_pf_ally_job(text) to fn_owner_field, service_role;

create or replace function public.world_pf_heal_ally(p_from uuid, p_to uuid, p_kind text, p_v jsonb) returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare nm text; h0 int; h int := 0; cured boolean := false;
begin
  if p_from is null or p_to is null or p_from = p_to then return null; end if;
  if not exists (select 1 from public.world_pfight_members a join public.world_pfight_members b on b.fight_id = a.fight_id join public.world_pfights f on f.fight_id = a.fight_id
      where a.owner_id = p_from and b.owner_id = p_to and f.status = 'fight' and a.out_reason is null and b.out_reason is null) then return null; end if;
  select character_name, health into nm, h0 from public.world_characters
   where owner_id = p_to and health > 0 and downed_at is null and not coalesce(is_dead, false) for update;
  if not found then return null; end if;
  if p_kind = 'medic' then
    h := greatest(0, least(100, h0 + coalesce((p_v ->> 'hp')::int, 0)) - h0);
    if h > 0 then update public.world_characters set health = health + h, updated_at = now() where owner_id = p_to; end if;
    update public.world_character_statuses set expires_at = now() where status_id = (select cs.status_id from public.world_character_statuses cs join public.world_status_catalog sc using (status_key)
      where cs.owner_id = p_to and cs.expires_at > now() and sc.polarity = 'negative' and cs.status_key not in ('yohwa', 'yohwa_seal') order by cs.expires_at limit 1);
    cured := found;
    perform set_config('yh.pf_aheal', h::text, true);
  elsif p_kind = 'formation' then
    update public.world_active_encounters set pfx = (coalesce(pfx, '{}'::jsonb) - 'zin_k' - 'zin_h' - 'zin_r' - 'zin_s' - 'zin_by') || p_v
     where owner_id = p_to and not defeated and not coalesce(fled, false);
    if not found then return null; end if;
  else return null;
  end if;
  return jsonb_build_object('name', nm, 'heal', h, 'cured', cured);
end $f$;
revoke all on function public.world_pf_heal_ally(uuid, uuid, text, jsonb) from public, anon, authenticated;
grant execute on function public.world_pf_heal_ally(uuid, uuid, text, jsonb) to fn_owner_field, service_role;

select pg_temp.yh_fix('world_battle_action(text,text)', array[
  $q$  pt jsonb; pgr jsonb; pr jsonb := public.world_pet_partner_rules(); pet_d int := 0; pet_brk int := 0; pet_x numeric; pet_eff boolean;
BEGIN$q$,
  $q$  pt jsonb; pgr jsonb; pr jsonb := public.world_pet_partner_rules(); pet_d int := 0; pet_brk int := 0; pet_x numeric; pet_eff boolean;
  pf_tgt uuid := CASE WHEN coalesce(current_setting('yh.pf_resolve', true), '') = '1' THEN nullif(current_setting('yh.pf_target', true), '')::uuid END; pfh jsonb;
BEGIN$q$,
  $q$  IF act = 'skill' AND c.job_key = 'bloodknight' THEN$q$,
  $q$  IF act = 'skill' AND c.job_key = 'formation' AND pf_tgt IS NOT NULL AND pf_tgt <> uid THEN
    pfh := public.world_pf_heal_ally(uid, pf_tgt, 'formation', jsonb_build_object('zin', CASE WHEN 'formation_c13a' = ANY (sk) THEN 4 ELSE 3 END,
      'zin_k', CASE WHEN 'formation_c24a' = ANY (sk) THEN 0.65 ELSE 0.75 END, 'zin_r', 'formation_c30a' = ANY (sk),
      'zin_h', round(10 * CASE WHEN 'formation_m50' = ANY (sk) THEN 2 ELSE 1 END * (1 + public.world_status_effect_total('healing_pct') / 100.0)),
      'zin_s', CASE WHEN 'formation_m50' = ANY (sk) THEN round(15 * (1 + public.world_status_effect_total('shield_pct') / 100.0)) ELSE 0 END, 'zin_by', uid));
  END IF;
  IF act = 'skill' AND c.job_key = 'bloodknight' THEN$q$,
  $q$  ELSIF act = 'skill' AND c.job_key = 'formation' THEN
    v_pfx := v_pfx || jsonb_build_object('zin',$q$,
  $q$  ELSIF act = 'skill' AND c.job_key = 'formation' AND pfh ? 'name' THEN
    v_pfx := v_pfx || jsonb_build_object('fm_hit', true);
    lines := lines || jsonb_build_array((public.world_job_skill_rules() -> 'formation' ->> 'name') || ': ' || (pfh ->> 'name') || '이(가) 다칠 자리를 셈해 진을 쳐 주며 산가지를 날렸다. 세 턴 동안 ' || (pfh ->> 'name') || '이(가) 받는 피해가 줄어든다.');
    act := 'attack';
  ELSIF act = 'skill' AND c.job_key = 'formation' THEN
    v_pfx := (v_pfx - 'zin_k' - 'zin_h' - 'zin_r' - 'zin_s' - 'zin_by') || jsonb_build_object('zin',$q$,
  $q$    heal := round(heal * (1 + public.world_status_effect_total('healing_pct') / 100.0)); hp := least(100, hp + heal); v_pfx := v_pfx || jsonb_build_object('u_fa', coalesce((v_pfx ->> 'u_fa')::int, 0) + 1, 'med_used', true);$q$,
  $q$    heal := round(heal * (1 + public.world_status_effect_total('healing_pct') / 100.0)); v_pfx := v_pfx || jsonb_build_object('u_fa', coalesce((v_pfx ->> 'u_fa')::int, 0) + 1, 'med_used', true);
    IF pf_tgt IS NOT NULL AND pf_tgt <> uid THEN pfh := public.world_pf_heal_ally(uid, pf_tgt, 'medic', jsonb_build_object('hp', round(heal * 1.4))); END IF;
    IF pfh ? 'name' THEN
      heal := (pfh ->> 'heal')::int;
      lines := lines || jsonb_build_array((public.world_job_skill_rules() -> 'medic' ->> 'name') || ': ' || (pfh ->> 'name') || ' 체력 ' || heal || ' 회복' || CASE WHEN (pfh ->> 'cured')::boolean THEN ', 흉한 상태 하나를 걷어냈다.' ELSE '.' END);
    ELSE
    hp := least(100, hp + heal);$q$,
  $q$CASE WHEN FOUND THEN ', 흉한 상태 하나를 걷어냈다.' ELSE '.' END);
  ELSIF act = 'skill' AND c.job_key = 'analyst' THEN$q$,
  $q$CASE WHEN FOUND THEN ', 흉한 상태 하나를 걷어냈다.' ELSE '.' END);
    END IF;
  ELSIF act = 'skill' AND c.job_key = 'analyst' THEN$q$,
  $q$IF coalesce((v_pfx ->> 'zin')::int, 0) > 0 THEN mdmg := round(mdmg * CASE WHEN 'formation_c24a' = ANY (sk) THEN 0.65 ELSE 0.75 END); END IF;$q$,
  $q$IF coalesce((v_pfx ->> 'zin')::int, 0) > 0 THEN mdmg := round(mdmg * CASE WHEN v_pfx ? 'zin_k' THEN (v_pfx ->> 'zin_k')::numeric WHEN 'formation_c24a' = ANY (sk) THEN 0.65 ELSE 0.75 END); END IF;$q$,
  $q$    IF 'formation_c30a' = ANY (sk) AND hp < 100 THEN hp := least(100, hp + 3); END IF;$q$,
  $q$    IF (CASE WHEN v_pfx ? 'zin_r' THEN (v_pfx ->> 'zin_r')::boolean ELSE 'formation_c30a' = ANY (sk) END) AND hp < 100 THEN hp := least(100, hp + 3); END IF;$q$,
  $q$      v_pfx := v_pfx - 'zin'; extra := round(10 * CASE WHEN 'formation_m50' = ANY (sk) THEN 2 ELSE 1 END * (1 + public.world_status_effect_total('healing_pct') / 100.0)); hp := least(100, hp + extra);
      IF 'formation_m50' = ANY (sk) THEN$q$,
  $q$      extra := coalesce((v_pfx ->> 'zin_h')::int, round(10 * CASE WHEN 'formation_m50' = ANY (sk) THEN 2 ELSE 1 END * (1 + public.world_status_effect_total('healing_pct') / 100.0)));
      IF v_pfx ? 'zin_by' THEN PERFORM set_config('yh.pf_zin', (v_pfx ->> 'zin_by') || ':' || (least(100, hp + extra) - hp), true); END IF;
      hp := least(100, hp + extra);
      IF coalesce((v_pfx ->> 'zin_s')::int, 0) > 0 THEN v_pfx := v_pfx || jsonb_build_object('pshield_t', 3, 'pshield', greatest(coalesce((v_pfx ->> 'pshield')::int, 0), (v_pfx ->> 'zin_s')::int)); END IF;
      IF NOT (v_pfx ? 'zin_h') AND 'formation_m50' = ANY (sk) THEN$q$,
  $q$      lines := lines || jsonb_build_array('산가지 진이 걷히며 체력 +' || extra);$q$,
  $q$      v_pfx := v_pfx - 'zin' - 'zin_k' - 'zin_h' - 'zin_r' - 'zin_s' - 'zin_by';
      lines := lines || jsonb_build_array('산가지 진이 걷히며 체력 +' || extra);$q$]);

select pg_temp.yh_fix('world_pfight_resolve(uuid)', array[
  $q$      perform set_config('yh.pf_cost', '', true); perform set_config('yh.pf_leech', '', true);$q$,
  $q$      perform set_config('yh.pf_cost', '', true); perform set_config('yh.pf_leech', '', true);
      perform set_config('yh.pf_aheal', '', true); perform set_config('yh.pf_zin', '', true);
      perform set_config('yh.pf_target', case when coalesce(mm.action, 'guard') = 'skill' and mm.target is not null and mm.target <> mm.owner_id
        and exists (select 1 from public.world_pfight_members t where t.fight_id = p_fight and t.owner_id = mm.target and t.out_reason is null) then mm.target::text else '' end, true);$q$,
  $q$        end;
        wx := public.world_well_hook(p_fight, mm.owner_id, 'post'$q$,
  $q$        end;
        perform set_config('yh.pf_target', '', true);
        wx := public.world_well_hook(p_fight, mm.owner_id, 'post'$q$,
  $q$(c.health - coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0))$q$,
  $q$(c.health - coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0) - coalesce(nullif(split_part(coalesce(current_setting('yh.pf_zin', true), ''), ':', 2), '')::int, 0))$q$,
  $q$        heal = pm.heal + greatest(0, c.health - coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0) - coalesce(nullif(current_setting('yh.pf_hb', true), '')::int, c.health)) + coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0)
        from public.world_characters c where c.owner_id = mm.owner_id and pm.fight_id = p_fight and pm.owner_id = mm.owner_id;$q$,
  $q$        heal = pm.heal + greatest(0, c.health - coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0) - coalesce(nullif(split_part(coalesce(current_setting('yh.pf_zin', true), ''), ':', 2), '')::int, 0) - coalesce(nullif(current_setting('yh.pf_hb', true), '')::int, c.health)) + coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0) + coalesce(nullif(current_setting('yh.pf_aheal', true), '')::int, 0),
        aheal = pm.aheal + coalesce(nullif(current_setting('yh.pf_aheal', true), '')::int, 0)
        from public.world_characters c where c.owner_id = mm.owner_id and pm.fight_id = p_fight and pm.owner_id = mm.owner_id;
        if coalesce(nullif(split_part(coalesce(current_setting('yh.pf_zin', true), ''), ':', 2), '')::int, 0) > 0 then
          update public.world_pfight_members set heal = heal + split_part(current_setting('yh.pf_zin', true), ':', 2)::int, aheal = aheal + split_part(current_setting('yh.pf_zin', true), ':', 2)::int
           where fight_id = p_fight and owner_id = nullif(split_part(current_setting('yh.pf_zin', true), ':', 1), '')::uuid and owner_id <> mm.owner_id;
        end if;
        perform set_config('yh.pf_aheal', '', true); perform set_config('yh.pf_zin', '', true);$q$,
  $q$      update public.world_pfight_members set action = null, item = null where fight_id = p_fight and owner_id = mm.owner_id;$q$,
  $q$      update public.world_pfight_members set action = null, item = null, target = null where fight_id = p_fight and owner_id = mm.owner_id;$q$,
  $q$    perform set_config('yh.pf_resolve', '', true); perform set_config('yh.pf_skip', '', true);$q$,
  $q$    perform set_config('yh.pf_resolve', '', true); perform set_config('yh.pf_skip', '', true); perform set_config('yh.pf_target', '', true);$q$]);

create or replace function public.world_pfight_shares(p_fight uuid)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  select public.world_contrib_shares(coalesce(jsonb_agg(jsonb_build_object('id', pm.owner_id,
        'cr', case when pm.dmg > 0 or pm.taken > 0 or pm.aheal > 0 then jsonb_build_object('dmg', pm.dmg, 'taken', pm.taken, 'hit1', pm.taken, 'heal', pm.aheal) else '{}'::jsonb end,
        'atk', (select (o ->> 'atk')::numeric from jsonb_array_elements(coalesce(f.turn_order, '[]'::jsonb)) o where (o ->> 'id')::uuid = pm.owner_id limit 1))), '[]'::jsonb))
    from public.world_pfight_members pm join public.world_pfights f on f.fight_id = pm.fight_id where pm.fight_id = p_fight
$function$;

select pg_temp.yh_fix('world_pfight_snapshot(uuid)', array[
  $q$jsonb_build_object('action', me.action, 'item', me.item, 'out', me.out_reason) end,$q$,
  $q$jsonb_build_object('action', me.action, 'item', me.item, 'out', me.out_reason, 'target', me.target) end,
    'ally', public.world_pf_ally_job((select ch.job_key from public.world_characters ch where ch.owner_id = uid)),$q$]);

drop function public.world_pfight_act(uuid, text, text);
create function public.world_pfight_act(p_fight uuid, p_action text, p_item text default null::text, p_target uuid default null::uuid)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid(); f public.world_pfights%rowtype; a public.world_active_encounters%rowtype; c public.world_characters%rowtype; act text := lower(coalesce(p_action, ''));
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if act not in ('attack', 'skill', 'guard', 'item', 'flee') then raise exception '알 수 없는 행동입니다.'; end if;
  select * into f from public.world_pfights where fight_id = p_fight for update;
  if not found or f.status <> 'fight' then raise exception '지금은 행동을 고를 수 없습니다.'; end if;
  if not exists (select 1 from public.world_pfight_members where fight_id = p_fight and owner_id = uid and out_reason is null) then raise exception '이 싸움의 참가자가 아닙니다.'; end if;
  if f.turn_id is distinct from uid then raise exception '아직 차례가 아닙니다. 앞 사람이 행동하면 차례가 옵니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  select * into a from public.world_active_encounters where owner_id = uid;
  if act = 'item' and coalesce((c.inventory ->> coalesce(p_item, ''))::int, 0) < 1 then raise exception '가방에 그 물품이 없습니다.'; end if;
  if act = 'skill' and coalesce((a.pfx ->> 'skill_ready')::int, 0) > coalesce(a.turn_count, 0) + 1 then
    raise exception '%', format('기술은 %s차례 뒤에 다시 쓸 수 있습니다.', (a.pfx ->> 'skill_ready')::int - a.turn_count - 1); end if;
  if act = 'skill' and c.job_key = 'medic' and (a.pfx ->> 'med_used') is not null then raise exception '%은(는) 한 전투에 한 번만 쓸 수 있습니다.', public.world_job_skill_rules() -> 'medic' ->> 'name'; end if;
  if act = 'skill' and p_target is not null and p_target <> uid and public.world_pf_ally_job(c.job_key)
     and not exists (select 1 from public.world_pfight_members t join public.world_characters tc on tc.owner_id = t.owner_id
       where t.fight_id = p_fight and t.owner_id = p_target and t.out_reason is null and tc.health > 0 and tc.downed_at is null) then
    raise exception '그 동료에게는 지금 기술을 쓸 수 없습니다.' using hint = 'pf_target'; end if;
  update public.world_pfight_members set action = act, item = case when act = 'item' then p_item end,
    target = case when act = 'skill' and p_target is distinct from uid and public.world_pf_ally_job(c.job_key) then p_target end
   where fight_id = p_fight and owner_id = uid;
  perform public.world_pfight_resolve(p_fight);
  return public.world_pfight_snapshot(p_fight);
end $function$;
grant create on schema public to fn_owner_field;
alter function public.world_pfight_act(uuid, text, text, uuid) owner to fn_owner_field;
revoke create on schema public from fn_owner_field;
revoke all on function public.world_pfight_act(uuid, text, text, uuid) from public, anon;
grant execute on function public.world_pfight_act(uuid, text, text, uuid) to fn_owner_field, authenticated, service_role;

create or replace function public.world_leech_of(p_uid uuid, p_dmg numeric)
 returns integer
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
begin
  if coalesce(p_dmg, 0) <= 0 then return 0; end if;
  return greatest(1, round(least(case when 'bloodcraft_m50' = any (public.world_skill_procs(p_uid)) then 8 else 4 end,
               greatest(1, round(p_dmg * (5 + least(6, public.world_eff_as(p_uid, 'leech_pct'))) / 100.0)))
           * (1 + public.world_eff_as(p_uid, 'healing_pct') / 100.0)))::int;
end $function$;

select pg_temp.yh_fix('world_raid_action(uuid,text,text,uuid,text)', array[
  $q$    k := sk.effect ->> 'type'; v := sk.effect;
$q$,
  $q$    k := sk.effect ->> 'type'; v := sk.effect;
    if k in ('heal', 'cleanse_heal', 'heal_all') and v ? 'amt' then v := v || jsonb_build_object('amt', round((v ->> 'amt')::numeric * (1 + coalesce((st ->> 'heal')::numeric, 0) / 100.0))); end if;
    if v ? 'heal' then v := v || jsonb_build_object('heal', round((v ->> 'heal')::numeric * (1 + coalesce((st ->> 'heal')::numeric, 0) / 100.0))); end if;
$q$]);

select pg_temp.yh_fix('world_gw_resolve(uuid)', array[
  $q$    end if;
    case e ->> 'type'
      when 'ward' then$q$,
  $q$    end if;
    if e ->> 'type' in ('heal', 'heal_all', 'cleanse_heal') and e ? 'amt' then e := e || jsonb_build_object('amt', round((e ->> 'amt')::numeric * (1 + coalesce((m.stats ->> 'heal')::numeric, 0) / 100.0))); end if;
    if e ? 'heal' then e := e || jsonb_build_object('heal', round((e ->> 'heal')::numeric * (1 + coalesce((m.stats ->> 'heal')::numeric, 0) / 100.0))); end if;
    case e ->> 'type'
      when 'ward' then$q$]);

select pg_temp.yh_fix('world_expedition_settle(uuid,integer)', array[
  $q$      hp := least(100, hp + (skf ->> 'heal')::int);$q$,
  $q$      hp := least(100, hp + greatest(1, round((skf ->> 'heal')::int * (1 + g_heal / 100.0)))::int);$q$,
  $q$      hp := least(100, hp + coalesce((cfx ->> 'heal')::int, 0));$q$,
  $q$      hp := least(100, hp + round(coalesce((cfx ->> 'heal')::int, 0) * (1 + g_heal / 100.0))::int);$q$]);

select pg_temp.yh_fix('world_shadow_rules()', array[
  $q$"hp_mul": 450, $q$,
  $q$"hp_mul": 450, "small_n": [[5, 1.25], [6, 1.2], [7, 1.15], [8, 1.1], [9, 1.05]], $q$]);

create or replace function public.world_raid_size_mul(p_rules jsonb, p_n integer) returns numeric
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select coalesce((select (x ->> 1)::numeric from jsonb_array_elements(coalesce(p_rules -> 'small_n', '[]'::jsonb)) x
  where coalesce(p_n, 0) <= (x ->> 0)::int order by (x ->> 0)::int limit 1), 1) $f$;
revoke all on function public.world_raid_size_mul(jsonb, integer) from public, anon, authenticated;
grant execute on function public.world_raid_size_mul(jsonb, integer) to fn_owner_field, service_role;

select pg_temp.yh_fix('world_raid_begin_fight(uuid)', array[
  $q$hpv := case when rd.kind = 'world' then greatest((public.world_raid_boss_rules(p_raid) ->> 'hp_min')::numeric, round(s * (public.world_raid_boss_rules(p_raid) ->> 'hp_mul')::numeric))$q$,
  $q$hpv := case when rd.kind = 'world' then round(greatest((public.world_raid_boss_rules(p_raid) ->> 'hp_min')::numeric, round(s * (public.world_raid_boss_rules(p_raid) ->> 'hp_mul')::numeric)) * public.world_raid_size_mul(public.world_raid_boss_rules(p_raid), n))$q$,
  $q$  update public.world_raids set status = 'fight', hp = hpv, max_hp = hpv,$q$,
  $q$  update public.world_raids set status = 'fight', hp = hpv, max_hp = hpv,
    fx = case when kind = 'world' then coalesce(fx, '{}'::jsonb) || jsonb_build_object('szm', public.world_raid_size_mul(public.world_raid_boss_rules(p_raid), n)) else fx end,$q$]);

select pg_temp.yh_fix('world_raid_join(uuid)', array[
  $q$here text; hp_add int;$q$,
  $q$here text; hp_add int; szm numeric;$q$,
  $q$    if not exists (select 1 from public.world_raid_members where raid_id = p_raid and owner_id <> uid) then hp_add := greatest(0, hp_add - rd.max_hp); end if;
    update public.world_raids set hp = hp + hp_add, max_hp = max_hp + hp_add, updated_at = now() where raid_id = p_raid;$q$,
  $q$    if not exists (select 1 from public.world_raid_members where raid_id = p_raid and owner_id <> uid) then hp_add := greatest(0, hp_add - round(rd.max_hp / coalesce(nullif(rd.fx ->> 'szm', '')::numeric, 1))::int); end if;
    if rd.kind = 'world' and coalesce(rd.fx, '{}'::jsonb) ? 'szm' then
      szm := public.world_raid_size_mul(public.world_raid_boss_rules(p_raid), (select count(*)::int from public.world_raid_members where raid_id = p_raid and left_at is null));
      hp_add := round(hp_add * szm);
      update public.world_raids set max_hp = round(max_hp * szm / (fx ->> 'szm')::numeric) + hp_add,
        hp = case when hp > 0 then greatest(1, round(hp * szm / (fx ->> 'szm')::numeric)) else hp end + hp_add,
        fx = fx || jsonb_build_object('szm', szm), updated_at = now() where raid_id = p_raid
      returning max_hp - rd.max_hp into hp_add;
    else
      update public.world_raids set hp = hp + hp_add, max_hp = max_hp + hp_add, updated_at = now() where raid_id = p_raid;
    end if;$q$,
  $q$' 체력 +' || hp_add$q$,
  $q$' 체력 ' || case when hp_add < 0 then '' else '+' end || hp_add$q$]);

update public.world_app_meta set value = '20261231050000' where key = 'db_version';
