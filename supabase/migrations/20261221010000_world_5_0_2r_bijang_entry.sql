do $$ declare r jsonb := public.world_bijang_rules();
begin
  if (r ->> 'entry_day')::int <> 3 then raise exception 'entry_day %', r ->> 'entry_day'; end if;
  r := jsonb_set(r, '{entry_day}', '6'::jsonb);
  execute format('create or replace function public.world_bijang_rules() returns jsonb language plpgsql immutable set search_path to ''pg_catalog, public'' as $f$ begin return (%L)::jsonb; end $f$', r::text);
end $$;

do $$
declare d text := pg_get_functiondef('public.world_bijang_entries_left(uuid)'::regprocedure);
  o text := $o$where x.run_id = m.run_id and x.kind = 'bijang')$o$;
  n text := $n$where x.run_id = m.run_id and x.kind = 'bijang' and x.leader_id = p_uid)$n$;
begin
  if (length(d) - length(replace(d, o, ''))) <> length(o) then raise exception 'entries_left not found once'; end if;
  execute replace(d, o, n);
end $$;

update public.world_patch_notes set body = body || E'\n\n## 12월 21일 업데이트\n- [천형수] 천형수·수계자 싸움에서 맵 칸을 눌러 옮겨 설 수 없던 것을 고쳤습니다.\n- [장비] 봉인술사·진법가 무기·방어구의 장착 조건 이름을 「봉인술 기술」·「진법 기술」로 바로잡았습니다.\n- [별채] 동무·백년지기·마실 손님 칸을 정리했습니다. 단추 글자를 짧게 줄였고(「여러 방 오가기」는 「오가기」), 단추에 손을 올리면 뜻이 보입니다.\n- [보스] 이번 라운드 행동을 고르면 내 행동 칸 테두리가 초록으로 바뀌고 확인 소리가 납니다.\n- [효과음] 현장 토벌·파티 토벌·서버 보스에서 내 공격이 들어갈 때 직업 갈래(칼·화살·술법·그 밖)에 맞는 타격음이 나고, 치명타는 소리가 따로 납니다.\n- [비장고] 건넛누리 명소 채집터가 더 열린 만큼 비장고에 하루 6번까지 들어갈 수 있게 늘렸습니다. 내가 펼친 비장도로 들어갈 때만 셉니다. 파티원의 비장도에 함께 들어가는 것은 세지 않습니다.'
 where note_id = '5.0.0' and position('## 12월 21일 업데이트' in body) = 0;
update public.world_app_meta set value = '20261221010000' where key = 'db_version';
