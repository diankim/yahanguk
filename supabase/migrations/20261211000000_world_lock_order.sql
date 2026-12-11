do $m$
declare d text := pg_get_functiondef('public.world_gw_act(uuid,text,uuid,text,smallint)'::regprocedure);
  o text := E'select * into f from public.world_gw_fights where fight_id = p_fight;\n  if not found or f.status <> ''fight'' then';
  n text := E'select * into f from public.world_gw_fights where fight_id = p_fight for update;\n  if not found or f.status <> ''fight'' then';
begin
  if position(n in d) > 0 then return; end if;
  if (length(d) - length(replace(d, o, ''))) / length(o) <> 1 then raise exception 'gw_act fragment not unique'; end if;
  execute replace(d, o, n);
end $m$;

do $m$
declare d text := pg_get_functiondef('public.world_hud_snapshot()'::regprocedure);
begin
  if position('vy := public.world_trade_brief(uid);' in d) > 0 then return; end if;
  if position('c public.world_characters%rowtype; st int; mx int;' in d) = 0
     or position('PERFORM public.world_death_sweep();' in d) = 0
     or position('''voyage'', public.world_trade_brief(uid)' in d) = 0 then raise exception 'hud fragment not found'; end if;
  d := replace(d, 'c public.world_characters%rowtype; st int; mx int;', 'c public.world_characters%rowtype; st int; mx int; vy jsonb;');
  d := replace(d, 'PERFORM public.world_death_sweep();', E'vy := public.world_trade_brief(uid);\n  PERFORM public.world_death_sweep();');
  d := replace(d, '''voyage'', public.world_trade_brief(uid)', '''voyage'', vy');
  execute d;
end $m$;

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 11일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 11일' || E' 업데이트\n' else '' end
  || $n$- [싸움] 맵 우두머리 싸움에서 여럿이 거의 동시에 행동을 고르면 가끔 응답이 1~2초 늦던 것을 고쳤습니다.
- [서버 보스] 현장의 서버 보스 소식(다음 출현·흐름이 돌아옴·마름·봉연에 잠김)을 한 줄로 모으고, 누르면 한 창에서 함께 보이게 했습니다. 「흐름이 돌아옴」 줄을 누르면 그림자 토벌 화면으로 넘어가던 것도 이것으로 바뀝니다.
- [현장] 탐색·채집 등을 할 때마다 퀘스트 칸이 줄었다 커지며 화면이 위아래로 튀던 것을 고쳤습니다.
- [가방] 제작하면 제작법 목록이 다시 줄을 서거나 「지금 가능」에서 빠지며 화면이 맨 위로 튀던 것을 고쳤습니다. 거르기·정렬을 바꾸거나 화면을 다시 열기 전까지는 방금 만든 제작법이 그 자리에 남습니다.
- [일지] 기록·의뢰 칸을 보는 중에 제작·채집 등을 하면 칸이 다시 읽히며 맨 위로 돌아가던 것을 고쳤습니다.
$n$ where note_id = '4.0.0' and position('여럿이 거의 동시에 행동을 고르면' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261211000000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
