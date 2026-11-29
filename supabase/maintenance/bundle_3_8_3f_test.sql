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

do $$
declare r record;
begin
  for r in select (select rolname from pg_roles where oid = p.proowner) own from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.proname in ('world_expedition_walk_lines', 'world_expedition_duo_lines')
             and (select rolname from pg_roles where oid = p.proowner) <> 'postgres'
  loop
    execute format('grant execute on function public.world_expedition_rounds(integer) to %I', r.own);
    execute format('grant execute on function public.world_expedition_xp_rules() to %I', r.own);
  end loop;
end $$;

select pg_temp.yh_fix('world_expedition_walk_lines', array[
  $a$total := case e.minutes when 30 then 3 when 60 then 6 when 120 then 10 when 240 then 16 else 24 end;$a$,
  $a$total := public.world_expedition_rounds(e.minutes);$a$]);

select pg_temp.yh_fix('world_expedition_duo_lines', array[
  $a$total := case ea.minutes when 30 then 3 when 60 then 6 when 120 then 10 when 240 then 16 else 24 end;$a$,
  $a$total := public.world_expedition_rounds(ea.minutes);$a$]);

do $c$ begin if exists (select 1 from pg_proc where pronamespace = 'public'::regnamespace and prosrc ~ 'when 30 then 3 when 60') then raise exception '원정 회차 표가 남아 있음'; end if; end $c$;

select pg_temp.yh_fix('world_influence_score', array[
$q$  with act as (
    select c.major_faction_id f, count(*) n
      from public.world_active_actors(p_at, (rr ->> 'window_h')::int, (rr ->> 'active_min')::int) a
      join public.world_characters c on c.owner_id = a.actor_id where c.major_faction_id is not null group by 1),
  sc as (select l.region_id, l.faction_id, sum(l.val) v, max(l.hr)$q$,
$q$  with sc as (select l.region_id, l.faction_id, sum(l.val) v, count(distinct l.owner_id) filter (where l.val > 0) n, max(l.hr)$q$,
$q$sqrt(greatest(1, coalesce(act.n, 1)))$q$, $q$sqrt(greatest(1, sc.n))$q$,
$q$from sc left join act on act.f = sc.faction_id left join tp$q$, $q$from sc left join tp$q$
]);

select pg_temp.yh_fix('world_faction_spread_rules', array[$q$'floor', 60$q$, $q$'floor', 90$q$, $q$'hold_h', 24$q$, $q$'hold_h', 48$q$]);

update public.world_patch_notes set body = body || E'\n- [세력] 지역 점수를 나누는 인원을 그 세력 전체 활동 인원에서, 지난 3일 동안 그 지역에 실제로 영향력을 쌓은 조사원 수로 바꿨습니다. 혼자 지키거나 되찾을 때 몫이 줄지 않고, 여럿이 한 지역에 몰리면 지금처럼 줄어듭니다.\n- [세력] 남의 땅을 빼앗으려면 분쟁을 48시간(옛 24시간) 이어 가야 합니다. 하루 상한이 자정에 새로 차므로, 지키는 쪽이 새 하루를 통째로 되찾는 데 쓸 수 있습니다.\n- [세력] 본래 주인이 제 땅에서 받는 바닥 점수를 90(옛 60)으로 올렸습니다.\n- [원정] 15분 원정 일지가 회차를 너무 많이 적던 것을 고쳤습니다.\n- [일지] 일지를 열면 진행 중인 이야기 가운데 가장 뒤 이야기부터 보입니다.\n- [우두머리] 우두머리 대기실 제목이 무용담을 여는 자리에서도 늘 그 우두머리 이름으로 보입니다.'
where note_id = '3.8.0' and position('[원정] 15분 원정 일지가 회차를' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261129050000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
do $t$ begin raise exception 'ROLLBACK_TEST ok floor=% hold=% score_new=% db=%', public.world_faction_spread_rules()->>'floor', public.world_faction_spread_rules()->>'hold_h', (select prosrc like '%sc.n%' from pg_proc where proname='world_influence_score'), (select value from public.world_app_meta where key='db_version'); end $t$;
