lock table public.world_app_meta in access exclusive mode;

create or replace function public.world_static_catalog() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare cat jsonb; rec jsonb; fxn jsonb; st jsonb; g jsonb := public.world_item_mat_groups();
begin
  select coalesce(jsonb_agg(jsonb_build_object('id',item_id,'name',item_name,'category',category,'tier',tier,'rarity',rarity,'acquisition_difficulty',acquisition_difficulty,'drop_rate_modifier',trim_scale(drop_rate_modifier),'description',description,'required_stats',required_stats,'required_job',required_job,'required_faction',required_faction,'minimum_level',minimum_level,'equipment_traits',equipment_traits,'crafting_specialization',crafting_specialization) || jsonb_strip_nulls(jsonb_build_object('fx',use_fx,'mk',case when market_only then 1 end,'tl',(select t.line from public.world_tool_lines t where t.item_id = i.item_id limit 1),'sg',g ->> coalesce(base_item_id, item_id))) order by item_id collate "C"),'[]'::jsonb),
         coalesce(jsonb_object_agg(item_id, greatest(1, coalesce(stack_size, 1))), '{}'::jsonb)
    into cat, st from public.world_item_catalog i;
  select coalesce(jsonb_object_agg(s.status_key, jsonb_build_object('n', s.status_name, 'm', s.duration_minutes, 'e', s.effects)), '{}'::jsonb) into fxn
    from public.world_status_catalog s
   where s.status_key in (select jsonb_array_elements_text(coalesce(i.use_fx->'buffs','[]') || coalesce(i.use_fx->'cures','[]')) from public.world_item_catalog i where i.use_fx is not null);
  select coalesce(jsonb_agg(jsonb_build_object('id',r.recipe_id,'name',r.recipe_name,'output',r.output_item,'qty',r.output_qty,'ingredients',r.ingredients,'tool',r.required_tool,'tool_tier',r.required_tool_tier,'location',r.required_location,'description',r.description,'output_name',o.item_name,'tool_name',t.item_name,'minimum_level',r.minimum_level,'required_job',r.required_job,'difficulty',r.recipe_difficulty,'quality_bonus',r.quality_bonus,'required_skill',r.required_skill,'required_skill_rank',r.required_skill_rank,'field',r.craft_field) order by r.recipe_id collate "C"),'[]'::jsonb)
    into rec from public.world_crafting_recipes r join public.world_item_catalog o on o.item_id=r.output_item left join public.world_item_catalog t on t.item_id=r.required_tool;
  return jsonb_build_object('catalog', cat, 'fx_names', fxn, 'recipes', rec, 'st', st);
end $f$;
revoke all on function public.world_static_catalog() from public, anon, authenticated;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203160000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
