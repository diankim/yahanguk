create or replace function public.world_region_gated(p_region text, p_territory text) returns boolean
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare d jsonb := public.world_domain_rules() -> coalesce(p_territory, '');
begin
  return d is not null and (d ? 'open_chapter' or d ? 'open_quest' or coalesce(d -> 'regions', '{}'::jsonb) ? p_region);
end $f$;
revoke all on function public.world_region_gated(text, text) from public, anon;
grant execute on function public.world_region_gated(text, text) to authenticated, service_role;

create or replace function public.world_map_static_rows(p_ids text[] default null) returns table(region_id text, territory_id text, gated boolean, o integer, j jsonb)
 language sql stable set search_path to 'pg_catalog', 'public'
as $f$
  select r.region_id, r.territory_id, public.world_region_gated(r.region_id, r.territory_id), r.o,
   jsonb_build_object('region_id',r.region_id,'territory_id',r.territory_id,'territory_name',r.territory_name,'region_name',r.region_name,'region_type',r.region_type,'danger_level',r.danger_level,'min_level',r.min_level,
   'travel_from',r.travel_from,'gather_nodes',r.gather_nodes,'faction_control',r.faction_control,'is_starting_area',r.is_starting_area,'world_x',r.world_x,'world_y',r.world_y,'elevation',r.elevation,'terrain_cost',r.terrain_cost,'rest_spot_type',r.rest_spot_type,'rest_spot_name',r.rest_spot_name,'rest_quality',r.rest_quality,'rest_fee',r.rest_fee,'rest_risk',r.rest_risk,
   'monsters',coalesce((select jsonb_agg(jsonb_build_object('monster_id',m.monster_id,'monster_name',m.monster_name,'min_level',m.min_level,'max_level',m.max_level,'description',m.description,'hp',m.hp,'attack_power',m.attack_power) order by m.min_level) from public.world_region_monsters m where m.region_id=r.region_id),'[]'::jsonb))
    from (select x.*, (row_number() over (order by x.territory_id, x.world_y, x.world_x))::int o from public.world_map_regions x where x.active) r
   where p_ids is null or r.region_id = any(p_ids)
$f$;
revoke all on function public.world_map_static_rows(text[]) from public, anon;
grant execute on function public.world_map_static_rows(text[]) to authenticated, service_role;

create or replace function public.world_static_map() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare g_ids text[] := array(select x.region_id from public.world_map_static_rows() x where x.gated);
begin
  return jsonb_build_object('regions', coalesce((select jsonb_agg(x.j || jsonb_build_object('o', x.o, 'travel_from', array(select t from jsonb_array_elements_text(x.j -> 'travel_from') t where t <> all(g_ids))) order by x.o)
    from public.world_map_static_rows() x where not x.gated), '[]'::jsonb));
end $f$;
revoke all on function public.world_static_map() from public, anon, authenticated;

create or replace function public.world_map_me() returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid:=public.fn_owner_auth_uid(); c public.world_characters%rowtype; current_region text; shut text[]; hide text[]; reach text[]; prof jsonb; care jsonb; extra jsonb; tf jsonb; vg text[];
 fam jsonb := public.world_travel_rules() -> 'fam';
begin
 if uid is null then raise exception '로그인이 필요합니다.'; end if;
 select * into c from public.world_characters where owner_id=uid;
 select region_id into current_region from public.world_map_regions where region_name=c.location or region_id=c.location or (c.location in ('야행국 본부 · 정청','야행국 본부 정청','본부 로비') and region_id='hq_yard') limit 1;
 shut := public.world_domain_shut();
 hide := coalesce((select array_agg(x.region_id) from public.world_map_regions x where x.territory_id = any(shut)), '{}') || public.world_region_shut();
 reach := coalesce((select x.travel_from from public.world_map_regions x where x.region_id=current_region),'{}');
 select coalesce(jsonb_object_agg(r.region_id, jsonb_build_object(
   'description',CASE WHEN (v.n>0 OR r.region_id=current_region) THEN r.description ELSE '미답사 지역. 직접 방문하면 상세 정보가 공개됩니다.' END,
   'biome_name',CASE WHEN (v.n>0 OR r.region_id=current_region) THEN p.biome_name ELSE '미확인 지형' END,
   'visual_identity',CASE WHEN (v.n>0 OR r.region_id=current_region) THEN p.visual_identity ELSE NULL END,
   'survival_hazard',CASE WHEN v.n>=2 THEN p.survival_hazard ELSE NULL END,
   'signature_resources',CASE WHEN v.n>=2 THEN to_jsonb(p.signature_resources) ELSE '[]'::jsonb END,
   'signature_items',CASE WHEN coalesce(i.investigations_completed,0)>0 THEN to_jsonb(p.signature_items) ELSE '[]'::jsonb END,
   'signature_clue',CASE WHEN v.n>=3 THEN p.signature_clue ELSE NULL END,
   'signature_event',CASE WHEN (v.n>0 OR r.region_id=current_region) THEN p.signature_event ELSE '미확인 사건 기록' END,
   'faction_style',CASE WHEN v.n>=2 THEN p.faction_style ELSE '현지 세력 미확인' END,
   'visits',v.n,
   'travel_discount',least((fam ->> 'cap')::numeric / 100, v.n * (fam ->> 'per')::numeric / 100))) filter (where v.n>0 or r.region_id=current_region or coalesce(i.investigations_completed,0)>0), '{}'::jsonb),
   coalesce(jsonb_object_agg(r.region_id, public.world_care_map(r.region_id)) filter (where public.world_care_map(r.region_id) is not null), '{}'::jsonb)
   into prof, care
   from public.world_map_regions r
   left join public.world_region_intel i on i.owner_id=uid and i.region_id=r.region_id
   left join public.world_region_profiles p on p.region_id=r.region_id
   cross join lateral (select coalesce(i.visits,0) n) v
  where r.active and not (coalesce(r.territory_id, '') = any(shut)) and not (r.region_id = any(hide));
 vg := array(select r.region_id from public.world_map_regions r where r.active and public.world_region_gated(r.region_id, r.territory_id) and not (coalesce(r.territory_id, '') = any(shut)) and not (r.region_id = any(hide)));
 extra := '[]'::jsonb; tf := '{}'::jsonb;
 if cardinality(vg) > 0 then
   select coalesce(jsonb_agg(x.j || jsonb_build_object('o', x.o, 'travel_from', array(select t from jsonb_array_elements_text(x.j -> 'travel_from') t where t <> all(hide)))), '[]'::jsonb)
     into extra from public.world_map_static_rows(vg) x;
   select coalesce(jsonb_object_agg(r.region_id, array(select t from unnest(r.travel_from) t where t <> all(hide))), '{}'::jsonb) into tf
     from public.world_map_regions r
    where r.active and r.travel_from && vg and not (r.region_id = any(vg)) and not (coalesce(r.territory_id, '') = any(shut)) and not (r.region_id = any(hide));
 end if;
 return jsonb_build_object('extra',extra,'tf',tf,'location',c.location,'level',c.level,'major_faction_id',c.major_faction_id,'faction_reputation',c.faction_reputation,'current_region_id',current_region,
   'shut',to_jsonb(shut),'hide',to_jsonb(hide),'reach',to_jsonb(reach),'prof',prof,'care',care,
   'ph',jsonb_build_object('description','미답사 지역. 직접 방문하면 상세 정보가 공개됩니다.','biome_name','미확인 지형','visual_identity',null,'survival_hazard',null,'signature_resources','[]'::jsonb,'signature_items','[]'::jsonb,'signature_clue',null,'signature_event','미확인 사건 기록','faction_style','현지 세력 미확인','visits',0,'travel_discount',least((fam ->> 'cap')::numeric / 100, 0)));
end $f$;
revoke all on function public.world_map_me() from public, anon;
grant execute on function public.world_map_me() to authenticated, service_role;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203230000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
