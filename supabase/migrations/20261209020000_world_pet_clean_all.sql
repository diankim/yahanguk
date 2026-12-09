create or replace function public.world_pet_clean_all()
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $$
declare uid uuid := public.fn_owner_auth_uid(); home uuid; p jsonb; n int := 0;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  home := public.world_housing_home(uid);
  if home is null or not exists (select 1 from public.world_housing h where h.owner_id = home) then raise exception '별채가 없습니다.'; end if;
  for p in select x from jsonb_array_elements(public.world_housing_pets_view(home, uid)) x loop
    if coalesce((p -> 'mess' ->> 'n')::int, 0) > 0 then
      perform public.world_pet_care((p ->> 'keeper')::uuid, 'clean', p ->> 'id');
      n := n + 1;
    end if;
  end loop;
  if n = 0 then raise exception '치울 자리가 없습니다. 동무들 자리가 모두 깨끗합니다.'; end if;
  return jsonb_build_object('ok', true, 'n', n, 'pets', public.world_housing_pets_view(home, uid),
    'content', '동무 ' || n || '마리가 어질러 둔 자리를 모두 치웠습니다.');
end $$;
revoke all on function public.world_pet_clean_all() from public, anon;
grant execute on function public.world_pet_clean_all() to authenticated, service_role;

update public.world_patch_notes set body = body || $n$- [별채] 동무 자리가 둘 이상 어질러져 있으면 「모두 치우기」로 한 번에 치울 수 있습니다(별채 주인·한 지붕 정인).
$n$ where note_id = '4.0.0' and position('[별채] 동무 자리가 둘 이상 어질러져' in body) = 0;
