create or replace function public.world_gather_codex_snapshot()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); dm jsonb := coalesce(public.world_region_dist(public.fn_owner_auth_uid()) -> 'd', '{}'::jsonb);
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  return jsonb_build_object(
    'meisho', (select coalesce(jsonb_agg(case when f.owner_id is null
        then jsonb_build_object('found', false, 'kind_name', public.world_meisho_rules() -> 'kinds' -> x.kind ->> 'name', 'region', r.region_name, 'level', x.min_level)
        else jsonb_build_object('found', true, 'id', x.meisho_id, 'name', x.meisho_name, 'kind_name', public.world_meisho_rules() -> 'kinds' -> x.kind ->> 'name', 'region', r.region_name,
          'level', x.min_level, 'phase', x.phase, 'weather', x.weather, 'weather2', x.weather2, 'digs', f.dig_count) end order by x.min_level, x.sort), '[]'::jsonb)
      from public.world_meisho x join public.world_map_regions r on r.region_id = x.region_id
      left join public.world_meisho_finds f on f.owner_id = uid and f.meisho_id = x.meisho_id where x.active),
    'meisho_items', (select coalesce(jsonb_agg(jsonb_build_object('id', i.v, 'name', ic.item_name, 'got', exists (select 1 from public.world_gather_counts g where g.owner_id = uid and g.item_id = i.v and g.mz)) order by kk.k, i.o), '[]'::jsonb)
      from jsonb_each(public.world_meisho_rules() -> 'kinds') kk(k, kv), jsonb_array_elements_text(kk.kv -> 'items') with ordinality i(v, o)
      join public.world_item_catalog ic on ic.item_id = i.v),
    'items', (with sp as materialized (
        select x.x as item_id, s2.category as cat, s2.min_level as lv, s2.spot_name as sn, r2.region_name as n, coalesce(r2.min_level, 1) as l,
          public.world_source_region_ok('gather', r2.is_safe_zone, r2.active) as ok,
          exists (select 1 from public.world_gathering_discoveries d2 where d2.owner_id = uid and d2.spot_id = s2.spot_id) as f
          from public.world_gathering_spots s2 cross join lateral (select distinct u.x from unnest(s2.loot_items) u(x)) x
          join public.world_exploration_nodes n2 on n2.node_id = s2.node_id join public.world_map_regions r2 on r2.region_id = n2.region_id
         where s2.active),
      reg as materialized (select q.item_id, q.n, min(q.l) as l, count(*) as c, count(*) filter (where q.f) as fc,
          jsonb_path_query_array(jsonb_agg(jsonb_build_object('n', q.sn, 'lv', q.lv, 'f', q.f) order by q.f desc, q.lv, q.sn), '$[0 to 3]') as s,
          (dm -> q.n ->> 1)::float8 as dw
          from sp q where q.ok group by q.item_id, q.n),
      rk as (select r.*, row_number() over (partition by r.item_id order by r.l, r.n) as rl,
          row_number() over (partition by r.item_id order by r.dw nulls last, r.l, r.n) as rd from reg r),
      nr as (select item_id, n from rk where rd = 1 and dw is not null),
      rs as (select k.item_id, jsonb_agg(k.n order by k.l, k.n) filter (where k.rl <= 6) as regions,
          jsonb_agg(jsonb_build_object('r', k.n, 'l', k.l, 'c', k.c, 'fc', k.fc, 's', k.s) order by coalesce(k.n = nr.n, false) desc, k.l, k.n) filter (where k.top <= 8) as spots
          from (select rk.*, row_number() over (partition by rk.item_id order by coalesce(rk.n = nr2.n, false) desc, rk.l, rk.n) as top
                  from rk left join nr nr2 on nr2.item_id = rk.item_id) k left join nr on nr.item_id = k.item_id group by k.item_id),
      it as (select g.item_id, min(g.cat) as cat, min(g.lv) as lv from sp g group by g.item_id),
      got as (select g.item_id, g.n, g.q from public.world_gather_counts g where g.owner_id = uid and g.n > 0)
      select jsonb_agg(case when g.item_id is null then jsonb_build_object('known', false, 'cat', it.cat, 'level', it.lv)
          else jsonb_build_object('known', true, 'id', it.item_id, 'name', coalesce(ic.item_name, it.item_id), 'desc', ic.description, 'cat', it.cat, 'level', it.lv,
            'regions', rs.regions, 'spots', rs.spots, 'near', case when nr.n is not null then jsonb_build_object('r', nr.n, 'h', (dm -> nr.n ->> 0)::int) end, 'count', g.n, 'qty', g.q) end order by it.cat, it.lv, it.item_id)
        from it left join got g on g.item_id = it.item_id left join public.world_item_catalog ic on ic.item_id = it.item_id
        left join rs on rs.item_id = it.item_id left join nr on nr.item_id = it.item_id),
    'titles', (select jsonb_agg(jsonb_build_object('name', tc.title_name, 'condition', tc.condition_text, 'earned', ct.title_key is not null,
        'progress', public.world_codex_rule_count(uid, tc.rule), 'need', (tc.rule ->> 'n')::int) order by tc.sort)
      from public.world_title_catalog tc left join public.world_character_titles ct on ct.owner_id = uid and ct.title_key = tc.title_key
      where tc.active and tc.rule ->> 'codex' = 'gather'));
end $function$;
