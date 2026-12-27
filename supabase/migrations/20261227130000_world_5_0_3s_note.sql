update public.world_patch_notes set body = body || $N$

## 12월 27일 업데이트
- [별채 마당] 나무처럼 밑동이 한 칸인 가구는 고르거나 놓을 때 밑동 한 칸만 표시하고, 누른 칸에 밑동이 오도록 놓입니다. 밑동만 마당 안에 있으면 가지는 담 밖으로 나가도 놓을 수 있습니다.
- [깊은 우물] 「밀물」 층에서 이번 라운드에 밀리는 사람에게 미리 알려 줍니다. 밀리는 라운드에 고른 공격·기술·물품은 방어로 바뀝니다.
- [그림] 그림을 그리는 창(액자·등불 그림, 옷·눈입·머리 도안, 가구 도안)에서 Ctrl+Z(맥은 Cmd+Z)로 되돌릴 수 있습니다.
- [비무] 연승 방지 무게가 첫 우승부터 붙습니다. 지난 대회 우승자는 다음 대회에서 바로 무게를 지고, 잇달아 우승할수록 무게가 늘어납니다.
- [비무] 팀전에서는 두 사람 가운데 무게가 높은 쪽을 짝도 함께 집니다.
- [비무] 팀전이 합 상한까지 가면 남은 기세와 준 피해를 반씩 보고 판정합니다.
- [비무] 비무에서 조련사의 동무 피해를 조금 낮췄습니다.$N$
 where note_id = '5.0.0' and position('## 12월 27일 업데이트' in body) = 0 and right(rtrim(body), 80) like '%지금 할 수 없는 까닭이 뜹니다.%';
do $$ begin if not exists (select 1 from public.world_patch_notes where note_id = '5.0.0' and position('## 12월 27일 업데이트' in body) > 0) then raise exception 'patch note not appended'; end if; end $$;
update public.world_app_meta set value = '20261227130000' where key = 'db_version';
