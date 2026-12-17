create or replace function public.world_beast_regions()
 returns setof text language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare rz text := public.world_beast_rules() ->> 'realm'; dr jsonb := public.world_domain_rules();
begin
  return query select r.region_id from public.world_map_regions r
   where r.active and not coalesce(r.is_safe_zone, false)
     and public.world_region_realm(r.region_id) = rz
     and coalesce(dr -> r.territory_id ->> 'pin', 'false') <> 'true';
end
$f$;
