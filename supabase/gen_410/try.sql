\set ON_ERROR_STOP 1
select owner_id as u from world_characters where level >= 50 order by level desc limit 1 \gset
select set_config('request.jwt.claim.sub', :'u', false), set_config('request.jwt.claims', json_build_object('sub', :'u', 'role', 'authenticated')::text, false) \gset
update world_characters set location = '귀허', health = 100, downed_at = null, travel_destination = null, travel_arrives_at = null where owner_id = :'u';
delete from world_active_encounters where owner_id = :'u'; delete from world_expeditions where owner_id = :'u' and status='active'; delete from world_idle_activities where owner_id=:'u' and status='active';
delete from world_party_members where owner_id = :'u';
insert into world_quest_progress(owner_id, quest_id, step, done_at) values (:'u', world_boss_rules()->'gwiheo'->>'quest', 99, now()) on conflict (owner_id, quest_id) do update set done_at = now();
set role authenticated;
set role authenticated;
select left(world_gw_open_bots('gwiheo', array['medic','artificer','analyst'])::text, 300);
reset role;
select fight_id as f from world_gw_members where owner_id = :'u' order by joined_at desc limit 1 \gset
select name, job_key, bot, hp, stats->>'attack' from world_gw_members where fight_id = :'f' order by joined_at;
select status, hp, max_hp, round, mech->>'k' from world_gw_fights where fight_id = :'f';
