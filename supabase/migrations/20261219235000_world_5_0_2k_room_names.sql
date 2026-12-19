do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_housing_room_rules()'::regprocedure);
  n := replace(d, '"names":["안채","옆방","2층","마당","2층 둘째 방"]', '"names":["안채","옆방","2층 방1","마당","2층 방2"]');
  if n = d then raise exception 'room names patch failed'; end if;
  execute n;
end $$;
update public.world_app_meta set value = '20261219235000' where key = 'db_version';
