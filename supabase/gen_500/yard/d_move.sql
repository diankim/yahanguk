alter table public.world_housing add column if not exists site text not null default 'hq_dorm';
alter table public.world_housing add column if not exists moved_at timestamptz;
alter table public.world_housing add column if not exists moves int not null default 0;
alter table public.world_housing add column if not exists move_ask jsonb;

create or replace function public.world_housing_move_rules()
 returns jsonb language plpgsql immutable set search_path to ''
as $function$
begin return $J${"sites":["hq_dorm","lantern_market","bone_market","hidden_bazaar","iron_monastery","river_ferry","ember_village","star_observatory"],"base":{"gil":2000,"items":{"lumber":4}},"per_room":{"gil":1500,"items":{"river_reed":4}},"yard":{"gil":2500,"items":{"reinforced_lumber":2}},"first_free":true,"cd_h":24,"ask_h":24}$J$::jsonb; end $function$;

create or replace function public.world_housing_move_cost(p_home uuid)
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
declare ru jsonb := public.world_housing_move_rules(); h public.world_housing%rowtype; g int; it jsonb; k text; n int; add jsonb;
begin
  select * into h from public.world_housing where owner_id = p_home;
  if not found then return null; end if;
  if coalesce((ru ->> 'first_free')::boolean, false) and h.moves = 0 then return jsonb_build_object('gil', 0, 'items', '{}'::jsonb, 'free', true); end if;
  g := (ru -> 'base' ->> 'gil')::int; it := ru -> 'base' -> 'items';
  n := (select count(*) from jsonb_object_keys(coalesce(h.rooms, '{}'::jsonb)) x where x <> '3');
  if h.rooms ? '3' then
    g := g + (ru -> 'yard' ->> 'gil')::int;
    for k in select jsonb_object_keys(ru -> 'yard' -> 'items') loop it := jsonb_set(it, array[k], to_jsonb(coalesce((it ->> k)::int, 0) + (ru -> 'yard' -> 'items' ->> k)::int)); end loop;
  end if;
  if n > 0 then
    g := g + n * (ru -> 'per_room' ->> 'gil')::int;
    for k in select jsonb_object_keys(ru -> 'per_room' -> 'items') loop it := jsonb_set(it, array[k], to_jsonb(coalesce((it ->> k)::int, 0) + n * (ru -> 'per_room' -> 'items' ->> k)::int)); end loop;
  end if;
  return jsonb_build_object('gil', g, 'items', it, 'free', false);
end $function$;

create or replace function public.world_housing_move_info()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
declare ru jsonb := public.world_housing_move_rules(); h public.world_housing%rowtype; here text; mate uuid; p_uid uuid := public.fn_owner_auth_uid(); p_home uuid := public.world_housing_home(public.fn_owner_auth_uid());
begin
  select * into h from public.world_housing where owner_id = p_home;
  if not found then return null; end if;
  select r.region_id into here from public.world_characters c join public.world_map_regions r on r.region_name = c.location where c.owner_id = p_uid;
  mate := case when p_home = p_uid then public.world_housing_mate(p_home) else p_home end;
  return jsonb_build_object('site', h.site, 'here', here,
    'can_here', here is not null and here <> h.site and ru -> 'sites' ? here and public.world_region_open(p_uid, here),
    'until', case when h.moved_at is not null then h.moved_at + make_interval(hours => (ru ->> 'cd_h')::int) end,
    'cost', public.world_housing_move_cost(p_home),
    'mate', mate is not null,
    'ask', case when h.move_ask is not null and (h.move_ask ->> 'at')::timestamptz > now() - make_interval(hours => (ru ->> 'ask_h')::int) then h.move_ask - 'at' || jsonb_build_object('mine', (h.move_ask ->> 'by')::uuid = p_uid) end);
end $function$;

create or replace function public.world_housing_move(p_site text)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_housing_move_rules(); c public.world_characters%rowtype; h public.world_housing%rowtype;
  why text; here text; mate uuid; cost jsonb; g int; half int; st jsonb; mt jsonb; nm text; sn text; left_s int;
begin
  perform public.world_travel_guard('별채 이사');
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  why := public.world_housing_edit_block(uid);
  if why is not null then raise exception '%', replace(why, '별채를 고칠', '별채를 옮길'); end if;
  if not (ru -> 'sites' ? p_site) then raise exception '그곳으로는 별채를 옮길 수 없습니다.'; end if;
  select * into c from public.world_characters where owner_id = uid for update;
  select r.region_id, r.region_name into here, sn from public.world_map_regions r where r.region_name = c.location;
  if here is distinct from p_site then raise exception '옮겨 갈 곳에 서 있어야 별채를 옮길 수 있습니다.'; end if;
  if not public.world_region_open(uid, p_site) then raise exception '아직 열리지 않은 곳입니다.'; end if;
  select * into h from public.world_housing where owner_id = public.world_housing_home(uid) for update;
  if not found then raise exception '아직 별채가 없습니다.'; end if;
  if h.site = p_site then raise exception '별채가 이미 %에 있습니다.', sn; end if;
  if h.moved_at is not null and h.moved_at + make_interval(hours => (ru ->> 'cd_h')::int) > now() then
    left_s := ceil(extract(epoch from h.moved_at + make_interval(hours => (ru ->> 'cd_h')::int) - now()))::int;
    raise exception '별채를 옮긴 지 얼마 안 되었습니다. % 뒤에 다시 옮길 수 있습니다.', case when left_s >= 3600 then (left_s / 3600) || '시간 ' || ((left_s % 3600) / 60) || '분' else greatest(1, left_s / 60) || '분' end using hint = 'cd:' || left_s;
  end if;
  mate := case when h.owner_id = uid then public.world_housing_mate(h.owner_id) else h.owner_id end;
  select character_name into nm from public.world_characters where owner_id = uid;
  if mate is not null and not (h.move_ask is not null and (h.move_ask ->> 'by')::uuid = mate and h.move_ask ->> 'to' = p_site
      and (h.move_ask ->> 'at')::timestamptz > now() - make_interval(hours => (ru ->> 'ask_h')::int)) then
    update public.world_housing set move_ask = jsonb_build_object('to', p_site, 'by', uid, 'at', now(), 'name', sn) where owner_id = h.owner_id;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (mate, 'housing_merge', '별채 이사 제안', nm || '님이 함께 사는 별채를 ' || sn || '(으)로 옮기자고 합니다. ' || (ru ->> 'ask_h') || '시간 안에 ' || sn || '에서 별채 › 이사로 받으면 옮겨 갑니다.', jsonb_build_object('from', uid, 'move', p_site));
    return jsonb_build_object('ok', true, 'asked', true, 'content', '정인에게 ' || sn || '(으)로 옮기자고 전했습니다. 정인이 ' || sn || '에서 받으면 옮겨 갑니다.');
  end if;
  cost := public.world_housing_move_cost(h.owner_id);
  g := (cost ->> 'gil')::int; half := case when mate is not null then g / 2 else 0 end;
  if c.gil < g - half then raise exception '%전이 필요합니다. (가진 전 %)', g - half, c.gil; end if;
  if half > 0 then
    update public.world_characters set gil = gil - half, updated_at = now() where owner_id = mate and gil >= half;
    if not found then raise exception '정인의 전이 모자랍니다(반씩 %전).', half; end if;
    insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (mate, 'housing_move', -half, true, jsonb_build_object('site', p_site, 'half', true));
  end if;
  select items into st from public.world_storage where owner_id = uid for update;
  mt := public.world_materials_take(coalesce(c.inventory, '{}'::jsonb), coalesce(st, '{}'::jsonb), coalesce(cost -> 'items', '{}'::jsonb), false);
  update public.world_characters set inventory = mt -> 'inv', gil = gil - (g - half), updated_at = now() where owner_id = uid;
  if mt -> 'from_st' <> '{}'::jsonb then
    update public.world_storage set items = (select coalesce(jsonb_object_agg(key, value), '{}'::jsonb) from jsonb_each(mt -> 'st') where jsonb_typeof(value) = 'number' and value::text::int > 0), updated_at = now() where owner_id = uid;
  end if;
  update public.world_housing set site = p_site, moved_at = now(), moves = moves + 1, move_ask = null, updated_at = now() where owner_id = h.owner_id;
  if g - half > 0 then insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (uid, 'housing_move', -(g - half), true, jsonb_build_object('site', p_site)); end if;
  if mate is not null then
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (mate, 'housing_merge', '별채 이사', '함께 사는 별채를 ' || sn || '(으)로 옮겼습니다.', jsonb_build_object('from', uid, 'moved', p_site));
  end if;
  return jsonb_build_object('ok', true, 'site', p_site, 'from_storage', mt -> 'from_st',
    'content', '별채를 ' || sn || '(으)로 옮겼습니다.' || case when coalesce((cost ->> 'free')::boolean, false) then ' 처음 옮기는 것이라 값을 받지 않았습니다.' else '' end);
end $function$;

revoke all on function public.world_housing_move_cost(uuid) from public, anon, authenticated;
revoke all on function public.world_housing_move_info() from public, anon;
grant execute on function public.world_housing_move_info() to authenticated;
revoke all on function public.world_housing_move(text) from public, anon;
grant execute on function public.world_housing_move(text) to authenticated;
grant execute on function public.world_housing_move_rules() to authenticated;

select pg_temp.yh_fix('world_housing_snapshot', array[
  $a$'weather', public.world_weather_key(public.world_housing_room_rules() -> 'yard' ->> 'territory', now())),$a$,
  $a$'weather', public.world_weather_key(coalesce((select r.territory_id from public.world_map_regions r where r.region_id = h.site), public.world_housing_room_rules() -> 'yard' ->> 'territory'), now()), 'site', h.site, 'site_name', (select r.region_name from public.world_map_regions r where r.region_id = h.site), 'land', (select r.territory_id from public.world_map_regions r where r.region_id = h.site)),
    'move', case when role = 'owner' then public.world_housing_move_info() end,$a$]);
