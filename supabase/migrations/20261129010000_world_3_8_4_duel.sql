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

select pg_temp.yh_fix('world_tourney_rules', array[
  $a$"scout": {"dealt": 1.09,$a$, $a$"scout": {"dealt": 1.05,$a$,
  $a$"bloodknight": {"dealt": 1.09,$a$, $a$"bloodknight": {"dealt": 1.05,$a$,
  $a$"sealmaster": {"dealt": 0.94, "taken": 1.07}$a$, $a$"sealmaster": {"dealt": 0.97, "taken": 1.035}$a$]);

update public.world_patch_notes set body = body || $N$

## 3.8.4
- [비무] 바뀐 방어구로 혈기사·월궁 사수가 비무에서 조금 강해져, 두 직업이 주는 피해를 조금 낮췄습니다.
- [비무] 봉인술사가 비무에서 주는 피해를 조금 올리고 받는 피해를 조금 낮췄습니다.
- [장비] 다른 직업의 무기·방어구 정보 창에서 장착 조건 기술 이름이 그 장비를 쓰는 직업들의 기술로 나옵니다.$N$
where note_id = '3.8.0' and position('## 3.8.4' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261129010000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
