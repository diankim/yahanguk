update public.world_patch_notes set body = body || $N$
- [캐릭터] 능력치를 나눌 때 + / − 단추를 꾹 누르면 이어서 오르내리고, 주 능력치 칸에 넣을 포인트를 숫자로 바로 적을 수 있습니다.
- [캐릭터] 자율 활동·이동 중에 「직업 바꾸기」를 누르면 빈 알림만 뜨던 것을 고쳤습니다. 지금 할 수 없는 까닭이 뜹니다.$N$
 where note_id = '5.0.0' and position('주 능력치 칸에 넣을 포인트를 숫자로' in body) = 0 and right(rtrim(body), 120) like '%검은 테두리를 그대로 둡니다.%';
update public.world_app_meta set value = '20261226130000' where key = 'db_version';
