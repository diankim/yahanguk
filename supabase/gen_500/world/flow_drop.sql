create or replace function public.world_flow_rules() returns jsonb language plpgsql immutable set search_path to 'pg_catalog', 'public' as $f$
begin return '{"item": "flow_essence", "p": {"normal": 0, "elite": 0.3, "guardian": 1}, "cut": {"search": 0.5, "exp": 0.5, "gather": 1, "gather_extra": 0.2}, "cap": {"gather": 5}, "spot_keep": ["dm_pool", "pd_rift", "nm_snow"]}'::jsonb; end $f$;
create or replace function public.world_flow_ok(p_item text, p_rank text) returns boolean language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare r jsonb := public.world_flow_rules();
begin
  if p_item is distinct from r ->> 'item' then return true; end if;
  return random() < coalesce((r -> 'p' ->> coalesce(p_rank, 'normal'))::numeric, 0);
end $f$;
create or replace function public.world_flow_cut(p_item text, p_qty int, p_kind text) returns int language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare r jsonb := public.world_flow_rules();
begin
  if p_item is distinct from r ->> 'item' or p_qty is null or p_qty <= 0 then return p_qty; end if;
  return least(floor(p_qty * coalesce((r -> 'cut' ->> p_kind)::numeric, 1) + random())::int, coalesce((r -> 'cap' ->> p_kind)::int, 2147483647));
end $f$;
create or replace function public.world_flow_bag(p_bag jsonb, p_kind text) returns jsonb language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare it text := public.world_flow_rules() ->> 'item'; n int;
begin
  if p_bag is null or not p_bag ? it then return p_bag; end if;
  n := public.world_flow_cut(it, (p_bag ->> it)::int, p_kind);
  return case when n > 0 then jsonb_set(p_bag, array[it], to_jsonb(n)) else p_bag - it end;
end $f$;
do $g$ declare f text; begin
  foreach f in array array['public.world_flow_rules()', 'public.world_flow_ok(text, text)', 'public.world_flow_cut(text, integer, text)', 'public.world_flow_bag(jsonb, text)'] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to fn_owner_field', f);
  end loop;
end $g$;
select pg_temp.yh_fix_all('public.world_battle_action(text,text)'::regprocedure,
  $o$AND NOT public.world_food_is_meat(k) THEN$o$,
  $n$AND NOT public.world_food_is_meat(k) AND public.world_flow_ok(k, a.rank) THEN$n$, 1);
select pg_temp.yh_fix_all('public.world_event_char_apply()'::regprocedure,
  $o$      else 'monster_core' end end;
  end if;$o$,
  $n$      else 'monster_core' end end;
    if not public.world_flow_ok(rare, p ->> 'rank') then rare := null; end if;
  end if;$n$, 1);
select pg_temp.yh_fix_all('public.world_field_search()'::regprocedure,
  $o$    qty := 2 + CASE WHEN random() < 0.35 + depth * 0.05 THEN 1 ELSE 0 END;$o$,
  $n$    qty := 2 + CASE WHEN random() < 0.35 + depth * 0.05 THEN 1 ELSE 0 END;
    qty := greatest(1, public.world_flow_cut(it, qty, 'search'));$n$, 1);
select pg_temp.yh_fix_all('public.world_expedition_settle(uuid,integer)'::regprocedure,
  $o$        if qty > 0 then
          gathers := gathers + 1;$o$,
  $n$        qty := public.world_flow_cut(item, qty, 'exp');
        if qty > 0 then
          gathers := gathers + 1;$n$, 1);
select pg_temp.yh_fix_all('public.world_field_gather(uuid)'::regprocedure,
  $o$  inv := public.world_inv_add(c.inventory, it, qty);$o$,
  $n$  qty := greatest(1, public.world_flow_cut(it, qty, 'gather'));
  extra := public.world_flow_bag(extra, 'gather_extra');
  inv := public.world_inv_add(c.inventory, it, qty);$n$, 1);
do $z$ declare v jsonb := public.world_bijang_rules(); it text := public.world_flow_rules() ->> 'item'; a jsonb; t text;
begin
  for t in select jsonb_object_keys(v -> 'chest') loop
    select coalesce(jsonb_agg(x), '[]'::jsonb) into a from jsonb_array_elements(v -> 'chest' -> t -> 'items') x where x ->> 'id' is distinct from it;
    v := jsonb_set(v, array['chest', t, 'items'], a);
  end loop;
  for t in select jsonb_object_keys(v -> 'final' -> 'tiers') loop
    select coalesce(jsonb_agg(x), '[]'::jsonb) into a from jsonb_array_elements(v -> 'final' -> 'tiers' -> t) x where x ->> 'id' is distinct from it;
    v := jsonb_set(v, array['final', 'tiers', t], a);
  end loop;
  if v::text like '%"' || it || '"%' then raise exception '비장도 규칙에 % 남음', it; end if;
  execute format('create or replace function public.world_bijang_rules() returns jsonb language plpgsql immutable as %L', 'begin return ' || quote_literal(v::text) || '::jsonb; end');
end $z$;
update public.world_gathering_spots s set loot_items = array_remove(s.loot_items, public.world_flow_rules() ->> 'item')
  from public.world_exploration_nodes n
 where n.node_id = s.node_id and (public.world_flow_rules() ->> 'item') = any (s.loot_items)
   and not (public.world_flow_rules() -> 'spot_keep') ? n.region_id;
update public.world_region_sites set loot_table = loot_table - 'flow_essence' where jsonb_typeof(loot_table) = 'array' and loot_table ? 'flow_essence';
update public.world_region_sites set rare_bonus = jsonb_set(rare_bonus, '{items}',
    (select coalesce(jsonb_agg(x), '[]'::jsonb) from jsonb_array_elements(rare_bonus -> 'items') x where x #>> '{}' is distinct from public.world_flow_rules() ->> 'item'))
 where rare_bonus -> 'items' ? (public.world_flow_rules() ->> 'item');
update public.world_region_profiles set signature_items = array_remove(signature_items, public.world_flow_rules() ->> 'item')
 where (public.world_flow_rules() ->> 'item') = any (signature_items);
update public.world_region_profiles set signature_resources = array_remove(signature_resources, public.world_flow_rules() ->> 'item') where (public.world_flow_rules() ->> 'item') = any (signature_resources) and not (public.world_flow_rules() -> 'spot_keep') ? region_id;
