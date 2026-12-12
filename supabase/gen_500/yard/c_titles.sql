select pg_temp.yh_fix('world_home_rule_count', array[
  $a$    when 'open' then (select count(*) from public.world_housing where owner_id = p_owner)$a$,
  $a$    when 'yard' then (select coalesce((rooms -> '3' ->> 'size')::int, 0) from public.world_housing where owner_id = p_owner)
    when 'open' then (select count(*) from public.world_housing where owner_id = p_owner)$a$]);
