\echo == 섬지기 정산 두 번(같은 날)
update world_raid_members set acts = 5, contrib = 25;
update world_isle_marks set xp = 0, cnt = '{}', boss_day = null;
insert into world_isle_marks(owner_id) select owner_id from world_characters on conflict do nothing;
update world_isle_marks set xp = 0, cnt = '{}', boss_day = null;
select world_isle_after(raid_id, true) from world_raids where boss_key = 'isle_final' order by created_at limit 1;
select owner_id, xp, cnt, boss_day from world_isle_marks order by 1;
select points, stage from world_projects;
select world_isle_after(raid_id, true) from world_raids where boss_key = 'isle_final' order by created_at desc limit 1;
select owner_id, xp, cnt from world_isle_marks order by 1;
select points from world_projects;
\echo == 협동 기술(내부 갈래, 설정 없이 부르면 거절)
set yh.uid = '00000000-0000-0000-0000-000000000101';
select world_isle_act('coop', 'isle_trace', null, '{}');
set yh.isle_coop = '1';
select world_isle_act('coop', 'isle_trace', null, '{}'), world_isle_act('coop', 'isle_stake', null, '{"stake": 2}'), world_isle_act('coop', 'isle_pairguard', null, '{}');
insert into world_character_statuses(owner_id, status_key, stacks, expires_at) values ('00000000-0000-0000-0000-000000000102', 'isle_wet', 2, now() + interval '1 min');
select world_isle_act('coop', 'isle_poultice', '00000000-0000-0000-0000-000000000102', '{}');
select count(*) wet_left from world_character_statuses where status_key = 'isle_wet';
\echo == 현장 띠
select world_isle_brief('00000000-0000-0000-0000-000000000101') - 'fights' brief;
select world_isle_view(raid_id) from world_raids where boss_key = 'isle_final' limit 1;
