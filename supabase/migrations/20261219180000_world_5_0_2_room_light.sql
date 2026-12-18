create or replace function pg_temp.yh_sub(d text, o text, n text, c int) returns text language plpgsql as $$
begin
  if (length(d) - length(replace(d, o, ''))) / length(o) <> c then raise exception 'anchor % x% : %', c, (length(d) - length(replace(d, o, ''))) / length(o), left(o, 80); end if;
  return replace(d, o, n);
end $$;

alter table public.world_housing add column if not exists lights jsonb not null default '{}'::jsonb;

do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_housing_snapshot'::regproc);
  if position($q$'lights', h.lights,$q$ in d) = 0 then
    d := pg_temp.yh_sub(d, $q$'pet_room', coalesce((public.world_pet_room(own) ->> 'room')::int, 0),$q$, $q$'lights', h.lights, 'pet_room', coalesce((public.world_pet_room(own) ->> 'room')::int, 0),$q$, 1);
    execute d;
  end if;
end $m$;

create or replace function public.world_housing_light(p_room integer, p_val integer)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid(); own uuid; why text; v int := greatest(0, least(100, coalesce(p_val, 0))); l jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  own := public.world_housing_home(uid);
  if not exists (select 1 from public.world_housing where owner_id = own) then raise exception '아직 별채가 없습니다.'; end if;
  if own <> uid and not public.world_housing_married(uid, own) then raise exception '이 별채를 꾸밀 수 없습니다.'; end if;
  if p_room is null or p_room < 0 or p_room > 4 then raise exception '알 수 없는 방입니다.'; end if;
  why := public.world_housing_room_ok(own, p_room);
  if why is not null then raise exception '%', why; end if;
  update public.world_housing set lights = coalesce(lights, '{}'::jsonb) || jsonb_build_object(p_room::text, v), updated_at = now()
   where owner_id = own returning lights into l;
  return jsonb_build_object('ok', true, 'room', p_room, 'light', v, 'lights', l);
end $function$;
alter function public.world_housing_light(integer, integer) owner to fn_owner_field;
revoke all on function public.world_housing_light(integer, integer) from public, anon;
grant execute on function public.world_housing_light(integer, integer) to authenticated;
