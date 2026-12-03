\i ref_helpers.sql
create or replace function pg_temp.yh_ref_gear(u uuid, j text, p_tier int) returns void language plpgsql as $f$
declare sl text; cand text; s jsonb; v numeric; best_v numeric; best_i text;
begin
  update public.world_characters c set inventory = coalesce((select jsonb_object_agg(x.key, x.value) from jsonb_each(c.inventory) x join public.world_item_catalog i on i.item_id = x.key
     where i.category not in ('weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask', 'tool', 'furniture', 'outfit')), '{}') where owner_id = u;
  delete from public.world_character_equipment where owner_id = u;
  delete from public.world_gear_enhance where owner_id = u;
  foreach sl in array array['weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask'] loop
    best_v := null; best_i := null;
    for cand in select item_id from public.world_item_catalog where tier = p_tier and category = sl and base_item_id is null
        and item_id not like 'raid%' and item_id not like '%\_mz%' and item_id not like 'mz\_%' and not coalesce(equipment_traits ? 'mz_soil_pct', false) order by item_id loop
      continue when not public.yh_bot_equip(u, cand);
      s := public.world_combat_stats(u, null); v := public.yh_bot_score(j, s);
      if best_v is null or v > best_v then best_v := v; best_i := cand; end if;
    end loop;
    delete from public.world_character_equipment where owner_id = u and slot = sl;
    if best_i is not null then perform public.yh_bot_equip(u, best_i); end if;
  end loop;
end $f$;
create temp table out(job text, lv int, tier int, rank int, atk numeric, gear jsonb);
do $d$ declare u uuid; j text; lv int; t int; rk int; base jsonb; pts int; k text; cap int; give int; s jsonb;
begin
  select owner_id into u from public.world_characters order by level desc limit 1;
  delete from public.world_character_titles where owner_id = u;
  delete from public.world_character_statuses where owner_id = u;
  update public.world_characters set profile = coalesce(profile,'{}') - 'title' where owner_id = u;
  foreach lv in array array[30,38,44,47,50,51,55] loop
    t := case when lv >= 53 then 9 when lv >= 47 then 8 when lv >= 42 then 7 when lv >= 32 then 6 else 5 end;
    rk := case t when 9 then 44 when 8 then 38 when 7 then 33 when 6 then 25 else 15 end;
    foreach j in array array['artificer','scout','exorcist','medic','sealmaster','analyst','tamer','bloodknight','spearman','formation'] loop
      base := public.world_job_base(j); pts := 3 * (lv - 1);
      update public.world_characters set job_key = j, level = lv, strength = (base->>'strength')::int, agility = (base->>'agility')::int, vitality = (base->>'vitality')::int,
        perception = (base->>'perception')::int, willpower = (base->>'willpower')::int, spirit_affinity = (base->>'spirit_affinity')::int, stat_points = 0,
        skill_progress = '{}'::jsonb || jsonb_build_object(public.world_job_line(j), jsonb_build_object('xp', public.world_skill_line_xp(rk), 'rank', rk)),
        combat_rank = rk, downed_at = null, health = 100, mental = 100, erosion = 0, spiritual_power = 100, travel_destination = null, travel_arrives_at = null
       where owner_id = u;
      delete from public.world_skill_picks where owner_id = u;
      foreach k in array array(select jsonb_array_elements_text(public.world_job_change_rules() -> 'alloc' -> j)) loop
        cap := public.world_stat_cap_of(j, k, lv);
        execute format('select %I from public.world_characters where owner_id = $1', k) into give using u;
        give := least(pts, greatest(0, cap - give));
        execute format('update public.world_characters set %I = %I + $1 where owner_id = $2', k, k) using give, u;
        pts := pts - give;
      end loop;
      perform set_config('request.jwt.claim.sub', u::text, true);
      perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
      perform pg_temp.yh_ref_gear(u, j, t);
      s := public.world_raid_stats(u);
      insert into out values (j, lv, t, rk, coalesce((s->>'hp_atk')::numeric, (s->>'attack')::numeric),
        (select jsonb_object_agg(slot, item_id) from public.world_character_equipment where owner_id = u));
    end loop;
  end loop;
end $d$;
\copy (select job, lv, tier, rank, atk, gear from out order by lv, job) to 'ref.tsv'
