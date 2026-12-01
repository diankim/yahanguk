#!/bin/bash
DB=${1:?db}; UID_=${2:?uid}
m(){ psql -d "$DB" -Atq <<SQL 2>&1 | tail -1
create temp view mc as select total_bytes from pg_backend_memory_contexts;
select sum(total_bytes)/1024 as b0 from mc \gset
select set_config('request.jwt.claims', '{"sub":"$UID_","role":"authenticated"}', false) \gset
set role authenticated;
select length(($1)::text) \gset
reset role;
select '$1', round(sum(total_bytes)/1024 - :b0) from mc;
SQL
}
for f in "public.world_me(true,true,true)" "public.world_hud_snapshot()" "public.world_field_snapshot()" "public.world_inventory_state()" "public.world_combat_profile(true)" "public.world_quest_board()" "public.world_map_snapshot()" "public.world_title_snapshot()" "public.world_skill_snapshot()" "public.world_region_roster()" "public.world_party_overview()"; do m "$f"; done
psql -d "$DB" -Atq <<SQL
select set_config('request.jwt.claims', '{"sub":"$UID_","role":"authenticated"}', false) \gset
set role authenticated;
select length(public.world_me(true,true,true)::text) \gset
select length(public.world_combat_profile(true)::text) \gset
select length(public.world_quest_board()::text) \gset
select length(public.world_title_snapshot()::text) \gset
reset role;
select 'session', name, count(*), round(sum(total_bytes)/1024) from pg_backend_memory_contexts group by name order by 4 desc limit 6;
select 'session total kb', round(sum(total_bytes)/1024) from pg_backend_memory_contexts;
SQL
