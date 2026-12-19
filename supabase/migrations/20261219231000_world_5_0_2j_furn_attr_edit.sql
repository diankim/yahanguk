create or replace function public.world_furn_design_attr(p_id bigint, p_attr jsonb)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); d public.world_outfit_designs%rowtype; a jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  perform pg_advisory_xact_lock(hashtextextended('outfit:' || uid::text, 0));
  select * into d from public.world_outfit_designs where id = p_id and owner_id = uid and slot = 'furn' and origin is null and deleted_at is null and removed_at is null for update;
  if not found then raise exception '내가 그린 가구 도안만 쓰임을 바꿀 수 있습니다.'; end if;
  a := public.world_furn_attr(d.base, coalesce(p_attr, '{}'::jsonb));
  if coalesce(a ->> 'layer', 'floor') <> coalesce(d.furn ->> 'layer', 'floor')
     and exists (select 1 from public.world_housing h, jsonb_array_elements(h.items) e where e ->> 'k' = 'fd' || d.id) then
    raise exception '이 가구가 별채에 놓여 있는 동안에는 깔개와 바닥 가구를 서로 바꿀 수 없습니다. 곳간에 넣은 뒤 바꿔 주세요.' using hint = 'furn_placed';
  end if;
  update public.world_outfit_designs set furn = a where id = d.id;
  update public.world_item_catalog set equipment_traits = (coalesce(equipment_traits, '{}'::jsonb) - array['kind', 'top', 'pet', 'petKind', 'use']) || jsonb_strip_nulls(jsonb_build_object('kind', a ->> 'layer',
      'top', nullif((a ->> 'top')::numeric, 0), 'pet', a ->> 'pet', 'petKind', a ->> 'pk', 'use', a ->> 'use'))
   where item_id = 'hf_fd' || d.id;
  return public.world_outfit_design_list() || jsonb_build_object('saved', d.id);
end $function$;
revoke all on function public.world_furn_design_attr(bigint, jsonb) from public, anon, authenticated;
grant execute on function public.world_furn_design_attr(bigint, jsonb) to authenticated, service_role;
update public.world_app_meta set value = '20261219231000' where key = 'db_version';
