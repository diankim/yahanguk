insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired) values
 ('wl_f10', '우물 문턱', 'spiral', '마른 우물의 첫 쉼돌에 이름을 새겼다.', '깊은 우물 10층에 닿는다', '{}', true, false, '{"well":"deep","n":10}', 4101, '깊은 우물', 1, false),
 ('wl_f30', '서른 길 아래', 'spiral', '두레박줄이 닿지 않는 곳까지 내려갔다.', '깊은 우물 30층에 닿는다', '{}', true, false, '{"well":"deep","n":30}', 4102, '깊은 우물', 2, false),
 ('wl_f50', '물금 아래', 'spiral', '벽에 새긴 가장 낮은 물금보다 더 내려갔다.', '깊은 우물 50층에 닿는다', '{}', true, false, '{"well":"deep","n":50}', 4103, '깊은 우물', 2, false),
 ('wl_f100', '백 층의 숨', 'spiral', '숨이 물처럼 무거운 곳에서도 발을 옮겼다.', '깊은 우물 100층에 닿는다', '{}', true, false, '{"well":"deep","n":100}', 4104, '깊은 우물', 3, false),
 ('wl_f150', '얽힘을 읽는 이', 'spiral', '겹친 수법을 하나씩 풀며 내려갔다.', '깊은 우물 150층에 닿는다', '{}', true, false, '{"well":"deep","n":150}', 4105, '깊은 우물', 4, false),
 ('wl_f200', '우물 바닥', 'spiral', '끝없다던 우물의 바닥에 손을 짚었다.', '깊은 우물 바닥(200층)에 닿는다', '{}', true, false, '{"well":"deep","n":200}', 4106, '깊은 우물', 5, false),
 ('wl_lap1', '한 바퀴 두레박', 'spiral', '바닥을 찍고 다시 우물 어귀로 올라왔다.', '깊은 우물을 한 바퀴 돈다', '{}', true, false, '{"well":"laps","n":1}', 4107, '깊은 우물', 3, false),
 ('wl_lap3', '세 바퀴 두레박', 'spiral', '세 번 바닥을 보고도 또 내려간다.', '깊은 우물을 세 바퀴 돈다', '{}', true, false, '{"well":"laps","n":3}', 4108, '깊은 우물', 4, false),
 ('wl_lap5', '우물지기', 'spiral', '우물 어귀 사람들이 그 이름을 기억한다.', '깊은 우물을 다섯 바퀴 돈다', '{}', true, false, '{"well":"laps","n":5}', 4109, '깊은 우물', 4, false),
 ('wl_lap10', '마르지 않는 두레박', 'spiral', '열 바퀴를 돌아도 두레박은 비지 않았다.', '깊은 우물을 열 바퀴 돈다', '{}', true, false, '{"well":"laps","n":10}', 4110, '깊은 우물', 5, false),
 ('wl_dash', '단숨에', 'spiral', '쉼돌에 기대지 않고 1층부터 바닥까지 한 번에 내려갔다.', '쉼돌 없이 1층부터 바닥까지 한 번에 내려간다', '{}', true, true, '{"well":"dash","n":1}', 4111, '깊은 우물', 5, false),
 ('wl_dash_solo', '혼자 단숨에', 'spiral', '아무도 없이, 쉬지도 않고 바닥까지.', '혼자 쉼돌 없이 1층부터 바닥까지 한 번에 내려간다', '{}', true, true, '{"well":"dash_solo","n":1}', 4112, '깊은 우물', 5, false),
 ('wl_dash0', '맨손 단숨에', 'spiral', '우물 기운 한 겹 없이 시작해 바닥까지 단숨에.', '우물 기운 0으로 시작한 바퀴에서 단숨에 바닥까지 내려간다', '{}', true, true, '{"well":"dash0","n":1}', 4113, '깊은 우물', 5, false)
on conflict (title_key) do nothing;
