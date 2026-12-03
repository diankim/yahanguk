create or replace function pg_temp.yh_fixn(p_name text, p_pairs text[], p_counts int[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> coalesce(p_counts[i], 1) then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

create or replace function pg_temp.yh_own(p_fn text, p_role text) returns void language plpgsql as $f$
declare g boolean := not has_schema_privilege(p_role, 'public', 'CREATE');
begin
  if g then execute format('grant create on schema public to %I', p_role); end if;
  execute format('alter function %s owner to %I', p_fn, p_role);
  if g then execute format('revoke create on schema public from %I', p_role); end if;
end $f$;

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

select pg_temp.yh_fixn('world_bijang_give', array[
  $q$public.world_bag_room(inv, k, lim)$q$,
  $q$public.world_bag_room(inv, k, lim, p_uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_bijang_grant', array[
  $q$public.world_bag_room(c.inventory, i, public.world_bag_limit(p_uid))$q$,
  $q$public.world_bag_room(c.inventory, i, public.world_bag_limit(p_uid), p_uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_bond_gift', array[
  $q$public.world_bag_room(pc.inventory, p_item, public.world_bag_limit(pc.owner_id))$q$,
  $q$public.world_bag_room(pc.inventory, p_item, public.world_bag_limit(pc.owner_id), pc.owner_id)$q$
], array[1]);

select pg_temp.yh_fixn('world_craft_item', array[
  $q$public.world_bag_room(inv, out_item, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(inv, out_item, public.world_bag_limit(uid), uid)$q$,
  $q$public.world_bag_room(inv, rf, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(inv, rf, public.world_bag_limit(uid), uid)$q$
], array[1, 2]);

select pg_temp.yh_fixn('world_expedition_complete', array[
  $q$public.world_bag_room(inv, k, cap)$q$,
  $q$public.world_bag_room(inv, k, cap, uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_faction_vault_buy', array[
  $q$public.world_bag_room(coalesce(c.inventory, '{}'::jsonb), p_item, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(coalesce(c.inventory, '{}'::jsonb), p_item, public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_faction_vault_rare', array[
  $q$public.world_bag_room(coalesce(c.inventory, '{}'::jsonb), p_item, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(coalesce(c.inventory, '{}'::jsonb), p_item, public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_garden_act', array[
  $q$public.world_bag_room(inv, p.item_id, lim)$q$,
  $q$public.world_bag_room(inv, p.item_id, lim, uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_gwiryeong_place', array[
  $q$public.world_bag_room(inv, 'gwiryeong_cho', public.world_bag_limit(p_uid))$q$,
  $q$public.world_bag_room(inv, 'gwiryeong_cho', public.world_bag_limit(p_uid), p_uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_housing_grant', array[
  $q$public.world_bag_room(c.inventory, p_item, public.world_bag_limit(p_owner))$q$,
  $q$public.world_bag_room(c.inventory, p_item, public.world_bag_limit(p_owner), p_owner)$q$
], array[1]);

select pg_temp.yh_fixn('world_housing_store_move', array[
  $q$public.world_bag_room(c.inventory, p_item, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(c.inventory, p_item, public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_kin_gift', array[
  $q$public.world_bag_room(inv, rid, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(inv, rid, public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_letter_claim', array[
  $q$public.world_bag_room(inv, k, lim)$q$,
  $q$public.world_bag_room(inv, k, lim, uid)$q$,
  $q$public.world_bag_count(inv)$q$,
  $q$public.world_bag_count(inv, uid)$q$
], array[1, 1]);

select pg_temp.yh_fixn('world_meisho_dig', array[
  $q$public.world_bag_count(inv)$q$,
  $q$public.world_bag_count(inv, uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_mentor_shop_buy', array[
  $q$public.world_bag_room(coalesce(c.inventory, '{}'::jsonb), p_key, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(coalesce(c.inventory, '{}'::jsonb), p_key, public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_overflow_snapshot', array[
  $q$public.world_bag_room(c.inventory, o.item_id, cap)$q$,
  $q$public.world_bag_room(c.inventory, o.item_id, cap, c.owner_id)$q$,
  $q$public.world_bag_count(c.inventory)$q$,
  $q$public.world_bag_count(c.inventory, c.owner_id)$q$
], array[1, 1]);

select pg_temp.yh_fixn('world_overflow_take', array[
  $q$public.world_bag_room(c.inventory, p_item, cap)$q$,
  $q$public.world_bag_room(c.inventory, p_item, cap, c.owner_id)$q$
], array[1]);

select pg_temp.yh_fixn('world_pet_adopt', array[
  $q$public.world_bag_room((select inventory from public.world_characters where owner_id = uid), 'pet_token', public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room((select inventory from public.world_characters where owner_id = uid), 'pet_token', public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_raid_settle', array[
  $q$public.world_bag_room(inv, k, lim)$q$,
  $q$public.world_bag_room(inv, k, lim, m.owner_id)$q$
], array[1]);

select pg_temp.yh_fixn('world_realm_bond_buy', array[
  $q$public.world_bag_room(coalesce(c.inventory, '{}'::jsonb), p_key, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(coalesce(c.inventory, '{}'::jsonb), p_key, public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_report_reward_give', array[
  $q$public.world_bag_room(inv, k, lim)$q$,
  $q$public.world_bag_room(inv, k, lim, p_uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_reward_items', array[
  $q$public.world_bag_room(inv, k, lim)$q$,
  $q$public.world_bag_room(inv, k, lim, p_uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_storage_take', array[
  $q$public.world_bag_room(c.inventory, p_item, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(c.inventory, p_item, public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_story_combine', array[
  $q$public.world_bag_count(inv)$q$,
  $q$public.world_bag_count(inv, uid)$q$,
  $q$public.world_bag_count((SELECT inventory FROM public.world_characters WHERE owner_id = uid))$q$,
  $q$public.world_bag_count((SELECT inventory FROM public.world_characters WHERE owner_id = uid), uid)$q$
], array[1, 1]);

select pg_temp.yh_fixn('world_trade_direct_respond', array[
  $q$public.world_bag_count(ainv)$q$,
  $q$public.world_bag_count(ainv, a.owner_id)$q$,
  $q$public.world_bag_count(a.inventory)$q$,
  $q$public.world_bag_count(a.inventory, a.owner_id)$q$,
  $q$public.world_bag_count(binv)$q$,
  $q$public.world_bag_count(binv, b.owner_id)$q$,
  $q$public.world_bag_count(b.inventory)$q$,
  $q$public.world_bag_count(b.inventory, b.owner_id)$q$
], array[1, 1, 1, 1]);

select pg_temp.yh_fixn('world_trade_offer_cancel', array[
  $q$public.world_bag_room(inv, o.item_id, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(inv, o.item_id, public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_ucomm_collect', array[
  $q$public.world_bag_count(inv)$q$,
  $q$public.world_bag_count(inv, uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_ug_settle', array[
  $q$public.world_bag_room(inv, tk, bag)$q$,
  $q$public.world_bag_room(inv, tk, bag, m.owner_id)$q$
], array[1]);

select pg_temp.yh_fixn('world_ultimate_buy', array[
  $q$public.world_bag_room(t -> 'inv', s ->> 'id', public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(t -> 'inv', s ->> 'id', public.world_bag_limit(uid), uid)$q$
], array[1]);

select pg_temp.yh_fixn('world_use_item', array[
  $q$public.world_bag_room(inv, got, public.world_bag_limit(uid))$q$,
  $q$public.world_bag_room(inv, got, public.world_bag_limit(uid), uid)$q$
], array[1]);

update public.world_patch_notes set body = body || $pn$
- [가방] 가방과 창고에 **장비함**이 생겼습니다. 무기·방어구·장신구·생활 도구(채집 도구·제작 공구·나침반·낚싯대)는 장비함 칸을 먼저 쓰고, 넘치면 일반 칸을 씁니다. 장비함은 가방 16칸·창고 24칸이고, 직업 전투 기술 계열이 15단계에 닿을 때마다(두 번째 계열부터) 가방 +2·창고 +3칸씩 늘어 가방 34·창고 51칸까지 넓어집니다. 끼고 있는 장비는 지금처럼 칸을 쓰지 않습니다.
- [가방] 장비 세트에 넣어 둔 장비는 가방·창고 목록에 「세트 n」으로 몇 번 세트에 들어 있는지 보입니다. 장비 목록은 무기·방어구·장신구·채집 도구·제작 공구·탐사·낚시 칩으로 거를 수 있습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203150000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
