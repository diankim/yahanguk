do $$ declare r record; b text; cfg text; begin
 for r in select p.oid, p.proname, p.prosrc, p.proconfig from pg_proc p where pronamespace='public'::regnamespace and proname = any(array['world_boss_rules','world_project_rules','world_realm_bond_rules','world_trade_rules','world_ultimate_rules','world_pet_skin_rules','world_bijang_rules','world_domain_rules','world_outfit_rules','world_regular_rules','world_food_rules','world_job_skill_rules','world_feast_rules']) and pronargs = 0 and prolang = (select oid from pg_language where lanname = 'sql') loop
   b := trim(trailing ';' from trim(r.prosrc));
   if b !~* '^\s*select\s' then raise exception '% 모양이 다름', r.proname; end if;
   cfg := coalesce((select ' set ' || string_agg(split_part(c, '=', 1) || ' to ' || quote_literal(replace(substr(c, position('=' in c) + 1), '"', '')), ' set ') from unnest(r.proconfig) c), '');
   execute format('create or replace function public.%I() returns jsonb language plpgsql immutable%s as $yhq$ begin return (%s); end $yhq$', r.proname, cfg, regexp_replace(b, '^\s*select\s+', '', 'i'));
 end loop; end $$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203190000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
