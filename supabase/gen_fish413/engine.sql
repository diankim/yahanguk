alter table public.world_fish_species add column if not exists realm text not null default 'main';
update public.world_fish_species set realm = 'hanul' where fish_id like 'hw\_%' and realm <> 'hanul';
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'world_fish_species_realm_check') then
    alter table public.world_fish_species add constraint world_fish_species_realm_check check (realm in ('main', 'hanul'));
  end if;
end $$;

create or replace function public.world_fish_pool(p_region text, p_habitat text)
 returns setof text
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
#variable_conflict use_column
declare b jsonb := public.world_fish_rules() -> 'band'; up int := coalesce((b ->> 'up')::int, 5); dn int := coalesce((b ->> 'down')::int, 15); lv int; rl text; top int;
begin
  select r.min_level into lv from public.world_map_regions r where r.region_id = p_region;
  if lv is null then return; end if;
  rl := coalesce(public.world_region_realm(p_region), 'main');
  select max(s.min_level) into top from public.world_fish_species s
   where s.habitat = p_habitat and s.active and not coalesce(s.named, false) and s.realm = rl
     and (s.grounds is null or cardinality(s.grounds) = 0 or p_region = any (s.grounds)) and s.min_level <= lv + up;
  if top is null then
    select min(s.min_level) + dn into top from public.world_fish_species s
     where s.habitat = p_habitat and s.active and not coalesce(s.named, false) and s.realm = rl
       and (s.grounds is null or cardinality(s.grounds) = 0 or p_region = any (s.grounds));
  end if;
  return query
  with e as (select s.fish_id, s.rarity, s.min_level from public.world_fish_species s
              where s.habitat = p_habitat and s.active and not coalesce(s.named, false) and s.realm = rl
                and (s.grounds is null or cardinality(s.grounds) = 0 or p_region = any (s.grounds))),
       a as (select e.fish_id, e.rarity from e where e.min_level between top - dn and top),
       m as (select distinct on (e.rarity) e.fish_id from e where not exists (select 1 from a where a.rarity = e.rarity)
              order by e.rarity, abs(e.min_level - lv), e.min_level, e.fish_id)
  select a.fish_id from a union select m.fish_id from m
  union select s.fish_id from public.world_fish_species s
   where s.habitat = p_habitat and s.active and coalesce(s.named, false) and p_region = any (s.grounds);
end $function$;
select pg_temp.yh_share('public.world_fish_pool(text, text)');

create or replace function public.world_fish_rules()
 returns jsonb
 language sql
 immutable
as $function$ select $r$__RULES__$r$::jsonb $function$;

select pg_temp.yh_fix('world_fish', array[
  $q$pid text; nfl numeric;$q$,
  $q$pid text; nfl numeric; fr jsonb := public.world_fish_rules();$q$,
  $q$__OLD_POOL__$q$,
  $q$  with s0 as (select s.* from public.world_fish_species s
     where s.habitat = g.habitat and s.active and s.min_level <= c.level + 2
       and s.fish_id in (select public.world_fish_pool(r.region_id, g.habitat))
       and (not s.named or (bait is not null and s.fish_id = any (bsp.bait_for) and s.phase = ph and s.weather = wk))),
  f as (select s0.fish_id, s0.named, s0.rarity,
      (case when s0.phase is null or s0.named then 1 when s0.phase = ph then (fr ->> 'match')::numeric when 'fishing_x30' = any (sk) then (fr ->> 'miss_skill')::numeric else (fr ->> 'miss')::numeric end)
    * (case when s0.weather is null or s0.named then 1 when s0.weather = wk then (fr ->> 'match')::numeric when 'fishing_x30' = any (sk) then (fr ->> 'miss_skill')::numeric else (fr ->> 'miss')::numeric end) as cf from s0),
  tr as (select f.rarity, max(least(1, f.cf)) as tf, sum(f.cf) as cs from f where not f.named group by f.rarity),
  sh as (select tr.rarity, tr.cs, coalesce((fr -> 'share' ->> tr.rarity)::numeric, 0) * tr.tf
       * case when (fr -> 'boosted') ? tr.rarity then 1 + boost / 100.0 else 1 end
       * case when tr.rarity in ('epic', 'legendary') and 'fishing_c43a' = any (sk) then 1.5 else 1 end as v from tr),
  sv as (select sh.rarity, sh.cs, case when sh.rarity = 'common' then greatest(0, 100 - coalesce((select sum(x.v) from sh x where x.rarity <> 'common'), 0)) else sh.v end as v from sh),
  p as (select f.fish_id, f.named,
      case when f.named then ((fr -> 'named' ->> 'weight')::numeric + nwt) * (1 + boost * (fr -> 'named' ->> 'boost')::numeric / 100.0)
      else coalesce(sv.v * f.cf / nullif(sv.cs, 0), 0) * (fr ->> 'total')::numeric / 100.0 end as wt
     from f left join sv on sv.rarity = f.rarity
$q$,
  $q$  select p.fish_id into pid from p cross join t
   order by$q$,
  $q$  select p.fish_id into pid from p cross join t where p.wt > 0
   order by$q$
]);

select pg_temp.yh_fix('world_fish_spot', array[
  $q$s.habitat = g.habitat and s.active and (s.grounds is null or r.region_id = any(s.grounds))$q$,
  $q$s.active and s.fish_id in (select public.world_fish_pool(r.region_id, g.habitat))$q$,
  $q$s.habitat = g.habitat and (s.grounds is null or r.region_id = any(s.grounds))$q$,
  $q$s.fish_id in (select public.world_fish_pool(r.region_id, g.habitat))$q$
]);

select pg_temp.yh_fix('world_fish_ground_list', array[
  $q$s.habitat = g.habitat and s.active and (s.grounds is null or p_region = any (s.grounds))$q$,
  $q$s.active and s.fish_id in (select public.world_fish_pool(p_region, g.habitat))$q$,
  $q$s.habitat = g.habitat and (s.grounds is null or p_region = any (s.grounds))),$q$,
  $q$s.fish_id in (select public.world_fish_pool(p_region, g.habitat))),$q$
]);

select pg_temp.yh_fix('world_region_finds', array[
  $q$where s.active and s.habitat = g.habitat and (s.grounds is null or cardinality(s.grounds) = 0 or g.region_id = any(s.grounds))$q$,
  $q$where s.active and s.fish_id in (select public.world_fish_pool(g.region_id, g.habitat))$q$
]);

select pg_temp.yh_fix('world_item_sources_all', array[
  $q$where sp.fish_id = p_item and sp.active and (sp.grounds is null or fg.region_id = any(sp.grounds))$q$,
  $q$where sp.fish_id = p_item and sp.active and sp.fish_id in (select public.world_fish_pool(fg.region_id, fg.habitat))$q$
]);

select pg_temp.yh_fix('world_fish_codex', array[
  $q$declare uid uuid := public.fn_owner_auth_uid();$q$,
  $q$declare uid uuid := public.fn_owner_auth_uid(); wh jsonb;$q$,
  $q$  if uid is null then raise exception '로그인이 필요합니다.'; end if;$q$,
  $q$  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select jsonb_object_agg(q.fid, q.names) into wh from (select x.fid, jsonb_agg(r.region_name order by r.min_level, r.region_name) as names
     from public.world_fish_grounds g join public.world_map_regions r on r.region_id = g.region_id
     cross join lateral public.world_fish_pool(g.region_id, g.habitat) as x(fid) group by x.fid) q;$q$,
  $q$(select jsonb_agg(r2.region_name order by r2.min_level) from public.world_map_regions r2 where r2.region_id = any(s.grounds))$q$,
  $q$(wh -> s.fish_id)$q$
]);

select pg_temp.yh_fix('world_fish_codex', array[
  $q$'habitat', s.habitat, 'rarity', s.rarity,$q$,
  $q$'habitat', s.habitat, 'realm', s.realm, 'rarity', s.rarity,$q$,
  $q$'habitat', g.habitat, 'safe',$q$,
  $q$'habitat', g.habitat, 'realm', coalesce(public.world_region_realm(g.region_id), 'main'), 'safe',$q$
]);
