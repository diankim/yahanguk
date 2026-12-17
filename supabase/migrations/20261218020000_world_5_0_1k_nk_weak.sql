create or replace function public.world_weak_safe_rules()
 returns jsonb language sql immutable
as $f$select '["banyo_village", "deungdo_landing", "lamp_rest", "mukchang_ferry", "nk_isle"]'::jsonb$f$;
