#!/bin/bash
set -e
D=${1:-yh60_content_rb}
H=$(cd "$(dirname "$0")/../../out/realm_bond60" && pwd)
sudo -u postgres dropdb --if-exists $D
sudo -u postgres createdb $D
sudo -u postgres psql -X -q -v ON_ERROR_STOP=1 -d $D <<SQL
create table public.world_title_catalog(title_key text primary key, title_name text, icon text, description text, condition_text text, bonus jsonb, active boolean, hidden boolean, rule jsonb, sort int, category text, grade int);
create table public.world_quest_npcs(npc_key text primary key, npc_name text, bio text);
create table public.world_quests(quest_id text primary key, kind text, cat text, title text, summary text, region_id text, min_level int, after text[], sort int, epilogue jsonb, active boolean, open_req jsonb);
create table public.world_quest_steps(quest_id text, step int, title text, goal text, need jsonb, lines jsonb, reward jsonb, primary key (quest_id, step));
create function public.world_quest_label_refresh() returns void language sql as \$\$ select \$\$;
create function public.world_realm_bond_rules() returns jsonb language plpgsql immutable set search_path to '' as \$f\$ begin return '{"order":["pado"],"realms":{"pado":{"name":"파도너울성"}},"regions":{"pd_city":"pado"},"requests":{"n":3,"list":{"pado":[]}},"vault":[{"id":"rb_pado_guest"}],"vault_titles":[{"key":"rb_pado_guest","name":"파도너울성의 손님","realm":"pado"}],"quests":{"rb_pado_2":["pado",2]},"titles":[],"title_cat":"권역 인연","quest_lv":50}'::jsonb; end \$f\$;
grant execute on function public.world_realm_bond_rules() to public;
SQL
for i in 1 2; do sudo -u postgres psql -X -q -v ON_ERROR_STOP=1 -d $D -f $H/a_realm_bond60.sql > /dev/null; done
sudo -u postgres psql -X -At -d $D <<'SQL'
select 'order', public.world_realm_bond_rules() -> 'order';
select 'realms', (select count(*) from jsonb_object_keys(public.world_realm_bond_rules() -> 'realms'));
select 'regions', (select count(*) from jsonb_object_keys(public.world_realm_bond_rules() -> 'regions'));
select 'vault', jsonb_array_length(public.world_realm_bond_rules() -> 'vault'), (select count(*) from jsonb_array_elements(public.world_realm_bond_rules() -> 'vault') v where (v ->> 'ready')::boolean);
select 'lang', l.lanname, p.provolatile from pg_proc p join pg_language l on l.oid = p.prolang where p.proname = 'world_realm_bond_rules';
select 'grant', has_function_privilege('public', 'public.world_realm_bond_rules()', 'execute');
select 'titles', count(*), string_agg(title_key, ',' order by sort) from public.world_title_catalog;
select 'quests', count(*), min(min_level), max(min_level), min(sort), max(sort) from public.world_quests;
select 'steps', count(*), sum((reward ->> 'xp')::int), count(*) filter (where reward ? 'gil') from public.world_quest_steps;
select 'after', quest_id, after, open_req from public.world_quests where quest_id in ('rb_gureum_2', 'rb_neoul_5');
SQL
