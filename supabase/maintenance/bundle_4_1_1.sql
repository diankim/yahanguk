-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

lock table public.world_housing, public.world_patch_notes, public.world_app_meta in access exclusive mode;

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

create or replace function pg_temp.yh_fix_all(p_name text, p_old text, p_new text) returns void language plpgsql as $f$
declare d text;
begin
  select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name;
  if position(p_old in d) = 0 then raise exception '함수 % 에 고칠 곳이 없습니다', p_name; end if;
  execute replace(d, p_old, p_new);
end $f$;

create or replace function pg_temp.yh_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, ' select ' || quote_literal(p_j::text) || '::jsonb ');
end $f$;

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;


create or replace function public.world_tank_rules() returns jsonb
 language sql immutable set search_path to ''
as $f$ select '{"named_slots": 2, "named_max": 1}'::jsonb $f$;

create or replace function public.world_tank_used(p_fish jsonb) returns int
 language sql stable set search_path to 'pg_catalog', 'public'
as $f$
  select coalesce(sum(case when s.named then (public.world_tank_rules() ->> 'named_slots')::int else 1 end), 0)::int
    from jsonb_array_elements_text(coalesce(p_fish, '[]'::jsonb)) x left join public.world_fish_species s on s.fish_id = x
$f$;

select pg_temp.yh_fix('world_housing_tank(integer,numeric,numeric,text,text,integer,uuid)', array[
  $o$    if jsonb_array_length(fl) >= cap then raise exception '이 수조에는 물고기를 %마리까지 넣을 수 있습니다.', cap; end if;$o$,
  $n$    if (select s.named from public.world_fish_species s where s.fish_id = p_item)
       and (select count(*) from jsonb_array_elements_text(fl) x join public.world_fish_species s on s.fish_id = x and s.named) >= (public.world_tank_rules() ->> 'named_max')::int then
      raise exception '명어는 수조 하나에 %마리까지 넣을 수 있습니다.', public.world_tank_rules() ->> 'named_max' using hint = 'tank_named';
    end if;
    if public.world_tank_used(fl || to_jsonb(p_item)) > cap then
      raise exception '이 수조에는 %칸까지 넣을 수 있습니다. 명어는 %칸을 차지합니다.', cap, public.world_tank_rules() ->> 'named_slots' using hint = 'tank_full';
    end if;$n$
]);

select pg_temp.yh_fix('world_housing_tank_view(integer,numeric,numeric,uuid)', array[
  $o$  return jsonb_build_object('cap', cap, 'can', can,$o$,
  $n$  return jsonb_build_object('cap', cap, 'can', can, 'used', public.world_tank_used(it -> 'f'), 'rules', public.world_tank_rules(),$n$
]);

revoke all on function public.world_tank_rules() from public, anon, authenticated;
revoke all on function public.world_tank_used(jsonb) from public, anon, authenticated;
select pg_temp.yh_share('public.world_tank_rules()');
select pg_temp.yh_share('public.world_tank_used(jsonb)');

update public.world_patch_notes set body = body || $pn$

## 4.1.1
- [별채] 수조 속 물고기가 어종마다 제 모습과 빛깔을 갖고, 수조 안을 천천히 오가며 헤엄칩니다. 명어는 저마다 따로 그린 모습으로 보입니다.
- [별채] 명어는 수조에서 두 칸을 차지하고, 한 수조에 한 마리만 넣을 수 있습니다.$pn$
 where note_id = '4.0.0' and position($pk$## 4.1.1$pk$ in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261202110000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
