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

select pg_temp.yh_fix('world_quest_journal', array[
$a$      if not after_ok and q.kind <> 'main' then
        if coalesce(q.cat, '') like '외전·%' then continue; end if;
        arr := arr ||$a$, $a$      if not after_ok and q.kind <> 'main' then
        if coalesce(q.cat, '') like '외전·%' then continue; end if;
        if c.level < q.min_level or not public.world_quest_gate_ok(q.open_req) or exists (
            select 1 from unnest(q.after) p join public.world_quests w on w.quest_id = p
             where not p = any (dn)
               and not exists (select 1 from public.world_quest_progress g2 where g2.owner_id = uid and g2.quest_id = p and g2.step >= 1)
               and not (w.active and c.level >= w.min_level and w.after <@ dn and public.world_quest_gate_ok(w.open_req)
                        and (w.job_key is null or w.job_key = c.job_key) and (w.faction_key is null or w.faction_key = c.faction_key))) then
          hidden := hidden + 1; hbs := hbs || jsonb_build_object('a', (select x from unnest(q.after) x where not x = any (dn) limit 1), 'cat', q.cat);
          continue;
        end if;
        arr := arr ||$a$
]);

update public.world_patch_notes set body = body || E'\n- [비무] 비무 조정을 바뀐 방어구에 맞췄습니다.'
where note_id = '3.8.0' and position('[비무] 비무 조정을 바뀐 방어구에 맞췄습니다.' in body) = 0;
update public.world_patch_notes set body = body || E'\n- [장비] 다른 직업의 무기·방어구 정보 창에서 장착 조건 기술 이름이 그 장비를 쓰는 직업들의 기술로 나옵니다.'
where note_id = '3.8.0' and position('[장비] 다른 직업의 무기·방어구 정보 창에서 장착 조건' in body) = 0;
update public.world_patch_notes set body = body || E'\n- [일지] 잠긴 카드는 앞 퀘스트를 지금 받을 수 있거나 하는 중일 때만 보입니다. 앞 퀘스트를 누르거나 찾기를 하면 거르기를 풀고 찾습니다(제작법 찾기도 같음).'
where note_id = '3.8.0' and position('[일지] 잠긴 카드는 앞 퀘스트를 지금' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261129010000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
