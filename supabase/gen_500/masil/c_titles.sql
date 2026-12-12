insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired) values
 ('mv_5', '마실 다니는 동무', 'heart', '동무가 다른 집 마당 다섯 곳을 기억한다.', '동무가 마실로 처음 가 본 마당이 5곳이 된다', '{}', true, false, '{"home":"masil","n":5}', 4111, '별채', 1, false),
 ('mv_15', '골목을 아는 동무', 'heart', '어느 대문이 열려 있는지 동무가 먼저 안다.', '동무가 마실로 처음 가 본 마당이 15곳이 된다', '{}', true, false, '{"home":"masil","n":15}', 4112, '별채', 2, false),
 ('mv_30', '온 동네 손님', 'heart', '서른 집 마당 어디서나 반기는 얼굴이다.', '동무가 마실로 처음 가 본 마당이 30곳이 된다', '{}', true, false, '{"home":"masil","n":30}', 4113, '별채', 3, false)
on conflict (title_key) do nothing;
