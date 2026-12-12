select pg_temp.yh_fix('world_housing_snapshot', array[
  $a$    if role = 'owner' then perform public.world_housing_stair_keep(own); end if;$a$,
  $a$    perform public.world_pet_masil_settle(uid);
    if role = 'owner' then perform public.world_housing_stair_keep(own); end if;$a$,
  $a$'pets', public.world_housing_pets_view(own, uid),$a$,
  $a$'pets', public.world_housing_pets_view(own, uid), 'guests', public.world_pet_masil_guests(own),$a$]);
select pg_temp.yh_fix('world_pet_snapshot', array[
  $a$'skin_book', public.world_pet_skin_book(uid),$a$,
  $a$'skin_book', public.world_pet_skin_book(uid), 'masil', public.world_pet_masil_brief(uid),$a$]);
select pg_temp.yh_fix('world_home_rule_count', array[
  $a$    when 'open' then (select count(*) from public.world_housing where owner_id = p_owner)$a$,
  $a$    when 'masil' then (select coalesce(jsonb_array_length(homes), 0) from public.world_pet_visit_book where owner_id = p_owner)
    when 'open' then (select count(*) from public.world_housing where owner_id = p_owner)$a$]);
select pg_temp.yh_fix('world_notify_group', array[
  $a$'pet_new', 'drawing_gift', 'outfit_gift')$a$,
  $a$'pet_new', 'drawing_gift', 'outfit_gift', 'masil_arrive')$a$]);
select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$  delete from public.world_mount_last where owner_id = p_uid;$a$,
  $a$  delete from public.world_mount_last where owner_id = p_uid;
  delete from public.world_pet_visits where owner_id = p_uid;
  delete from public.world_pet_visit_book where owner_id = p_uid;$a$]);

do $d$
declare kc text := case when to_regclass('public.world_beast_kinder') is not null then ' or exists (select 1 from public.world_beast_kinder k where k.owner_id = uid and k.pet_id = p_pet)' else '' end;
  chk text;
begin
  chk := $a$if nm is null then raise exception '함께하는 동무가 아닙니다.'; end if;$a$;
  perform pg_temp.yh_fix('world_pet_place', array[chk, chk || $a$
  perform public.world_pet_masil_settle(uid);
  if exists (select 1 from public.world_pet_visits v where v.owner_id = uid and v.pet_id = p_pet and v.done_at is null)$a$ || kc || $a$ then
    raise exception '%은(는) 지금 다른 곳에 나가 있습니다(마실·동무 유치원). 돌아온 뒤에 둘 수 있습니다.', nm using hint = 'pet_away'; end if;$a$]);
  perform pg_temp.yh_fix('world_pet_profile_set', array[chk, chk || $a$
  perform public.world_pet_masil_settle(uid);
  if exists (select 1 from public.world_pet_visits v where v.owner_id = uid and v.pet_id = p_pet and v.done_at is null)$a$ || kc || $a$ then
    raise exception '%은(는) 지금 다른 곳에 나가 있습니다(마실·동무 유치원). 돌아온 뒤에 데리고 다닐 수 있습니다.', nm using hint = 'pet_away'; end if;$a$]);
  if to_regprocedure('public.world_beast_act(text,jsonb)') is not null then
    perform pg_temp.yh_fix('world_beast_act(text,jsonb)', array[
      $a$then raise exception '내 동무만 맡길 수 있습니다.'; end if;$a$,
      $a$then raise exception '내 동무만 맡길 수 있습니다.'; end if;
    perform public.world_pet_masil_settle(uid);
    if exists (select 1 from public.world_pet_visits v where v.owner_id = uid and v.pet_id = it and v.done_at is null) then raise exception '마실을 나간 동무는 맡길 수 없습니다.' using hint = 'pet_away'; end if;$a$]);
  end if;
end $d$;
