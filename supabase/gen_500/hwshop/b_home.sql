insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select v.shop_id, v.item_id, p.base_price, p.stock_min, p.stock_max, p.daily_cap
  from (values
    ('pd_city_shop', 'hp_subway_white'), ('pd_city_shop', 'hp_dots_pink'), ('pd_city_shop', 'hp_clean_white'), ('pd_city_shop', 'hg_pebble_floor'), ('pd_city_shop', 'hg_dots_floor'), ('pd_city_shop', 'hg_white_wood'),
    ('pd_city_shop', 'pt_hermit_crab'), ('pd_city_shop', 'pt_baby_crab'), ('pd_city_shop', 'pt_tree_frog'),
    ('nk_isle_shop', 'hp_clean_white'), ('nk_isle_shop', 'hp_little_stars'), ('nk_isle_shop', 'hp_gingham_berry'), ('nk_isle_shop', 'hg_sand_floor'), ('nk_isle_shop', 'hg_pebble_floor'), ('nk_isle_shop', 'hg_wanggol'),
    ('nk_isle_shop', 'pt_hermit_crab'), ('nk_isle_shop', 'pt_baby_crab'), ('nk_isle_shop', 'pt_dragonfly'),
    ('bs_town_shop', 'hp_heukbyeok'), ('bs_town_shop', 'hp_panel_grey'), ('bs_town_shop', 'hp_clean_greige'), ('bs_town_shop', 'hg_smooth_cement'), ('bs_town_shop', 'hg_big_tile'), ('bs_town_shop', 'hg_jangpan'),
    ('bs_town_shop', 'pt_baby_boar'), ('bs_town_shop', 'pt_rhino_beetle'), ('bs_town_shop', 'pt_cracked_jar'),
    ('jb_village_shop', 'hp_leaves_green'), ('jb_village_shop', 'hp_bamboo'), ('jb_village_shop', 'hp_clean_greige'), ('jb_village_shop', 'hg_grass_floor'), ('jb_village_shop', 'hg_oak_herring'), ('jb_village_shop', 'hg_daesal'),
    ('jb_village_shop', 'pt_poison_mushroom'), ('jb_village_shop', 'pt_hare'), ('jb_village_shop', 'pt_baby_tapir'),
    ('nm_village_shop', 'hp_clean_white'), ('nm_village_shop', 'hp_hanji'), ('nm_village_shop', 'hp_panel_grey'), ('nm_village_shop', 'hg_white_wood'), ('nm_village_shop', 'hg_maru'), ('nm_village_shop', 'hg_jangpan'),
    ('nm_village_shop', 'pt_white_puppy'), ('nm_village_shop', 'pt_hare'), ('nm_village_shop', 'pt_ox_calf'),
    ('dm_city_shop', 'hp_little_stars'), ('dm_city_shop', 'hp_dancheong'), ('dm_city_shop', 'hp_hanji'), ('dm_city_shop', 'hg_maru'), ('dm_city_shop', 'hg_pink_check'), ('dm_city_shop', 'hg_daesal'),
    ('dm_city_shop', 'pt_paper_doll'), ('dm_city_shop', 'pt_tuxedo_cat'), ('dm_city_shop', 'pt_pink_pomeranian'),
    ('ho_city_shop', 'hp_dancheong'), ('ho_city_shop', 'hp_dots_pink'), ('ho_city_shop', 'hp_subway_white'), ('ho_city_shop', 'hg_big_tile'), ('ho_city_shop', 'hg_white_wood'), ('ho_city_shop', 'hg_maru'),
    ('ho_city_shop', 'pt_cheese_cat'), ('ho_city_shop', 'pt_ladybug'), ('ho_city_shop', 'pt_nureong_puppy'),
    ('gr_city_shop', 'hp_heukbyeok'), ('gr_city_shop', 'hp_panel_grey'), ('gr_city_shop', 'hp_hanji'), ('gr_city_shop', 'hg_oak_herring'), ('gr_city_shop', 'hg_pebble_floor'), ('gr_city_shop', 'hg_wanggol'),
    ('gr_city_shop', 'pt_ox_calf'), ('gr_city_shop', 'pt_neun_puppy'), ('gr_city_shop', 'pt_dragonfly'),
    ('rb_spring_shop', 'hp_heukbyeok'), ('rb_spring_shop', 'hp_clean_greige'), ('rb_spring_shop', 'hp_little_stars'), ('rb_spring_shop', 'hg_sand_floor'), ('rb_spring_shop', 'hg_wanggol'), ('rb_spring_shop', 'hg_big_tile'),
    ('rb_spring_shop', 'pt_spotted_cat'), ('rb_spring_shop', 'pt_ddonggae'), ('rb_spring_shop', 'pt_baby_boar'),
    ('bu_town_shop', 'hp_heukbyeok'), ('bu_town_shop', 'hp_clean_greige'), ('bu_town_shop', 'hp_subway_white'), ('bu_town_shop', 'hg_smooth_cement'), ('bu_town_shop', 'hg_pebble_floor'), ('bu_town_shop', 'hg_jangpan'),
    ('bu_town_shop', 'pt_cracked_jar'), ('bu_town_shop', 'pt_tree_frog'), ('bu_town_shop', 'pt_rhino_beetle')
  ) v(shop_id, item_id)
  join lateral (select c.base_price, c.stock_min, c.stock_max, c.daily_cap from public.world_shop_catalog c
                 where c.item_id = v.item_id and c.shop_id not like '%\_shop' order by c.base_price limit 1) p on true
 where exists (select 1 from public.world_map_regions r where r.shop_id = v.shop_id)
union all
select r.shop_id, c.item_id, c.base_price, c.stock_min, c.stock_max, c.daily_cap
  from public.world_map_regions r
  join public.world_shop_catalog c on c.shop_id = 'capital_market'
   and c.item_id in ('garden_scarecrow', 'hf_pet_bowl', 'hf_pet_nest', 'hf_pet_talisman_cushion', 'hf_pet_tidepool')
 where r.shop_id is not null and public.world_region_realm(r.region_id) = 'hanul'
on conflict (shop_id, item_id) do nothing;
