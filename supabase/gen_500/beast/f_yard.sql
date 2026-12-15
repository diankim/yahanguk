do $c$
begin
  if exists (select 1 from public.world_item_catalog where item_name in ('짐승 털 깔개', '모닥불 화로') and item_id not in ('hf_y_beast_rug', 'hf_y_beast_brazier')) then
    raise exception '물품 이름 겹침: 큰 짐승 마당 가구'; end if;
end $c$;
insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, minimum_level, equipment_traits, tradeable, reference_price, stack_size, quality_grade, market_only)
select x.item_id, x.item_name, 'furniture', 3, x.description, false, '{}'::jsonb, 1, x.equipment_traits, false, 0, 1, 0, false
  from jsonb_to_recordset($J$[
    {"item_id": "hf_y_beast_rug", "item_name": "짐승 털 깔개", "description": "마당 가구 · 큰 짐승. 큰 짐승 돌봄이 둘째 단계에 오른 날까지 짐승을 돌본 조사원에게 한 번 주어집니다. 별채 마당에만 놓을 수 있습니다.", "equipment_traits": {"hk": "y_beast_rug", "kind": "rug", "w": 2, "d": 2, "top": 0, "cat": "마당", "grade": 3, "yard": "only"}},
    {"item_id": "hf_y_beast_brazier", "item_name": "모닥불 화로", "description": "마당 가구 · 큰 짐승. 큰 짐승 돌봄이 넷째 단계에 오른 날까지 짐승을 돌본 조사원에게 한 번 주어집니다. 별채 마당에만 놓을 수 있습니다.", "equipment_traits": {"hk": "y_beast_brazier", "kind": "floor", "w": 1, "d": 1, "top": 0, "cat": "마당", "grade": 3, "yard": "only"}}
  ]$J$::jsonb) as x(item_id text, item_name text, description text, equipment_traits jsonb)
on conflict (item_id) do update set item_name = excluded.item_name, tier = excluded.tier, description = excluded.description, equipment_traits = excluded.equipment_traits, tradeable = false, reference_price = 0;
insert into public.world_furniture_sources(source, item_id, chance)
select x.s, x.i, 1 from (values ('beast:2', 'hf_y_beast_rug'), ('beast:4', 'hf_y_beast_brazier')) x(s, i)
 where not exists (select 1 from public.world_furniture_sources f where f.source = x.s and f.item_id = x.i);

create or replace function public.world_beast_care_gift()
 returns int language plpgsql security definer set search_path to ''
as $function$
declare st jsonb := public.world_beast_rules() -> 'stages'; n int; r record; p_total int := (select count(*) from public.world_beast_feeds);
begin
  foreach n in array array[2, 4] loop
    if p_total >= (st ->> n)::int then
      perform pg_advisory_xact_lock(hashtext('beast_care_gift'), n);
      continue when exists (select 1 from public.world_housing_rewards h where h.source = 'beast:' || n);
      for r in select distinct f.owner_id from public.world_beast_feeds f loop
        perform public.world_housing_grant_once(r.owner_id, 'beast:' || n, '큰 짐승 돌봄 ' || n || '단계 기념');
      end loop;
    end if;
  end loop;
  return p_total;
end $function$;
revoke all on function public.world_beast_care_gift() from public, anon, authenticated;
