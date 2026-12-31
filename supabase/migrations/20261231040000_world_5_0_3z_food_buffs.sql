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

lock table public.world_status_catalog, public.world_item_catalog in share row exclusive mode;

delete from public.world_status_catalog where status_key in ('careful_notes', 'well_tuned', 'warded') and not exists (select 1 from public.world_character_statuses s where s.status_key = world_status_catalog.status_key);

update public.world_status_catalog set active = false where status_key in ('st_meat_power', 'st_root_warm', 'st_grain_full', 'hw_butter_warm', 'hw_coconut_full', 'hw_spice_heat', 'hw_sweet_rest');

update public.world_status_catalog set duration_minutes = 60, effects = '{"training_xp_pct":25}'::jsonb, description = '붓끝처럼 정신이 모여 기술이 잘 늡니다.', active = true where status_key = 'brush_mind';
update public.world_status_catalog set duration_minutes = 60, effects = '{"party_only":1,"erosion_pct":-20,"mental_loss_pct":-12}'::jsonb, description = '같은 지역에 파티원이 있으면 서로를 부르는 소리가 닿아 요기에 덜 물들고 마음이 덜 흔들립니다.', active = true where status_key = 'calling_night';
update public.world_status_catalog set duration_minutes = 60, effects = '{"erosion_pct":-12}'::jsonb, description = '땅속 저자 음식이 속을 데워 요기가 덜 스밉니다.', active = true where status_key = 'fs_bamul';
update public.world_status_catalog set duration_minutes = 60, effects = '{"rare_loot_pct":5}'::jsonb, description = '뒷골목 맛을 알고 나니 귀한 것이 눈에 잘 띕니다.', active = true where status_key = 'fs_black_lotus';
update public.world_status_catalog set duration_minutes = 60, effects = '{"combat_damage_pct":8}'::jsonb, description = '불씨 고추 열기가 온몸에 돌아 기세가 오릅니다.', active = true where status_key = 'fs_bulssi';
update public.world_status_catalog set duration_minutes = 60, effects = '{"craft_quality":7}'::jsonb, description = '장터 골목 음식을 먹고 나니 손끝이 야무집니다.', active = true where status_key = 'fs_dalmaji';
update public.world_status_catalog set duration_minutes = 60, effects = '{"travel_time_pct":-10}'::jsonb, description = '망루 저녁 밥상을 받고 나니 걸음이 가볍습니다.', active = true where status_key = 'fs_gureum';
update public.world_status_catalog set duration_minutes = 60, effects = '{"healing_pct":10}'::jsonb, description = '사원 앞 상을 받고 나니 몸이 잘 아뭅니다.', active = true where status_key = 'fs_haeoreum';
update public.world_status_catalog set duration_minutes = 60, effects = '{"encounter_pct":-12}'::jsonb, description = '숲 사람들의 밥을 먹고 나니 걸음이 조용해 요괴와 덜 마주칩니다.', active = true where status_key = 'fs_jaebit';
update public.world_status_catalog set duration_minutes = 60, effects = '{"clue_bonus_pct":7}'::jsonb, description = '별빛 아래 차린 약선이 눈을 밝혀 단서가 잘 보입니다.', active = true where status_key = 'fs_mandate_court';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_rare_pct":9}'::jsonb, description = '섬 밥상을 받고 나니 귀한 물고기가 잘 걸립니다.', active = true where status_key = 'fs_neoul';
update public.world_status_catalog set duration_minutes = 60, effects = '{"healing_pct":7}'::jsonb, description = '격식 있는 보양 밥상을 받아 몸이 잘 아뭅니다.', active = true where status_key = 'fs_night_office';
update public.world_status_catalog set duration_minutes = 60, effects = '{"erosion_pct":-9}'::jsonb, description = '설원 사람들의 밥심으로 요기를 버팁니다.', active = true where status_key = 'fs_north_league';
update public.world_status_catalog set duration_minutes = 60, effects = '{"incoming_damage_pct":-8}'::jsonb, description = '수유 든 밥으로 눈바람을 버텨 몸이 덜 다칩니다.', active = true where status_key = 'fs_nunmaru';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_bite_pct":9}'::jsonb, description = '물 위 장터 밥상을 받아 입질이 잦아집니다.', active = true where status_key = 'fs_pado';
update public.world_status_catalog set duration_minutes = 60, effects = '{"gather_qty_pct":10}'::jsonb, description = '대상 밥을 든든히 먹어 손이 빠릅니다.', active = true where status_key = 'fs_pulbaram';
update public.world_status_catalog set duration_minutes = 60, effects = '{"combat_damage_pct":6}'::jsonb, description = '화덕 불맛이 속을 덥혀 기세가 오릅니다.', active = true where status_key = 'fs_red_moon_cult';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_bite_pct":7}'::jsonb, description = '물길 사람들의 밥상을 받아 입질이 잦아집니다.', active = true where status_key = 'fs_river_alliance';
update public.world_status_catalog set duration_minutes = 60, effects = '{"craft_quality":5}'::jsonb, description = '잔불 대장간 밥상의 매운 불맛에 손끝이 야무집니다.', active = true where status_key = 'fs_southern_remnant';
update public.world_status_catalog set duration_minutes = 60, effects = '{"travel_time_pct":-16}'::jsonb, description = '물길이 순해진 듯 길이 빨라집니다.', active = true where status_key = 'gentle_tide';
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_atk_2', '끓는 기세', 'positive', '뜨거운 한 그릇이 속에서 끓어 기세가 오릅니다.', 60, '{}', '{"combat_damage_pct":10,"crit_pct":5}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_atk_feast', '해룡 잔치', 'positive', '해룡 잔칫상의 기운이 차올라 공격이 거셉니다.', 60, '{}', '{"combat_damage_pct":12,"crit_pct":10}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_craft_1', '차분한 손', 'positive', '손이 차분해 만드는 것이 고릅니다.', 60, '{}', '{"craft_quality":5,"action_quality_pct":3}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_craft_2', '먹줄 고른 손', 'positive', '먹줄을 고르게 친 듯 손끝이 야무집니다.', 60, '{}', '{"craft_quality":9,"action_quality_pct":5}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_craft_3', '명인의 손', 'positive', '명인의 손처럼 손끝이 살아납니다.', 60, '{}', '{"craft_quality":11,"action_quality_pct":6}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_def_1', '단단한 몸', 'positive', '든든히 먹어 몸이 단단해집니다. 덜 다치고 잘 피합니다.', 60, '{}', '{"incoming_damage_pct":-6,"evasion_pct":3}'::jsonb, 1, true, 'shield')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_def_2', '무쇠 뱃심', 'positive', '뱃심이 무쇠 같아 맞아도 덜 다칩니다.', 60, '{}', '{"incoming_damage_pct":-10,"evasion_pct":5}'::jsonb, 1, true, 'shield')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_def_feast', '흑룡 잔치', 'positive', '흑룡 잔칫상의 기운이 몸을 감싸 덜 다치고 잘 피합니다.', 60, '{}', '{"incoming_damage_pct":-12,"evasion_pct":10}'::jsonb, 1, true, 'shield')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_fish_1', '물맛', 'positive', '물맛을 알아 물고기 기척이 잘 느껴집니다.', 60, '{}', '{"fish_bite_pct":7,"fish_rare_pct":4}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_gather_2', '바지런한 손', 'positive', '든든히 먹어 손이 바지런합니다.', 60, '{}', '{"gather_qty_pct":13,"rare_loot_pct":5}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_gather_feast', '연꽃 잔치', 'positive', '연꽃 잔칫상을 비워 손이 바쁘고 귀한 것이 잘 보입니다.', 60, '{}', '{"gather_qty_pct":16,"rare_loot_pct":13}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_heal_1', '훈훈한 속', 'positive', '속이 훈훈해 몸이 잘 아물고 마음이 덜 흔들립니다.', 60, '{}', '{"healing_pct":7,"mental_loss_pct":-4}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_heal_2', '보양', 'positive', '보양 음식 덕에 몸이 잘 아뭅니다.', 60, '{}', '{"healing_pct":13,"mental_loss_pct":-7}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_heal_feast', '용린 잔치', 'positive', '용린 잔칫상의 기운이 온몸을 채워 상처가 잘 아뭅니다.', 60, '{}', '{"healing_pct":16,"mental_loss_pct":-13}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_hold_2', '요기 막이', 'positive', '속을 단단히 데워 요기가 덜 스밉니다.', 60, '{}', '{"erosion_pct":-16,"mental_loss_pct":-10}'::jsonb, 1, true, 'flame')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_move_1', '가벼운 봇짐', 'positive', '봇짐이 가벼운 듯 걸음이 빨라집니다.', 60, '{}', '{"travel_time_pct":-8}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_move_2', '잰걸음', 'positive', '든든히 먹고 나니 걸음이 잽니다.', 60, '{}', '{"travel_time_pct":-13}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_search_1', '밝은 귀', 'positive', '귀가 밝아져 작은 흔적과 기척을 잘 잡습니다.', 60, '{}', '{"clue_bonus_pct":7,"encounter_pct":-3}'::jsonb, 1, true, 'eye')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_search_2', '트인 눈', 'positive', '눈이 트여 단서가 잘 보이고 요괴를 먼저 피합니다.', 60, '{}', '{"clue_bonus_pct":12,"encounter_pct":-6}'::jsonb, 1, true, 'eye')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_search_3', '꿰뚫는 눈', 'positive', '꿰뚫는 눈으로 단서를 찾고 요괴를 비켜 갑니다.', 60, '{}', '{"clue_bonus_pct":15,"encounter_pct":-8}'::jsonb, 1, true, 'eye')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_train_1', '글 읽는 밤', 'positive', '글 읽는 밤처럼 마음이 가라앉아 기술이 잘 늡니다.', 60, '{}', '{"training_xp_pct":15}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_train_2', '깊은 깨침', 'positive', '깨침이 깊어 기술이 잘 늡니다.', 60, '{}', '{"training_xp_pct":22}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
update public.world_status_catalog set duration_minutes = 60, effects = '{"craft_quality":13,"action_quality_pct":10}'::jsonb, description = '이름 서린 재료로 차린 잔칫상 덕에 손끝이 살아납니다.', active = true where status_key = 'mz_feast';
update public.world_status_catalog set duration_minutes = 60, effects = '{"gather_qty_pct":17,"rare_loot_pct":6}'::jsonb, description = '명초 산채 정식으로 배를 채워 손이 부지런하고 귀한 것이 잘 보입니다.', active = true where status_key = 'mz_full';
update public.world_status_catalog set duration_minutes = 60, effects = '{"incoming_damage_pct":-13,"evasion_pct":6}'::jsonb, description = '명목 연기에 익힌 한 상이 몸을 단단히 데워 덜 다치고 잘 피합니다.', active = true where status_key = 'mz_smoke';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_bite_pct":13,"fish_rare_pct":9}'::jsonb, description = '눈앞의 먹비가 걷힌 듯 물고기가 잘 보입니다.', active = true where status_key = 'rain_clear';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_bite_pct":11,"fish_rare_pct":7}'::jsonb, description = '용왕의 복이 따라 입질이 잦고 귀한 물고기가 잘 걸립니다.', active = true where status_key = 'sea_luck';
update public.world_status_catalog set duration_minutes = 60, effects = '{"combat_damage_pct":10,"crit_pct":8}'::jsonb, description = '잘 차린 큰상을 비워 온몸에 기세가 돕니다.', active = true where status_key = 'st_great_table';
update public.world_status_catalog set duration_minutes = 60, effects = '{"combat_damage_pct":6,"crit_pct":3}'::jsonb, description = '보양식 덕에 몸에 힘이 넘쳐 공격이 날카로워집니다.', active = true where status_key = 'vigor';
update public.world_status_catalog set duration_minutes = 60, effects = '{"erosion_pct":-9,"mental_loss_pct":-6}'::jsonb, description = '뜨끈한 국물에 속이 데워져 요기를 덜 탑니다.', active = true where status_key = 'warm_belly';
update public.world_status_catalog set duration_minutes = 60, effects = '{"gather_qty_pct":8,"rare_loot_pct":3}'::jsonb, description = '배가 든든해 손이 부지런합니다.', active = true where status_key = 'well_fed';
update public.world_status_catalog set duration_minutes = 60 where status_key = 'clear_name';
update public.world_status_catalog set effects = '{"fish_bite_pct":8,"fish_rare_pct":4}'::jsonb where status_key = 'hfeast_sea';

update public.world_item_catalog i set use_fx = jsonb_set(i.use_fx, '{buffs}', jsonb_build_array(v.k)) from (values
  ('alfonsino_salt_grill', 'sea_luck'),
  ('ashwhisker_herbal_soup', 'meal_train_2'),
  ('bark_stew', 'meal_train_2'),
  ('belltower_catfish_steam', 'meal_search_2'),
  ('bream_sashimi', 'sea_luck'),
  ('carp_broth', 'meal_heal_2'),
  ('catfish_braise', 'meal_hold_2'),
  ('char_grill', 'sea_luck'),
  ('cheong_carp_steam', 'meal_craft_2'),
  ('cod_soup', 'meal_def_2'),
  ('comet_dolphinfish_grill', 'meal_gather_2'),
  ('croaker_soup', 'meal_heal_2'),
  ('crucian_reed_porridge', 'well_fed'),
  ('dish_beast_grill', 'vigor'),
  ('dish_boar_smoke', 'vigor'),
  ('dish_boar_suyuk', 'meal_def_2'),
  ('dish_buckwheat_jelly', 'meal_train_1'),
  ('dish_chestnut_rice', 'meal_craft_1'),
  ('dish_chicken_baeksuk', 'meal_heal_2'),
  ('dish_chicken_porridge', 'meal_heal_1'),
  ('dish_chicken_skewer', 'vigor'),
  ('dish_crab_porridge', 'meal_heal_1'),
  ('dish_crab_rice', 'meal_move_2'),
  ('dish_deodeok_grill', 'vigor'),
  ('dish_fern_bibim', 'meal_gather_2'),
  ('dish_ginger_tea', 'meal_search_1'),
  ('dish_great_table', 'st_great_table'),
  ('dish_greens', 'meal_search_1'),
  ('dish_lotus_braise', 'meal_train_1'),
  ('dish_lotus_rice', 'meal_move_1'),
  ('dish_minari_pancake', 'meal_move_1'),
  ('dish_mushroom_hotpot', 'meal_hold_2'),
  ('dish_mushroom_soup', 'warm_belly'),
  ('dish_pheasant_dumpling', 'meal_def_1'),
  ('dish_pheasant_soup', 'meal_heal_2'),
  ('dish_potato_braise', 'meal_def_1'),
  ('dish_potato_grill', 'well_fed'),
  ('dish_root_hotpot', 'meal_heal_1'),
  ('dish_spice_rice', 'meal_atk_2'),
  ('dish_spice_skewer', 'meal_atk_2'),
  ('dish_sweet_candy', 'meal_craft_1'),
  ('dish_sweet_potato', 'meal_heal_1'),
  ('dish_white_rice_cake', 'meal_craft_2'),
  ('dish_yofish_salt', 'warm_belly'),
  ('dish_yofish_stew', 'meal_def_2'),
  ('dragon_feast', 'meal_def_feast'),
  ('dried_croaker', 'meal_move_1'),
  ('eel_tonic', 'vigor'),
  ('flounder_sashimi', 'meal_fish_1'),
  ('goby_braise', 'well_fed'),
  ('goldcarp_feast', 'calling_night'),
  ('grilled_fish', 'meal_fish_1'),
  ('grouper_steam', 'meal_def_2'),
  ('haeryong_feast', 'meal_atk_feast'),
  ('hagfish_grill', 'meal_atk_2'),
  ('hairtail_braise', 'meal_gather_2'),
  ('herb_fish_steam', 'meal_heal_1'),
  ('herb_rice', 'well_fed'),
  ('hw_arch_carp_braise', 'meal_craft_3'),
  ('hw_barley_ball', 'meal_def_1'),
  ('hw_bream_salt', 'sea_luck'),
  ('hw_butter_tea', 'meal_heal_2'),
  ('hw_char_soup', 'meal_hold_2'),
  ('hw_chili_fried_rice', 'meal_atk_2'),
  ('hw_coconut_fish', 'meal_gather_2'),
  ('hw_eel_braise', 'meal_move_2'),
  ('hw_flatbread', 'meal_move_1'),
  ('hw_goby_crisp', 'meal_fish_1'),
  ('hw_gold_offering', 'meal_gather_feast'),
  ('hw_grouper_steam', 'meal_def_2'),
  ('hw_hag_smoke', 'meal_def_2'),
  ('hw_highland_dumpling', 'meal_move_2'),
  ('hw_icecod_salt', 'meal_hold_2'),
  ('hw_lantern_skewer', 'meal_search_2'),
  ('hw_leaf_rice', 'meal_move_1'),
  ('hw_lotus_porridge', 'meal_heal_2'),
  ('hw_perch_curry', 'meal_search_2'),
  ('hw_ray_ember', 'meal_atk_2'),
  ('hw_ray_feast', 'meal_atk_feast'),
  ('hw_rice_cookie', 'warm_belly'),
  ('hw_rice_noodle', 'meal_move_2'),
  ('hw_snakehead_grill', 'meal_gather_2'),
  ('hw_spice_milk_tea', 'meal_craft_2'),
  ('hw_spice_table', 'meal_heal_2'),
  ('hw_sweet_sticky_rice', 'meal_gather_2'),
  ('hw_trout_butter', 'meal_search_3'),
  ('hw_tuna_feast', 'gentle_tide'),
  ('ice_char_broth', 'meal_hold_2'),
  ('inkline_eel_grill', 'meal_craft_2'),
  ('koi_broth', 'meal_heal_feast'),
  ('mackerel_grill', 'well_fed'),
  ('marlin_grill', 'meal_move_2'),
  ('minnow_fritter', 'meal_craft_1'),
  ('mirror_soup', 'meal_hold_2'),
  ('mist_crucian_steam', 'warm_belly'),
  ('moonglass_sashimi', 'meal_search_2'),
  ('moss_porridge', 'warm_belly'),
  ('mz_meal_feast', 'mz_feast'),
  ('mz_meal_herb', 'mz_full'),
  ('mz_meal_wood', 'mz_smoke'),
  ('paperboat_spicy_stew', 'meal_hold_2'),
  ('proj_rice_cake', 'well_fed'),
  ('ray_steam', 'meal_atk_2'),
  ('register_eel_grill', 'brush_mind'),
  ('rockfish_stew', 'meal_def_1'),
  ('salmon_grill', 'meal_move_2'),
  ('salmon_ink_grill', 'rain_clear'),
  ('skate_ferment', 'meal_search_2'),
  ('smelt_clear_soup', 'meal_search_1'),
  ('snakehead_broth', 'meal_atk_2'),
  ('spicy_stew', 'warm_belly'),
  ('spirit_gukbap', 'meal_craft_1'),
  ('sweetfish_grill', 'meal_fish_1'),
  ('trout_sashimi', 'meal_search_1'),
  ('tuna_ink_feast', 'gentle_tide'),
  ('yellowtail_sashimi', 'sea_luck')) v(id, k) where i.item_id = v.id;

update public.world_item_catalog i set description = regexp_replace(i.description, ', (든든함|속이 따뜻함|기운 충천|바다의 복|맑은 정신|고기 힘|뿌리 온기|곡기 든든|큰상 기운|예리한 감각|행운|충분한 휴식|수유차 온기|가리 든든|향신 열기|달콤한 쉼|물때 맞춤|길한 상태 넷)(·(든든함|속이 따뜻함|기운 충천|바다의 복|맑은 정신|고기 힘|뿌리 온기|곡기 든든|큰상 기운|예리한 감각|행운|충분한 휴식|수유차 온기|가리 든든|향신 열기|달콤한 쉼|물때 맞춤|길한 상태 넷))*\.$', ', ' || s.status_name || '.') from public.world_status_catalog s where s.status_key = i.use_fx -> 'buffs' ->> 0 and i.base_item_id is null and (i.item_id = 'proj_rice_cake' or exists (select 1 from public.world_crafting_recipes rc where rc.output_item = i.item_id and rc.craft_field = 'cooking')) and i.description ~ ', (든든함|속이 따뜻함|기운 충천|바다의 복|맑은 정신|고기 힘|뿌리 온기|곡기 든든|큰상 기운|예리한 감각|행운|충분한 휴식|수유차 온기|가리 든든|향신 열기|달콤한 쉼|물때 맞춤|길한 상태 넷)(·(든든함|속이 따뜻함|기운 충천|바다의 복|맑은 정신|고기 힘|뿌리 온기|곡기 든든|큰상 기운|예리한 감각|행운|충분한 휴식|수유차 온기|가리 든든|향신 열기|달콤한 쉼|물때 맞춤|길한 상태 넷))*\.$';

update public.world_item_catalog set description = replace(description, '채우고 기운을 북돋운다.', '채우고 기술이 잘 늘게 한다.') where item_id = 'bark_stew';
update public.world_item_catalog set description = replace(description, '2시간 동안 같은 지역에 파티원이 있으면 주는 피해가 늘고 마음이 덜 흔들린다.', '1시간 동안 같은 지역에 파티원이 있으면 요기에 덜 물들고 마음이 덜 흔들린다.') where item_id = 'goldcarp_feast';
update public.world_item_catalog set description = replace(description, '채우고 든든하다.', '채우고 속이 따뜻해진다.') where item_id = 'paperboat_spicy_stew';
update public.world_item_catalog set description = replace(description, '채우고 속이 따뜻해진다.', '채우고 귀가 밝아진다.') where item_id = 'smelt_clear_soup';
update public.world_item_catalog set description = replace(description, '2시간 동안 입질과 채집량이 는다.', '1시간 동안 입질이 잦고 귀한 물고기가 잘 걸린다.') where item_id = 'salmon_ink_grill';
update public.world_item_catalog set description = replace(description, '2시간 동안', '1시간 동안') where item_id = 'register_eel_grill';
update public.world_item_catalog set description = replace(description, '2시간 동안 길이 빠르고 받는 피해가 준다.', '1시간 동안 길이 빨라진다.') where item_id = 'tuna_ink_feast';
update public.world_item_catalog set description = replace(description, '여덟 시간 든든하다.', '한 시간 든든해 손이 부지런하다.') where item_id = 'mz_meal_herb';
update public.world_item_catalog set description = replace(description, '여덟 시간 몸이 단단하다.', '한 시간 몸이 단단하다.') where item_id = 'mz_meal_wood';
update public.world_item_catalog set description = replace(description, '2시간 동안', '1시간 동안') where item_id = 'name_carving_soup';
update public.world_item_catalog set description = replace(description, '물살에 덜 휩쓸리고 걸음이 빠르다.', '걸음이 빠르다.') where item_id = 'hw_tuna_feast';
update public.world_item_catalog set description = replace(description, '마음이 맑아진다.', '눈이 밝아진다.') where item_id = 'hw_trout_butter';

do $$ begin
  execute format('create or replace function public.world_food_rules() returns jsonb language plpgsql immutable as $b$ begin return %L::jsonb; end $b$',
    (public.world_food_rules() - 'buffs' - 'lines' - 'buff_line') || jsonb_build_object('buffs', '["brush_mind","calling_night","clear_name","fs_bamul","fs_black_lotus","fs_bulssi","fs_dalmaji","fs_gureum","fs_haeoreum","fs_jaebit","fs_mandate_court","fs_neoul","fs_night_office","fs_north_league","fs_nunmaru","fs_pado","fs_pulbaram","fs_red_moon_cult","fs_river_alliance","fs_southern_remnant","gentle_tide","meal_atk_2","meal_atk_feast","meal_craft_1","meal_craft_2","meal_craft_3","meal_def_1","meal_def_2","meal_def_feast","meal_fish_1","meal_gather_2","meal_gather_feast","meal_heal_1","meal_heal_2","meal_heal_feast","meal_hold_2","meal_move_1","meal_move_2","meal_search_1","meal_search_2","meal_search_3","meal_train_1","meal_train_2","mz_feast","mz_full","mz_smoke","rain_clear","sea_luck","st_great_table","vigor","warm_belly","well_fed"]'::jsonb, 'lines', '{"atk":"전투·공격","def":"전투·막기","rest":"회복·버팀","gather":"채집","fish":"낚시","move":"이동","craft":"제작","search":"탐색","train":"수련"}'::jsonb, 'buff_line', '{"well_fed":["gather",1],"meal_heal_1":["rest",1],"meal_fish_1":["fish",1],"meal_search_1":["search",1],"warm_belly":["rest",1],"vigor":["atk",1],"meal_move_1":["move",1],"meal_def_1":["def",1],"meal_craft_1":["craft",1],"meal_train_1":["train",1],"meal_hold_2":["rest",2],"meal_search_2":["search",2],"meal_heal_2":["rest",2],"meal_atk_2":["atk",2],"sea_luck":["fish",2],"meal_gather_2":["gather",2],"meal_def_2":["def",2],"meal_move_2":["move",2],"meal_train_2":["train",2],"meal_craft_2":["craft",2],"st_great_table":["atk",2.5],"meal_heal_feast":["rest",3.5],"meal_atk_feast":["atk",3.5],"meal_def_feast":["def",3.5],"brush_mind":["train",3],"rain_clear":["fish",3],"gentle_tide":["move",3],"calling_night":["rest",3],"meal_search_3":["search",3],"meal_craft_3":["craft",3],"meal_gather_feast":["gather",3.5],"mz_full":["gather",4],"mz_smoke":["def",4],"mz_feast":["craft",4],"fs_red_moon_cult":["atk",1],"fs_north_league":["rest",1],"fs_river_alliance":["fish",1],"fs_southern_remnant":["craft",1],"fs_night_office":["rest",1],"fs_black_lotus":["gather",1],"fs_mandate_court":["search",1],"fs_pado":["fish",2],"fs_neoul":["fish",2],"fs_bulssi":["atk",2],"fs_nunmaru":["def",2],"fs_bamul":["rest",2],"fs_haeoreum":["rest",2],"fs_jaebit":["search",2],"fs_gureum":["move",2],"fs_dalmaji":["craft",2],"fs_pulbaram":["gather",2]}'::jsonb));
end $$;

select pg_temp.yh_fix('world_use_item(text)', array[
  $q$bname text; cbfx jsonb; v_sk text[];
$q$,
  $q$bname text; cbfx jsonb; v_sk text[];
  v_fr jsonb := public.world_food_rules(); v_bl jsonb; v_xk text; v_m int;
$q$,
  $q$  v_meal := (case when 'cooking_c43b' = any (public.world_skill_procs(uid)) then 1.5 else 1 end) * (1 + public.world_title_bonus('food_dur_pct') / 100.0);
$q$,
  $q$  v_meal := (case when 'cooking_c43b' = any (public.world_skill_procs(uid)) then 1.5 else 1 end) * (1 + public.world_title_bonus('food_dur_pct') / 100.0);
  FOREACH buff IN ARRAY buffs LOOP
    v_bl := v_fr -> 'buff_line' -> buff;
    CONTINUE WHEN v_bl IS NULL;
    SELECT x.status_key INTO v_xk FROM public.world_character_statuses x
     WHERE x.owner_id = uid AND x.expires_at > now() AND x.status_key <> buff
       AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_bl ->> 0
       AND (v_fr -> 'buff_line' -> x.status_key ->> 1)::numeric > (v_bl ->> 1)::numeric
     ORDER BY (v_fr -> 'buff_line' -> x.status_key ->> 1)::numeric DESC LIMIT 1;
    IF v_xk IS NOT NULL THEN
      RAISE EXCEPTION '%', format('%s 갈래의 더 센 기운 「%s」이(가) 걸려 있어 「%s」은(는) 받을 수 없습니다. 그 기운이 끝난 뒤에 드세요.',
        v_fr -> 'lines' ->> (v_bl ->> 0), (SELECT status_name FROM public.world_status_catalog WHERE status_key = v_xk),
        (SELECT status_name FROM public.world_status_catalog WHERE status_key = buff)) USING HINT = 'buff_weaker';
    END IF;
  END LOOP;
$q$,
  $q$OR EXISTS (SELECT 1 FROM public.world_character_statuses x WHERE x.owner_id = uid AND x.status_key = b AND x.expires_at > now())) THEN$q$,
  $q$OR EXISTS (SELECT 1 FROM public.world_character_statuses x WHERE x.owner_id = uid AND x.expires_at > now()
                                 AND (x.status_key = b OR (v_fr -> 'buff_line' ? b AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_fr -> 'buff_line' -> b ->> 0)))) THEN$q$,
  $q$    IF EXISTS (SELECT 1 FROM public.world_character_statuses WHERE owner_id = uid AND status_key = buff AND expires_at > now()) THEN
      UPDATE public.world_character_statuses SET expires_at = least(expires_at + make_interval(mins => ceil((SELECT duration_minutes FROM public.world_status_catalog WHERE status_key = buff) * v_dur * (CASE WHEN (buff IN ('well_fed', 'warm_belly', 'vigor', 'sea_luck') OR public.world_food_rules() -> 'buffs' ? buff) THEN v_meal ELSE 1 END))::int), now() + make_interval(mins => ceil((SELECT duration_minutes FROM public.world_status_catalog WHERE status_key = buff) * v_dur * (CASE WHEN (buff IN ('well_fed', 'warm_belly', 'vigor', 'sea_luck') OR public.world_food_rules() -> 'buffs' ? buff) THEN v_meal ELSE 1 END))::int) * 2)
       WHERE owner_id = uid AND status_key = buff AND expires_at > now();
    ELSIF NOT public.world_status_room(uid, buff) THEN
      v_full := v_full || buff;
    ELSE
      INSERT INTO public.world_character_statuses(owner_id, status_key, source_activity, expires_at, metadata)
      VALUES (uid, buff, 'meal', now() + make_interval(mins => ceil((SELECT duration_minutes FROM public.world_status_catalog WHERE status_key = buff) * v_dur * (CASE WHEN (buff IN ('well_fed', 'warm_belly', 'vigor', 'sea_luck') OR public.world_food_rules() -> 'buffs' ? buff) THEN v_meal ELSE 1 END))::int), jsonb_build_object('item', p_item_id));
    END IF;
$q$,
  $q$    v_m := ceil((SELECT duration_minutes FROM public.world_status_catalog WHERE status_key = buff) * v_dur * (CASE WHEN v_fr -> 'buffs' ? buff THEN v_meal ELSE 1 END))::int;
    IF EXISTS (SELECT 1 FROM public.world_character_statuses WHERE owner_id = uid AND status_key = buff AND expires_at > now()) THEN
      UPDATE public.world_character_statuses SET expires_at = least(expires_at + make_interval(mins => v_m), now() + make_interval(mins => v_m) * 2)
       WHERE owner_id = uid AND status_key = buff AND expires_at > now();
    ELSE
      IF v_fr -> 'buff_line' ? buff THEN
        DELETE FROM public.world_character_statuses x WHERE x.owner_id = uid AND x.status_key <> buff
           AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_fr -> 'buff_line' -> buff ->> 0;
      END IF;
      IF NOT public.world_status_room(uid, buff) THEN
        v_full := v_full || buff;
      ELSE
        INSERT INTO public.world_character_statuses(owner_id, status_key, source_activity, expires_at, metadata)
        VALUES (uid, buff, 'meal', now() + make_interval(mins => v_m), jsonb_build_object('item', p_item_id));
      END IF;
    END IF;
$q$]);
select pg_temp.yh_fix('world_combat_stats(uuid,jsonb)', array[
  $q$g_eva := public.world_gear_total(p_owner, 'evasion_pct') + public.world_title_bonus_of(p_owner, 'evasion_pct');$q$,
  $q$g_eva := public.world_gear_total(p_owner, 'evasion_pct') + public.world_title_bonus_of(p_owner, 'evasion_pct') + public.world_status_self(p_owner, 'evasion_pct');$q$,
  $q$g_crit := public.world_gear_total(p_owner, 'crit_pct') + public.world_title_bonus_of(p_owner, 'crit_pct');$q$,
  $q$g_crit := public.world_gear_total(p_owner, 'crit_pct') + public.world_title_bonus_of(p_owner, 'crit_pct') + public.world_status_self(p_owner, 'crit_pct');$q$]);
select pg_temp.yh_fix('world_harbor_feast_rules', array[
  $q$'effects', jsonb_build_object('gather_qty_pct', 8, 'fish_bite_pct', 5))),$q$,
  $q$'effects', jsonb_build_object('fish_bite_pct', 8, 'fish_rare_pct', 4))),$q$]);
update public.world_app_meta set value = '20261231040000' where key = 'db_version';
