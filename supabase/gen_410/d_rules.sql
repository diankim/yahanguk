select pg_temp.yh_setjson('public.world_boss_rules()'::regprocedure, (
  select jsonb_object_agg(k, case when k in ('gwiheo', 'mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul') then v || '{"hard_min": 2}'::jsonb else v end)
  from jsonb_each(public.world_boss_rules()) e(k, v)));

alter table public.world_title_catalog add column if not exists retired boolean not null default false;
update public.world_title_catalog set retired = true where title_key in ('gw_solo', 'mk_solo', 'gg_solo', 'by_solo');

select pg_temp.yh_fix('world_title_snapshot', array[
$q$  where tc.active and (coalesce(tc.category, '') not in ('운영', '레거시') or ct.owner_id is not null);$q$,
$q$  where tc.active and ((coalesce(tc.category, '') not in ('운영', '레거시') and not tc.retired) or ct.owner_id is not null);$q$]);
