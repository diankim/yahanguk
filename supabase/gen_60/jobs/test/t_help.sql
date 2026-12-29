\set ON_ERROR_STOP 1
\pset format unaligned
\pset tuples_only on
insert into world_characters(owner_id, job_key) values ('00000000-0000-0000-0000-00000000000a','monk'),('00000000-0000-0000-0000-00000000000b','gunner'),('00000000-0000-0000-0000-00000000000c','banyo'),('00000000-0000-0000-0000-00000000000d','painter');
select '1 monk field 5 attacks', (with recursive s(i, f, out) as (select 0, '{}'::jsonb, '[]'::jsonb union all select i+1, d->'fx', out || jsonb_build_array(jsonb_build_object('n', d->'fx'->'gale'->'n', 'mul', d->'mul')) from s, lateral (select world_job_dev('monk','00000000-0000-0000-0000-00000000000a', f, 'attack', 'field') d) z where i < 5) select out from s order by i desc limit 1);
insert into world_active_encounters values ('00000000-0000-0000-0000-00000000000a', '{"gale":{"n":3}}', '{}', now());
select '2 gap n3', world_rate_gap('battle','00000000-0000-0000-0000-00000000000a');
update world_active_encounters set pfx='{"gale":{"n":1}}'; select '3 gap n1', world_rate_gap('battle','00000000-0000-0000-0000-00000000000a');
select '4 gap other', world_rate_gap('battle','00000000-0000-0000-0000-00000000000b');
select '5 guard drops', world_job_dev('monk','00000000-0000-0000-0000-00000000000a','{"gale":{"n":3,"k":1,"s":true}}','other','field')->'fx';
select '6 move keeps', world_job_dev('monk','00000000-0000-0000-0000-00000000000a','{"gale":{"n":3,"k":1,"s":true}}','move','gw')->'fx';
select '7 gw keep K2', (with recursive s(i, f, out) as (select 0, '{}'::jsonb, '[]'::jsonb union all select i+1, d->'fx', out || jsonb_build_array(jsonb_build_object('n', d->'fx'->'gale'->'n','k', d->'fx'->'gale'->'k', 'x', d->'extra')) from s, lateral (select world_job_dev('monk','00000000-0000-0000-0000-00000000000a', f, 'attack', 'gw') d) z where i < 7) select out from s order by i desc limit 1);
select '8 skill fills', world_job_dev('monk','00000000-0000-0000-0000-00000000000a','{}','skill','pfight');
select '9 hold via coop frag', world_job_dev('monk','00000000-0000-0000-0000-00000000000a', world_cb_buff('gale','{"type":"gale","n":3,"stack":3,"hold":true,"keep_x":2}', null), 'other','gw')->'fx';
select '10 gunner load', (with recursive s(i, f, out) as (select 0, '{}'::jsonb, '[]'::jsonb union all select i+1, d->'fx', out || jsonb_build_array(jsonb_build_object('fx', d->'fx', 'mul', d->'mul','brk',d->'brk')) from s, lateral (select world_job_dev('gunner','00000000-0000-0000-0000-00000000000b', f, case when i<4 then 'other' else 'attack' end, 'field') d) z where i < 6) select out from s order by i desc limit 1);
select '11 gunner skill n3', world_job_dev('gunner','00000000-0000-0000-0000-00000000000b','{"load":3}','skill','field')->'mul';
select '12 banyo sp 40', world_job_dev('banyo','00000000-0000-0000-0000-00000000000c','{}','attack','field','{"sp":40}');
select '13 banyo sp 20', world_job_dev('banyo','00000000-0000-0000-0000-00000000000c','{}','attack','field','{"sp":20}')->'mul';
select '14 drink 50', world_sp_drink_of('00000000-0000-0000-0000-00000000000c', 50), world_sp_drink_of('00000000-0000-0000-0000-00000000000c', 10);
insert into yh_procs values ('00000000-0000-0000-0000-00000000000c','yogicraft_m50');
select '15 drink m50', world_sp_drink_of('00000000-0000-0000-0000-00000000000c', 200), (world_job_dev('banyo','00000000-0000-0000-0000-00000000000c','{}','attack','field','{"sp":40}')->>'cost');
select '16 ink', b from (select world_ink_hit(world_ink_hit(world_ink_hit('{}','00000000-0000-0000-0000-00000000000d',1,1),'00000000-0000-0000-0000-00000000000d',1,2),'00000000-0000-0000-0000-00000000000d',4,3) b) z;
select '17 tick', world_ink_tick(world_ink_hit(world_ink_hit('{}','00000000-0000-0000-0000-00000000000d',1,1),'00000000-0000-0000-0000-00000000000d',4,3),'00000000-0000-0000-0000-00000000000d',200,5);
select '18 dry', world_ink_tick('{"ink":{"00000000-0000-0000-0000-00000000000d":{"n":5,"t":1,"u":1}}}','00000000-0000-0000-0000-00000000000d',200,14);
select '19 burst', world_ink_burst('{"ink":{"00000000-0000-0000-0000-00000000000d":{"n":5,"t":1,"u":1}},"x":1}','00000000-0000-0000-0000-00000000000d'), world_ink_burst('{}','00000000-0000-0000-0000-00000000000d');
select '20 regen', world_regen_tick(world_cb_buff('regen','{"type":"regen","n":3,"hp":8}','00000000-0000-0000-0000-00000000000e'));
select '21 field skills', world_job_field_skill('banyo','00000000-0000-0000-0000-00000000000c','{}','{}',45), world_job_field_skill('diviner','00000000-0000-0000-0000-00000000000e','{}','{}',30);
select '22 painter skill', world_job_field_skill('painter','00000000-0000-0000-0000-00000000000d','{}','{"ink":{"00000000-0000-0000-0000-00000000000d":{"n":3,"t":1,"u":1}}}',30);
select '23 load frag+ink frag', world_cb_buff('load','{"load":2}',null), world_cb_buff('ink','{"stack":3}',null), world_cb_buff('regen_all','{"n":3,"hp":6}','00000000-0000-0000-0000-00000000000e');
