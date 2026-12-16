insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select r.shop_id, c.item_id, c.base_price, c.stock_min, c.stock_max, c.daily_cap
  from public.world_map_regions r
  join public.world_shop_catalog c on c.shop_id = 'capital_market'
   and c.item_id in ('pet_food', 'pet_medicine', 'treat_fish', 'treat_herb', 'treat_honey', 'treat_meat', 'treat_rice')
 where r.shop_id is not null and public.world_region_realm(r.region_id) = 'hanul'
on conflict (shop_id, item_id) do nothing;
