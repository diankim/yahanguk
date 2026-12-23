-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;
drop function if exists public.world_active_actors(p_at timestamp with time zone, p_window_h integer, p_min integer);
drop function if exists public.world_gw_k(p_fight uuid);
drop function if exists public.world_hfeast_list();
drop function if exists public.world_influence_score(p_at timestamp with time zone);
drop function if exists public.world_job_change_status();
drop function if exists public.world_mount_realm_sync(p_uid uuid);
drop function if exists public.world_outfit_design_hide(p_grp bigint);
drop function if exists public.world_pet_gift_apply_all();
drop function if exists public.world_pet_mess_on_place();
drop function if exists public.world_raid_k(p_raid uuid);
drop function if exists public.world_raid_score(p_kind text, p_level integer, p_cr jsonb, p_stats jsonb, p_old numeric, p_k numeric);
drop function if exists public.world_realm_bond_board(p_realm text);
drop function if exists public.world_realm_bond_vault(p_realm text);
drop function if exists public.world_survival_snapshot();
drop function if exists public.world_trade_status();

-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
