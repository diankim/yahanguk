select pg_temp.yh_fix('world_item_sources_all(text)', array[
  $o$       t as (select distinct r.region_name$o$,
  $n$       sp as (select r.region_name, n.node_name, s.spot_name, (hp.d -> r.region_name ->> 1)::float8 as c, s.min_level
               from public.world_gathering_spots s join public.world_exploration_nodes n on n.node_id = s.node_id
               join public.world_map_regions r on r.region_id = n.region_id
               join public.world_gathering_discoveries gd on gd.spot_id = s.spot_id and gd.owner_id = public.fn_owner_auth_uid(), hp
              where s.active and p_item = any (s.loot_items) and public.world_source_region_ok('gather', r.is_safe_zone, r.active)),
       t as (select distinct r.region_name$n$,
  $o$  select jsonb_build_object($o$,
  $n$  select jsonb_build_object(
    'spots', (select coalesce(jsonb_agg(jsonb_build_object('r', region_name, 'k', k, 'list', list) order by c nulls last, lv, region_name), '[]')
                from (select region_name, min(c) c, min(min_level) lv, count(*) k,
                             (select jsonb_agg(z.o) from (select jsonb_build_object('n', y.node_name, 's', y.spot_name) o from sp y where y.region_name = sp.region_name order by y.min_level, y.node_name, y.spot_name limit 3) z) list
                        from sp group by region_name order by min(c) nulls last, min(min_level), region_name limit 10) x),
    'spots_n', (select count(*) from sp),$n$
]);

select pg_temp.yh_fix('world_item_sources(text)', array[
  $o$  return s;$o$,
  $n$  if jsonb_array_length(coalesce(s -> 'spots', '[]'::jsonb)) > 0 then s := jsonb_set(s, array['spots'], jsonb_build_array(jsonb_set(s -> 'spots' -> 0, array['list'], jsonb_build_array(s -> 'spots' -> 0 -> 'list' -> 0)))); end if;
  return s;$n$
]);

update public.world_quest_steps
   set lines = replace(lines::text, '이 고찰에 와서 나한테 울었네.', '이 고찰에 와서 나를 붙잡고 울었네.')::jsonb
 where quest_id = 'mde_unbi_1' and step = 4 and lines::text like '%이 고찰에 와서 나한테 울었네.%';
