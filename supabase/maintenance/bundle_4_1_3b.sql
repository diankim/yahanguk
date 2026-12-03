-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;
lock table public.world_app_meta, public.world_patch_notes in access exclusive mode;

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

lock table public.world_app_meta in access exclusive mode;

create or replace function public.world_static_catalog() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare cat jsonb; rec jsonb; fxn jsonb; st jsonb; g jsonb := public.world_item_mat_groups();
begin
  select coalesce(jsonb_agg(jsonb_build_object('id',item_id,'name',item_name,'category',category,'tier',tier,'rarity',rarity,'acquisition_difficulty',acquisition_difficulty,'drop_rate_modifier',trim_scale(drop_rate_modifier),'description',description,'required_stats',required_stats,'required_job',required_job,'required_faction',required_faction,'minimum_level',minimum_level,'equipment_traits',equipment_traits,'crafting_specialization',crafting_specialization) || jsonb_strip_nulls(jsonb_build_object('fx',use_fx,'mk',case when market_only then 1 end,'tl',(select t.line from public.world_tool_lines t where t.item_id = i.item_id limit 1),'sg',g ->> coalesce(base_item_id, item_id))) order by item_id collate "C"),'[]'::jsonb),
         coalesce(jsonb_object_agg(item_id, greatest(1, coalesce(stack_size, 1))), '{}'::jsonb)
    into cat, st from public.world_item_catalog i;
  select coalesce(jsonb_object_agg(s.status_key, jsonb_build_object('n', s.status_name, 'm', s.duration_minutes, 'e', s.effects)), '{}'::jsonb) into fxn
    from public.world_status_catalog s
   where s.status_key in (select jsonb_array_elements_text(coalesce(i.use_fx->'buffs','[]') || coalesce(i.use_fx->'cures','[]')) from public.world_item_catalog i where i.use_fx is not null);
  select coalesce(jsonb_agg(jsonb_build_object('id',r.recipe_id,'name',r.recipe_name,'output',r.output_item,'qty',r.output_qty,'ingredients',r.ingredients,'tool',r.required_tool,'tool_tier',r.required_tool_tier,'location',r.required_location,'description',r.description,'output_name',o.item_name,'tool_name',t.item_name,'minimum_level',r.minimum_level,'required_job',r.required_job,'difficulty',r.recipe_difficulty,'quality_bonus',r.quality_bonus,'required_skill',r.required_skill,'required_skill_rank',r.required_skill_rank,'field',r.craft_field) order by r.recipe_id collate "C"),'[]'::jsonb)
    into rec from public.world_crafting_recipes r join public.world_item_catalog o on o.item_id=r.output_item left join public.world_item_catalog t on t.item_id=r.required_tool;
  return jsonb_build_object('catalog', cat, 'fx_names', fxn, 'recipes', rec, 'st', st);
end $f$;
revoke all on function public.world_static_catalog() from public, anon, authenticated;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203160000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

create or replace function public.world_pool_recycle_rules() returns jsonb
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select '{"age_min": 30, "idle_s": 2, "every": "*/15 * * * *"}'::jsonb $f$;

create or replace function public.world_pool_recycle() returns int
 language plpgsql set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_pool_recycle_rules(); n int;
begin
  select count(pg_terminate_backend(a.pid)) into n from (
    select pid from pg_stat_activity
     where usename = 'authenticator' and application_name like 'PostgREST%' and backend_type = 'client backend'
       and state = 'idle' and query not ilike 'listen%'
       and backend_start < now() - make_interval(mins => (r->>'age_min')::int)
       and state_change < now() - make_interval(secs => (r->>'idle_s')::int)
     order by backend_start limit 1) a;
  return n;
end $f$;
revoke all on function public.world_pool_recycle_rules() from public, anon, authenticated;
revoke all on function public.world_pool_recycle() from public, anon, authenticated;

select cron.unschedule('yh-pool-recycle') where exists (select 1 from cron.job where jobname = 'yh-pool-recycle');
select cron.schedule('yh-pool-recycle', public.world_pool_recycle_rules()->>'every', 'select public.world_pool_recycle()');

create or replace function public.world_events_keep_rules() returns jsonb
 language sql immutable set search_path to ''
as $f$ select '{"days": 7, "max_days": 14, "cap": 300000, "extra": [{"ev": "supply"}, {"ev": "explore"}, {"ev": "gather"}, {"ev": "combat", "p": {"defeated": true}}, {"ev": "explore", "p": {"outcome": "clue"}}]}'::jsonb $f$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203170000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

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

select pg_temp.yh_fixn('world_item_sources_all(text)', array[
  $o$with hp as materialized (select coalesce(public.world_region_dist(public.fn_owner_auth_uid()) -> 'd', '{}'::jsonb) as d),$o$,
  $n$with hp as materialized (select case when current_setting('yh.src_nodist', true) = '1' then '{}'::jsonb else coalesce(public.world_region_dist(public.fn_owner_auth_uid()) -> 'd', '{}'::jsonb) end as d),$n$,
  $o$order by min(c) nulls last, min(min_level), region_name limit 10) x),$o$,
  $n$order by min(c) nulls last, min(min_level), region_name limit case when current_setting('yh.src_nodist', true) = '1' then 40 else 10 end) x),$n$
], array[1, 1]);

create or replace function public.world_item_sources_plain(p_item text) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare s jsonb;
begin
  perform set_config('yh.src_nodist', '1', true);
  s := public.world_item_sources_all(p_item);
  perform set_config('yh.src_nodist', '', true);
  return s - 'near';
end $f$;
revoke all on function public.world_item_sources_plain(text) from public, anon;
grant execute on function public.world_item_sources_plain(text) to authenticated;

create or replace function public.world_region_dist_me() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
begin
  return public.world_region_dist(public.fn_owner_auth_uid());
end $f$;
revoke all on function public.world_region_dist_me() from public, anon;
grant execute on function public.world_region_dist_me() to authenticated;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203180000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

do $$ declare r record; b text; cfg text; begin
 for r in select p.oid, p.proname, p.prosrc, p.proconfig from pg_proc p where pronamespace='public'::regnamespace and proname = any(array['world_boss_rules','world_project_rules','world_realm_bond_rules','world_trade_rules','world_ultimate_rules','world_pet_skin_rules','world_bijang_rules','world_domain_rules','world_outfit_rules','world_regular_rules','world_food_rules','world_job_skill_rules','world_feast_rules']) and pronargs = 0 and prolang = (select oid from pg_language where lanname = 'sql') loop
   b := trim(trailing ';' from trim(r.prosrc));
   if b !~* '^\s*select\s' then raise exception '% 모양이 다름', r.proname; end if;
   cfg := coalesce((select ' set ' || string_agg(split_part(c, '=', 1) || ' to ' || quote_literal(replace(substr(c, position('=' in c) + 1), '"', '')), ' set ') from unnest(r.proconfig) c), '');
   execute format('create or replace function public.%I() returns jsonb language plpgsql immutable%s as $yhq$ begin return (%s); end $yhq$', r.proname, cfg, regexp_replace(b, '^\s*select\s+', '', 'i'));
 end loop; end $$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203190000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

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

create or replace function public.world_quest_done(p_uid uuid, p_quest text) returns boolean
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
begin
  return exists (select 1 from public.world_quests x where x.quest_id = p_quest
    and case when x.quest_id like 'mq\_%' then public.world_quest_chapter_done(p_uid, substr(x.quest_id, 4))
             else exists (select 1 from public.world_quest_progress g where g.owner_id = p_uid and g.quest_id = x.quest_id and g.done_at is not null) end);
end $f$;

select pg_temp.yh_fixn('world_quest_gate_reached(uuid,text)', array[
  $o$q = any (public.world_quest_done_ids(p_uid))$o$, $n$public.world_quest_done(p_uid, q)$n$], array[3]);
select pg_temp.yh_fixn('world_deungdo_night(uuid,text)', array[
  $o$q = any (public.world_quest_done_ids(p_uid))$o$, $n$public.world_quest_done(p_uid, q)$n$], array[1]);
select pg_temp.yh_fixn('world_kin_view(text)', array[
  $o$(nr ->> 'key') || '_5' = any (public.world_quest_done_ids(uid))$o$, $n$public.world_quest_done(uid, (nr ->> 'key') || '_5')$n$], array[1]);
select pg_temp.yh_fixn('world_portrait_take(text)', array[
  $o$(r ->> 'q') = any(public.world_quest_done_ids(uid))$o$, $n$public.world_quest_done(uid, r ->> 'q')$n$], array[1]);

select pg_temp.yh_fixn('world_project_brief(uuid)', array[
  $o$  for x in select key from jsonb_each(public.world_project_rules() -> 'projects') loop
    if (x = 'f:' || coalesce(fac, '')) or (x like 'c:%' and public.world_project_member(p_uid, x)) then
      select array(select u from unnest(public.world_project_urgent(x, least(public.world_project_stage(x), 4), today)) u
                    where u = any (array(select jsonb_array_elements_text(public.world_project_rule(x) -> 'stages' -> least(public.world_project_stage(x), 4) -> 'gather')))) || urg into urg;
    end if;
  end loop;$o$,
  $n$  for x, v in select e.key, e.value from jsonb_each(public.world_project_rules() -> 'projects') e loop
    if (x = 'f:' || coalesce(fac, '')) or (x like 'c:%' and public.world_project_member(p_uid, x)) then
      stg := least(public.world_project_stage(x), 4);
      gat := array(select jsonb_array_elements_text(v -> 'stages' -> stg -> 'gather'));
      urg := array(select u from unnest(public.world_project_urgent(x, stg, today)) u where u = any (gat)) || urg;
    end if;
  end loop;$n$,
  $o$declare k text := public.world_project_at(p_uid);$o$,
  $n$declare k text := public.world_project_at(p_uid); v jsonb; stg int; gat text[];$n$
], array[1, 1]);

create or replace function public.world_project_urgent(p_key text, p_stage integer, p_day date) returns text[]
 language plpgsql immutable
as $f$
begin
  return array(select x from unnest(public.world_project_items(p_key, p_stage)) x
                order by md5(p_key || ':' || p_stage || ':' || p_day::text || ':' || x)
                limit (public.world_project_rules() -> 'urgent' ->> 'n')::int);
end $f$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203200000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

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


create table if not exists public.world_task_bases (
  owner_id uuid not null,
  k text not null,
  n int not null default 0,
  upto timestamptz not null,
  primary key (owner_id, k));
create table if not exists public.world_task_base_runs (
  owner_id uuid primary key,
  upto timestamptz not null);
alter table public.world_task_bases enable row level security;
alter table public.world_task_base_runs enable row level security;
revoke all on public.world_task_bases, public.world_task_base_runs from public, anon, authenticated;
grant select, insert, update, delete on public.world_task_bases, public.world_task_base_runs to service_role;
do $$
declare x text;
begin
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' loop
    execute format('grant select on public.world_task_bases to %I', x);
  end loop;
end $$;

create or replace function public.world_task_key(p_task jsonb, p_since timestamptz) returns text
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select md5(p_task::text || '|' || extract(epoch from p_since)::text) $f$;

create or replace function public.world_task_count(p_uid uuid, p_task jsonb, p_since timestamptz) returns int
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare b public.world_task_bases%rowtype;
begin
  if p_since is not null then
    select * into b from public.world_task_bases x where x.owner_id = p_uid and x.k = public.world_task_key(p_task, p_since);
  end if;
  if b.owner_id is null or b.upto <= p_since then return public.world_quest_task_count(p_uid, p_task, p_since); end if;
  if coalesce((p_task ->> 'distinct')::boolean, false) then
    return greatest(b.n, public.world_quest_task_count(p_uid, p_task, p_since));
  end if;
  return b.n + public.world_quest_task_count(p_uid, p_task, b.upto);
end $f$;
select pg_temp.yh_own('public.world_task_count(uuid, jsonb, timestamptz)', 'fn_owner_field');
select pg_temp.yh_share('public.world_task_count(uuid, jsonb, timestamptz)');

select pg_temp.yh_fixn('world_task_row', array[
  'else least((p_task ->> ''n'')::int, public.world_quest_task_count(p_uid, p_task, p_since)) end;',
  'else least((p_task ->> ''n'')::int, public.world_task_count(p_uid, p_task, p_since)) end;',
  'begin
  n := case when not p_live',
  'begin
  if current_setting(''yh.task_cap'', true) = ''1'' and p_since is not null then
    perform set_config(''yh.task_list'', coalesce(current_setting(''yh.task_list'', true), '''') || jsonb_build_array(p_task, extract(epoch from p_since))::text || '','', true);
  end if;
  n := case when not p_live'], array[1, 1]);

select pg_temp.yh_fixn('world_pending_clue_task', array[
  'public.world_quest_task_count(p_uid, t, coalesce(p.step_started_at, p.started_at))',
  'public.world_task_count(p_uid, t, coalesce(p.step_started_at, p.started_at))'], array[1]);

create or replace function public.world_task_base_tick(p_to timestamptz) returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare o record; l jsonb; x jsonb; t jsonb; s timestamptz; kk text; b public.world_task_bases%rowtype; fr timestamptz; ks text[]; nown int := 0; nfail int := 0; nb int := 0; ferr text;
  sub0 text := current_setting('request.jwt.claim.sub', true); cl0 text := current_setting('request.jwt.claims', true);
begin
  for o in
    select c.owner_id, r.upto from public.world_characters c left join public.world_task_base_runs r on r.owner_id = c.owner_id
     where r.upto is null or r.upto < p_to
  loop
    if not exists (select 1 from public.world_events e where e.actor_id = o.owner_id and e.created_at < p_to and e.created_at >= coalesce(o.upto, '-infinity'))
       and not exists (select 1 from public.world_expeditions e where e.owner_id = o.owner_id and e.status = 'done' and e.finished_at < p_to and e.finished_at >= coalesce(o.upto, '-infinity')) then
      continue;
    end if;
    begin
      perform set_config('request.jwt.claim.sub', o.owner_id::text, true);
      perform set_config('request.jwt.claims', jsonb_build_object('sub', o.owner_id, 'role', 'authenticated')::text, true);
      perform set_config('yh.task_list', '', true);
      perform set_config('yh.task_cap', '1', true);
      perform public.world_quest_board();
      perform set_config('yh.task_cap', '', true);
      l := ('[' || rtrim(coalesce(current_setting('yh.task_list', true), ''), ',') || ']')::jsonb;
      ks := '{}';
      for x in select distinct a.v from jsonb_array_elements(l) as a(v) loop
        t := x -> 0; s := to_timestamp((x ->> 1)::double precision); kk := public.world_task_key(t, s);
        ks := ks || kk;
        if s >= p_to then continue; end if;
        select * into b from public.world_task_bases z where z.owner_id = o.owner_id and z.k = kk;
        if b.owner_id is not null and b.upto >= p_to then continue; end if;
        fr := case when b.owner_id is null or b.upto < s then s else b.upto end;
        if coalesce((t ->> 'distinct')::boolean, false) then
          insert into public.world_task_bases as z (owner_id, k, n, upto) values (o.owner_id, kk, public.world_quest_task_count(o.owner_id, t, s), p_to)
          on conflict (owner_id, k) do update set n = greatest(z.n, excluded.n), upto = excluded.upto;
        else
          insert into public.world_task_bases as z (owner_id, k, n, upto)
          values (o.owner_id, kk, public.world_quest_task_count(o.owner_id, t, fr) - public.world_quest_task_count(o.owner_id, t, p_to), p_to)
          on conflict (owner_id, k) do update set n = z.n + excluded.n, upto = excluded.upto;
        end if;
        nb := nb + 1;
      end loop;
      delete from public.world_task_bases z where z.owner_id = o.owner_id and not (z.k = any (ks));
      insert into public.world_task_base_runs (owner_id, upto) values (o.owner_id, p_to)
      on conflict (owner_id) do update set upto = excluded.upto;
      nown := nown + 1;
    exception when others then
      nfail := nfail + 1; ferr := coalesce(ferr, sqlerrm);
    end;
  end loop;
  perform set_config('yh.task_cap', '', true);
  perform set_config('request.jwt.claim.sub', coalesce(sub0, ''), true);
  perform set_config('request.jwt.claims', coalesce(cl0, ''), true);
  return jsonb_strip_nulls(jsonb_build_object('owners', nown, 'failed', nfail, 'bases', nb, 'err', ferr));
end $f$;
revoke all on function public.world_task_base_tick(timestamptz) from public, anon, authenticated;

create or replace function public.world_events_keep_from(p_owner uuid)
 returns timestamptz language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare r jsonb := public.world_events_keep_rules(); d timestamptz := now() - make_interval(days => (public.world_events_keep_rules() ->> 'days')::int);
begin
  return least(d, coalesce((select x.upto from public.world_task_base_runs x where x.owner_id = p_owner),
    greatest(now() - make_interval(days => (r ->> 'max_days')::int),
      least(d,
          coalesce((select min(q.step_started_at) from public.world_quest_progress q where q.owner_id = p_owner and q.done_at is null), 'infinity'),
          coalesce((select max(q.done_at) from public.world_quest_progress q where q.owner_id = p_owner), 'infinity'),
          coalesce((select min(x.step_started_at) from public.world_quest_replays x where x.owner_id = p_owner), 'infinity'),
          coalesce((select min(f.step_started_at) from public.world_faction_progress f where f.owner_id = p_owner and (f.join_done_at is null or f.rank < 5)), 'infinity')))));
end $f$;

select pg_temp.yh_fixn('world_events_trim', array[
  'begin
  with keep_from as',
  'begin
  tk := public.world_task_base_tick(date_trunc(''minute'', now() - d));
  with keep_from as',
  'n int; g int; rl int; j int;',
  'n int; g int; rl int; j int; tk jsonb;',
  'return jsonb_build_object(''events'', n,',
  'return jsonb_build_object(''tasks'', tk, ''events'', n,'], array[1, 1, 1]);

select pg_temp.yh_fixn('world_character_purge', array[
  'delete from public.world_title_counts where owner_id = p_uid;',
  'delete from public.world_title_counts where owner_id = p_uid;
  delete from public.world_task_bases where owner_id = p_uid;
  delete from public.world_task_base_runs where owner_id = p_uid;'], array[1]);

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203210000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

do $$ begin
  if md5(pg_get_functiondef('public.world_field_snapshot()'::regprocedure)) <> '221f02303244ec5e11a9c2f16cd31f0f' then raise exception 'world_field_snapshot 모양이 예상과 다릅니다'; end if;
end $$;

CREATE OR REPLACE FUNCTION public.world_field_snapshot()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; r public.world_map_regions%rowtype;
  n public.world_exploration_nodes%rowtype; st int; mx int; theme text; weapon jsonb; chap text; svj jsonb; svp int; v_lean boolean := current_setting('yh.field_lean', true) = '1'; o jsonb;
BEGIN
  IF uid IS NULL THEN RAISE EXCEPTION '로그인이 필요합니다.'; END IF;
  PERFORM public.world_death_sweep();
  SELECT * INTO c FROM public.world_characters WHERE owner_id = uid;
  IF NOT FOUND THEN RAISE EXCEPTION '캐릭터를 먼저 만드세요.'; END IF;
  r := public.world_field_region(c.location);
  svj := CASE WHEN v_lean THEN NULL ELSE public.world_field_survey(uid, r.region_id) END; svp := coalesce((svj ->> 'pct')::int, 0);
  SELECT * INTO n FROM public.world_exploration_nodes WHERE node_id = c.current_exploration_node_id AND region_id = r.region_id;
  IF n.node_id IS NULL THEN
    SELECT * INTO n FROM public.world_exploration_nodes WHERE region_id = r.region_id AND hierarchy_level = 1 LIMIT 1;
  END IF;
  st := public.world_stamina_now(c.stamina, c.stamina_at, c.level); mx := public.world_stamina_max(c.level);
  SELECT t.theme INTO theme FROM public.world_region_theme t WHERE t.region_id = r.region_id;
  SELECT jsonb_build_object('item_id', i.item_id, 'name', i.item_name, 'type', coalesce(i.equipment_traits ->> 'weapon_type', 'melee'),
      'power', round(coalesce((i.equipment_traits ->> 'power')::numeric, 0), 1))
    INTO weapon FROM public.world_character_equipment e JOIN public.world_item_catalog i ON i.item_id = e.item_id
    WHERE e.owner_id = uid AND e.slot = 'weapon';
  chap := CASE WHEN v_lean THEN NULL ELSE public.world_story_current(uid) END;
  o := jsonb_build_object(
    'region', CASE WHEN v_lean THEN NULL ELSE jsonb_build_object('region_id', r.region_id, 'region_name', r.region_name, 'territory_name', r.territory_name,
      'faction_id', r.control_faction_id, 'faction_name', r.faction_control, 'danger', r.danger_level, 'min_level', r.min_level,
      'safe', r.is_safe_zone, 'shop_name', r.shop_name, 'has_stable', r.has_stable OR public.world_weak_lift(uid, r.region_id, 'stable'), 'weak', public.world_weak_view(uid, r.region_id), 'project', public.world_project_brief(uid), 'regular', public.world_regular_brief(uid), 'theme', theme, 'description', r.description,
      'rest_spot_name', r.rest_spot_name, 'rest_spot_type', r.rest_spot_type, 'rest_fee', r.rest_fee, 'rest_quality', coalesce(r.rest_quality, 1)) END,
    'stamina', jsonb_build_object('now', st, 'max', mx, 'per_seconds', 900,
      'next_at', CASE WHEN st >= mx THEN NULL ELSE c.stamina_at + make_interval(secs => (floor(greatest(0, extract(epoch FROM now() - c.stamina_at)) / 900)::int + 1) * 900) END),
    'gear_warn', (SELECT coalesce(jsonb_agg(jsonb_build_object('slot', ge.slot, 'name', gi.item_name, 'dur', gd.durability, 'max', public.world_item_max_durability(ge.item_id))), '[]'::jsonb)
      FROM public.world_character_equipment ge JOIN public.world_item_catalog gi ON gi.item_id = ge.item_id
      JOIN public.world_item_durability gd ON gd.owner_id = ge.owner_id AND gd.item_id = ge.item_id
      WHERE ge.owner_id = uid AND gd.durability * 4 < public.world_item_max_durability(ge.item_id)),
    'weapon', coalesce(weapon, jsonb_build_object('item_id', NULL, 'name', '맨손', 'type', 'melee', 'power', 2)),
    'node', jsonb_build_object('node_id', n.node_id, 'name', n.node_name, 'level', n.hierarchy_level, 'depth', n.hierarchy_level - 1,
      'description', n.description, 'min_level', n.min_level, 'parent_id', n.parent_node_id),
    'path', CASE WHEN v_lean THEN NULL ELSE (WITH RECURSIVE up AS (SELECT x.node_id, x.node_name, x.parent_node_id, x.hierarchy_level FROM public.world_exploration_nodes x WHERE x.node_id = n.node_id
               UNION ALL SELECT y.node_id, y.node_name, y.parent_node_id, y.hierarchy_level FROM public.world_exploration_nodes y JOIN up ON y.node_id = up.parent_node_id)
             SELECT coalesce(jsonb_agg(jsonb_build_object('node_id', node_id, 'name', node_name, 'level', hierarchy_level) ORDER BY hierarchy_level), '[]'::jsonb) FROM up) END,
    'nodes', CASE WHEN v_lean THEN NULL ELSE (SELECT coalesce(jsonb_agg(jsonb_build_object('node_id', x.node_id, 'name', x.node_name, 'level', x.hierarchy_level,
        'parent_id', x.parent_node_id, 'min_level', x.min_level, 'here', x.node_id = n.node_id,
        'paths_total', (SELECT count(*) FROM public.world_exploration_nodes z WHERE z.parent_node_id = x.node_id),
        'paths_found', (SELECT count(*) FROM public.world_exploration_nodes z JOIN public.world_exploration_discoveries d ON d.node_id = z.node_id AND d.owner_id = uid WHERE z.parent_node_id = x.node_id),
        'spots_total', (SELECT count(*) FROM public.world_gathering_spots s WHERE s.node_id = x.node_id AND s.active),
        'spots_found', (SELECT count(*) FROM public.world_gathering_spots s JOIN public.world_gathering_discoveries d ON d.spot_id = s.spot_id AND d.owner_id = uid WHERE s.node_id = x.node_id))
        ORDER BY x.hierarchy_level, x.sort_order, x.node_name), '[]'::jsonb)
      FROM public.world_exploration_nodes x
      WHERE x.region_id = r.region_id AND (x.hierarchy_level = 1 OR EXISTS (SELECT 1 FROM public.world_exploration_discoveries d WHERE d.owner_id = uid AND d.node_id = x.node_id))) END,
    'spots', (SELECT coalesce(jsonb_agg(jsonb_build_object('spot_id', s.spot_id, 'name', s.spot_name, 'category', s.category, 'min_level', s.min_level,
        'items', (SELECT jsonb_agg(DISTINCT x) FROM unnest(s.loot_items) x), 'gather_count', d.gather_count,
        'ready_at', CASE WHEN d.last_gathered_at IS NOT NULL AND d.last_gathered_at > now() - interval '5 minutes' THEN d.last_gathered_at + interval '5 minutes' END)
        ORDER BY s.spot_name), '[]'::jsonb)
      FROM public.world_gathering_spots s JOIN public.world_gathering_discoveries d ON d.spot_id = s.spot_id AND d.owner_id = uid
      WHERE s.node_id = n.node_id AND s.active),
    'meisho', CASE WHEN v_lean THEN NULL ELSE public.world_meisho_field(uid, r.region_id, n.node_id) END,
    'hidden_spots', CASE WHEN v_lean THEN NULL ELSE (SELECT count(*) FROM public.world_gathering_spots s WHERE s.node_id = n.node_id AND s.active
      AND NOT EXISTS (SELECT 1 FROM public.world_gathering_discoveries d WHERE d.owner_id = uid AND d.spot_id = s.spot_id)) END,
    'hidden_paths', CASE WHEN v_lean THEN NULL ELSE (SELECT count(*) FROM public.world_exploration_nodes z WHERE z.parent_node_id = n.node_id
      AND NOT EXISTS (SELECT 1 FROM public.world_exploration_discoveries d WHERE d.owner_id = uid AND d.node_id = z.node_id)) END,
    'overflow', (SELECT coalesce(sum(o.qty), 0) FROM public.world_overflow_items o WHERE o.owner_id = uid),
    'trail', (SELECT jsonb_build_object('expires_at', max(t.expires_at)) FROM public.world_hidden_trails t
      WHERE t.region_id = r.region_id AND t.expires_at > now() AND (t.owner_id = uid OR t.owner_id IN (SELECT pm.owner_id FROM public.world_party_members pm
      JOIN public.world_party_members me ON me.party_id = pm.party_id WHERE me.owner_id = uid)) HAVING max(t.expires_at) IS NOT NULL),
      'survey', svj,
    'battle', public.world_field_battle_view(uid),
    'story_here', CASE WHEN v_lean THEN NULL ELSE (SELECT coalesce(jsonb_agg(jsonb_build_object('clue_id', k.clue_id, 'chapter', ch.title)), '[]'::jsonb)
      FROM public.world_story_clues k JOIN public.world_story_chapters ch ON ch.chapter_id = k.chapter_id
      WHERE k.chapter_id = chap AND k.region_id = r.region_id AND c.level >= ch.min_level
        AND NOT EXISTS (SELECT 1 FROM public.world_case_progress p WHERE p.owner_id = uid AND p.case_id = k.chapter_id
                        AND p.clues @> jsonb_build_array(jsonb_build_object('id', k.clue_id)))) END,
    'corpses', CASE WHEN v_lean THEN NULL ELSE (SELECT coalesce(jsonb_agg(jsonb_build_object('corpse_id', k.corpse_id, 'character_name', k.character_name, 'died_at', k.died_at,
        'death_reason', k.death_reason, 'items_left', (SELECT coalesce(sum(v::text::int), 0) FROM jsonb_each(k.items) e(kk, v)) + CASE WHEN k.gil > 0 THEN 1 ELSE 0 END,
        'can_respect', k.owner_id <> uid AND NOT (uid = ANY (k.respects))) ORDER BY k.died_at DESC), '[]'::jsonb)
      FROM public.world_corpses k WHERE k.location = c.location AND k.died_at > now() - interval '7 days') END,
    'monsters', CASE WHEN v_lean THEN NULL ELSE (SELECT coalesce(jsonb_agg(CASE WHEN x.owner_id IS NOT NULL OR sv.p >= (CASE WHEN m.role = 'guardian' THEN 70 ELSE 30 END)
        THEN jsonb_build_object('name', m.monster_name, 'type', m.monster_type, 'mechanic', m.mechanic_key, 'kind', m.kind, 'kind_name', k.kind_name, 'role', m.role,
          'min_level', m.min_level, 'max_level', m.max_level, 'revealed', true)
        ELSE jsonb_build_object('name', '???', 'kind_name', k.kind_name, 'role', m.role, 'revealed', false, 'need', CASE WHEN m.role = 'guardian' THEN 70 ELSE 30 END) END
        ORDER BY m.role DESC, m.min_level), '[]'::jsonb)
      FROM public.world_region_monsters m LEFT JOIN public.world_monster_kinds k ON k.kind_key = m.kind
      LEFT JOIN public.world_monster_codex x ON x.owner_id = uid AND x.monster_id = m.monster_id
      CROSS JOIN (SELECT svp AS p) sv
      WHERE m.region_id = r.region_id AND m.role <> 'raider') END,
    'lore', CASE WHEN v_lean THEN NULL ELSE (SELECT jsonb_build_object('pct', sv.p,
        'gather', CASE WHEN sv.p >= 30 THEN (SELECT coalesce(jsonb_agg(DISTINCT li), '[]'::jsonb) FROM public.world_gathering_spots gs JOIN public.world_exploration_nodes gn ON gn.node_id = gs.node_id, unnest(gs.loot_items) li WHERE gn.region_id = r.region_id AND gs.active) END,
        'drops', CASE WHEN sv.p >= 70 THEN (SELECT coalesce(jsonb_agg(DISTINCT dd.key), '[]'::jsonb) FROM public.world_region_monsters dm, jsonb_each(coalesce(dm.drops, '{}'::jsonb)) dd WHERE dm.region_id = r.region_id AND dm.role <> 'raider') END,
        'rare', CASE WHEN sv.p >= 100 THEN (SELECT coalesce(jsonb_agg(si), '[]'::jsonb) FROM public.world_region_profiles rp, unnest(rp.signature_items) si WHERE rp.region_id = r.region_id AND si NOT IN ('courier_token', 'spirit_compass')) END)
      FROM (SELECT svp AS p) sv) END,
    'infl', CASE WHEN v_lean THEN NULL ELSE public.world_influence_mine(uid, r.region_id, c.major_faction_id) END,
    'recent', (SELECT coalesce(jsonb_agg(jsonb_build_object('content', e.content, 'kind', coalesce(e.payload ->> 'outcome', e.event_type), 'at', e.created_at) ORDER BY e.created_at DESC), '[]'::jsonb)
      FROM (SELECT * FROM public.world_events e WHERE e.actor_id = uid AND e.event_type IN ('explore', 'gather', 'combat', 'battle_lost', 'battle_fled')
              AND e.created_at > now() - interval '1 day' ORDER BY e.created_at DESC LIMIT 12) e)
  );
  IF v_lean THEN
    RETURN o - array['region','path','nodes','meisho','hidden_spots','hidden_paths','story_here','corpses','monsters','lore','infl','survey'] || jsonb_build_object('lean', true, 'place', r.region_id || ':' || coalesce(n.node_id::text, ''));
  END IF;
  RETURN o;
END $function$;

drop function if exists public.world_me(boolean, boolean, boolean);
create or replace function public.world_me(p_hud boolean default true, p_field boolean default false, p_inv boolean default false, p_lean boolean default false)
 returns jsonb language plpgsql set search_path to ''
as $function$
declare c jsonb; h jsonb; f jsonb; i jsonb;
begin
  select to_jsonb(x) into c from public.world_characters x where x.owner_id = auth.uid();
  if c is null then return jsonb_build_object('character', null); end if;
  if p_hud then begin h := public.world_hud_snapshot(); exception when others then h := null; end; end if;
  if p_field then
    perform set_config('yh.field_lean', case when p_lean then '1' else '' end, true);
    begin f := public.world_field_snapshot(); exception when others then f := null; end;
    perform set_config('yh.field_lean', '', true);
  end if;
  if p_inv then begin i := public.world_inventory_state(); exception when others then i := null; end; end if;
  return jsonb_build_object('character', c, 'hud', h, 'field', f, 'inv', i);
end $function$;
revoke all on function public.world_me(boolean, boolean, boolean, boolean) from public, anon;
grant execute on function public.world_me(boolean, boolean, boolean, boolean) to authenticated, service_role;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203220000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

create or replace function public.world_region_gated(p_region text, p_territory text) returns boolean
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare d jsonb := public.world_domain_rules() -> coalesce(p_territory, '');
begin
  return d is not null and (d ? 'open_chapter' or d ? 'open_quest' or coalesce(d -> 'regions', '{}'::jsonb) ? p_region);
end $f$;
revoke all on function public.world_region_gated(text, text) from public, anon;
grant execute on function public.world_region_gated(text, text) to authenticated, service_role;

create or replace function public.world_map_static_rows(p_ids text[] default null) returns table(region_id text, territory_id text, gated boolean, o integer, j jsonb)
 language sql stable set search_path to 'pg_catalog', 'public'
as $f$
  select r.region_id, r.territory_id, public.world_region_gated(r.region_id, r.territory_id), r.o,
   jsonb_build_object('region_id',r.region_id,'territory_id',r.territory_id,'territory_name',r.territory_name,'region_name',r.region_name,'region_type',r.region_type,'danger_level',r.danger_level,'min_level',r.min_level,
   'travel_from',r.travel_from,'gather_nodes',r.gather_nodes,'faction_control',r.faction_control,'is_starting_area',r.is_starting_area,'world_x',r.world_x,'world_y',r.world_y,'elevation',r.elevation,'terrain_cost',r.terrain_cost,'rest_spot_type',r.rest_spot_type,'rest_spot_name',r.rest_spot_name,'rest_quality',r.rest_quality,'rest_fee',r.rest_fee,'rest_risk',r.rest_risk,
   'monsters',coalesce((select jsonb_agg(jsonb_build_object('monster_id',m.monster_id,'monster_name',m.monster_name,'min_level',m.min_level,'max_level',m.max_level,'description',m.description,'hp',m.hp,'attack_power',m.attack_power) order by m.min_level) from public.world_region_monsters m where m.region_id=r.region_id),'[]'::jsonb))
    from (select x.*, (row_number() over (order by x.territory_id, x.world_y, x.world_x))::int o from public.world_map_regions x where x.active) r
   where p_ids is null or r.region_id = any(p_ids)
$f$;
revoke all on function public.world_map_static_rows(text[]) from public, anon;
grant execute on function public.world_map_static_rows(text[]) to authenticated, service_role;

create or replace function public.world_static_map() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare g_ids text[] := array(select x.region_id from public.world_map_static_rows() x where x.gated);
begin
  return jsonb_build_object('regions', coalesce((select jsonb_agg(x.j || jsonb_build_object('o', x.o, 'travel_from', array(select t from jsonb_array_elements_text(x.j -> 'travel_from') t where t <> all(g_ids))) order by x.o)
    from public.world_map_static_rows() x where not x.gated), '[]'::jsonb));
end $f$;
revoke all on function public.world_static_map() from public, anon, authenticated;

create or replace function public.world_map_me() returns jsonb
 language plpgsql stable set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid:=public.fn_owner_auth_uid(); c public.world_characters%rowtype; current_region text; shut text[]; hide text[]; reach text[]; prof jsonb; care jsonb; extra jsonb; tf jsonb; vg text[];
 fam jsonb := public.world_travel_rules() -> 'fam';
begin
 if uid is null then raise exception '로그인이 필요합니다.'; end if;
 select * into c from public.world_characters where owner_id=uid;
 select region_id into current_region from public.world_map_regions where region_name=c.location or region_id=c.location or (c.location in ('야행국 본부 · 정청','야행국 본부 정청','본부 로비') and region_id='hq_yard') limit 1;
 shut := public.world_domain_shut();
 hide := coalesce((select array_agg(x.region_id) from public.world_map_regions x where x.territory_id = any(shut)), '{}') || public.world_region_shut();
 reach := coalesce((select x.travel_from from public.world_map_regions x where x.region_id=current_region),'{}');
 select coalesce(jsonb_object_agg(r.region_id, jsonb_build_object(
   'description',CASE WHEN (v.n>0 OR r.region_id=current_region) THEN r.description ELSE '미답사 지역. 직접 방문하면 상세 정보가 공개됩니다.' END,
   'biome_name',CASE WHEN (v.n>0 OR r.region_id=current_region) THEN p.biome_name ELSE '미확인 지형' END,
   'visual_identity',CASE WHEN (v.n>0 OR r.region_id=current_region) THEN p.visual_identity ELSE NULL END,
   'survival_hazard',CASE WHEN v.n>=2 THEN p.survival_hazard ELSE NULL END,
   'signature_resources',CASE WHEN v.n>=2 THEN to_jsonb(p.signature_resources) ELSE '[]'::jsonb END,
   'signature_items',CASE WHEN coalesce(i.investigations_completed,0)>0 THEN to_jsonb(p.signature_items) ELSE '[]'::jsonb END,
   'signature_clue',CASE WHEN v.n>=3 THEN p.signature_clue ELSE NULL END,
   'signature_event',CASE WHEN (v.n>0 OR r.region_id=current_region) THEN p.signature_event ELSE '미확인 사건 기록' END,
   'faction_style',CASE WHEN v.n>=2 THEN p.faction_style ELSE '현지 세력 미확인' END,
   'visits',v.n,
   'travel_discount',least((fam ->> 'cap')::numeric / 100, v.n * (fam ->> 'per')::numeric / 100))) filter (where v.n>0 or r.region_id=current_region or coalesce(i.investigations_completed,0)>0), '{}'::jsonb),
   coalesce(jsonb_object_agg(r.region_id, public.world_care_map(r.region_id)) filter (where public.world_care_map(r.region_id) is not null), '{}'::jsonb)
   into prof, care
   from public.world_map_regions r
   left join public.world_region_intel i on i.owner_id=uid and i.region_id=r.region_id
   left join public.world_region_profiles p on p.region_id=r.region_id
   cross join lateral (select coalesce(i.visits,0) n) v
  where r.active and not (coalesce(r.territory_id, '') = any(shut)) and not (r.region_id = any(hide));
 vg := array(select r.region_id from public.world_map_regions r where r.active and public.world_region_gated(r.region_id, r.territory_id) and not (coalesce(r.territory_id, '') = any(shut)) and not (r.region_id = any(hide)));
 extra := '[]'::jsonb; tf := '{}'::jsonb;
 if cardinality(vg) > 0 then
   select coalesce(jsonb_agg(x.j || jsonb_build_object('o', x.o, 'travel_from', array(select t from jsonb_array_elements_text(x.j -> 'travel_from') t where t <> all(hide)))), '[]'::jsonb)
     into extra from public.world_map_static_rows(vg) x;
   select coalesce(jsonb_object_agg(r.region_id, array(select t from unnest(r.travel_from) t where t <> all(hide))), '{}'::jsonb) into tf
     from public.world_map_regions r
    where r.active and r.travel_from && vg and not (r.region_id = any(vg)) and not (coalesce(r.territory_id, '') = any(shut)) and not (r.region_id = any(hide));
 end if;
 return jsonb_build_object('extra',extra,'tf',tf,'location',c.location,'level',c.level,'major_faction_id',c.major_faction_id,'faction_reputation',c.faction_reputation,'current_region_id',current_region,
   'shut',to_jsonb(shut),'hide',to_jsonb(hide),'reach',to_jsonb(reach),'prof',prof,'care',care,
   'ph',jsonb_build_object('description','미답사 지역. 직접 방문하면 상세 정보가 공개됩니다.','biome_name','미확인 지형','visual_identity',null,'survival_hazard',null,'signature_resources','[]'::jsonb,'signature_items','[]'::jsonb,'signature_clue',null,'signature_event','미확인 사건 기록','faction_style','현지 세력 미확인','visits',0,'travel_discount',least((fam ->> 'cap')::numeric / 100, 0)));
end $f$;
revoke all on function public.world_map_me() from public, anon;
grant execute on function public.world_map_me() to authenticated, service_role;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203230000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

create or replace function public.world_static_titles() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
begin
  return jsonb_build_object('titles', coalesce((select jsonb_agg(jsonb_build_object('key', tc.title_key, 'hidden', false, 'category', coalesce(tc.category, '기타'), 'icon', tc.icon, 'grade', tc.grade,
      'name', tc.title_name, 'description', tc.description, 'condition', tc.condition_text, 'bonus', tc.bonus, 'o', tc.sort) order by tc.sort, tc.title_key)
    from public.world_title_catalog tc
   where tc.active and not tc.hidden and coalesce(tc.category, '') not in ('운영', '레거시') and not tc.retired), '[]'::jsonb));
end $f$;
revoke all on function public.world_static_titles() from public, anon, authenticated;

create or replace function public.world_title_me() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := public.fn_owner_auth_uid(); out jsonb; disp text; prog jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select profile ->> 'title' into disp from public.world_characters where owner_id = uid;
  prog := public.world_title_progress_all(uid);
  select jsonb_build_object(
    'earned_count', count(*) filter (where ct.owner_id is not null),
    'equipped_count', count(*) filter (where ct.owner_id is not null and ct.is_equipped),
    'max_equipped', 3, 'display', disp, 'preset_slots', public.world_title_preset_slots(uid),
    'preset_unlocks', (select jsonb_agg(jsonb_build_object('name', tc.title_name, 'condition', tc.condition_text, 'earned', exists (select 1 from public.world_character_titles x where x.owner_id = uid and x.title_key = tc.title_key)) order by tc.sort) from public.world_title_catalog tc where tc.title_key in ('commission_50', 'gather_500', 'craft_200')),
    'presets', (select coalesce(jsonb_agg(jsonb_build_object('slot', p.slot, 'name', p.name, 'titles', p.titles, 'display', p.display) order by p.slot), '[]'::jsonb) from public.world_title_presets p where p.owner_id = uid),
    'total', count(*), 'visible_total', count(*) filter (where not tc.hidden), 'hidden_total', count(*) filter (where tc.hidden),
    'hidden_earned', count(*) filter (where tc.hidden and ct.owner_id is not null),
    'mine', coalesce(jsonb_object_agg(tc.title_key, jsonb_build_object('new', ct.seen_at is null, 'earned_at', ct.earned_at, 'equipped', coalesce(ct.is_equipped, false))) filter (where ct.owner_id is not null and s.st), '{}'::jsonb),
    'prog', coalesce(jsonb_object_agg(tc.title_key, prog -> tc.title_key) filter (where ct.owner_id is null and s.st and prog ? tc.title_key), '{}'::jsonb),
    'hph', jsonb_build_object('hidden', true, 'name', '숨겨진 칭호', 'description', '어떤 조건으로 얻는지 알려지지 않았습니다.', 'condition', '???', 'bonus', null, 'progress', null, 'earned', false, 'new', false, 'earned_at', null, 'equipped', false),
    'hid', coalesce(jsonb_agg(jsonb_build_object('key', tc.title_key, 'category', coalesce(tc.category, '기타'), 'icon', tc.icon, 'grade', tc.grade, 'o', tc.sort) order by tc.sort, tc.title_key) filter (where not s.st and tc.hidden and ct.owner_id is null), '[]'::jsonb),
    'extra', coalesce(jsonb_agg(jsonb_build_object(
      'key', tc.title_key, 'hidden', tc.hidden, 'category', coalesce(tc.category, '기타'), 'icon', tc.icon, 'grade', tc.grade,
      'name', tc.title_name, 'description', tc.description, 'condition', tc.condition_text, 'bonus', tc.bonus,
      'progress', case when ct.owner_id is null and not tc.hidden then prog -> tc.title_key end,
      'earned', ct.owner_id is not null, 'new', ct.owner_id is not null and ct.seen_at is null, 'earned_at', ct.earned_at,
      'equipped', coalesce(ct.is_equipped, false), 'o', tc.sort) order by tc.sort, tc.title_key) filter (where not s.st and not (tc.hidden and ct.owner_id is null)), '[]'::jsonb))
  into out
  from public.world_title_catalog tc left join public.world_character_titles ct on ct.title_key = tc.title_key and ct.owner_id = uid
  cross join lateral (select (not tc.hidden and coalesce(tc.category, '') not in ('운영', '레거시') and not tc.retired) st) s
  where tc.active and ((coalesce(tc.category, '') not in ('운영', '레거시') and not tc.retired) or ct.owner_id is not null);
  return out;
end $f$;
revoke all on function public.world_title_me() from public, anon;
grant execute on function public.world_title_me() to authenticated, service_role;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203240000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

create or replace function public.world_title_progress_all(p_owner uuid) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare ks text[] := '{}'; vs jsonb[] := '{}'; g record; p jsonb;
begin
  for g in
    select case when tc.rule ? 'ev' or tc.rule ? 'distinct' or (tc.rule ?| array['spar','yohwa','lantern','trade','regular','realm_bond','project','mentor','home','tourney','raid','codex','skill'] and tc.rule ? 'n' and not tc.rule ?| array['all','max'])
                then tc.rule - 'n' else tc.rule || jsonb_build_object('_k', tc.title_key) end as base,
           max(coalesce((tc.rule ->> 'n')::numeric, 1)) as top, array_agg(tc.title_key) keys, array_agg(coalesce((tc.rule ->> 'n')::numeric, 1)) ns, bool_or(tc.rule ? 'ev' or tc.rule ? 'distinct') ev
      from public.world_title_catalog tc
     where tc.active and not tc.hidden and tc.rule is not null
       and not exists (select 1 from public.world_character_titles ct where ct.owner_id = p_owner and ct.title_key = tc.title_key)
     group by 1
  loop
    if cardinality(g.keys) = 1 and not g.ev then
      ks := ks || g.keys[1]; vs := vs || public.world_title_rule_progress(p_owner, (g.base - '_k') || jsonb_build_object('n', g.top));
      continue;
    end if;
    p := public.world_title_rule_progress(p_owner, g.base || jsonb_build_object('n', g.top));
    for i in 1 .. array_length(g.keys, 1) loop
      ks := ks || g.keys[i]; vs := vs || case when p is null then 'null'::jsonb else jsonb_build_object('cur', least(coalesce((p ->> 'cur')::numeric, 0), g.ns[i]), 'need', g.ns[i]) end;
    end loop;
  end loop;
  return coalesce((select jsonb_object_agg(k, v) from unnest(ks, vs) x(k, v)), '{}'::jsonb);
end $f$;

create or replace function public.world_raid_rule_count(p_owner uuid, p_rule jsonb) returns numeric
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
#variable_conflict use_column
declare rk text := p_rule ->> 'raid'; v numeric;
begin
  if rk = 'join' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'world' and r.boss_key = 'shadow' and m.acts > 0);
  elsif rk = 'win' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'world' and r.boss_key = 'shadow' and r.status = 'won' and m.acts > 0);
  elsif rk = 'top' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.status = 'won' and r.kind = 'world' and r.boss_key = 'shadow' and coalesce((m.reward ->> 'top')::boolean, false));
  elsif rk = 'neol_win' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol' and r.status = 'won' and m.acts > 0 and coalesce((m.reward ->> 'share')::numeric, 0) >= 1);
  elsif rk = 'neol_w' then v := (select sum(coalesce((m.reward -> 'nc' ->> 'w')::int, 0)) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol');
  elsif rk = 'neol_d' then v := (select sum(coalesce((m.reward -> 'nc' ->> 'd')::int, 0)) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol');
  elsif rk = 'neol_c' then v := (select sum(coalesce((m.reward -> 'nc' ->> 'c')::int, 0)) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol');
  elsif rk = 'neol_e' then v := (select sum(coalesce((m.reward -> 'nc' ->> 'e')::int, 0)) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol');
  elsif rk = 'both' then v := least(
      (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'world' and r.boss_key = 'shadow' and r.status = 'won' and m.acts > 0),
      (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol' and r.status = 'won' and m.acts > 0));
  elsif rk = 'heal' then v := (select sum(m.heal) from public.world_raid_members m where m.owner_id = p_owner);
  elsif rk = 'coop' then v := (select sum(m.coop) from public.world_raid_members m where m.owner_id = p_owner);
  elsif rk = 'final' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'final' and r.status = 'won' and m.acts > 0);
  elsif rk = 'final_solo' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'final' and r.status = 'won'
                             and (select count(*) from public.world_raid_members y where y.raid_id = r.raid_id) = 1);
  elsif rk = 'final_full' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'final' and r.status = 'won'
                             and (select count(*) from public.world_raid_members y where y.raid_id = r.raid_id) >= 4);
  elsif rk = 'low' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'world' and r.boss_key = 'shadow' and r.status = 'won' and m.level <= 15 and m.acts > 0);
  elsif rk = 'revenge' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.status = 'won' and coalesce((m.reward ->> 'revenge')::boolean, false));
  elsif rk = 'fall' then v := (select sum(m.falls) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.status = 'won');
  end if;
  return coalesce(v, 0);
end $f$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203250000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

create or replace function public.world_quest_journal() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $yhqj$

declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; q record; out jsonb := '[]'::jsonb; arr jsonb[] := '{}';
  here_id text; ok boolean; after_ok boolean; gate_ok boolean := true; a text; nsteps int; done boolean; stp int; status text; st jsonb; hidden int := 0; dn text[]; hbs jsonb[] := '{}'; vis text[] := '{}'; hb jsonb; allq text[]; prog text[]; avl text[];
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  select region_id into here_id from public.world_map_regions where region_name = c.location limit 1;
  dn := public.world_quest_done_ids(uid);
  allq := array(select w.quest_id from public.world_quests w);
  prog := array(select g2.quest_id from public.world_quest_progress g2 where g2.owner_id = uid and g2.step >= 1);
  avl := array(select w.quest_id from public.world_quests w where w.active and c.level >= w.min_level and w.after <@ dn
                  and (w.job_key is null or w.job_key = c.job_key) and (w.faction_key is null or w.faction_key = c.faction_key)
                  and (w.open_req is null or public.world_quest_gate_ok(w.open_req)));
  for q in select x.*, g.step gstep, g.done_at, m.region_name, coalesce(sn.n, 0)::int nst, sn.sc
             from public.world_quests x left join public.world_quest_progress g on g.quest_id = x.quest_id and g.owner_id = uid
             left join public.world_map_regions m on m.region_id = x.region_id
             left join (select s.quest_id, count(*) n, jsonb_agg(jsonb_build_array(s.step, s.title, s.goal) order by s.step) sc from public.world_quest_steps s group by s.quest_id) sn on sn.quest_id = x.quest_id
            where x.active and (x.job_key is null or x.job_key = c.job_key) and (x.faction_key is null or x.faction_key = c.faction_key) order by (x.kind = 'main') desc, x.min_level, x.sort, x.quest_id loop
    nsteps := q.nst;
    done := q.quest_id = any (dn);
    stp := case when done then nsteps else least(coalesce(q.gstep, 0), nsteps) end;
    st := null;
    if done then status := 'done';
    elsif stp >= 1 then
      status := 'active';
      if stp < nsteps then st := public.world_quest_step_state(uid, q.quest_id); end if;
    else
      ok := c.level >= q.min_level; after_ok := q.after <@ dn;
      if not after_ok and q.kind <> 'main' then
        if coalesce(q.cat, '') like '외전·%' then continue; end if;
        if c.level < q.min_level or not (q.open_req is null or public.world_quest_gate_ok(q.open_req)) or exists (
            select 1 from unnest(q.after) p
             where p = any (allq) and not p = any (dn) and not p = any (prog) and not p = any (avl)) then
          hidden := hidden + 1; hbs := hbs || jsonb_build_object('a', (select x from unnest(q.after) x where not x = any (dn) limit 1), 'cat', q.cat);
          continue;
        end if;
        arr := arr || jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'min_level', q.min_level, 'status', 'locked', 'locked_reason', 'after',
          'after_q', (select jsonb_build_object('id', w.quest_id, 'title', w.title, 'region', m2.region_name, 'lv', w.min_level)
            from public.world_quests w left join public.world_map_regions m2 on m2.region_id = w.region_id
           where w.quest_id = (select x from unnest(q.after) x where not x = any (dn) limit 1)));
        continue;
      end if;
      gate_ok := q.open_req is null or public.world_quest_gate_ok(q.open_req);
      status := case when ok and after_ok and gate_ok then 'available' else 'locked' end;
      if status = 'available' then st := public.world_quest_step_state(uid, q.quest_id); end if;
    end if;
    if status <> 'done' then vis := vis || q.quest_id::text; end if;
    arr := arr || jsonb_build_object('quest_id', q.quest_id, 'kind', q.kind, 'cat', q.cat, 'title', q.title, 'summary', q.summary,
      'region_id', q.region_id, 'region_name', q.region_name, 'min_level', q.min_level, 'chapter_id', q.chapter_id,
      'status', status, 'locked_reason', case when status = 'locked' then case when c.level < q.min_level then 'level' when not gate_ok then 'project' else 'after' end end,
      'open_text', case when status = 'locked' and not gate_ok then public.world_quest_gate_text(q.open_req) end,
      'step', stp, 'steps', nsteps, 'done_at', q.done_at, 'here', q.region_id = here_id,
      'has_epilogue', q.kind = 'main' and done and jsonb_array_length(coalesce(q.epilogue, '[]'::jsonb)) > 0,
      'scenes', (select coalesce(jsonb_agg(jsonb_build_object('step', (e ->> 0)::int, 'title', e -> 1,
                   'goal', case when (e ->> 0)::int <= stp + 1 then e -> 2 else 'null'::jsonb end, 'done', (e ->> 0)::int <= stp) order by k), '[]'::jsonb)
                   from jsonb_array_elements(q.sc) with ordinality t(e, k)),
      'cur', case when st is not null then st - 'title' end,
      'replay', case when done then (select jsonb_build_object('step', rp.step, 'cur', public.world_quest_step_state(uid, q.quest_id) - 'title')
      from public.world_quest_replays rp where rp.owner_id = uid and rp.quest_id = q.quest_id) end);
  end loop;
  out := to_jsonb(arr);
  select coalesce(jsonb_agg(jsonb_build_object('quest_id', g.a, 'title', wq.title, 'n', g.n, 'cats', to_jsonb(g.cats)) order by wq.min_level, g.a), '[]'::jsonb) into hb
    from (select h ->> 'a' a, count(*) n, array_agg(distinct coalesce(nullif(h ->> 'cat', ''), '보조')) cats
            from unnest(hbs) h where h ->> 'a' = any (vis) group by 1) g
    join public.world_quests wq on wq.quest_id = g.a;
  return jsonb_build_object('quests', out, 'hidden', hidden, 'hidden_by', hb, 'here_id', here_id, 'level', c.level);
end 
$yhqj$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203260000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

create or replace function public.world_minute_tick() returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare o jsonb := '{}'::jsonb;
begin
  begin perform public.world_feast_tick(); o := o || '{"feast":true}';
  exception when others then o := o || jsonb_build_object('feast', sqlerrm); end;
  begin o := o || jsonb_build_object('tourney', public.world_tourney_tick());
  exception when others then o := o || jsonb_build_object('tourney', sqlerrm); end;
  return o;
end $f$;
revoke all on function public.world_minute_tick() from public, anon, authenticated;

select cron.unschedule('yh-feast') where exists (select 1 from cron.job where jobname = 'yh-feast');
select cron.unschedule('yh-tourney') where exists (select 1 from cron.job where jobname = 'yh-tourney');
select cron.unschedule('yh-minute') where exists (select 1 from cron.job where jobname = 'yh-minute');
select cron.schedule('yh-minute', '* * * * *', 'select public.world_minute_tick()');

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203270000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

update public.world_patch_notes set body = body || $pn$- [편의] 지도·칭호 화면과 행동한 뒤의 현장 다시 읽기를 가볍게 해, 화면이 조금 더 빨리 뜨고 서버 부담이 줄었습니다.
$pn$ where note_id = '4.0.0';

-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
