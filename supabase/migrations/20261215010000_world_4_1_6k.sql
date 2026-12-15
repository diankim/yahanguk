update public.world_patch_notes set body = body || E'- [싸움 화면] 휴대폰 가로 화면에서 수법 띠를 맵 위로 옮기고 맵을 가운데에 둡니다. 단축 막대는 세로와 같은 네 칸·같은 자리이고, 화면 전체가 밀리지 않고 파티 창 안에서만 굴러갑니다.\n- [싸움 화면] 휴대폰에서 파티원이 다섯 넘으면 세로는 네 칸, 가로는 두 칸으로 촘촘히 보입니다. 넷까지는 예전과 같습니다.\n- [싸움 화면] 수법 띠의 높이를 고정해, 낌새나 수법 줄이 바뀌어도 맵이 움직이지 않습니다.\n- [싸움 화면] 휴대폰에서 파티원을 한 번 누르면 대상만 고르고, 두 번 누르면 비치는 정보 창이 뜹니다. 아무 데나 누르면 사라집니다.\n- [싸움 화면] 휴대폰 피해 기록판이 다시 비쳐 보입니다.\n- [싸움 화면] 휴대폰 세로 화면에서 맵이 남는 높이만큼 커지고, 내 체력과 단축 막대는 화면 아래에 붙습니다.\n- [단축 막대] 휴대폰에서 물품 수량과 기술의 영력·기력·탄약 소모가 작게 함께 보입니다.\n'
  where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261215010000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
