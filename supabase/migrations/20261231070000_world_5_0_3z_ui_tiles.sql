do $f$
declare src text; a text := $a$'party', 'hotbar', 'keys', 'fight')$a$;
begin
  src := pg_get_functiondef('public.world_ui_prefs_set(jsonb)'::regprocedure);
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'ui tiles'; end if;
  execute replace(src, a, $b$'party', 'hotbar', 'keys', 'fight', 'tiles')$b$);
end $f$;
update public.world_app_meta set value = '20261231070000' where key = 'db_version';
update public.world_patch_notes set body = replace(body, E'\n- 새해 복 많이 받으세요.', E'\n- [현장 토벌] 혼자 싸울 때도 파티 토벌과 같은 싸움 화면을 씁니다. PC는 단축바·키 지정·창 배치를 그대로 쓰고, 파티 창과 피해 기록판에 내 기록이 나옵니다.\n- [현장 토벌] 휴대폰에서 기술이 하나뿐이면 그 기술을 공격 바로 위 칸에 둡니다. 혼자 싸울 때는 도주·기척 숨기기를 그 위 줄에 두고, 단축바가 세 줄 이하면 칸을 더 크게 보입니다.\n- [현장] 설정 › 테마 「현장 행동 칸 순서」에서 탐색·원정·야영·자율 휴식 칸의 순서를 바꿀 수 있습니다.\n- [파티] 현장 파티 칸의 체력·정신·영력 막대가 숫자 바로 옆에 붙고 칸 사이 간격이 고르게 보입니다.\n- 새해 복 많이 받으세요.') where note_id = '5.0.0' and body not like '%현장 행동 칸 순서%';
