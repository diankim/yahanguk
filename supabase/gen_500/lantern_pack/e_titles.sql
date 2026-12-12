insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade) values
('mt_feast1', '잔칫상 차린 이', 'users', '이름 없이 차린 상에 새내기 다섯이 둘러앉았다.', '등롱 꾸러미 잔칫상을 1번 차린다', '{}', true, false, '{"mentor": "feast", "n": 1}', 1608, '선배와 새내기', 3),
('mt_feast5', '마을 잔치의 주인', 'users', '누가 차렸는지 아무도 모르지만, 상은 늘 넉넉했다.', '등롱 꾸러미 잔칫상을 5번 차린다', '{}', true, false, '{"mentor": "feast", "n": 5}', 1609, '선배와 새내기', 4),
('mt_feast20', '이름 없는 큰손', 'users', '야행국 새내기라면 한 번쯤 그 잔칫상에서 밥을 얻어먹었다.', '등롱 꾸러미 잔칫상을 20번 차린다', '{}', true, true, '{"mentor": "feast", "n": 20}', 1610, '선배와 새내기', 5)
on conflict (title_key) do update set title_name = excluded.title_name, description = excluded.description, condition_text = excluded.condition_text,
  bonus = excluded.bonus, hidden = excluded.hidden, rule = excluded.rule, sort = excluded.sort, category = excluded.category, grade = excluded.grade, active = true;
