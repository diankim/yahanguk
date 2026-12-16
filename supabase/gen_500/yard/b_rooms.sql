select pg_temp.yh_fix('world_housing_room_ok', array[
  $a$if p_room is null or p_room not between 0 and 2 then return '알 수 없는 방입니다.'; end if;$a$,
  $a$if p_room is null or p_room not between 0 and 4 then return '알 수 없는 방입니다.'; end if;$a$]);
select pg_temp.yh_fix('world_housing_room_next', array[
  $a$if p_room is null or p_room not between 0 and 2 then return null; end if;$a$,
  $a$if p_room is null or p_room not between 0 and 4 then return null; end if;$a$,
  $a$    return (r -> 'steps' -> '6') || jsonb_build_object('size', 6, 'open', true, 'why', why);$a$,
  $a$    return (r -> 'steps' -> coalesce(r -> 'sizes' ->> 0, '6')) || jsonb_build_object('size', coalesce((r -> 'sizes' ->> 0)::int, 6), 'open', true, 'why', why);$a$,
  $a$  if sz >= 9 then return null; end if;
  nx := r -> 'steps' -> (sz + 1)::text;
  return nx || jsonb_build_object('size', sz + 1, 'open', false);$a$,
  $a$  asz := case when r ? 'sizes' then (select min(v::int) from jsonb_array_elements_text(r -> 'sizes') v where v::int > sz) when sz < 9 then sz + 1 end;
  if asz is null then return null; end if;
  nx := r -> 'steps' -> asz::text;
  return nx || jsonb_build_object('size', asz, 'open', false);$a$]);
select pg_temp.yh_fix('world_housing_room_cap', array[
  $a$  return public.world_housing_cap((select (h.rooms -> p_room::text ->> 'size')::int from public.world_housing h where h.owner_id = p_home)) * public.world_housing_kind_mul(p_home);$a$,
  $a$  return coalesce((public.world_housing_room_rules() -> 'rooms' -> p_room -> 'cap' ->> (select h.rooms -> p_room::text ->> 'size' from public.world_housing h where h.owner_id = p_home))::int,
    public.world_housing_cap((select (h.rooms -> p_room::text ->> 'size')::int from public.world_housing h where h.owner_id = p_home))) * public.world_housing_kind_mul(p_home);$a$]);
select pg_temp.yh_fix('world_housing_room_view', array[
  $a$return jsonb_build_object('room', p_room, 'name', ru -> 'names' ->> p_room, 'open', o, 'size', sz,$a$,
  $a$return jsonb_build_object('room', p_room, 'name', ru -> 'names' ->> p_room, 'open', o, 'size', sz, 'yard', coalesce((ru -> 'rooms' -> p_room ->> 'yard')::boolean, false),$a$]);
select pg_temp.yh_fix('world_housing_expand', array[
  $a$  if rm not between 0 and 2 then raise exception '알 수 없는 방입니다.'; end if;$a$,
  $a$  if rm not between 0 and 4 then raise exception '알 수 없는 방입니다.'; end if;$a$,
  $a$public.world_josa(nm, '은', '는') || ' 9×9가 가장 넓습니다.'$a$,
  $a$public.world_josa(nm, '은', '는') || ' 더 넓힐 수 없습니다.'$a$,
  $a$  if opening and coalesce((ru -> 'rooms' -> rm ->> 'stair')::boolean, false) then$a$,
  $a$  if opening and coalesce((ru -> 'rooms' -> rm ->> 'stair')::boolean, false) and rm = 2 then$a$,
  $a$case when coalesce((ru -> 'rooms' -> rm ->> 'stair')::boolean, false) then ' 곳간에 든$a$,
  $a$case when coalesce((ru -> 'rooms' -> rm ->> 'stair')::boolean, false) and rm = 2 then ' 곳간에 든$a$,
  $a$'별채를 ' || sz || '×' || sz || '로 넓$a$,
  $a$'별채를 ' || sz || '×' || sz || '(으)로 넓$a$,
  $a$'을', '를') || ' ' || sz || '×' || sz || '로 넓$a$,
  $a$'을', '를') || ' ' || sz || '×' || sz || '(으)로 넓$a$]);
select pg_temp.yh_fix('world_housing_save', array[
  $a$(p_state ->> 'room')::numeric not in (0, 1, 2)$a$,
  $a$(p_state ->> 'room')::numeric not in (0, 1, 2, 3, 4)$a$,
  $a$  why := public.world_housing_room_ok(own, rm);$a$,
  $a$  why := public.world_housing_room_ok(own, rm);
  if coalesce((public.world_housing_room_rules() -> 'rooms' -> rm ->> 'yard')::boolean, false) and jsonb_array_length(v_wall) > 0 then raise exception '마당에는 벽에 거는 장식을 둘 수 없습니다.' using hint = 'yard_wall'; end if;$a$,
  $a$sz, cap, 'house', public.world_housing_kind_mul(own), rm)$a$,
  $a$sz, cap, case when coalesce((public.world_housing_room_rules() -> 'rooms' -> rm ->> 'yard')::boolean, false) then 'yard' else 'house' end, public.world_housing_kind_mul(own), rm)$a$]);
select pg_temp.yh_fix('world_housing_unshare', array[
  $a$foreach rm in array array[1, 2, 0] loop$a$,
  $a$foreach rm in array array[3, 1, 2, 4, 0] loop$a$]);
select pg_temp.yh_fix('world_housing_snapshot', array[
  $a$from generate_series(0, 2) i)$a$,
  $a$from generate_series(0, 4) i)$a$,
  $a$    'merge', case when role = 'owner' then public.world_housing_merge_info(uid) end,$a$,
  $a$    'first_room', case when role is null and h.rooms ? '3' and public.world_housing_room_ok(own, 3) is null then 3 else 0 end,
    'yard_env', jsonb_build_object('phase', public.world_time_phase(now()), 'weather', public.world_weather_key(public.world_housing_room_rules() -> 'yard' ->> 'territory', now())),
    'merge', case when role = 'owner' then public.world_housing_merge_info(uid) end,$a$]);

create or replace function public.world_furn_place_check(p_id text, p_traits jsonb, p_place text)
 returns void language plpgsql stable security definer set search_path to ''
as $function$
begin
  if p_place = 'cabin' and not coalesce((p_traits ->> 'cabin')::boolean, false) then
    raise exception '「%」은(는) 배 객실에 놓을 수 없습니다.', (select item_name from public.world_item_catalog where item_id = p_id) using hint = 'not_cabin';
  end if;
  if p_place <> 'cabin' and coalesce((p_traits ->> 'ship_only')::boolean, false) then
    raise exception '「%」은(는) 배 객실에만 놓을 수 있습니다.', (select item_name from public.world_item_catalog where item_id = p_id) using hint = 'ship_only';
  end if;
  if p_place = 'yard' and not p_traits ? 'yard' then
    raise exception '「%」은(는) 마당에 놓을 수 없습니다.', (select item_name from public.world_item_catalog where item_id = p_id) using hint = 'not_yard';
  end if;
  if p_place <> 'yard' and p_traits ->> 'yard' = 'only' then
    raise exception '「%」은(는) 마당에만 놓을 수 있습니다.', (select item_name from public.world_item_catalog where item_id = p_id) using hint = 'yard_only';
  end if;
end $function$;

create or replace function public.world_cabin_fit(p_t jsonb)
 returns boolean language sql immutable set search_path to '' as $f$
  select case
    when p_t is null then false
    when coalesce((p_t ->> 'ship_only')::boolean, false) then true
    when p_t ->> 'yard' = 'only' then false
    when p_t ->> 'cat' = any (array(select jsonb_array_elements_text(public.world_cabin_rules() -> 'fit' -> 'no_cat'))) then false
    when p_t ->> 'kind' in ('floor', 'rug', 'surface') then coalesce((p_t ->> 'w')::int, 1) * coalesce((p_t ->> 'd')::int, 1) <= (public.world_cabin_rules() -> 'fit' ->> 'floor_cells')::int
    when p_t ->> 'kind' = 'wall' then coalesce((p_t ->> 'ww')::numeric, 1) <= (public.world_cabin_rules() -> 'fit' ->> 'wall_w')::numeric
      and coalesce((p_t ->> 'wh')::numeric, 0) <= (public.world_cabin_rules() -> 'fit' ->> 'wall_h')::numeric
      and not (coalesce(p_t ->> 'wall', 'deco') = any (array(select jsonb_array_elements_text(public.world_cabin_rules() -> 'fit' -> 'no_wall'))))
    when p_t ->> 'kind' in ('paper', 'ground') then true
    else false end
$f$;
