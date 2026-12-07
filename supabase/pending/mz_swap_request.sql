create or replace function pg_temp.yh_mz_swap(p_owner uuid, p_old text) returns jsonb language plpgsql as $f$
declare
  m jsonb := jsonb_build_object(
    'h_mz_herb_hq', 'k_mz_herb_hq', 's_mz_herb_hq', 'k_mz_herb_hq',
    'h_mz_herb', 'k_mz_herb', 's_mz_herb', 'k_mz_herb',
    'h_mzl_herb', 'k_mzl_herb', 'h_mzl_herb_hq', 'k_mzl_herb_hq',
    'n_mzl_night', 'k_mzl_herb', 'n_mzl_night_hq', 'k_mzl_herb_hq',
    'm_mz_wood', 'n_mz_herb', 'm_mz_wood_hq', 'n_mz_herb_hq');
  v_new text := m ->> p_old;
  c record; st jsonb; inv jsonb; where_ text; left_ int; v_old_name text; v_new_name text;
begin
  if v_new is null then raise exception 'not a swap item: %', p_old; end if;
  if exists (select 1 from public.world_economy_ledger where owner_id = p_owner and action = 'mz_swap' and details ->> 'old' = p_old) then
    raise exception 'already swapped this item';
  end if;
  select * into c from public.world_characters where owner_id = p_owner for update;
  inv := c.inventory;
  select items into st from public.world_storage where owner_id = p_owner for update;
  if coalesce((inv ->> p_old)::int, 0) > 0 then
    where_ := 'bag';
    inv := case when (inv ->> p_old)::int = 1 then inv - p_old else inv || jsonb_build_object(p_old, (inv ->> p_old)::int - 1) end;
    inv := inv || jsonb_build_object(v_new, coalesce((inv ->> v_new)::int, 0) + 1);
    update public.world_characters set inventory = inv where owner_id = p_owner;
  elsif coalesce((st ->> p_old)::int, 0) > 0 then
    where_ := 'storage';
    st := case when (st ->> p_old)::int = 1 then st - p_old else st || jsonb_build_object(p_old, (st ->> p_old)::int - 1) end;
    st := st || jsonb_build_object(v_new, coalesce((st ->> v_new)::int, 0) + 1);
    update public.world_storage set items = st where owner_id = p_owner;
  else
    raise exception 'owner has no %', p_old;
  end if;
  left_ := coalesce((inv ->> p_old)::int, 0);
  if left_ = 0 then
    delete from public.world_character_equipment where owner_id = p_owner and item_id = p_old;
    update public.world_gear_sets g set items = (select coalesce(jsonb_object_agg(x.key, x.value), '{}'::jsonb) from jsonb_each_text(g.items) x where x.value <> p_old)
     where g.owner_id = p_owner and exists (select 1 from jsonb_each_text(g.items) x where x.value = p_old);
  end if;
  if left_ + coalesce((st ->> p_old)::int, 0) = 0 then
    delete from public.world_item_durability where owner_id = p_owner and item_id = p_old;
    delete from public.world_item_locks where owner_id = p_owner and item_id = p_old;
  end if;
  select item_name into v_old_name from public.world_item_catalog where item_id = p_old;
  select item_name into v_new_name from public.world_item_catalog where item_id = v_new;
  insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details)
  values (p_owner, 'mz_swap', 0, false, jsonb_build_object('old', p_old, 'new', v_new, 'where', where_));
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (p_owner, 'guide', '명장 장신구를 바꿔 드렸습니다',
    v_old_name || ' 하나를 ' || v_new_name || '(으)로 바꿔 ' || case where_ when 'bag' then '가방' else '창고' end || '에 넣어 드렸습니다. 끼고 있었다면 그 칸은 비었으니 새 장신구를 끼워 주세요.',
    jsonb_build_object('tip', 'mz_swap'));
  return jsonb_build_object('old', p_old, 'new', v_new, 'where', where_);
end $f$;
