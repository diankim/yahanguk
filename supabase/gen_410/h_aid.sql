create or replace function public.world_sp_name_of(p_uid uuid) returns text
 language sql stable security definer set search_path to 'pg_catalog', 'public'
as $f$ select public.world_sp_name((select i.equipment_traits ->> 'weapon_type' from public.world_character_equipment ce join public.world_item_catalog i on i.item_id = ce.item_id where ce.owner_id = p_uid and ce.slot = 'weapon' limit 1)) $f$;
revoke all on function public.world_sp_name_of(uuid) from public, anon, authenticated;
grant execute on function public.world_sp_name_of(uuid) to fn_owner_social, fn_owner_field;

create or replace function public.world_sp_of(p_uid uuid) returns jsonb
 language sql stable security definer set search_path to 'pg_catalog', 'public'
as $f$ select jsonb_build_object('n', c.spiritual_power, 'name', public.world_sp_name_of(p_uid)) from public.world_characters c where c.owner_id = p_uid $f$;
revoke all on function public.world_sp_of(uuid) from public, anon, authenticated;
grant execute on function public.world_sp_of(uuid) to fn_owner_social;

select pg_temp.yh_fix('world_party_overview', array[
  $o$'mental', c.mental$o$,
  $n$'mental', c.mental, 'sp', public.world_sp_of(c.owner_id)$n$
]);

select pg_temp.yh_fix('world_party_use_item', array[
  $o$hp int := 0; mn int := 0; er int := 0;$o$,
  $n$hp int := 0; mn int := 0; er int := 0; sp int := 0; spn text;$n$,
  $o$'purify_water', 'calm_brew') then
    raise exception '동료에게 쓸 수 있는 것은 약과 부적입니다.'; end if;$o$,
  $n$'purify_water', 'calm_brew', 'spirit_tea', 'clear_spirit_pill', 'spirit_qi_pill', 'moonlight_essence', 'heavenly_dew') then
    raise exception '동료에게 쓸 수 있는 것은 약·부적과 영력 회복약입니다.'; end if;
  sp := coalesce((public.world_item_fx(public.world_item_base(p_item_id)) ->> 'sp')::int, 0);
  sp := ceil(sp * (case when p_item_id like '%\_hq' then 1.15 else 1 end))::int;
  spn := public.world_sp_name_of(p_target);$n$,
  $o$and (er = 0 or coalesce(t.erosion, 0) <= 0) then raise exception$o$,
  $n$and (er = 0 or coalesce(t.erosion, 0) <= 0) and (sp = 0 or coalesce(t.spiritual_power, 0) >= 100) then raise exception$n$,
  $o$er := least(er, coalesce(t.erosion, 0));$o$,
  $n$er := least(er, coalesce(t.erosion, 0)); sp := greatest(0, least(sp, 100 - coalesce(t.spiritual_power, 0)));$n$,
  $o$update public.world_characters set health = health + hp, mental = mental + mn, erosion = ne,$o$,
  $n$update public.world_characters set health = health + hp, mental = mental + mn, spiritual_power = coalesce(spiritual_power, 0) + sp, erosion = ne,$n$,
  $o$|| case when er > 0 then ' 침식 -' || er else '' end$o$,
  $n$|| case when sp > 0 then ' ' || spn || ' +' || sp else '' end || case when er > 0 then ' 침식 -' || er else '' end$n$
]);
