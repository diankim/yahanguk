update public.world_crafting_recipes set output_qty = 3 where recipe_id = 'make_ammo_arrow' and output_qty = 70;
update public.world_item_catalog set reference_price = 28 where item_id = 'ammo_arrow' and reference_price = 2;
update public.world_app_meta set value = '20261219230000' where key = 'db_version';
