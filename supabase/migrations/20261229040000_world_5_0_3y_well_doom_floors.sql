do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_well_rules()'::regprocedure);
  a := $a$"name": "마지막 해일", "below": 15, "every": 3}$a$;
  b := $b$"name": "마지막 해일", "below": 15, "every": 3, "floors": [110, 150]}$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'doom rules'; end if;
  execute replace(src, a, b);
  src := pg_get_functiondef('public.world_well_sigs(jsonb,text,integer,boolean)'::regprocedure);
  a := $a$if p_boss then pas := case when p_floor >= (ro ->> 'deep')::int then 'doom' end;$a$;
  b := $b$if p_boss then pas := case when p_floor >= (ro ->> 'deep')::int and p_ru -> 'pas' -> 'doom' -> 'floors' @> to_jsonb(p_floor) then 'doom' end;$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'doom sigs'; end if;
  execute replace(src, a, b);
end $f$;
do $$ begin
  if public.world_well_rules() -> 'pas' -> 'doom' -> 'floors' is null then raise exception 'doom floors'; end if;
  if (public.world_well_sigs(public.world_well_rules(), 'x', 110, true) ->> 'pas') is distinct from 'doom'
     or (public.world_well_sigs(public.world_well_rules(), 'x', 120, true) ->> 'pas') is not null
     or (public.world_well_sigs(public.world_well_rules(), 'x', 150, true) ->> 'pas') is distinct from 'doom'
     or (public.world_well_sigs(public.world_well_rules(), 'x', 10, true) ->> 'pas') is not null then raise exception 'doom check'; end if;
end $$;
update public.world_patch_notes set body = body || $pn$

## 12월 29일 업데이트
- [이야기] 대사 창의 서술 줄을 기울이지 않고 옅은 색으로만 보이게 했습니다.
- [그림자] 협동 기술의 다시 쓰기 시간이 끝나는 순간 단추가 바로 풀립니다(다른 행동을 한 번 해야 풀리던 것을 고침).
- [채팅] 파티 채팅에서 이어 쓴 말 바로 뒤에 올린 준비 확인 칸이 세로로 찌그러지던 것을 고쳤습니다.
- [큰 짐승] 쉼터에서 자리에 앉아 쉬는 사람은 한동안 아무것도 하지 않아도 다른 사람 그림에서 사라지지 않습니다.
- [큰 짐승] 쉼터 그림을 보는 동안 1분마다 새로 읽어, 나중에 들어온 사람이 그림에 나오지 않던 것을 고쳤습니다.
- [권역 인연] 특산 기부에서 오늘 쌓을 수 있는 몫보다 많이 골라도 거절하지 않고, 그 몫까지만 넘긴 뒤 남는 것은 가방에 그대로 둡니다.
- [별채] 이부자리·그물 침상에 누우면 몸이 가구에 가려지던 것을 고쳤습니다.
- [깊은 우물] 깊은 층 우두머리들의 수법을 우두머리마다 덜 겹치게 다듬었습니다.$pn$ where note_id = '5.0.0' and position('## 12월 29일 업데이트' in body) = 0;
update public.world_app_meta set value = '20261229040000' where key = 'db_version';
