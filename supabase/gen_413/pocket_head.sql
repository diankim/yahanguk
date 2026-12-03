create or replace function public.world_gear_pocket_rules() returns jsonb language sql immutable as $f$
  select jsonb_build_object('bag', jsonb_build_object('base', 16, 'per', 2), 'storage', jsonb_build_object('base', 24, 'per', 3),
    'rank', 15, 'max_lines', 9, 'cats', jsonb_build_array('weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask', 'tool'))
$f$;
grant execute on function public.world_gear_pocket_rules() to anon, authenticated, service_role;

create or replace function public.world_gear_pocket(p_owner uuid) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r jsonb := public.world_gear_pocket_rules(); n int; x int;
begin
  select count(*) into n from public.world_characters c, unnest(public.world_combat_lines()) l
   where c.owner_id = p_owner and coalesce((c.skill_progress -> l ->> 'rank')::int, 1) >= (r ->> 'rank')::int;
  x := least((r ->> 'max_lines')::int, greatest(0, coalesce(n, 0) - 1));
  return jsonb_build_object('bag', (r #>> '{bag,base}')::int + x * (r #>> '{bag,per}')::int,
                            'storage', (r #>> '{storage,base}')::int + x * (r #>> '{storage,per}')::int, 'lines', coalesce(n, 0));
end $f$;
select pg_temp.yh_share('public.world_gear_pocket(uuid)');

create or replace function public.world_bag_parts(p_inv jsonb) returns int[]
language plpgsql stable set search_path = pg_catalog, public as $f$
#variable_conflict use_column
begin
  return (select * from (
  select array[coalesce(sum(ceil(greatest(0, t.v::text::numeric) / coalesce(greatest(1, i.stack_size), 1))) filter (where not coalesce(public.world_gear_pocket_rules() -> 'cats' ? i.category, false)), 0)::int,
               coalesce(sum(ceil(greatest(0, t.v::text::numeric) / coalesce(greatest(1, i.stack_size), 1))) filter (where public.world_gear_pocket_rules() -> 'cats' ? i.category), 0)::int]
  from jsonb_each(coalesce(p_inv, '{}'::jsonb)) as t(k, v)
  left join public.world_item_catalog i on i.item_id = t.k
  where jsonb_typeof(t.v) = 'number'
) yhq limit 1);
end $f$;
select pg_temp.yh_share('public.world_bag_parts(jsonb)');

create or replace function public.world_bag_eq(p_owner uuid, p_inv jsonb) returns int
language sql stable security definer set search_path = pg_catalog, public as $f$
  select count(*)::int from public.world_character_equipment e where e.owner_id = p_owner and coalesce((p_inv ->> e.item_id)::numeric, 0) > 0
$f$;
select pg_temp.yh_share('public.world_bag_eq(uuid, jsonb)');

create or replace function public.world_bag_count(p_inv jsonb, p_owner uuid) returns int
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare pr int[] := public.world_bag_parts(p_inv); e int := public.world_bag_eq(p_owner, p_inv);
begin
  return pr[1] + greatest(e, pr[2] - (public.world_gear_pocket(p_owner) ->> 'bag')::int);
end $f$;
select pg_temp.yh_share('public.world_bag_count(jsonb, uuid)');

create or replace function public.world_bag_room(p_inv jsonb, p_item text, p_cap int, p_owner uuid) returns int
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare s int := public.world_item_stack(p_item); have int := greatest(0, coalesce((p_inv ->> p_item)::numeric, 0))::int;
  pr int[]; e int; pk int; free int;
begin
  pr := public.world_bag_parts(p_inv); e := public.world_bag_eq(p_owner, p_inv); pk := (public.world_gear_pocket(p_owner) ->> 'bag')::int;
  free := greatest(0, p_cap - (pr[1] + greatest(e, pr[2] - pk)));
  if coalesce(public.world_gear_pocket_rules() -> 'cats' ? (select category from public.world_item_catalog where item_id = p_item), false) then
    return greatest(0, e + pk - pr[2]) + free * s;
  end if;
  return (case when have % s = 0 then 0 else s - have % s end) + free * s;
end $f$;
select pg_temp.yh_share('public.world_bag_room(jsonb, text, integer, uuid)');

create or replace function public.world_store_count(p_items jsonb, p_owner uuid) returns int
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare pr int[] := public.world_bag_parts(p_items);
begin
  return pr[1] + greatest(0, pr[2] - (public.world_gear_pocket(p_owner) ->> 'storage')::int);
end $f$;
select pg_temp.yh_share('public.world_store_count(jsonb, uuid)');

create or replace function public.world_store_room(p_items jsonb, p_item text, p_cap int, p_owner uuid) returns int
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare s int := public.world_item_stack(p_item); have int := greatest(0, coalesce((p_items ->> p_item)::numeric, 0))::int;
  pr int[] := public.world_bag_parts(p_items); pk int := (public.world_gear_pocket(p_owner) ->> 'storage')::int; free int;
begin
  free := greatest(0, p_cap - (pr[1] + greatest(0, pr[2] - pk)));
  if coalesce(public.world_gear_pocket_rules() -> 'cats' ? (select category from public.world_item_catalog where item_id = p_item), false) then
    return greatest(0, pk - pr[2]) + free * s;
  end if;
  return (case when have % s = 0 then 0 else s - have % s end) + free * s;
end $f$;
select pg_temp.yh_share('public.world_store_room(jsonb, text, integer, uuid)');

create or replace function public.world_enforce_bag_capacity()
 returns trigger
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
DECLARE
  cap int := new.bag_capacity + CASE WHEN new.major_faction_id = 'river_alliance' THEN 6 ELSE 0 END
    + public.world_bag_eq(new.owner_id, new.inventory);
  pk int := (public.world_gear_pocket(new.owner_id) ->> 'bag')::int;
  old_total int := public.world_bag_count(old.inventory, new.owner_id);
  new_total int := public.world_bag_count(new.inventory, new.owner_id);
  allowed int; need int; k text; cur int; was int; s int; sc int; sm int; r int; nq int; pr int[];
  dropped jsonb := '{}'::jsonb; exchange boolean;
  stash boolean := coalesce(current_setting('yh.overflow_to', true), '') = 'expedition';
BEGIN
  IF new_total <= cap OR new_total <= old_total THEN RETURN new; END IF;
  allowed := greatest(cap, old_total);
  IF new_total <= allowed THEN RETURN new; END IF;
  exchange := new.gil < old.gil OR EXISTS (
    SELECT 1 FROM jsonb_each(coalesce(old.inventory, '{}'::jsonb)) o(k, v)
    WHERE jsonb_typeof(o.v) = 'number' AND coalesce((new.inventory ->> o.k)::numeric, 0) < o.v::text::numeric);
  IF exchange AND NOT stash AND coalesce(current_setting('yh.bag_drop', true), '') <> 'on' THEN
    RAISE EXCEPTION '가방이 가득 찼습니다 (%/%칸). 물품을 정리한 뒤 다시 시도하세요.', new_total - cap + new.bag_capacity + CASE WHEN new.major_faction_id = 'river_alliance' THEN 6 ELSE 0 END, new.bag_capacity + CASE WHEN new.major_faction_id = 'river_alliance' THEN 6 ELSE 0 END USING errcode = 'P0001';
  END IF;
  FOR k, cur, was IN
    SELECT n.k, n.v::text::numeric::int, coalesce((old.inventory ->> n.k)::numeric, 0)::int
    FROM jsonb_each(new.inventory) n(k, v)
    WHERE jsonb_typeof(n.v) = 'number' AND n.v::text::numeric > coalesce((old.inventory ->> n.k)::numeric, 0)
    ORDER BY n.k DESC
  LOOP
    need := public.world_bag_count(new.inventory, new.owner_id) - allowed;
    EXIT WHEN need <= 0;
    IF public.world_gear_pocket_rules() -> 'cats' ? (SELECT category FROM public.world_item_catalog WHERE item_id = k) THEN
      pr := public.world_bag_parts(new.inventory);
      r := least(cur - greatest(0, was), need, pr[2] - pk - public.world_bag_eq(new.owner_id, new.inventory));
      CONTINUE WHEN r <= 0;
      nq := cur - r;
    ELSE
      s := public.world_item_stack(k);
      sc := ceil(cur::numeric / s); sm := ceil(greatest(0, was)::numeric / s);
      r := least(sc - sm, need);
      CONTINUE WHEN r <= 0;
      nq := (sc - r) * s;
    END IF;
    new.inventory := jsonb_set(new.inventory, ARRAY[k], to_jsonb(nq));
    dropped := jsonb_set(dropped, ARRAY[k], to_jsonb(cur - nq));
  END LOOP;
  IF dropped <> '{}'::jsonb THEN
    IF stash THEN
      INSERT INTO public.world_overflow_items(owner_id, item_id, qty)
      SELECT new.owner_id, d.k, d.v::int FROM jsonb_each_text(dropped) d(k, v) WHERE d.v::int > 0
      ON CONFLICT (owner_id, item_id) DO UPDATE SET qty = public.world_overflow_items.qty + excluded.qty;
      PERFORM public.world_overflow_notify(new.owner_id, dropped, cap);
    ELSE
      INSERT INTO public.world_notifications(user_id, kind, title, content, payload)
      VALUES (new.owner_id, 'bag_full', '가방이 가득 찼습니다',
        (SELECT string_agg(coalesce(i.item_name, d.k) || ' ×' || d.v, ', ') FROM jsonb_each_text(dropped) d(k, v) LEFT JOIN public.world_item_catalog i ON i.item_id = d.k)
          || '을(를) 챙기지 못했습니다. 가방을 정리하거나 용량을 늘리세요.',
        jsonb_build_object('dropped', dropped, 'capacity', cap));
    END IF;
  END IF;
  RETURN new;
END
$function$;

select pg_temp.yh_fixn('world_storage_put', array[
  'room := public.world_bag_room(s.items, p_item, (public.world_storage_capacity(uid) ->> ''total'')::int);',
  'room := public.world_store_room(s.items, p_item, (public.world_storage_capacity(uid) ->> ''total'')::int, uid);'
], array[1]);

create or replace function public.world_storage_snapshot()
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; s public.world_storage%rowtype; cap int; sc jsonb; can boolean := true; why text; bused int; bfree int;
  gp jsonb; bpr int[]; spr int[]; beq int; gfree int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  begin perform public.world_seal_guard(); perform public.world_storage_check(uid, false);
  exception when others then can := false; why := sqlerrm; end;
  insert into public.world_storage(owner_id) values (uid) on conflict (owner_id) do nothing;
  select * into s from public.world_storage where owner_id = uid;
  cap := public.world_bag_limit(uid);
  gp := public.world_gear_pocket(uid);
  bpr := public.world_bag_parts(c.inventory); spr := public.world_bag_parts(s.items); beq := public.world_bag_eq(uid, c.inventory);
  bused := bpr[1] + greatest(beq, bpr[2] - (gp ->> 'bag')::int);
  bfree := greatest(0, cap - bused);
  gfree := greatest(0, beq + (gp ->> 'bag')::int - bpr[2]);
  sc := public.world_storage_capacity(uid);
  return jsonb_build_object('available', true, 'can_move', can, 'reason', why, 'in_safe', exists (select 1 from public.world_current_shop(uid)), 'use_here', exists (select 1 from public.world_current_shop(uid)) and not public.world_weak_here(uid, 'storage'),
    'items', coalesce((select jsonb_agg(jsonb_build_object('item_id', x.key, 'name', coalesce(i.item_name, x.key), 'qty', x.value::int,
        'rarity', i.rarity, 'category', i.category, 'tier', i.tier, 'stack', greatest(1, coalesce(i.stack_size, 1)),
        'room', case when public.world_gear_pocket_rules() -> 'cats' ? i.category then gfree + bfree
          else (case when greatest(0, coalesce((c.inventory ->> x.key)::numeric, 0))::int % greatest(1, coalesce(i.stack_size, 1)) = 0 then 0 else greatest(1, coalesce(i.stack_size, 1)) - greatest(0, coalesce((c.inventory ->> x.key)::numeric, 0))::int % greatest(1, coalesce(i.stack_size, 1)) end) + bfree * greatest(1, coalesce(i.stack_size, 1)) end) order by i.category, i.tier, i.item_name)
      from jsonb_each_text(s.items) x left join public.world_item_catalog i on i.item_id = x.key
      where x.value ~ '^[0-9]+$' and x.value::int > 0), '[]'::jsonb),
    'used', spr[1] + greatest(0, spr[2] - (gp ->> 'storage')::int), 'capacity', (sc ->> 'total')::int, 'sources', sc, 'gil', c.gil,
    'pocket', jsonb_build_object('used', least(spr[2], (gp ->> 'storage')::int), 'cap', (gp ->> 'storage')::int, 'gear', spr[2], 'lines', gp -> 'lines', 'rules', public.world_gear_pocket_rules()),
    'bag', jsonb_build_object('used', bused, 'limit', cap, 'pocket', jsonb_build_object('used', least(greatest(0, bpr[2] - beq), (gp ->> 'bag')::int), 'cap', (gp ->> 'bag')::int)));
end $function$;
