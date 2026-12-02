create or replace function public.world_tank_rules() returns jsonb
 language sql immutable set search_path to ''
as $f$ select '{"named_slots": 2, "named_max": 1}'::jsonb $f$;

create or replace function public.world_tank_used(p_fish jsonb) returns int
 language sql stable set search_path to 'pg_catalog', 'public'
as $f$
  select coalesce(sum(case when s.named then (public.world_tank_rules() ->> 'named_slots')::int else 1 end), 0)::int
    from jsonb_array_elements_text(coalesce(p_fish, '[]'::jsonb)) x left join public.world_fish_species s on s.fish_id = x
$f$;

select pg_temp.yh_fix('world_housing_tank(integer,numeric,numeric,text,text,integer,uuid)', array[
  $o$    if jsonb_array_length(fl) >= cap then raise exception '이 수조에는 물고기를 %마리까지 넣을 수 있습니다.', cap; end if;$o$,
  $n$    if (select s.named from public.world_fish_species s where s.fish_id = p_item)
       and (select count(*) from jsonb_array_elements_text(fl) x join public.world_fish_species s on s.fish_id = x and s.named) >= (public.world_tank_rules() ->> 'named_max')::int then
      raise exception '명어는 수조 하나에 %마리까지 넣을 수 있습니다.', public.world_tank_rules() ->> 'named_max' using hint = 'tank_named';
    end if;
    if public.world_tank_used(fl || to_jsonb(p_item)) > cap then
      raise exception '이 수조에는 %칸까지 넣을 수 있습니다. 명어는 %칸을 차지합니다.', cap, public.world_tank_rules() ->> 'named_slots' using hint = 'tank_full';
    end if;$n$
]);

select pg_temp.yh_fix('world_housing_tank_view(integer,numeric,numeric,uuid)', array[
  $o$  return jsonb_build_object('cap', cap, 'can', can,$o$,
  $n$  return jsonb_build_object('cap', cap, 'can', can, 'used', public.world_tank_used(it -> 'f'), 'rules', public.world_tank_rules(),$n$
]);

revoke all on function public.world_tank_rules() from public, anon, authenticated;
revoke all on function public.world_tank_used(jsonb) from public, anon, authenticated;
select pg_temp.yh_share('public.world_tank_rules()');
select pg_temp.yh_share('public.world_tank_used(jsonb)');
