create or replace function public.world_ride_with()
 returns jsonb
 language plpgsql
 stable
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); r record; m text; sk text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select q.leader_id, q.departed_at into r from public.world_travel_party_requests q join public.world_characters c on c.owner_id = uid
   where q.passenger_id = uid and q.status = 'departed' and c.travel_arrives_at > now() and q.departed_at > now() - interval '1 day'
   order by q.departed_at desc limit 1;
  if r.leader_id is null then return null; end if;
  select c.mount_id into m from public.world_characters c where c.owner_id = r.leader_id;
  if m is null then return null; end if;
  select l.mount_id into sk from public.world_mount_looks l where l.owner_id = r.leader_id and l.realm = public.world_mount_realm(m)
    and exists (select 1 from public.world_owned_mounts o where o.owner_id = r.leader_id and o.mount_id = l.mount_id);
  return jsonb_build_object('leader', r.leader_id, 'mount', m, 'skin', coalesce(sk, m),
    'with', coalesce((select jsonb_agg(q.passenger_id order by q.passenger_id) from public.world_travel_party_requests q
      where q.leader_id = r.leader_id and q.status = 'departed' and q.departed_at = r.departed_at and q.passenger_id <> uid), '[]'::jsonb));
end $function$;
revoke all on function public.world_ride_with() from public, anon, authenticated;
grant execute on function public.world_ride_with() to authenticated, service_role;
update public.world_app_meta set value = '20261219226000' where key = 'db_version';
