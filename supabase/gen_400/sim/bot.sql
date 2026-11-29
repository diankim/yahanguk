create or replace function public.yh_bot_role(j text) returns text language sql immutable as $f$
  select case when j in ('artificer', 'bloodknight') then 'tank' when j in ('medic', 'formation') then 'heal' else 'dps' end
$f$;

create or replace function public.yh_bot_score(j text, s jsonb) returns numeric language sql immutable as $f$
  select case public.yh_bot_role(j)
    when 'tank' then coalesce((s->>'reduction_pct')::numeric, 0) * 4 + coalesce((s->>'presence')::numeric, 0) * 0.5 + coalesce((s->>'defense')::numeric, 0) * 0.3 + coalesce((s->>'attack')::numeric, 0) * 0.2
    when 'heal' then coalesce((s->>'attack')::numeric, 0) + coalesce((s->>'crit_pct')::numeric, 0) * 2 + coalesce((s->>'reduction_pct')::numeric, 0) * 3 + coalesce((s->>'evasion_pct')::numeric, 0) * 2 - coalesce((s->>'presence')::numeric, 0)
    else coalesce((s->>'attack')::numeric, 0) + coalesce((s->>'crit_pct')::numeric, 0) * 2 + coalesce((s->>'evasion_pct')::numeric, 0) + coalesce((s->>'reduction_pct')::numeric, 0) - coalesce((s->>'presence')::numeric, 0) end
$f$;

create or replace function public.yh_bot_equip(u uuid, it text) returns boolean language plpgsql as $f$
begin
  perform set_config('request.jwt.claim.sub', u::text, true);
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  delete from public.world_active_encounters where owner_id = u;
  update public.world_characters set inventory = jsonb_set(coalesce(inventory, '{}'), array[it], to_jsonb(greatest(1, coalesce((inventory ->> it)::int, 0)))) where owner_id = u;
  perform public.world_equip_item(it);
  return true;
exception when others then return false;
end $f$;

create or replace function public.yh_bot_gear(u uuid, j text, p_tier int, p_enh int) returns jsonb language plpgsql as $f$
declare sl text; cand text; s jsonb; v numeric; best_v numeric; best_i text; out jsonb := '{}'; bad text[] := '{}'; arm jsonb;
begin
  delete from public.world_active_encounters where owner_id = u;
  delete from public.world_idle_activities where owner_id = u and status = 'active';
  delete from public.world_expeditions where owner_id = u and status = 'active';
  update public.world_characters c set travel_destination = null, travel_arrives_at = null, downed_at = null,
    inventory = coalesce((select jsonb_object_agg(x.key, x.value) from jsonb_each(c.inventory) x join public.world_item_catalog i on i.item_id = x.key
                           where i.category not in ('weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask', 'tool', 'furniture', 'outfit')), '{}')
   where owner_id = u;
  delete from public.world_character_equipment where owner_id = u;
  delete from public.world_gear_enhance where owner_id = u;
  foreach sl in array array['weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask'] loop
    best_v := null; best_i := null;
    for cand in select item_id from public.world_item_catalog where tier = p_tier and category = sl and base_item_id is null and item_id not like 'raid2%' order by item_id loop
      continue when not public.yh_bot_equip(u, cand);
      if sl = 'weapon' then insert into public.world_gear_enhance(owner_id, item_id, level) values (u, cand, p_enh) on conflict do nothing; end if;
      s := public.world_combat_stats(u, null);
      v := public.yh_bot_score(j, s);
      if best_v is null or v > best_v then best_v := v; best_i := cand; end if;
      if sl = 'weapon' then delete from public.world_gear_enhance where owner_id = u and item_id = cand; end if;
    end loop;
    delete from public.world_character_equipment where owner_id = u and slot = sl;
    if best_i is null or not public.yh_bot_equip(u, best_i) then bad := bad || (sl || ' 장착 못 함'); continue; end if;
    if sl = 'weapon' then insert into public.world_gear_enhance(owner_id, item_id, level) values (u, best_i, p_enh) on conflict do nothing; end if;
    out := out || jsonb_build_object(sl, best_i);
  end loop;
  select equipment_traits into arm from public.world_item_catalog where item_id = out ->> 'armor';
  if arm is null or not coalesce(arm -> 'jobs' ? j, false) then bad := bad || '방어구 직업 계열이 안 맞음'::text; end if;
  s := public.world_combat_stats(u, null);
  if public.yh_bot_role(j) <> 'tank' and (s->>'presence')::numeric > 160 then bad := bad || ('방패가 아닌데 이목 ' || (s->>'presence'))::text; end if;
  if cardinality(bad) > 0 then raise exception '봇 준비 실패 (%): %', j, array_to_string(bad, ', '); end if;
  return out || jsonb_build_object('presence', s->'presence', 'attack', s->'attack', 'defense', s->'defense', 'reduction', s->'reduction_pct', 'evasion', s->'evasion_pct');
end $f$;

create or replace function public.yh_bot_team_check(p_uids uuid[]) returns jsonb language plpgsql as $f$
declare u uuid; s jsonb; j text; t_min numeric; o_max numeric; rows jsonb := '[]';
begin
  foreach u in array p_uids loop
    select job_key into j from public.world_characters where owner_id = u;
    perform set_config('request.jwt.claim.sub', u::text, true);
    perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
    s := public.world_combat_stats(u, null);
    rows := rows || jsonb_build_object('job', j, 'presence', s->'presence', 'attack', s->'attack', 'reduction', s->'reduction_pct',
      'gear', (select jsonb_object_agg(slot, item_id) from public.world_character_equipment e where e.owner_id = u));
    if public.yh_bot_role(j) = 'tank' then t_min := least(coalesce(t_min, 1e9), (s->>'presence')::numeric);
    else o_max := greatest(coalesce(o_max, 0), (s->>'presence')::numeric); end if;
  end loop;
  if t_min is not null and o_max >= t_min then raise exception '봇 준비 실패: 방패 이목 % 보다 높은 공격·치유 직업 이목 %', t_min, o_max; end if;
  return rows;
end $f$;

create or replace function public.yh_bot_coop_rate() returns jsonb language sql immutable as $f$
  select '{"analyst": 0.26, "bloodknight": 0.18, "formation": 0.19, "medic": 0.06, "scout": 0.08, "sealmaster": 0.28, "spearman": 0.17, "artificer": 0.2, "exorcist": 0.2, "tamer": 0.2}'::jsonb
$f$;

create or replace function public.yh_bot_coops(j text) returns text[] language sql immutable as $f$
  select case j
    when 'analyst' then array['art_mend', 'art_supply', 'art_array']
    when 'bloodknight' then array['bk_drink', 'bk_mantle', 'bk_brace', 'bk_undying']
    when 'formation' then array['fm_reckon', 'fm_gate', 'fm_point', 'fm_nine']
    when 'medic' then array['med_pulse', 'med_aid']
    when 'scout' then array['sc_signal', 'sc_path', 'sc_smoke', 'sc_mark']
    when 'sealmaster' then array['seal_might', 'seal_ward', 'seal_chain', 'seal_bagua']
    when 'spearman' then array['sp_aim', 'sp_charge', 'sp_wall', 'sp_hook']
    when 'artificer' then array['an_share', 'an_break', 'exo_cover', 'exo_guardian']
    when 'exorcist' then array['an_point', 'an_command', 'exo_mantra', 'exo_barrier']
    when 'tamer' then array['tm_pack', 'tm_herd', 'tm_fetch', 'tm_guard']
    else '{}'::text[] end
$f$;
