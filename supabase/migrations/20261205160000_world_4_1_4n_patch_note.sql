update public.world_patch_notes set body = body || $pn$
- [지도] 지도를 열거나 본토·건넛누리를 오갈 때, 마지막으로 맞춰 둔 확대 배율 그대로 뜹니다(건넛누리 지도가 확대된 채 뜨던 것).
- [알림] 기기에서 띄운 알림(원정 귀환·침식 경고)을 확인할 때 생기던 오류를 고쳤습니다.
$pn$ where note_id = '4.0.0';
