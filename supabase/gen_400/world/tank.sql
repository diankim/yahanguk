create or replace function public.world_housing_tank_keep(p_old jsonb, p_new jsonb)
 returns jsonb language plpgsql immutable set search_path = pg_catalog, public
as $f$
declare o jsonb; n jsonb; out jsonb := '[]'::jsonb; hit boolean; used int[] := '{}'; i int;
begin
  for o in select e from jsonb_array_elements(coalesce(p_old, '[]'::jsonb)) e where jsonb_array_length(coalesce(e -> 'f', '[]'::jsonb)) > 0 loop
    hit := false;
    for i in 0 .. jsonb_array_length(p_new) - 1 loop
      n := p_new -> i;
      if not (i = any (used)) and n ->> 'k' = o ->> 'k' and (n ->> 'x')::numeric = (o ->> 'x')::numeric and (n ->> 'y')::numeric = (o ->> 'y')::numeric
         and coalesce((n ->> 'r')::int, 0) = coalesce((o ->> 'r')::int, 0) then
        used := used || i; hit := true;
        p_new := jsonb_set(p_new, array[i::text], n || jsonb_build_object('f', o -> 'f'));
        exit;
      end if;
    end loop;
    if not hit then raise exception '물고기가 든 수조는 옮기거나 거둘 수 없습니다. 수조에서 물고기를 먼저 꺼내 주세요.' using hint = 'tank_full'; end if;
  end loop;
  return p_new;
end $f$;

create or replace function public.world_housing_tank(p_room integer, p_x numeric, p_y numeric, p_act text, p_item text default null, p_idx integer default null, p_owner uuid default null)
 returns jsonb language plpgsql security definer set search_path = pg_catalog, public
as $f$
declare uid uuid := public.fn_owner_auth_uid(); own uuid; c public.world_characters%rowtype; h public.world_housing%rowtype; why text;
  i int; it jsonb; idx int := null; cap int; fl jsonb; inv jsonb; have int; nm text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  perform public.world_travel_guard('수조 돌보기');
  own := public.world_housing_home(coalesce(p_owner, uid));
  if own <> uid and not public.world_housing_married(uid, own) then raise exception '내 별채나 혼례를 올린 정인의 별채 수조만 돌볼 수 있습니다.'; end if;
  why := public.world_housing_edit_block(uid);
  if why is not null then raise exception '%', why; end if;
  select * into c from public.world_characters where owner_id = uid for update;
  select * into h from public.world_housing where owner_id = own for update;
  if not found then raise exception '아직 별채가 없습니다.'; end if;
  for i in 0 .. jsonb_array_length(coalesce(h.items, '[]'::jsonb)) - 1 loop
    it := h.items -> i;
    if coalesce((it ->> 'm')::int, 0) = coalesce(p_room, 0) and (it ->> 'x')::numeric = p_x and (it ->> 'y')::numeric = p_y
       and exists (select 1 from public.world_item_catalog ci where ci.item_id = 'hf_' || (it ->> 'k') and ci.equipment_traits ? 'tank') then idx := i; exit; end if;
  end loop;
  if idx is null then raise exception '그 자리에 수조가 없습니다.'; end if;
  it := h.items -> idx;
  select (equipment_traits ->> 'tank')::int into cap from public.world_item_catalog where item_id = 'hf_' || (it ->> 'k');
  if coalesce(cap, 0) <= 0 then raise exception '물고기를 넣을 수 있는 수조가 아닙니다.'; end if;
  fl := coalesce(it -> 'f', '[]'::jsonb); inv := coalesce(c.inventory, '{}'::jsonb);
  if p_act = 'put' then
    if not exists (select 1 from public.world_fish_species s where s.fish_id = p_item) then raise exception '낚은 물고기만 수조에 넣을 수 있습니다.'; end if;
    if jsonb_array_length(fl) >= cap then raise exception '이 수조에는 물고기를 %마리까지 넣을 수 있습니다.', cap; end if;
    have := coalesce((inv ->> p_item)::int, 0);
    if have < 1 then raise exception '가방에 그 물고기가 없습니다.'; end if;
    perform public.world_item_give_guard(uid, p_item, have, 1);
    inv := case when have - 1 <= 0 then inv - p_item else jsonb_set(inv, array[p_item], to_jsonb(have - 1)) end;
    fl := fl || to_jsonb(p_item);
  elsif p_act = 'take' then
    if p_idx is null or p_idx < 0 or p_idx >= jsonb_array_length(fl) then raise exception '꺼낼 물고기를 고르세요.'; end if;
    nm := fl ->> p_idx;
    fl := fl - p_idx;
    inv := jsonb_set(inv, array[nm], to_jsonb(coalesce((inv ->> nm)::int, 0) + 1));
  else raise exception '알 수 없는 행동입니다.'; end if;
  update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
  update public.world_housing set items = jsonb_set(items, array[idx::text], case when jsonb_array_length(fl) = 0 then it - 'f' else it || jsonb_build_object('f', fl) end), updated_at = now() where owner_id = own;
  return public.world_housing_snapshot(own);
end $f$;
revoke all on function public.world_housing_tank_keep(jsonb, jsonb) from public, anon, authenticated;
revoke all on function public.world_housing_tank(integer, numeric, numeric, text, text, integer, uuid) from public, anon;
grant execute on function public.world_housing_tank(integer, numeric, numeric, text, text, integer, uuid) to authenticated;

do $g$ begin execute format('grant execute on function public.world_housing_tank_keep(jsonb, jsonb) to %I', (select proowner::regrole::text from pg_proc where oid = 'public.world_housing_save(uuid,jsonb)'::regprocedure)); end $g$;
create or replace function pg_temp.yh_tank_fix(p_fn regprocedure, a text, b text) returns void language plpgsql as $x$
declare d text := pg_get_functiondef(p_fn); n int;
begin n := (length(d) - length(replace(d, a, ''))) / length(a); if n <> 1 then raise exception 'yh_tank_fix %: % 곳', p_fn, n; end if; execute replace(d, a, b); end $x$;
select pg_temp.yh_tank_fix('public.world_housing_save(uuid,jsonb)'::regprocedure, $a$  n_items := newc -> 'items'; n_wall := newc -> 'wall'; newc := newc -> 'counts';$a$,
  $a$  n_items := public.world_housing_tank_keep(public.world_housing_in_room(h.items, rm), newc -> 'items'); n_wall := newc -> 'wall'; newc := newc -> 'counts';$a$);

create or replace function public.world_housing_tank_view(p_room integer, p_x numeric, p_y numeric, p_owner uuid default null)
 returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public
as $f$
declare uid uuid := public.fn_owner_auth_uid(); own uuid; h public.world_housing%rowtype; it jsonb; i int; cap int; can boolean; inv jsonb; why text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  own := public.world_housing_home(coalesce(p_owner, uid));
  select * into h from public.world_housing where owner_id = own;
  if not found then raise exception '아직 별채가 없습니다.'; end if;
  if own <> uid then
    why := public.world_housing_can_view(uid, own, h.gate);
    if why is not null then raise exception '%', why; end if;
  end if;
  for i in 0 .. jsonb_array_length(coalesce(h.items, '[]'::jsonb)) - 1 loop
    it := h.items -> i;
    if coalesce((it ->> 'm')::int, 0) = coalesce(p_room, 0) and (it ->> 'x')::numeric = p_x and (it ->> 'y')::numeric = p_y
       and exists (select 1 from public.world_item_catalog ci where ci.item_id = 'hf_' || (it ->> 'k') and ci.equipment_traits ? 'tank') then exit; end if;
    it := null;
  end loop;
  if it is null then raise exception '그 자리에 수조가 없습니다.'; end if;
  select (equipment_traits ->> 'tank')::int into cap from public.world_item_catalog where item_id = 'hf_' || (it ->> 'k');
  can := own = uid or public.world_housing_married(uid, own);
  select inventory into inv from public.world_characters where owner_id = uid;
  return jsonb_build_object('cap', cap, 'can', can,
    'fish', (select coalesce(jsonb_agg(jsonb_build_object('i', o - 1, 'id', x, 'name', s.fish_name, 'named', s.named) order by o), '[]'::jsonb)
               from jsonb_array_elements_text(coalesce(it -> 'f', '[]'::jsonb)) with ordinality q(x, o) left join public.world_fish_species s on s.fish_id = x),
    'bag', case when can then (select coalesce(jsonb_agg(jsonb_build_object('id', s.fish_id, 'name', s.fish_name, 'named', s.named, 'n', (inv ->> s.fish_id)::int) order by s.named desc, s.fish_name), '[]'::jsonb)
               from public.world_fish_species s where coalesce((inv ->> s.fish_id)::int, 0) > 0) else '[]'::jsonb end);
end $f$;
revoke all on function public.world_housing_tank_view(integer, numeric, numeric, uuid) from public, anon;
grant execute on function public.world_housing_tank_view(integer, numeric, numeric, uuid) to authenticated;
