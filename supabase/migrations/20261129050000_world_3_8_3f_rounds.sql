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

update public.world_patch_notes set body = body || E'\n- [원정] 15분 원정 일지가 회차를 너무 많이 적던 것을 고쳤습니다.\n- [일지] 일지를 열면 진행 중인 이야기 가운데 가장 뒤 이야기부터 보입니다.\n- [우두머리] 우두머리 대기실 제목이 무용담을 여는 자리에서도 늘 그 우두머리 이름으로 보입니다.'
where note_id = '3.8.0' and position('[원정] 15분 원정 일지가 회차를' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261129050000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
