alter table public.world_housing add column if not exists look_rooms integer[];
alter table public.world_housing_pets add column if not exists rooms integer[];
create or replace function public.world_housing_roam(p_what text, p_rooms integer[], p_pet text default null, p_keeper uuid default null)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); home uuid; kp uuid := coalesce(p_keeper, uid); why text; r int; rs int[];
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if p_what not in ('pet', 'look') then raise exception '알 수 없는 일입니다.'; end if;
  home := public.world_housing_home(uid);
  perform 1 from public.world_housing where owner_id = home for update;
  if not found then raise exception '아직 별채가 없습니다.'; end if;
  select array_agg(distinct x order by x) into rs from unnest(coalesce(p_rooms, '{}'::int[])) x;
  if coalesce(array_length(rs, 1), 0) = 1 then raise exception '오갈 방은 둘 이상 골라 주세요.'; end if;
  foreach r in array coalesce(rs, '{}'::int[]) loop
    why := public.world_housing_room_ok(home, r);
    if why is not null then raise exception '%', why; end if;
  end loop;
  if p_what = 'look' then
    update public.world_housing set look_rooms = rs, updated_at = now() where owner_id = home;
  else
    if public.world_housing_home(kp) <> home then raise exception '이 별채의 동무가 아닙니다.'; end if;
    update public.world_housing_pets set rooms = rs where keeper_id = kp and pet_id = p_pet;
    if not found then raise exception '이 별채의 동무가 아닙니다.'; end if;
  end if;
  return jsonb_build_object('ok', true, 'what', p_what, 'rooms', to_jsonb(rs),
    'content', case when rs is null then '한 방에 머뭅니다.' else '고른 방 ' || array_length(rs, 1) || '곳을 10분마다 오갑니다.' end);
end $function$;
revoke all on function public.world_housing_roam(text, integer[], text, uuid) from public, anon, authenticated;
grant execute on function public.world_housing_roam(text, integer[], text, uuid) to authenticated, service_role;
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_housing_pets_view(uuid,uuid)'::regprocedure);
  n := replace(d, $a$'room', public.world_housing_room_eff(p_home, hp.room),$a$, $a$'room', public.world_housing_room_eff(p_home, hp.room), 'rooms', to_jsonb(hp.rooms),$a$);
  if n = d then raise exception 'pets_view patch failed'; end if;
  execute n;
  select pg_get_functiondef(p.oid) into d from pg_proc p where p.proname = 'world_housing_snapshot' and p.pronamespace = 'public'::regnamespace;
  n := replace(d, $a$'look_room', public.world_housing_room_eff(own, h.look_room),$a$, $a$'look_room', public.world_housing_room_eff(own, h.look_room), 'look_rooms', to_jsonb(h.look_rooms),$a$);
  if n = d then raise exception 'snapshot patch failed'; end if;
  execute n;
end $$;
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_housing_room_set(text,integer)'::regprocedure);
  n := replace(d, $a$update public.world_housing_pets set room = p_room where keeper_id = uid;$a$, $a$update public.world_housing_pets set room = p_room, rooms = null where keeper_id = uid;$a$);
  n := replace(n, $a$update public.world_housing set look_room = p_room, updated_at = now()$a$, $a$update public.world_housing set look_room = p_room, look_rooms = null, updated_at = now()$a$);
  if n = d or position('look_rooms = null' in n) = 0 or position('rooms = null where keeper_id = uid' in n) = 0 then raise exception 'room_set patch failed'; end if;
  execute n;
  d := pg_get_functiondef('public.world_pet_room_set(text,integer,uuid)'::regprocedure);
  n := replace(d, $a$set room = p_room where keeper_id = kp$a$, $a$set room = p_room, rooms = null where keeper_id = kp$a$);
  if n = d then raise exception 'pet_room_set patch failed'; end if;
  execute n;
end $$;
update public.world_app_meta set value = '20261219233000' where key = 'db_version';
