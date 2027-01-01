lock table public.world_status_catalog, public.world_item_catalog in share row exclusive mode;
do $$ begin execute format('create or replace function public.world_food_rules() returns jsonb language plpgsql immutable as $b$ begin return %L::jsonb; end $b$', jsonb_set(public.world_food_rules(), '{buff_line}', (public.world_food_rules()->'buff_line') - 'clear_mind')); end $$;
update public.world_status_catalog set effects = '{"clue_bonus_pct": 8, "mental_per_action": -1}'::jsonb, description = '마음이 맑아 정신 소모가 줄고 조사에서 단서를 찾기 쉽다.' where status_key = 'clear_mind';
update public.world_item_catalog set description = '먹비 강 검은 잉어를 강황과 약초로 고았다. 침식이 덜하고 마음이 맑아진다.' where item_id = 'hw_carp_broth';
update public.world_app_meta set value = '20270101100000' where key = 'db_version';
