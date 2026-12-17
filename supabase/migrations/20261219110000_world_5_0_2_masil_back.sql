do $m$
declare src text := pg_get_functiondef('public.world_pet_masil_settle(uuid)'::regprocedure);
  old text := $o$    if (v.was ->> 'profile')::boolean and not exists (select 1 from public.world_pet_profile f where f.owner_id = p_uid) then
      insert into public.world_pet_profile(owner_id, pet_id, set_at) values (p_uid, v.pet_id, now());
    elsif v.was ? 'room' and not exists (select 1 from public.world_pet_profile f where f.owner_id = p_uid and f.pet_id = v.pet_id)
      and (select (public.world_pet_slot_info(p_uid) ->> 'used')::int < (public.world_pet_slot_info(p_uid) ->> 'cap')::int) then
      insert into public.world_housing_pets(keeper_id, pet_id, room, set_at) values (p_uid, v.pet_id, coalesce((v.was ->> 'room')::int, 0), now()) on conflict do nothing;
    end if;
$o$;
begin
  if position(old in src) = 0 then raise exception 'world_pet_masil_settle: 고칠 곳을 못 찾음'; end if;
  execute replace(src, old, '');
end $m$;
update public.world_app_meta set value = '20261219110000' where key = 'db_version';
