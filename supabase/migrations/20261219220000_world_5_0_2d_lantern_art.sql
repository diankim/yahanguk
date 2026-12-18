grant create on schema public to fn_owner_field;

create or replace function public.world_lantern_card(p_id bigint)
 returns jsonb
 language sql
 stable security definer
 set search_path to ''
as $function$
  select jsonb_build_object('id', l.id, 'body', case when l.removed_at is null then l.body end, 'removed', l.removed_at is not null,
    'shape', l.shape, 'color', l.color, 'art', case when l.removed_at is null and not hid.v then l.art end, 'art_hid', hid.v,
    'from', public.world_lantern_port_name(l.port), 'at', l.created_at)
    from public.world_lanterns l
    cross join lateral (select l.art is not null and exists (select 1 from public.world_drawing_hides h
      where h.viewer_id = public.fn_owner_auth_uid() and h.origin = (l.art ->> 'o')::bigint) as v) hid
   where l.id = p_id
$function$;

create or replace function public.world_lantern_art_hide(p_id bigint)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid(); o bigint;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if not public.world_lantern_seen(uid, p_id) then raise exception '등불을 찾을 수 없습니다.'; end if;
  select (l.art ->> 'o')::bigint into o from public.world_lanterns l where l.id = p_id;
  if o is null then raise exception '그림이 없는 등불입니다.' using hint = 'look'; end if;
  insert into public.world_drawing_hides (viewer_id, origin) values (uid, o) on conflict do nothing;
  return jsonb_build_object('ok', true, 'content', '이 등불 그림을 숨겼습니다. 이 그림으로 띄운 등불은 내 화면에서 기본 등불로 보입니다.');
end $function$;

revoke all on function public.world_lantern_art_hide(bigint) from public, anon, authenticated;
grant execute on function public.world_lantern_art_hide(bigint) to authenticated;
alter function public.world_lantern_art_hide(bigint) owner to fn_owner_field;
revoke create on schema public from fn_owner_field;

update public.world_app_meta set value = '20261219220000' where key = 'db_version';
