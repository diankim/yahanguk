create or replace function public.world_raid_schedule_next()
 returns timestamptz language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $function$
declare cnt int; lo int; hi int; pick text; cands text[]; at timestamptz; last text; base timestamptz; rr jsonb := public.world_raid_rotation_rules();
  ord text[] := array(select jsonb_array_elements_text(public.world_raid_rotation_rules() -> 'order')); i int; st int; k text; kr jsonb; prevp text; side text[];
begin
  if exists (select 1 from public.world_raids where kind = 'world' and boss_key not like 'isle\_%' and status in ('announced', 'signup', 'fight')) then
    return (select spawn_at from public.world_raids where kind = 'world' and boss_key not like 'isle\_%' and status in ('announced', 'signup', 'fight') order by spawn_at limit 1);
  end if;
  base := greatest(now(), coalesce((select m.value::timestamptz from public.world_app_meta m where m.key = 'open_at'), now()));
  select boss_key into last from public.world_raids where kind = 'world' and boss_key not like 'isle\_%' order by created_at desc limit 1;
  i := coalesce(array_position(ord, last), 0);
  for st in 1 .. array_length(ord, 1) loop
    k := ord[((i + st - 1) % array_length(ord, 1)) + 1];
    kr := public.world_raid_boss_key_rules(k);
    cands := null;
    if k = 'neol' then
      with act as (select c.owner_id from public.world_characters c where not coalesce(c.is_dead, false) and c.updated_at > now() - make_interval(days => (kr ->> 'active_days')::int)
                      and not exists (select 1 from public.world_staff s where s.owner_id = c.owner_id)),
           w as (select r.region_id, (select count(*) from act where public.world_region_open(act.owner_id, r.region_id)) n
                   from public.world_map_regions r where r.active and not coalesce(r.is_safe_zone, false) and r.region_id in (select jsonb_array_elements_text(kr -> 'regions')))
      select array_agg(z.region_id order by z.k) into cands from (select w.region_id, -ln(greatest(1e-9, random())) / greatest(1, w.n) as k from w where w.n >= (kr ->> 'min_open')::int order by 2 limit 3) z;
    elsif k = 'pasu' then
      select r.region_id into prevp from public.world_raids r where r.kind = 'world' and r.boss_key = 'pasu' order by r.created_at desc limit 1;
      if prevp is null then
        side := array(select e.key from jsonb_each_text(public.world_pasu_rules() -> 'pairs') e);
      else
        side := array(select coalesce(p.value, q.key) from (select 1) o
                        left join jsonb_each_text(public.world_pasu_rules() -> 'pairs') p on p.key = prevp
                        left join jsonb_each_text(public.world_pasu_rules() -> 'pairs') q on q.value = prevp limit 1);
        side := side || array(select n from public.world_region_neighbors(side[1]) n join public.world_map_regions a on a.region_id = n join public.world_map_regions b on b.region_id = side[1] where a.territory_id = b.territory_id);
      end if;
      with act as (select c.owner_id from public.world_characters c where not coalesce(c.is_dead, false) and c.updated_at > now() - make_interval(days => (kr ->> 'active_days')::int)
                      and not exists (select 1 from public.world_staff s where s.owner_id = c.owner_id)),
           w as (select r.region_id, (select count(*) from act where public.world_region_open(act.owner_id, r.region_id)) n
                   from public.world_map_regions r where r.active and not coalesce(r.is_safe_zone, false) and not public.world_domain_flag(r.territory_id, 'no_shadow') and r.region_id = any (side))
      select array_agg(z.region_id order by z.k) into cands from (select w.region_id, -ln(greatest(1e-9, random())) / greatest(1, w.n) as k from w where w.n >= (kr ->> 'min_open')::int order by 2 limit 3) z;
    else
      select count(*) into cnt from public.world_raids where kind = 'world' and boss_key = 'shadow';
      lo := case cnt % 3 when 0 then 1 when 1 then 11 else 21 end; hi := case cnt % 3 when 0 then 10 when 1 then 20 else 30 end;
      select array_agg(region_id order by random()) into cands from (
        select region_id from public.world_map_regions where active and not coalesce(is_safe_zone, false) and not public.world_domain_flag(territory_id, 'no_shadow') and coalesce(min_level, 1) between lo and hi
         order by random() limit 3) z;
      if cands is null or array_length(cands, 1) = 0 then
        select array_agg(region_id) into cands from (select region_id from public.world_map_regions where active and not coalesce(is_safe_zone, false) and not public.world_domain_flag(territory_id, 'no_shadow') order by random() limit 3) z;
      end if;
    end if;
    if cands is not null and array_length(cands, 1) > 0 then
      pick := cands[1];
      at := public.world_raid_evening_k(base + make_interval(hours => (rr ->> 'gap_h')::int) + random() * make_interval(hours => (rr ->> 'jitter_h')::int), k);
      insert into public.world_raids(kind, boss_key, boss_name, region_id, status, candidates, spawn_at)
      values ('world', k, case k when 'shadow' then '사슬 벗은 그림자' else kr ->> 'name' end, pick, 'announced', (select array_agg(x order by random()) from unnest(cands) x), at);
      return at;
    end if;
    exit when not coalesce((rr ->> 'skip')::boolean, true);
  end loop;
  return null;
end $function$;
