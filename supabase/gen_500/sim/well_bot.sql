create table if not exists public.yh_w_chars(idx int primary key, owner_id uuid not null, job text not null);
create table if not exists public.yh_w_runs(id serial primary key, tag text, jobs text[], policy text, seed numeric, start_floor int, reached int, result text,
  turns int, floors int, secs numeric, tokens int, items_used int, deaths jsonb, info jsonb, at timestamptz default clock_timestamp());

create or replace function public.yh_w_as(u uuid) returns void language plpgsql as $f$
begin
  perform set_config('request.jwt.claim.sub', u::text, false);
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, false);
end $f$;

create or replace function public.yh_w_spec(u uuid, j text) returns void language plpgsql as $f$
declare ln text; r int; k text; pk jsonb := '{}'; sa numeric; sb numeric; t record; best text[]; it record; hq text; tank boolean := public.yh_bot_role(j) = 'tank';
begin
  update public.world_characters set skill_progress = coalesce(skill_progress, '{}') || jsonb_build_object(
      'guarding', jsonb_build_object('xp', 30940, 'rank', 50), 'first_aid', jsonb_build_object('xp', 30940, 'rank', 50), 'analysis', jsonb_build_object('xp', 30940, 'rank', 50))
   where owner_id = u;
  for it in select e.slot, e.item_id from public.world_character_equipment e where e.owner_id = u loop
    hq := it.item_id || '_hq';
    if exists (select 1 from public.world_item_catalog where item_id = hq) then
      update public.world_characters set inventory = inventory || jsonb_build_object(hq, 1) where owner_id = u;
      update public.world_character_equipment set item_id = hq where owner_id = u and slot = it.slot;
      insert into public.world_gear_enhance(owner_id, item_id, level) select owner_id, hq, level from public.world_gear_enhance where owner_id = u and item_id = it.item_id on conflict do nothing;
      delete from public.world_gear_enhance where owner_id = u and item_id = it.item_id;
      update public.world_characters set inventory = inventory - it.item_id where owner_id = u;
    end if;
  end loop;
  insert into public.world_skill_picks(owner_id, picks) values (u, '{}') on conflict (owner_id) do update set picks = '{}';
  foreach ln in array array[public.world_job_line(j), 'guarding', 'first_aid', 'analysis'] loop
    foreach r in array array[13, 24, 30, 43] loop
      k := ln || ':' || r;
      continue when not exists (select 1 from public.world_skill_catalog where slot = 'a' and unlock_rank = r and skill_id like ln || '%');
      update public.world_skill_picks set picks = pk || jsonb_build_object(k, 'a') where owner_id = u;
      sa := public.yh_bot_score(j, public.world_combat_stats(u, null));
      update public.world_skill_picks set picks = pk || jsonb_build_object(k, 'b') where owner_id = u;
      sb := public.yh_bot_score(j, public.world_combat_stats(u, null));
      pk := pk || jsonb_build_object(k, case when sb > sa then 'b' else 'a' end);
    end loop;
  end loop;
  update public.world_skill_picks set picks = pk where owner_id = u;
  delete from public.world_character_titles where owner_id = u;
  sa := public.yh_bot_score(j, public.world_combat_stats(u, null));
  create temp table if not exists yh_tsc(tk text, v numeric);
  truncate yh_tsc;
  for t in select title_key from public.world_title_catalog where active and not retired and bonus <> '{}'::jsonb and coalesce(category, '') not in ('운영', '레거시') loop
    delete from public.world_character_titles where owner_id = u;
    insert into public.world_character_titles(owner_id, title_key, is_equipped) values (u, t.title_key, true) on conflict (owner_id, title_key) do update set is_equipped = true;
    insert into yh_tsc values (t.title_key, public.yh_bot_score(j, public.world_combat_stats(u, null)) - sa);
    delete from public.world_character_titles where owner_id = u and title_key = t.title_key;
  end loop;
  best := array(select tk from yh_tsc where v > 0 order by v desc limit 3);
  delete from public.world_character_titles where owner_id = u;
  insert into public.world_character_titles(owner_id, title_key, is_equipped) select u, x, true from unnest(best) x on conflict (owner_id, title_key) do update set is_equipped = true;
  update public.world_character_titles set is_equipped = (title_key = any (best)) where owner_id = u;
end $f$;

create or replace function public.yh_w_prep(i int, j text) returns jsonb language plpgsql as $f$
declare u uuid; base jsonb; pri text[]; pts int; cap int; k text; give int;
begin
  select owner_id into u from public.yh_w_chars where idx = i;
  update public.yh_w_chars set job = j where idx = i;
  perform public.yh_w_as(u);
  base := public.world_job_base(j);
  pri := array(select jsonb_array_elements_text(public.world_job_change_rules() -> 'alloc' -> j));
  update public.world_characters set job_key = j, level = 55, strength = (base ->> 'strength')::int, agility = (base ->> 'agility')::int, vitality = (base ->> 'vitality')::int,
    perception = (base ->> 'perception')::int, willpower = (base ->> 'willpower')::int, spirit_affinity = (base ->> 'spirit_affinity')::int, stat_points = 0,
    skill_progress = coalesce(skill_progress, '{}') || jsonb_build_object(public.world_job_line(j), jsonb_build_object('xp', 30940, 'rank', 50)),
    downed_at = null, health = 100, spiritual_power = 100, mental = 100, erosion = 0, travel_destination = null, travel_arrives_at = null, is_dead = false, location = '밤울림골'
   where owner_id = u;
  pts := 3 * 54;
  foreach k in array pri loop
    cap := public.world_stat_cap_of(j, k, 55);
    execute format('select %I from public.world_characters where owner_id = $1', k) into give using u;
    give := least(pts, greatest(0, cap - give));
    execute format('update public.world_characters set %I = %I + $1 where owner_id = $2', k, k) using give, u;
    pts := pts - give;
  end loop;
  delete from public.world_character_statuses where owner_id = u;
  perform public.yh_bot_gear(u, j, 9, 10);
  perform public.yh_w_spec(u, j);
  insert into public.world_quest_progress(owner_id, quest_id, step, done_at) values (u, 'hwq_15', 99, now() - interval '30 days')
    on conflict (owner_id, quest_id) do update set done_at = coalesce(public.world_quest_progress.done_at, now() - interval '30 days');
  return jsonb_build_object('job', j, 'stats', public.world_combat_stats(u, null) - 'stats');
end $f$;

create or replace function public.yh_w_reset(u uuid, p_state boolean) returns void language plpgsql as $f$
declare j text;
begin
  select job_key into j from public.world_characters where owner_id = u;
  update public.world_characters c set downed_at = null, health = 100, spiritual_power = 100, mental = 100, erosion = 0, travel_destination = null, travel_arrives_at = null,
    is_dead = false, location = '밤울림골',
    inventory = coalesce((select jsonb_object_agg(x.key, x.value) from jsonb_each(c.inventory) x where x.key in (select item_id from public.world_character_equipment e where e.owner_id = u)
                             or x.key like 'ammo%'), '{}')
              || jsonb_build_object('banyo_salve', 50, 'grand_pill', 30, 'rejuv_pill', 30, 'heavenly_dew', 50, 'ammo_arrow', 100, 'ammo_dart', 100)
   where owner_id = u;
  delete from public.world_active_encounters where owner_id = u;
  delete from public.world_expeditions where owner_id = u and status = 'active';
  delete from public.world_idle_activities where owner_id = u and status = 'active';
  delete from public.world_character_statuses where owner_id = u;
  insert into public.world_character_statuses(owner_id, status_key, source_activity, expires_at)
  values (u, 'st_great_table', 'sim', now() + interval '3 days'), (u, case when public.yh_bot_role(j) = 'tank' then 'fs_nunmaru' else 'fs_bulssi' end, 'sim', now() + interval '3 days')
  on conflict do nothing;
  update public.world_pfight_members set out_reason = coalesce(out_reason, 'gone') where owner_id = u;
  update public.world_bijang_members set well = well || '{"out": "sim"}'::jsonb where owner_id = u and well ->> 'out' is null;
  if p_state then delete from public.world_well_state where owner_id = u; end if;
end $f$;

create or replace function public.yh_w_try(u uuid, p_act text, p_arg jsonb) returns text language plpgsql as $f$
begin
  perform public.yh_w_as(u);
  perform public.world_well_act(p_act, p_arg);
  return null;
exception when others then return sqlerrm;
end $f$;

create or replace function public.yh_w_fact(u uuid, fid uuid, p_act text, p_item text) returns text language plpgsql as $f$
begin
  perform public.yh_w_as(u);
  if p_act in ('call', 'back', 'hold', 'counter') then
    perform public.world_well_act('call', jsonb_build_object('run', (select bf.run_id from public.world_bijang_fights bf where bf.fight_id = fid), 'k', p_act));
    return null;
  end if;
  perform public.world_pfight_act(fid, p_act, p_item);
  return null;
exception when others then return sqlerrm;
end $f$;

create or replace function public.yh_w_use(u uuid, p_item text) returns text language plpgsql as $f$
begin
  perform public.yh_w_as(u);
  perform public.world_use_item(p_item);
  return null;
exception when others then return sqlerrm;
end $f$;

create or replace function public.yh_w_known(w jsonb) returns text[] language sql stable as $f$
  select case when 'fog' = any(public.world_well_on(w)) and not coalesce((w ->> 'shown')::boolean, false) and not coalesce((w ->> 'reveal')::boolean, false)
    then array['fog'] else public.world_well_on(w) end
$f$;

create or replace function public.yh_w_follow(p_pol text) returns boolean language sql volatile as $f$
  select case p_pol when 'best' then true when 'half' then random() < 0.5 else false end
$f$;

create or replace function public.yh_w_toolrank(k text) returns int language sql immutable as $f$
  select coalesce(array_position(array['feather', 'might', 'steel', 'clearw', 'lamp', 'fan', 'mirror', 'echo', 'water', 'channel', 'incense', 'thread', 'breath', 'stake', 'bell', 'morph', 'rope', 'spring', 'cake', 'double'], k), 99)
$f$;

create or replace function public.yh_w_heal_item(u uuid, p_fight boolean) returns text language sql stable as $f$
  select case when p_fight then
      case when coalesce((inventory ->> 'grand_pill')::int, 0) > 0 and health < 40 then 'grand_pill'
           when coalesce((inventory ->> 'rejuv_pill')::int, 0) > 0 then 'rejuv_pill'
           when coalesce((inventory ->> 'grand_pill')::int, 0) > 0 then 'grand_pill' end
    else
      case when coalesce((inventory ->> 'banyo_salve')::int, 0) > 0 then 'banyo_salve'
           when coalesce((inventory ->> 'rejuv_pill')::int, 0) > 0 then 'rejuv_pill'
           when coalesce((inventory ->> 'grand_pill')::int, 0) > 0 then 'grand_pill' end end
    from public.world_characters where owner_id = u
$f$;

create or replace function public.yh_w_prep_weak(i int, j text, p_tier int, p_enh int) returns jsonb language plpgsql as $f$
declare u uuid; base jsonb; pri text[]; pts int; cap int; k text; give int;
begin
  select owner_id into u from public.yh_w_chars where idx = i;
  update public.yh_w_chars set job = j where idx = i;
  perform public.yh_w_as(u);
  base := public.world_job_base(j);
  pri := array(select jsonb_array_elements_text(public.world_job_change_rules() -> 'alloc' -> j));
  update public.world_characters set job_key = j, level = 55, strength = (base ->> 'strength')::int, agility = (base ->> 'agility')::int, vitality = (base ->> 'vitality')::int,
    perception = (base ->> 'perception')::int, willpower = (base ->> 'willpower')::int, spirit_affinity = (base ->> 'spirit_affinity')::int, stat_points = 0,
    skill_progress = jsonb_build_object(public.world_job_line(j), jsonb_build_object('xp', 11670, 'rank', 40)),
    downed_at = null, health = 100, spiritual_power = 100, mental = 100, erosion = 0, travel_destination = null, travel_arrives_at = null, is_dead = false, location = '밤울림골'
   where owner_id = u;
  pts := 3 * 54;
  foreach k in array pri loop
    cap := public.world_stat_cap_of(j, k, 55);
    execute format('select %I from public.world_characters where owner_id = $1', k) into give using u;
    give := least(pts, greatest(0, cap - give));
    execute format('update public.world_characters set %I = %I + $1 where owner_id = $2', k, k) using give, u;
    pts := pts - give;
  end loop;
  delete from public.world_character_statuses where owner_id = u;
  delete from public.world_character_titles where owner_id = u;
  delete from public.world_skill_picks where owner_id = u;
  perform public.yh_bot_gear(u, j, p_tier, p_enh);
  return jsonb_build_object('job', j, 'attack', public.world_combat_stats(u, null) -> 'attack', 'red', public.world_combat_stats(u, null) -> 'reduction_pct');
end $f$;
