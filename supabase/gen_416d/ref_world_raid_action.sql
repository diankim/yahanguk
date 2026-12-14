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
    for m in select x.owner_id, x.level from public.world_raid_members x where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' loop
      raw := public.world_raid_boss_base(p_raid, rd.kind, m.level) * ph_mul * 0.8 * case when rfx ? 'break' then (1 - (rfx ->> 'break')::numeric / 100.0) else 1 end;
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
        perform public.world_raid_hit(p_raid, pick, public.world_raid_boss_base(p_raid, rd.kind, lv) * ph_mul * (mk -> 'brand' ->> 'mul')::numeric * (1 + (mk -> 'brand' ->> 'streak')::numeric * gx), 'buster', case when mg then 0 else public.world_raid_pierce(p_raid) end);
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
        perform public.world_raid_say(p_raid, 'boss', '검은 낙인이 ' || nm || '에게 새겨집니다. ' || (mk -> 'brand' ->> 'delay') || '초 뒤 그때 이목이 가장 높은 이에게 내리꽂힙니다. 방어하세요!');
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
end $function$

