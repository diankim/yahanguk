\set ON_ERROR_STOP 0
\pset pager off
\echo == 1. 새 직업 다섯 캐릭터 만들기
create temp table yh_new(job text, uid uuid, ok text);
insert into yh_new select j, gen_random_uuid(), null from unnest(array['banyo','monk','diviner','gunner','painter']) j;
set session_replication_role = replica;
insert into auth.users(id, aud, role, email, created_at, updated_at, raw_user_meta_data, raw_app_meta_data)
  select uid, 'authenticated', 'authenticated', 'smoke_' || job || '@example.invalid', now(), now(), '{"agree":"1"}', '{}' from yh_new;
insert into profiles(id, display_name) select uid, 'smoke' from yh_new;
set session_replication_role = origin;
grant select, update on yh_new to authenticated;
do $$
declare r record; res jsonb;
begin
  for r in select * from yh_new loop
    perform set_config('request.jwt.claim.sub', r.uid::text, true);
    perform set_config('request.jwt.claims', jsonb_build_object('sub', r.uid, 'role', 'authenticated')::text, true);
    begin
      execute 'set local role authenticated';
      res := public.world_create_character_v2('시험' || left(r.job, 3) || substr(md5(r.uid::text), 1, 4), r.job, 'independent', case when r.job = 'tamer' then 'yellow_puppy' end);
      execute 'reset role';
      update yh_new set ok = left(res::text, 120) where uid = r.uid;
    exception when others then
      execute 'reset role';
      update yh_new set ok = 'ERR ' || sqlerrm where uid = r.uid;
    end;
  end loop;
end $$;
select job, ok from yh_new;
select c.job_key, c.level, c.location, c.strength, c.agility, c.vitality, c.perception, c.willpower, c.spirit_affinity,
       (select string_agg(e.slot || '=' || e.item_id, ' ' order by e.slot) from world_character_equipment e where e.owner_id = c.owner_id) eq
  from world_characters c join yh_new n on n.uid = c.owner_id order by 1;
