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
    'spots', (select coalesce(jsonb_agg(jsonb_build_object('r', region_name, 'n', node_name, 's', spot_name) order by c nulls last, min_level, region_name, node_name, spot_name), '[]') from (select * from sp order by c nulls last, min_level, region_name, node_name, spot_name limit 6) x),
    'spots_n', (select count(*) from sp),$n$
]);

update public.world_quest_steps
   set lines = replace(lines::text, '이 고찰에 와서 나한테 울었네.', '이 고찰에 와서 나를 붙잡고 울었네.')::jsonb
 where quest_id = 'mde_unbi_1' and step = 4 and lines::text like '%이 고찰에 와서 나한테 울었네.%';
