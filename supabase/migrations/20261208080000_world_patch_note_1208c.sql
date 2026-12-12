update public.world_patch_notes set body = body || $n$- [제작] 전체 목록이나 검색 결과에서 다른 제작법으로 넘어간 뒤에도 「이전」으로 보던 목록과 검색어로 돌아갈 수 있습니다.
$n$ where note_id = '4.0.0' and position('[제작] 전체 목록이나 검색 결과에서' in body) = 0;
