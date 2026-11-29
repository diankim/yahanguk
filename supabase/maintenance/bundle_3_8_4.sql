-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;
lock table public.world_patch_notes, public.world_app_meta in access exclusive mode;
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_fix('world_apply_activity_status', array[
$q$ perform public.world_title_award_check(new.actor_id,new.event_type);$q$,
$q$ if coalesce(current_setting('yh.defer_award', true), '') <> '1' then perform public.world_title_award_check(new.actor_id,new.event_type); end if;$q$]);

select pg_temp.yh_fix('world_craft_batch(text,integer)', array[
$q$  n := least(n, 50);$q$,
$q$  n := least(n, 50);
  perform set_config('yh.defer_award', '1', true);$q$,
$q$  if done = 0 then raise exception$q$,
$q$  perform set_config('yh.defer_award', '', true);
  if done > 0 then
    perform set_config('request.jwt.claim.sub', uid::text, true);
    perform public.world_title_award_check(uid, 'craft');
  end if;
  if done = 0 then raise exception$q$]);

update public.world_patch_notes set body = body || E'\n- [제작] 여러 개를 한꺼번에 만들 때 더 빨리 끝납니다.'
where note_id = '3.8.0' and position('[제작] 여러 개를 한꺼번에 만들 때 더 빨리' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261130000000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
