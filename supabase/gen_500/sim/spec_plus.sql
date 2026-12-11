create or replace function pg_temp.yh_spec_real(u uuid, j text) returns void language plpgsql as $$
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
  insert into public.world_character_statuses(owner_id, status_key, source_activity, expires_at)
  values (u, 'st_great_table', 'sim', now() + interval '1 day'), (u, case when tank then 'fs_nunmaru' else 'fs_bulssi' end, 'sim', now() + interval '1 day');
end $$;
