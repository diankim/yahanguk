create or replace function public.world_well_rules()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select x || y || jsonb_build_object('gm', (x -> 'gm') || (y -> 'sig'), 'tools', (x -> 'tools') || (y -> 'tools_add'), 'chest', jsonb_set(jsonb_set(x -> 'chest', '{pool,silver}', (x -> 'chest' -> 'pool' -> 'silver') || (y -> 'pool_add' -> 'silver')), '{pool,gold}', (x -> 'chest' -> 'pool' -> 'gold') || (y -> 'pool_add' -> 'gold'))) from (select (jsonb_build_object('sig', jsonb_build_object('heavy', jsonb_build_object('name', '강타', 'sev', 1, 'from', 1, 'tell', '{who} 몸을 낮추고 한 사람을 노려본다.', 'due', '{who} 몸을 날린다!', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('guard')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 45), 'ok', '노려진 사람이 받아 냈다.', 'fail', '노려진 사람이 고스란히 얻어맞았다.', 'tgt', true), 'sweep', jsonb_build_object('name', '휩쓸기', 'sev', 1, 'from', 1, 'tell', '{who} 꼬리를 크게 뒤로 젖힌다.', 'due', '{who} 꼬리로 바닥을 쓸어 온다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('guard')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 35), 'ok', '모두 버텨 냈다.', 'fail', '버티지 못한 이들이 나뒹굴었다.'), 'ring', jsonb_build_object('name', '물기둥', 'sev', 1, 'from', 1, 'tell', '{who} 발밑의 물이 소용돌이치며 솟구칠 채비를 한다.', 'due', '{who} 주위로 물기둥이 터져 오른다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 35), 'ok', '모두 물러나 있었다.', 'fail', '곁에 남아 있던 이들이 물기둥에 튕겨 났다.'), 'puddle', jsonb_build_object('name', '발밑 웅덩이', 'sev', 1, 'from', 1, 'tell', '한 사람의 발밑에 검은 물이 고이기 시작한다.', 'due', '발밑 물이 끓어오른다!', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 45), 'ok', '발밑을 노린 물이 빈자리를 때렸다.', 'fail', '그 자리에 서 있던 사람 발밑에서 물이 터졌다.', 'tgt', true), 'leech', jsonb_build_object('name', '흡혈', 'sev', 1, 'from', 1, 'tell', '{who} 입을 벌려 물기를 빨아들이기 시작한다.', 'due', '{who} 목을 꿀렁이며 물을 들이켠다.', 'need', jsonb_build_object('t', 'any', 'acts', jsonb_build_array('counter')), 'hit', jsonb_build_object('who', 'none', 'dmg', 0, 'heal', 20), 'ok', '빨아들이던 물줄기가 끊겼다.', 'fail', '물기를 다 빨아들여 상처가 아물었다.'), 'poison', jsonb_build_object('name', '독물', 'sev', 2, 'from', 11, 'tell', '{who} 한 사람에게 검푸른 물을 뱉었다.', 'due', '검푸른 물이 살갗을 파고든다.', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('hold', 'item')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 50), 'ok', '독물이 살갗에 스미지 못했다.', 'fail', '독물이 번져 맞은 사람이 크게 상했다.', 'tgt', true), 'jeer', jsonb_build_object('name', '비웃음', 'sev', 1, 'from', 21, 'tell', '{who} 한 사람을 향해 낄낄거리며 비웃는다.', 'due', '비웃음이 귀에 들러붙는다.', 'need', jsonb_build_object('t', 'call'), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 10, 'curse', 'frail'), 'ok', '이름을 불러 주자 비웃음이 흩어졌다.', 'fail', '비웃음에 맞은 사람의 기가 꺾였다.', 'tgt', true), 'lull', jsonb_build_object('name', '자장가', 'sev', 2, 'from', 61, 'tell', '{who} 낮게 웅얼거리는 노래를 시작한다.', 'due', '노랫소리에 눈꺼풀이 무거워진다.', 'need', jsonb_build_object('t', 'call'), 'hit', jsonb_build_object('who', 'all', 'dmg', 15, 'curse', 'bound'), 'ok', '이름이 불려 모두 정신을 차렸다.', 'fail', '모두 잠결에 손이 풀렸다.'), 'para', jsonb_build_object('name', '저림', 'sev', 2, 'from', 41, 'tell', '{who} 꼬리 끝에서 찌릿한 물빛이 튄다.', 'due', '찌릿한 물이 한 사람에게 날아든다!', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('guard', 'item')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 30, 'curse', 'bound'), 'ok', '몸을 웅크려 저림을 흘려보냈다.', 'fail', '맞은 사람의 손발이 저려 굳었다.', 'tgt', true), 'gaze', jsonb_build_object('name', '물빛 눈', 'sev', 3, 'from', 81, 'tell', '{who} 두 눈을 물빛으로 번쩍이기 시작한다.', 'due', '{who} 번쩍이는 눈으로 방 안을 훑는다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('hold')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 70, 'curse', 'blind'), 'ok', '아무도 눈을 마주치지 않았다.', 'fail', '눈을 마주친 이들이 얼어붙었다.'), 'stun', jsonb_build_object('name', '물보라 떨림', 'sev', 3, 'from', 91, 'tell', '{who} 몸을 부르르 떨며 물방울을 머금는다.', 'due', '{who} 물방울을 사방으로 터뜨린다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('guard', 'item')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 30, 'curse', 'frail'), 'ok', '모두 몸을 웅크려 물보라를 흘려보냈다.', 'fail', '물보라를 맞은 이들이 휘청이며 약해졌다.'), 'burst', jsonb_build_object('name', '부풀어 터짐', 'sev', 2, 'from', 41, 'tell', '{who} 몸이 물을 머금고 둥글게 부풀어 오른다.', 'due', '{who} 금방이라도 터질 듯 부르르 떤다!', 'need', jsonb_build_object('t', 'half', 'acts', jsonb_build_array('counter')), 'hit', jsonb_build_object('who', 'all', 'dmg', 60), 'ok', '부푼 몸을 찔러 바람을 뺐다.', 'fail', '부풀던 몸이 터져 모두를 덮쳤다.'), 'pull', jsonb_build_object('name', '소용돌이', 'sev', 3, 'from', 101, 'tell', '{who} 주위의 물을 소용돌이치게 끌어당긴다.', 'due', '소용돌이 한가운데로 몸이 끌려간다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 70, 'curse', 'heavy'), 'ok', '모두 물살 밖으로 빠져나왔다.', 'fail', '미처 빠져나오지 못한 이들이 소용돌이에 짓눌렸다.'), 'split', jsonb_build_object('name', '갈라 치기', 'sev', 3, 'from', 161, 'tell', '{who} 한 사람을 꼬리로 감아 들어 올린다.', 'due', '물살이 둘로 갈라져 쏟아진다!', 'need', jsonb_build_object('t', 'split', 'tgt', jsonb_build_array('back'), 'rest', jsonb_build_array('guard')), 'hit', jsonb_build_object('who', 'all', 'dmg', 50), 'ok', '갈라진 물살을 저마다 받아 냈다.', 'fail', '갈라진 물살에 모두 휩쓸렸다.', 'tgt', true), 'seq', jsonb_build_object('name', '두 겹 물결', 'sev', 3, 'from', 171, 'tell', '{who} 숨을 두 번에 나눠 깊게 들이쉰다.', 'due', '두 겹 물결이 잇달아 밀려온다!', 'need', jsonb_build_object('t', 'seq', 'first', jsonb_build_array('hold'), 'then', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'all', 'dmg', 50, 'curse', 'heavy'), 'ok', '두 겹 물결을 차례로 넘겼다.', 'fail', '두 겹 물결에 몸이 짓눌렸다.', 'span', 2), 'chorus', jsonb_build_object('name', '엇갈린 노래', 'sev', 3, 'from', 181, 'tell', '{who} 여러 목소리로 한꺼번에 노래하기 시작한다.', 'due', '노랫소리가 한데 겹쳐 울린다!', 'need', jsonb_build_object('t', 'distinct'), 'hit', jsonb_build_object('who', 'all', 'dmg', 45, 'curse', 'frail'), 'ok', '겹친 노래가 서로 엇갈려 흩어졌다.', 'fail', '겹친 노래에 모두 기가 꺾였다.'), 'drag', jsonb_build_object('name', '물밑 끌기', 'sev', 3, 'from', 191, 'tell', '{who} 한 사람의 발목을 물밑에서 움켜쥔다.', 'due', '물밑으로 힘껏 끌어당긴다!', 'need', jsonb_build_object('t', 'pair', 'tgt', jsonb_build_array('hold'), 'rest', jsonb_build_array('call')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 120), 'ok', '끌려가던 사람을 붙잡아 끌어 올렸다.', 'fail', '붙잡힌 사람이 물밑 깊이 끌려갔다.', 'tgt', true), 'death', jsonb_build_object('name', '망자의 호명', 'sev', 3, 'from', 151, 'tell', '{who} 한 사람의 이름을 물밑으로 부르기 시작한다 — 셋을 세면 끌려 들어간다.', 'due', '물밑에서 마지막으로 이름을 부른다!', 'need', jsonb_build_object('t', 'doom'), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 999), 'ok', '불린 이름을 물 위로 되찾았다.', 'fail', '불린 사람이 물밑으로 끌려 들어갔다.', 'tgt', true, 'span', 3), 'adds', jsonb_build_object('name', '새끼 부르기', 'sev', 2, 'from', 1, 'tell', '{who} 물속에서 새끼들을 불러낸다.', 'due', '새끼들이 물 위로 몰려 올라온다!', 'need', jsonb_build_object('t', 'adds'), 'hit', jsonb_build_object('who', 'none', 'dmg', 0), 'ok', '새끼들이 우두머리 곁을 둘러쌌다.', 'fail', '새끼들이 우두머리 곁을 둘러쌌다.', 'boss', true), 'adds_wipe', jsonb_build_object('name', '새끼 떼', 'sev', 3, 'from', 101, 'tell', '{who} 물속에서 새끼 떼를 불러낸다.', 'due', '새끼 떼가 물 위로 몰려 올라온다!', 'need', jsonb_build_object('t', 'adds'), 'hit', jsonb_build_object('who', 'none', 'dmg', 0), 'ok', '새끼 떼가 우두머리 곁을 둘러쌌다.', 'fail', '새끼 떼가 우두머리 곁을 둘러쌌다.', 'boss', true), 'field', jsonb_build_object('name', '끓는 웅덩이', 'sev', 2, 'from', 1, 'tell', '{who} 한 사람의 발밑에 넓은 웅덩이를 편다.', 'due', '웅덩이가 끓는다!', 'need', jsonb_build_object('t', 'tgt', 'acts', jsonb_build_array('back', 'item')), 'hit', jsonb_build_object('who', 'tgt', 'dmg', 55), 'ok', '웅덩이를 벗어났다.', 'fail', '웅덩이 위에서 물이 끓어 살을 파고들었다.', 'tgt', true, 'boss', true), 'push', jsonb_build_object('name', '밀쳐 내기', 'sev', 2, 'from', 1, 'tell', '{who} 커다란 물덩이를 모은다.', 'due', '물덩이가 터지며 모두를 밀쳐 낸다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('guard')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 40, 'curse', 'heavy'), 'ok', '모두 발을 디디고 버텼다.', 'fail', '밀려난 이들이 벽에 부딪혔다.', 'boss', true), 'fear', jsonb_build_object('name', '검은 물안개', 'sev', 2, 'from', 1, 'tell', '{who} 배 밑으로 검은 안개가 피어오른다.', 'due', '안개가 방을 덮는다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('hold')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 35, 'curse', 'bound'), 'ok', '안개를 들이마신 사람이 없었다.', 'fail', '안개를 들이마신 이들이 손을 놓았다.', 'boss', true), 'blast', jsonb_build_object('name', '큰 폭발', 'sev', 3, 'from', 1, 'tell', '{who} 온몸의 물을 한 점으로 모으기 시작한다.', 'due', '한 점으로 모인 물이 터지려 한다!', 'need', jsonb_build_object('t', 'call'), 'hit', jsonb_build_object('who', 'all', 'dmg', 60), 'ok', '이름을 불러 기운을 끊었다.', 'fail', '큰 폭발이 모두를 휩쓸었다.', 'boss', true), 'roar', jsonb_build_object('name', '물너울 외침', 'sev', 2, 'from', 1, 'tell', '{who} 방 끝으로 물러나 숨을 크게 들이쉰다.', 'due', '{who} 방을 가로지르는 물너울 외침을 내지른다!', 'need', jsonb_build_object('t', 'all', 'acts', jsonb_build_array('back')), 'hit', jsonb_build_object('who', 'bad', 'dmg', 40), 'ok', '모두 외침이 닿지 않는 데로 물러나 있었다.', 'fail', '가까이 있던 이들이 외침에 휩쓸렸다.', 'boss', true)), 'pas', jsonb_build_object('regen', jsonb_build_object('name', '물 먹는 살갗', 'from', 1, 'pct', 5, 'line', '{who} 상처가 물을 머금고 아문다.'), 'charge', jsonb_build_object('name', '돌진', 'from', 1, 'dmg', 30, 'line', '{who} 싸움이 열리자마자 한 사람에게 들이받았다.'), 'thorns', jsonb_build_object('name', '가시 비늘', 'from', 31, 'dmg', 8, 'line', '가시 비늘에 찔렸다.'), 'frog', jsonb_build_object('name', '두꺼비 사냥', 'from', 121, 'line', '{who} 두꺼비가 된 {tgt}을(를) 한입에 삼켰다!'), 'skin', jsonb_build_object('name', '굳은 비늘', 'from', 51, 'every', 3, 'cut', 80, 'line', '{who} 온몸에 굳은 비늘을 세웠다 — 칼이 잘 들지 않는다.'), 'rage', jsonb_build_object('name', '끓어오름', 'from', 61, 'round', 5, 'atk', 50, 'line', '{who} 길게 울부짖는다 — 기세가 끓어오른다.'), 'preb', jsonb_build_object('name', '먹이 삼키기', 'from', 71, 'atk', 40, 'cue', '{who} 무언가를 우물우물 삼키는 중이다.', 'line', '{who} 배를 채운 기운이 넘친다.'), 'evade', jsonb_build_object('name', '몸 사리기', 'from', 91, 'every', 4, 'line', '{who} 몸을 잔뜩 웅크린다 — 칼끝이 미끄러질 것이다.'), 'last', jsonb_build_object('name', '절명의 일격', 'from', 101, 'below', 20, 'dmg', 70, 'guard', 50, 'tell', '{who} 쓰러지기 직전, 남은 힘을 끌어모은다 — 「{move}」이(가) {tgt}을(를) 노린다!', 'hit', '「{move}」이(가) {tgt}에게 꽂혔다!', 'moves', jsonb_build_object('bird', '절명의 날갯짓', 'shell', '절명의 집게질', 'ghost', '절명의 곡소리', 'venom', '절명의 독침', 'wood', '절명의 가시뿌리', 'shadow', '절명의 그림자 칼', 'water', '절명의 물너울', 'swarm', '절명의 떼 몰이', 'ward', '절명의 주문', 'mirror', '절명의 거울빛', 'breaker', '절명의 들이받기', 'sky', '절명의 벼락', 'giant', '절명의 내려찍기')), 'doom', jsonb_build_object('name', '마지막 해일', 'boss', true, 'below', 15, 'every', 3, 'pct', 80, 'line', '{who} 남은 물을 모두 끌어올려 쏟아붓는다!')), 'kits', jsonb_build_object('list', jsonb_build_array(jsonb_build_array('heavy', 'sweep', 'ring', 'puddle', 'poison'), jsonb_build_array('heavy', 'ring', 'puddle', 'adds', 'sweep'), jsonb_build_array('heavy', 'field', 'fear', 'heavy', 'field', 'fear'), jsonb_build_array('puddle', 'adds', 'sweep', 'ring', 'fear'), jsonb_build_array('leech', 'ring', 'jeer', 'fear'), jsonb_build_array('heavy', 'field', 'push', 'heavy', 'field', 'push'), jsonb_build_array('ring', 'para', 'pull', 'heavy'), jsonb_build_array('sweep', 'pull', 'roar', 'sweep'), jsonb_build_array('adds', 'ring', 'heavy', 'blast'), jsonb_build_array('adds', 'heavy', 'ring', 'field', 'death')), 'deep_swap', jsonb_build_object('adds', 'adds_wipe'), 'deep_add', jsonb_build_array('gaze', 'lull', 'stun', 'pull', 'gaze', 'stun', 'lull', 'gaze', 'stun', ''), 'shallow_swap', jsonb_build_object('poison', 'field', 'pull', 'push', 'death', 'blast', 'para', 'fear', 'jeer', 'fear')), 'adds', jsonb_build_object('n_extra', 1, 'hp_pct', 0, 'dmg', 12, 'limit', 4, 'boom', 20, 'lure_min', 2, 'lure_max', 3, 'lure_atk', 50, 'boss_name', '새끼', 'bite', '{n}이(가) 달려들어 {tgt}을(를) 물어뜯었다.', 'boom_line', '남은 {name} {n}마리가 한꺼번에 터졌다!', 'wipe_line', '남은 {name} 떼가 한데 모여 모두를 집어삼켰다!', 'down', '{name} 하나를 쓰러뜨렸다(남은 {n}).', 'block', '공격이 {name}에게 가로막혔다.', 'clear', '곁을 지키던 무리를 모두 쓰러뜨렸다.'), 'sp', jsonb_build_object('call', jsonb_build_object('name', '이름 부르기', 'line', '동료들의 이름을 또렷이 불렀다.', 'tip', '내 차례에 공격·방어 대신 동료들의 이름을 부릅니다.'), 'back', jsonb_build_object('name', '물러서기', 'line', '뒤로 물러서 거리를 벌렸다.', 'tip', '내 차례에 공격·방어 대신 뒤로 물러섭니다.'), 'hold', jsonb_build_object('name', '숨 참기', 'line', '숨을 참고 눈을 질끈 감았다.', 'tip', '내 차례에 공격·방어 대신 숨을 참고 눈을 감습니다.'), 'counter', jsonb_build_object('name', '맞받아치기', 'line', '틈을 노려 맞받아쳤다.', 'cut', 50, 'tip', '내 차례에 틈을 노려 칩니다. 평소 공격보다 약합니다.')), 'roster', jsonb_build_object('n', 10, 'span', 6, 'deep', 101, 'deep_mul', 1.5, 'sigs', jsonb_build_array(jsonb_build_array(1, 1), jsonb_build_array(51, 2), jsonb_build_array(151, 3)), 'pas_pct', 45, 'recent', 60, 'preb_now', 50)) || jsonb_build_object('deep_start', jsonb_build_object('floor', 101, 'need', 100, 'aura', 4, 'tools', 3, 'path', 3), 'temper', jsonb_build_object('max', 99, 'blade', 0.3, 'armor', 0.25, 'cost', 2, 'cost_div', 10, 'chest_pct', 25, 'every', 10),
    'size', jsonb_build_object('2', jsonb_build_object('hp', 1.3, 'atk', 0.6), '3', jsonb_build_object('hp', 2.4, 'atk', 0.8)),
    'faint', jsonb_build_object('floors', 2, 'lv', jsonb_build_array(jsonb_build_object('name', '기가 꺾임', 'dealt', 12, 'taken', 20), jsonb_build_object('name', '넋이 나감', 'dealt', 50, 'taken', 100))), 'mech_from', jsonb_build_object('mimic', 999, 'lock', 1, 'trap', 1, 'bridge', 1, 'slide', 1, 'plates', 11, 'fork', 21, 'dark', 21, 'sluice', 31, 'tablet', 41, 'mirror', 61, 'fast', 21, 'poison', 21, 'tide', 31, 'fog', 41, 'stagnant', 51, 'suffocate', 51, 'drought', 61, 'echo', 71, 'shadow', 81, 'blur', 91, 'revive', 101, 'reverse', 121, 'collapse', 141), 'gm_wipe_lo', 40, 'worst', jsonb_build_object('from', 181, 'to', 190), 'tools_add', jsonb_build_object('incense', jsonb_build_object('off', jsonb_build_array('poison'), 'use', 'floor', 'cure', jsonb_build_array('toad', 'frail', 'grudge'), 'name', '정화 향', 'desc', '그 층의 독기를 지우고, 내 「두꺼비」·「약해짐」·「앙심」을 푼다(두꺼비여도 쓸 수 있음).'), 'haze', jsonb_build_object('name', '요기 흐리기', 'use', 'once', 'pct', 60, 'desc', '싸우는 요괴의 요기를 흐려 체력·공격을 크게 깎고 품은 수법을 흩는다(우두머리 빼고).'), 'ebb', jsonb_build_object('name', '요기 줄이기', 'use', 'once', 'desc', '다음 층으로 올라오는 요기를 잦아들게 해 파수꾼 하나와 수법 하나를 줄인다.')), 'pool_add', jsonb_build_object('silver', jsonb_build_array('ebb'), 'gold', jsonb_build_array('haze')), 'tool_from', jsonb_build_object('haze', 21, 'ebb', 21, 'cake', 1, 'spring', 1, 'bell', 1, 'water', 1, 'thread', 1, 'stake', 1, 'rope', 1, 'mirror', 1, 'incense', 1, 'might', 1, 'steel', 1, 'clearw', 1, 'lamp', 21, 'fan', 21, 'channel', 21, 'echo', 31, 'breath', 51, 'feather', 1, 'morph', 51, 'double', 51), 'fx_from', jsonb_build_object('weakn', 1, 'thin', 1, 'dry', 1, 'swift', 1, 'brim', 1, 'murk', 21, 'mire', 21, 'seal', 51, 'mute', 51, 'gloom', 101, 'nopush', 101))) y) yq, (select jsonb_build_object(
    'region', 'bu_town', 'mon_regions', jsonb_build_array('bu_bend', 'bu_lab', 'bu_ledge'),
    'lv', 55, 'quest', 'hwq_15', 'party_max', 4, 'bottom', 200, 'stone', 10, 'slots', 8, 'carry', 2, 'gather_s', 60,
    'mlv', 55, 'guard', jsonb_build_object('elite', jsonb_build_array(0.55, 0.8), 'boss', jsonb_build_array(0.9, 0.9), 'gate', jsonb_build_array(0.6, 0.9), 'mimic', jsonb_build_array(0.7, 0.9), 'mimic_b', jsonb_build_array(0.4, 0.6), 'join', 0.7),
    'gk', jsonb_build_object(
      'elite', jsonb_build_object('name', '파수꾼', 'pool', jsonb_build_array('brace', 'name', 'still', 'wash'), 'n', 1, 'limit', 4),
      'boss', jsonb_build_object('name', '우두머리', 'pool', jsonb_build_array('brace', 'name', 'still', 'wash'), 'n', 2, 'limit', 6),
      'gate', jsonb_build_object('name', '문지기', 'pool', jsonb_build_array('brace', 'name'), 'n', 1, 'limit', 4),
      'lure', jsonb_build_object('name', '유인 덫', 'pool', jsonb_build_array('brace', 'name'), 'n', 1, 'limit', 4),
      'mimic', jsonb_build_object('name', '흉내 상자', 'pool', jsonb_build_array('still', 'wash'), 'n', 1, 'limit', 4)),
    'gm', jsonb_build_object(
      'brace', jsonb_build_object('name', '물벼락', 'do', '한 사람 이상 「방어」', 'when', 'due', 'tell', '{who} 우물물을 한껏 머금는다. 다음 라운드에 쏟아 낸다.', 'due', '물벼락이 쏟아진다 — 누군가 방어로 받아 내야 한다.',
        'solve', '쏟아지는 라운드에 한 사람 이상 「방어」', 'miss', '모두 체력 −40', 'dmg', 40, 'ok', '물벼락을 방패 삼아 받아 냈다 — {who} 휘청인다.', 'fail', '아무도 받아 내지 못해 물벼락이 모두를 덮쳤다.'),
      'name', jsonb_build_object('name', '이름 빼앗기', 'do', '누구든 「이름 부르기」', 'when', 'by', 'tell', '{who} 물속에서 이름을 하나씩 건져 올린다.', 'due', '이름이 물에 잠기기 직전이다 — 누군가 이름을 불러야 한다.',
        'solve', '알린 라운드나 다음 라운드에 누구든 「이름 부르기」', 'miss', '모두 체력 −25 · 한 사람 「두꺼비」', 'dmg', 25, 'ok', '이름을 또렷이 불러 되찾았다 — {whose} 껍질이 벗겨진다.', 'fail', '아무도 이름을 부르지 못해 이름 하나가 물에 잠겼다.'),
      'still', jsonb_build_object('name', '물거울 껍질', 'do', '아무도 치지 않기(방어·물품만)', 'when', 'due', 'tell', '{who} 물거울 같은 껍질을 두르기 시작한다.', 'due', '물거울 껍질이 둘렸다 — 이번 라운드에는 치지 말아야 한다.',
        'solve', '껍질이 둘린 라운드에 아무도 「공격」·「기술」을 하지 않기(방어·물품은 됨)', 'miss', '친 사람마다 체력 −30', 'dmg', 30, 'ok', '아무도 치지 않자 물거울 껍질이 저절로 깨졌다.', 'fail', '물거울 껍질이 친 손을 그대로 되비쳤다.'),
      'wash', jsonb_build_object('name', '검은 물', 'do', '맞은 사람이 「물품」 쓰기 · 누구든 정화 향·바람 부채', 'when', 'by', 'tell', '{who} 한 사람에게 검은 물을 끼얹었다.', 'due', '검은 물이 굳기 직전이다 — 씻어 내야 한다.',
        'solve', '검은 물을 맞은 사람이 알린 라운드나 다음 라운드에 「물품」을 쓰거나, 누구든 정화 향·바람 부채를 쓰기', 'miss', '검은 물을 맞은 사람이 쓰러짐', 'dmg', 999, 'ok', '검은 물을 씻어 냈다 — {who} 힘을 잃는다.', 'fail', '검은 물이 굳어 맞은 사람이 쓰러졌다.')),
    'gm_fog', '{who} 무언가를 꾸민다 — 낌새가 물안개에 가려 다음 라운드에야 보인다.',
    'gm_hold', '수법을 풀기 전에는 {who} 쓰러지지 않는다.', 'gm_wipe', 999,
    'curse_cap', jsonb_build_object('n', 3, 'scope', 'party', 'clear_floor', 1),
    'stance', true,
    'grow', jsonb_build_object('fail', 1, 'rest', 1, 'max', 3),
    'depth', jsonb_build_object('gim_from', 50, 'gim_w', 1,
      'gim_types', jsonb_build_array('charge', 'grapple', 'drain', 'heal', 'shield', 'mirror', 'evade', 'thorns', 'summon')),
    'rest', jsonb_build_object('every', 10, 'at', 5, 'hp', 50, 'sp', 50),
    'boss_max', 4,
    'count', jsonb_build_array(jsonb_build_array(1, 0), jsonb_build_array(20, 1), jsonb_build_array(100, 2)),
    'fight_pct', 50, 'offer', 3, 'week_n', 3, 'week_w', 3,
    'hard', jsonb_build_object('free_below', 50, 'from', 150, 'pct', 10),
    'aura', jsonb_build_object('max', 5, 'dealt', 2, 'taken', 2, 'burn', 3),
    'tokens', __TOKENS__, 'shop', __SHOP__, 'dye', __DYE__, 'first', __FIRST__, 'yard', __YARD__,
    'num', jsonb_build_object('turn_s', 30, 'fast_s', 8, 'fog_fast_s', 6, 'stagnant', 25, 'poison', 5, 'blur', 35, 'shadow', 50, 'shadow_blur', 70,
      'blur_step', 10, 'shadow_every', 3, 'revive_burst', 35, 'revive_hp', 40, 'revive_max', 1, 'revive_dry_hp', 60, 'collapse_r', 6, 'collapse_rv', 3, 'suffocate_s', 180, 'suffocate', 8, 'lock_s', 90, 'dry_cost', 5) || jsonb_build_object('collapse_every', 4, 'collapse_dmg', 50, 'breath_every', 3, 'breath_dmg', 25, 'room_trap', 5, 'mine_dmg', 30, 'boom', 15, 'boom_dmg', 40, 'mimic_gold', 30, 'mon_hp', 100, 'mon_atk', 100, 'fx_lo', 0, 'fx_hi', 1, 'fx_good', 20, 'spring', 12, 'spring_n', 5, 'brim', 25, 'calm', 15, 'murk', 15, 'lure_hp', 50, 'lure_atk', 20) || jsonb_build_object(
      'small', 50, 'toad_rounds', 3, 'gates', 3, 'rise_max', 3, 'listen_cap', 85, 'names', 4, 'read_cap', 85, 'will_cap', 60, 'bridge_base', 40, 'bridge_agi', 1, 'bridge_cap', 95, 'bridge_pull', 30, 'bridge_stake', 30,
      'bridge_heavy', 30, 'bridge_tide', 20, 'bridge_dmg', 20, 'levers', 5, 'feels', 2, 'feel_cap', 85, 'steps', 3, 'steps_deep', 999,
      'trap_cells', 5, 'traps', 2, 'trap_s', 10, 'trap_dmg', 40, 'trap_taken', 10, 'trap_agile', 40, 'keys', 3, 'key_tries', 6, 'key_pct', 40, 'key_per', 1, 'key_dmg', 10, 'gate_atk', 20, 'mimic_guard', 'mimic',
      'mimic', 50, 'peek_pct', 30, 'peek_per', 1, 'bell', 10, 'cake', 35, 'morph', 30, 'feather', 30),
    'boss', jsonb_build_array(jsonb_build_array('fog', 'poison'), jsonb_build_array('tide', 'revive'), jsonb_build_array('stagnant', 'fast', 'blur')),
    'mechs', jsonb_build_object(
      'fog', jsonb_build_object('name', '짙은 안개', 'kind', 'fight', 'hint', '물안개가 짙게 서려 앞이 흐리다.', 'desc', '요괴의 수법 예고가 보이지 않고, 다음 층 낌새도 흐려진다.', 'solve', '등불 가루 · 메아리 돌 · 깨우는 종'),
      'stagnant', jsonb_build_object('name', '고인 물', 'kind', 'fight', 'hint', '발목까지 찬 물이 무겁게 고여 있다.', 'desc', '맞을 때 받는 피해 +25%. 방어로 버티거나 방패 직업이면 늘지 않는다.', 'solve', '마른 숨 · 방어 · 방패 직업'),
      'poison', jsonb_build_object('name', '독기', 'kind', 'fight', 'hint', '매캐한 독기가 바닥에서 피어오른다.', 'desc', '씻지 않으면 내 차례가 끝날 때마다 독이 쌓여 체력 −5·−10·−15…로 커진다. 물품을 한 번 쓰면 그 층 동안 씻긴다. 치유 직업(의무관·진법가)이 현장 기술을 쓰면 모두의 독기가 씻긴다.', 'solve', '정화 향 · 바람 부채 · 물품 쓰기 · 치유 직업 기술'),
      'fast', jsonb_build_object('name', '빠른 물살', 'kind', 'fight', 'hint', '물살이 거세게 휘돈다.', 'desc', '내 차례가 30초에서 8초로 줄어든다. 고르지 못하면 방어로 넘어간다.', 'solve', '물길 돌리기 · 빠른 손'),
      'revive', jsonb_build_object('name', '되살아나는 요괴', 'kind', 'fight', 'hint', '쓰러진 것들이 다시 꿈틀거린다.', 'desc', '마지막 라운드에 체력의 35% 넘게 몰아쳐 끝내지 않으면 쓰러뜨리면 한 번 되살아난다(체력 40%). 묶는 줄로 묶거나 요괴 모습(몸 바꾸기)으로 끝내면 다시 일어나지 못한다.', 'solve', '몸 바꾸기 · 묶는 줄'),
      'reverse', jsonb_build_object('name', '거꾸로 선 물', 'kind', 'fight', 'hint', '물방울이 바닥에서 천장으로 떨어진다.', 'desc', '체력을 채우면 그만큼 도리어 깎인다. 치유 직업(의무관·진법가)이 함께 싸우면 물이 바로 서서 채운 만큼 그대로 든다.', 'solve', '회복 멈추기 · 기운 태우기 · 치유 직업'),
      'drought', jsonb_build_object('name', '메마름', 'kind', 'fight', 'hint', '입안이 바싹 마른다.', 'desc', '싸우는 동안 영력·기력이 차지 않는다.', 'solve', '우물 떡 · 방어로 아끼기'),
      'blur', jsonb_build_object('name', '흐린 이름', 'kind', 'fight', 'hint', '서로 부르는 이름이 물에 번진다.', 'desc', '고른 행동이 35%로 헛돌아 방어가 되고, 라운드마다 헛돌 몫이 10%씩 커진다. 누구든 「이름 부르기」를 하면 그 층 동안 풀린다.', 'solve', '이름 부르기 · 메아리 돌'),
      'shadow', jsonb_build_object('name', '물그림자', 'kind', 'fight', 'hint', '요괴 곁에 똑같은 그림자가 일렁인다.', 'desc', '누구든 「이름 부르기」를 하기 전까지 공격의 절반이 그림자를 쳐 피해가 들지 않고, 셋째 라운드마다 그림자도 한 사람에게 파수꾼만큼 세게 덤빈다. 방패 직업(호위 무사·혈기사)이 함께 싸우면 그림자가 방패에게 덤빈다.', 'solve', '이름 부르기 · 비춰 보는 거울 · 방패 직업 방어'),
      'tide', jsonb_build_object('name', '밀물', 'kind', 'fight', 'hint', '발밑으로 물이 밀려든다.', 'desc', '라운드마다 한 사람(혼자면 한 라운드 걸러)이 밀려 그 차례에는 공격·기술·물품을 하지 못하고 방어가 된다.', 'solve', '쇠말뚝 · 방어를 골라 두기'),
      'collapse', jsonb_build_object('name', '무너지는 바닥', 'kind', 'fight', 'hint', '바닥에 금이 쩍쩍 간다.', 'desc', '넷째 라운드마다 바닥이 꺼진다. 그 라운드에 「방어」를 고른 사람만 버티고, 나머지는 체력 −50.', 'solve', '꺼지는 라운드에 방어'),
      'suffocate', jsonb_build_object('name', '숨 막힘', 'kind', 'fight', 'hint', '숨 쉴 바람이 점점 줄어든다.', 'desc', '셋째 라운드마다 숨이 막힌다. 그 라운드에 「방어」나 「물품」을 고른 사람은 숨을 고르고, 나머지는 체력 −25.', 'solve', '막히는 라운드에 방어·물품 · 바람 부채'),
      'echo', jsonb_build_object('name', '메아리 방', 'kind', 'fight', 'hint', '소리가 몇 겹으로 되울린다.', 'desc', '한 라운드에 누가 이미 고른 행동(방어·이름 부르기·물러서기·숨 참기·맞받아치기 빼고)을 또 고르면 헛것이 된다.', 'solve', '서로 다른 행동 나눠 고르기'),
      'trap', jsonb_build_object('name', '숨은 덫', 'kind', 'room', 'hint', '바닥 돌 몇 개가 미세하게 들떠 있다.', 'desc', '칸 가운데 몇이 덫. 정해진 초 안에 사람마다 한 칸을 고른다. 덫을 밟으면 체력이 깎이고 다음 층 싸움 동안 받는 피해 +10%. 깊을수록 칸·덫이 늘고 고를 시간이 줄고 더 아프다.', 'solve', '길 찾는 실 · 높은 기민(낌새 한 줄) · 여는 물', 'fail', '체력 깎임 · 다음 층 싸움 받는 피해 +10%'),
      'lock', jsonb_build_object('name', '잠긴 문', 'kind', 'room', 'hint', '앞길을 돌문이 막고 있다.', 'desc', '열쇠 조각 셋을 찾아 열거나, 문지기와 싸워 부순다. 헛짚을 때마다 체력 −10, 부수면 깨어난 문지기의 공격 +20%(문지기는 수법을 풀어야 쓰러진다).', 'solve', '여는 물 · 열쇠 찾기(감각) · 부수기'),
      'mimic', jsonb_build_object('name', '흉내 상자', 'kind', 'room', 'hint', '덩그러니 놓인 상자가 숨을 쉬는 것 같다.', 'desc', '열면 도구가 나오거나 상자가 덤빈다(흉내 상자는 수법을 풀어야 쓰러진다). 그냥 지나가도 된다.', 'solve', '비춰 보는 거울 · 살피기(감각)'),
      'fork', jsonb_build_object('name', '갈림길', 'kind', 'stairs', 'hint', '계단 아래 길이 둘로 갈라진다.', 'desc', '어려운 길(수법 하나 더)을 넘기면 우물 기운 한 겹과 상자 한 번을 더 얻는다.', 'solve', '길 고르기'),
      'slide', jsonb_build_object('name', '우물 바닥 물결', 'kind', 'stairs', 'hint', '바닥 아래로 물결이 일렁인다.', 'desc', '상자를 버리고 물결을 타면 한 층을 건너뛴다.', 'solve', '고르기'),
      'sluice', jsonb_build_object('name', '차오르는 물', 'kind', 'room', 'hint', '벽에 수문 여럿이 나란히 박혀 있고 발밑으로 물이 스며든다.', 'desc', '수문 여럿(얕은 층 셋, 깊을수록 늘어남)을 정해진 차례대로 당겨야 물이 빠진다. 틀릴 때마다 물이 한 단 차오르고, 세 단이 차면 떠밀려 넘어가며 모두 무거워지고 다음 층에 수법 하나가 더 걸린다.', 'solve', '귀 기울이기(감각) · 메아리 돌 · 여는 물 · 헤엄쳐 지나가기(모두 우물 기운 한 겹)', 'fail', '모두 「무거워짐」 · 다음 층 수법 하나 더'),
      'tablet', jsonb_build_object('name', '이름 새긴 돌판', 'kind', 'room', 'hint', '이끼 낀 돌판에 이름 몇이 새겨져 있다.', 'desc', '돌판의 이름 가운데 이 우물에 빠진 이의 이름 하나를 불러야 문이 열린다. 틀린 이름을 부른 사람은 두꺼비가 된다(의지로 버틸 수 있음).', 'solve', '살펴 읽기(감각, 사람마다 한 번 · 가짜 하나 지움) · 메아리 돌 · 의지 · 그냥 지나가기(다음 층 수법 하나 더)', 'fail', '부른 사람 「두꺼비」'),
      'plates', jsonb_build_object('name', '무게 발판', 'kind', 'room', 'hint', '바닥 발판 둘에 숫자가 새겨져 있다.', 'desc', '발판 둘에 새긴 무게만큼 사람이 서거나 도구를 올려놓고 누르면 문이 열린다. 사람 한 명·도구 하나가 무게 하나(무거워진 사람과 쇠말뚝은 둘). 무게가 틀린 채 누르면 서 있던 사람이 작아진다.', 'solve', '나눠 서기 · 도구 올려놓기(사라짐) · 쇠말뚝(무게 둘, 남음) · 문 부수기(문지기 싸움)', 'fail', '서 있던 사람 「작아짐」'),
      'bridge', jsonb_build_object('name', '흐르는 다리', 'kind', 'room', 'hint', '거센 물살 위로 미끄러운 디딤돌이 이어진다.', 'desc', '사람마다 한 번 디딤돌을 건넌다. 미끄러지면 떠내려가 체력 −20에 손의 도구 하나를 잃는다. 먼저 건넌 사람이 끌어 주면 뒷사람이 덜 미끄러진다.', 'solve', '기민 · 끌어 주기(먼저 건넌 동료) · 쇠말뚝 · 길 찾는 실(모두 무사) · 묶는 줄(떨어져도 도구를 안 잃음)', 'fail', '체력 −20 · 도구 한 칸 잃음'),
      'dark', jsonb_build_object('name', '어둠 속 손잡이', 'kind', 'room', 'hint', '캄캄한 벽에서 손잡이 몇 개가 손끝에 걸린다.', 'desc', '손잡이 다섯 가운데 하나가 문을 열고 둘은 덫이다. 덫 손잡이를 당긴 사람은 손이 묶이거나 눈이 먼다.', 'solve', '더듬기(감각, 사람마다 두 번 · 덫인지 아닌지) · 등불 가루(모두 비춤) · 나눠 당기기 · 문 밀어젖히기(문지기 싸움)', 'fail', '당긴 사람 「손이 묶임」 또는 「눈멂」'),
      'mirror', jsonb_build_object('name', '되비치는 물거울', 'kind', 'room', 'hint', '바닥의 물이 거울처럼 고요하고, 그 속에서 누군가 걸음을 옮긴다.', 'desc', '물거울 속 그림자의 걸음을 좌우만 뒤바꿔 그대로 디뎌야 한다(둘 이상이면 한 사람이 잇달아 디딜 수 없음). 틀리면 물그림자가 걸어 나와 싸움이 된다.', 'solve', '좌우 바꿔 디디기(차례 맞추기) · 비춰 보는 거울(바른 걸음이 보임) · 돌아가기(길 잃음)', 'fail', '물그림자와 싸움 · 돌아가면 「길 잃음」')),
    'tools', jsonb_build_object(
      'might', jsonb_build_object('name', '힘 돋우는 물', 'use', 'once', 'floors', 3, 'pct', 40, 'desc', '이 층과 다음 두 층 동안 내가 주는 피해 +40%.'),
      'steel', jsonb_build_object('name', '단단한 물', 'use', 'once', 'floors', 3, 'pct', 40, 'desc', '이 층과 다음 두 층 동안 내가 받는 피해 −40%.'),
      'lamp', jsonb_build_object('name', '등불 가루', 'use', 'floor', 'off', jsonb_build_array('fog'), 'cure', jsonb_build_array('blind'), 'desc', '그 층의 짙은 안개를 걷고, 어둠 속 손잡이를 모두 비추고, 내 「눈멂」을 푼다.'),
      'thread', jsonb_build_object('name', '길 찾는 실', 'use', 'floor', 'desc', '숨은 덫 칸을 모두에게 비추고, 흐르는 다리에서는 모두를 무사히 건네준다.'),
      'incense', jsonb_build_object('name', '정화 향', 'use', 'floor', 'off', jsonb_build_array('poison'), 'cure', jsonb_build_array('toad', 'frail'), 'desc', '그 층의 독기를 지우고, 내 「두꺼비」·「약해짐」을 푼다(두꺼비여도 쓸 수 있음).'),
      'bell', jsonb_build_object('name', '깨우는 종', 'use', 'once', 'desc', '파수꾼을 흔들어 체력 −10%, 그 층 동안 수법 예고가 안개에 가리지 않는다.'),
      'water', jsonb_build_object('name', '여는 물', 'use', 'once', 'desc', '싸움이 없는 방(덫·잠긴 문·상자·수문·돌판·발판·다리·손잡이·물거울)에서 쓰면 그 방을 바로 넘긴다(우두머리 층 빼고).'),
      'morph', jsonb_build_object('name', '몸 바꾸기', 'use', 'once', 'desc', '그 층 동안 요괴 모습 — 주는 피해 +30%, 물품을 못 쓴다.'),
      'feather', jsonb_build_object('name', '되살림 깃', 'use', 'once', 'desc', '지니고 쓰면 우물 안에서 다음에 쓰러지는 순간 체력 30으로 다시 일어난다.'),
      'channel', jsonb_build_object('name', '물길 돌리기', 'use', 'floor', 'off', jsonb_build_array('fast'), 'desc', '그 층의 빠른 물살을 돌려 차례를 30초로 되돌린다.'),
      'mirror', jsonb_build_object('name', '비춰 보는 거울', 'use', 'floor', 'off', jsonb_build_array('shadow'), 'desc', '물그림자를 걷고, 그 층 상자의 속을 모두 비추고, 되비치는 물거울의 바른 걸음을 보여 준다.'),
      'rope', jsonb_build_object('name', '묶는 줄', 'use', 'once', 'off', jsonb_build_array('revive'), 'desc', '싸움에서는 이번 라운드 파수꾼의 반격을 묶고 되살아나지 못하게 한다. 흐르는 다리에서는 서로 묶어 떨어져도 도구를 잃지 않는다.'),
      'breath', jsonb_build_object('name', '마른 숨', 'use', 'floor', 'me', true, 'desc', '그 층 동안 나는 고인 물에 피해가 늘지 않는다.'),
      'echo', jsonb_build_object('name', '메아리 돌', 'use', 'floor', 'off', jsonb_build_array('blur'), 'desc', '숨은 수법 이름을 드러내고 흐린 이름을 걷는다. 수문의 차례와 돌판의 바른 이름도 되울려 준다.'),
      'fan', jsonb_build_object('name', '바람 부채', 'use', 'floor', 'off', jsonb_build_array('poison', 'suffocate'), 'cure', jsonb_build_array('heavy'), 'desc', '독기와 막힌 숨을 바람으로 날리고, 내 「무거워짐」을 털어 낸다.'),
      'stake', jsonb_build_object('name', '쇠말뚝', 'use', 'floor', 'me', true, 'desc', '그 층 동안 나는 밀물에 밀리지 않고 흐르는 다리에서 덜 미끄러진다. 무게 발판에 박으면 무게 둘이 된다(사라지지 않음).'),
      'cake', jsonb_build_object('name', '우물 떡', 'use', 'once', 'cure', jsonb_build_array('small'), 'desc', '체력·영력(기력) +35. 메마름에도 든다. 내 「작아짐」을 푼다.'),
      'double', jsonb_build_object('name', '겹쳐 쓰기 부적', 'use', 'once', 'desc', '다음에 쓰는 도구가 사라지지 않고 한 번 더 남는다.'),
      'spring', jsonb_build_object('name', '우물 샘물', 'use', 'once', 'desc', '싸움에서 마시면 다섯 차례 동안 내 차례가 끝날 때마다 체력 +12(마른 샘 층에서는 절반, 거꾸로 선 물에서는 도리어 깎임).'),
      'clearw', jsonb_build_object('name', '맑게 하는 물', 'use', 'once', 'desc', '그 층에 붙은 층 효과를 모두 지운다(이로운 것도 함께).')),
    'tangles', jsonb_build_array(
      jsonb_build_object('k', 'fog_fast', 'a', 'fog', 'b', 'fast', 'name', '예고 없는 급류', 'desc', '예고가 안 보이는 채로 차례가 6초.', 'hard', false),
      jsonb_build_object('k', 'poison_reverse', 'a', 'poison', 'b', 'reverse', 'name', '거꾸로 스민 독', 'desc', '물품으로 독기가 씻기지 않는다. 방어로 버티면 독기 피해가 절반.', 'hard', false),
      jsonb_build_object('k', 'fog_mimic', 'a', 'fog', 'b', 'mimic', 'name', '안개 속 상자', 'desc', '살피기로는 상자를 알아볼 수 없다. 거울이 없으면 반반.', 'hard', true),
      jsonb_build_object('k', 'echo_fast', 'a', 'echo', 'b', 'fast', 'name', '겹메아리 급류', 'desc', '8초 안에 넷이 서로 다른 행동 — 방어도 겹치면 헛것.', 'hard', true),
      jsonb_build_object('k', 'tide_trap', 'a', 'tide', 'b', 'trap', 'name', '밀려드는 덫', 'desc', '칸을 고른 뒤 한 사람이 옆 칸으로 밀린다. 밀린 칸이 덫일 수 있다.', 'hard', true),
      jsonb_build_object('k', 'revive_drought', 'a', 'revive', 'b', 'drought', 'name', '마른 되살이', 'desc', '되살아난 요괴가 체력 60%로 일어난다.', 'hard', false),
      jsonb_build_object('k', 'stagnant_tide', 'a', 'stagnant', 'b', 'tide', 'name', '물먹은 밀물', 'desc', '밀린 사람은 방어해도 고인 물 피해가 는다.', 'hard', false),
      jsonb_build_object('k', 'shadow_blur', 'a', 'shadow', 'b', 'blur', 'name', '흐린 그림자', 'desc', '공격이 그림자를 칠 확률이 70%.', 'hard', true),
      jsonb_build_object('k', 'collapse_revive', 'a', 'collapse', 'b', 'revive', 'name', '무너지는 되살이', 'desc', '파수꾼이 되살아난 뒤에는 셋째 라운드마다 바닥이 꺼진다.', 'hard', false),
      jsonb_build_object('k', 'suffocate_lock', 'a', 'suffocate', 'b', 'lock', 'name', '숨 막힌 문', 'desc', '90초 안에 문을 열지 못하면 문지기와 싸운다.', 'hard', false),
      jsonb_build_object('k', 'poison_suffocate', 'a', 'poison', 'b', 'suffocate', 'name', '짙어지는 독', 'desc', '숨이 막히는 라운드에는 독기 피해가 두 배.', 'hard', false),
      jsonb_build_object('k', 'drought_fast', 'a', 'drought', 'b', 'fast', 'name', '마른 급류', 'desc', '차례를 놓쳐 방어로 넘어가면 영력·기력 −5.', 'hard', false),
      jsonb_build_object('k', 'fog_dark', 'a', 'fog', 'b', 'dark', 'name', '안개 낀 어둠', 'desc', '안개가 걷히지 않으면 손잡이를 더듬어 알 수 없다.', 'hard', true),
      jsonb_build_object('k', 'tide_bridge', 'a', 'tide', 'b', 'bridge', 'name', '밀물 다리', 'desc', '디딤돌을 건널 때 더 미끄럽다.', 'hard', false),
      jsonb_build_object('k', 'echo_sluice', 'a', 'echo', 'b', 'sluice', 'name', '되울리는 수문', 'desc', '귀를 기울이면 절반은 메아리에 섞인 틀린 수문이 들린다.', 'hard', true),
      jsonb_build_object('k', 'shadow_mirror', 'a', 'shadow', 'b', 'mirror', 'name', '그림자 거울', 'desc', '물그림자가 섞여 걸음이 하나 더 길다.', 'hard', true)),
    'shield_jobs', jsonb_build_array('artificer', 'bloodknight'),
    'rooms', jsonb_build_array('sluice', 'tablet', 'plates', 'bridge', 'dark', 'mirror'),
    'tablet_names', jsonb_build_array('두레', '물순', '돌쇠', '바우', '샘이', '우렁', '고무', '방울'),
    'curses', jsonb_build_object(
      'toad', jsonb_build_object('name', '두꺼비', 'floors', 3, 'mate', true, 'desc', '공격·기술·물품과 정화 향 밖의 도구를 못 쓰고(차례는 방어로 넘어감) 방 사물도 누르지 못한다. 싸움에서는 셋째 라운드가 지나면 풀린다.', 'cure', '동료가 풀어 주기 · 정화 향 · 싸움 셋째 라운드 지남 · 쉬는 방 · 3층 지남'),
      'frail', jsonb_build_object('name', '약해짐', 'floors', 2, 'mate', true, 'desc', '주는 피해 −30%, 받는 피해 +30%.', 'cure', '정화 향 · 동료가 풀어 주기 · 쉬는 방 · 2층 지남'),
      'small', jsonb_build_object('name', '작아짐', 'floors', 2, 'mate', false, 'desc', '주는 피해가 절반.', 'cure', '우물 떡 · 쉬는 방 · 2층 지남'),
      'blind', jsonb_build_object('name', '눈멂', 'floors', 2, 'mate', true, 'desc', '수법·예고·방의 낌새가 보이지 않고, 귀 기울이기·살펴 읽기·더듬기를 못 한다.', 'cure', '등불 가루 · 동료가 풀어 주기 · 쉬는 방 · 2층 지남'),
      'heavy', jsonb_build_object('name', '무거워짐', 'floors', 2, 'mate', false, 'desc', '방 사물을 당기거나 누르지 못하고, 발판에서는 무게 둘, 다리에서 잘 미끄러진다.', 'cure', '바람 부채 · 쉬는 방 · 2층 지남'),
      'grudge', jsonb_build_object('name', '앙심', 'floors', 4, 'mate', false, 'desc', '흉내 상자의 앙심 — 체력이 차오르는 모든 것(물품·우물 샘물·넘치는 샘)이 듣지 않는다.', 'cure', '쉬는 방 · 4층 지남'),
      'bound', jsonb_build_object('name', '손이 묶임', 'floors', 2, 'mate', true, 'desc', '물품·도구를 쓰지 못한다.', 'cure', '동료가 풀어 주기 · 쉬는 방 · 2층 지남')),
    'losses', jsonb_build_object('more', '다음 층에 수법 하나 더', 'lost', '길 잃음 · 같은 깊이를 한 번 더 지남', 'lose_tool', '손의 도구 한 칸 잃음', 'lose_aura', '우물 기운 한 겹 잃음'),
    'words', jsonb_build_array('조심해라', '서둘러라', '버텨라', '나눠 골라라', '아껴 둬라', '지나가라'),
    'mark_keep', 20,
    'relics', jsonb_build_array(
      jsonb_build_object('k', 'bell', 'name', '물 먹은 놋종'), jsonb_build_object('k', 'gauge', 'name', '마지막 물금 막대'),
      jsonb_build_object('k', 'bucket', 'name', '바닥 긁은 두레박'), jsonb_build_object('k', 'tile', 'name', '청록 타일 한 장'),
      jsonb_build_object('k', 'lamp', 'name', '꺼지지 않은 기름등'), jsonb_build_object('k', 'rope', 'name', '삭은 두레박 줄'),
      jsonb_build_object('k', 'coin', 'name', '이름 지워진 동전'), jsonb_build_object('k', 'seal', 'name', '수로꾼의 도장'),
      jsonb_build_object('k', 'shell', 'name', '마른 우렁이 껍데기'), jsonb_build_object('k', 'map', 'name', '물길 그린 가죽 지도'),
      jsonb_build_object('k', 'flute', 'name', '물소리 내는 피리'), jsonb_build_object('k', 'stone', 'name', '바닥의 둥근 돌')),
    'titles_at', jsonb_build_array(10, 30, 50, 100, 150, 200),
    'laps_at', jsonb_build_array(1, 3, 5, 10)) || jsonb_build_object('heal_jobs', jsonb_build_array('medic', 'formation'),
    'stack', 3, 'pool', jsonb_build_object('span', 8), 'rare_tools', jsonb_build_array('feather', 'double', 'morph', 'rope', 'water'),
    'floorfx', jsonb_build_object(
      'swift', jsonb_build_object('name', '빠른 물살', 'good', true, 'desc', '싸움에서 주는 피해 +20%.'),
      'brim', jsonb_build_object('name', '넘치는 샘', 'good', true, 'desc', '이 층을 넘기면 모두 체력 +25.'),
      'seal', jsonb_build_object('name', '봉한 물', 'good', false, 'desc', '이 층에서는 물품과 우물 도구를 쓸 수 없다(맑게 하는 물만 됨).'),
      'weakn', jsonb_build_object('name', '무른 손', 'good', false, 'desc', '싸움에서 주는 피해 −25%.'),
      'thin', jsonb_build_object('name', '얕은 숨', 'good', false, 'desc', '싸움에서 받는 피해 +30%.'),
      'dry', jsonb_build_object('name', '마른 샘', 'good', false, 'desc', '체력이 차오르는 모든 것(우물 샘물·물품·넘치는 샘)이 절반만 든다.'),
      'nopush', jsonb_build_object('name', '고인 물', 'good', false, 'desc', '깨우는 종이 파수꾼을 흔들지 못한다.'),
      'murk', jsonb_build_object('name', '흐린 눈', 'good', false, 'desc', '싸움에서 공격이 15% 빗나간다.'),
      'gloom', jsonb_build_object('name', '검은 안개', 'good', false, 'desc', '파수꾼의 공격 +25%, 체력 +20%.'),
      'mire', jsonb_build_object('name', '진창', 'good', false, 'desc', '방에서 귀 기울이기·살펴 읽기·더듬기·열쇠 찾기·다리 건너기가 15만큼 덜 된다.'),
      'mute', jsonb_build_object('name', '잠긴 목', 'good', false, 'desc', '싸움에서 기술을 쓸 수 없다.')),
    'traps', jsonb_build_array(
      jsonb_build_object('k', 'mine', 'name', '지뢰 덫', 'w', 3, 'from', 1, 'desc', '밟은 방의 모두가 체력을 크게 잃는다.'),
      jsonb_build_object('k', 'lure', 'name', '유인 덫', 'w', 3, 'from', 1, 'desc', '물그늘에서 요괴 무리가 몰려나와 그 자리에서 싸움이 벌어진다.'),
      jsonb_build_object('k', 'toad', 'name', '두꺼비 덫', 'w', 2, 'from', 101, 'desc', '밟은 사람이 「두꺼비」가 된다.'),
      jsonb_build_object('k', 'bound', 'name', '침묵 덫', 'w', 2, 'from', 41, 'desc', '밟은 사람의 「손이 묶인다」(도구·물품 못 씀).'),
      jsonb_build_object('k', 'frail', 'name', '약화 덫', 'w', 2, 'from', 61, 'desc', '밟은 사람이 「약해진다」(주는 피해 −30%, 받는 피해 +30%).'),
      jsonb_build_object('k', 'blind', 'name', '먹물 덫', 'w', 1, 'from', 81, 'desc', '밟은 사람의 「눈이 먼다」.'),
      jsonb_build_object('k', 'heavy', 'name', '납 덫', 'w', 1, 'from', 121, 'desc', '밟은 사람이 「무거워진다」.')),
    'pick', jsonb_build_object('dangers', jsonb_build_object(
        'easy', jsonb_build_object('name', '쉬움', 'hp', 80, 'atk', 80, 'gm', false, 'chest', -1),
        'warn', jsonb_build_object('name', '주의', 'hp', 100, 'atk', 100, 'gm', true, 'chest', 0),
        'deadly', jsonb_build_object('name', '매우 위험', 'hp', 135, 'atk', 130, 'gm', true, 'chest', 1)),
      'n', jsonb_build_array(jsonb_build_array(1, 2), jsonb_build_array(50, 3)),
      'w', jsonb_build_array(jsonb_build_array(1, 60, 30, 10), jsonb_build_array(50, 45, 40, 15), jsonb_build_array(100, 30, 45, 25), jsonb_build_array(150, 20, 45, 35))),
    'chest', jsonb_build_object('names', jsonb_build_object('bronze', '동 상자', 'silver', '은 상자', 'gold', '금 상자'),
      'place', jsonb_build_array(30, 45, 20, 5), 'mim', jsonb_build_object('bronze', jsonb_build_array(jsonb_build_array(1, 80, 10)), 'silver', jsonb_build_array(jsonb_build_array(41, 160, 15)), 'gold', jsonb_build_array(jsonb_build_array(121, 999, 20))),
      'w', jsonb_build_array(jsonb_build_array(1, 70, 25, 5), jsonb_build_array(50, 55, 30, 15), jsonb_build_array(100, 45, 33, 22), jsonb_build_array(150, 35, 35, 30)),
      'offer', jsonb_build_object('bronze', 2, 'silver', 3, 'gold', 3), 'aura', jsonb_build_object('gold', 1), 'tk', jsonb_build_object('bronze', 1, 'silver', 2, 'gold', 3),
      'pool', jsonb_build_object('bronze', jsonb_build_array('cake', 'spring'),
        'silver', jsonb_build_array('lamp', 'thread', 'incense', 'mirror', 'fan', 'stake', 'breath', 'echo', 'channel', 'bell', 'water', 'rope', 'spring'),
        'gold', jsonb_build_array('might', 'steel', 'clearw', 'morph', 'feather', 'double', 'might', 'steel', 'clearw'))),
    'room_depth', jsonb_build_array(
      jsonb_build_object('from', 50, 'name', '얕은 바닥 아래', 'num', jsonb_build_object('room_trap', 7, 'mine_dmg', 40, 'boom', 20, 'boom_dmg', 50, 'mimic_gold', 35, 'mon_hp', 115, 'mon_atk', 112, 'fx_lo', 1, 'fx_hi', 1, 'trap_cells', 6, 'traps', 3, 'trap_s', 9, 'trap_dmg', 50, 'key_pct', 35, 'key_dmg', 15, 'gates', 4, 'names', 5, 'read_cap', 75, 'levers', 6, 'feel_cap', 75, 'listen_cap', 75, 'bridge_base', 35, 'bridge_dmg', 25, 'steps', 4, 'mimic', 55)),
      jsonb_build_object('from', 100, 'name', '깊은 물길', 'num', jsonb_build_object('room_trap', 9, 'mine_dmg', 50, 'boom', 25, 'boom_dmg', 60, 'mimic_gold', 40, 'mon_hp', 130, 'mon_atk', 125, 'fx_lo', 1, 'fx_hi', 2, 'trap_cells', 7, 'traps', 3, 'trap_s', 8, 'trap_dmg', 60, 'keys', 4, 'key_pct', 30, 'key_dmg', 20, 'gates', 5, 'names', 6, 'read_cap', 65, 'levers', 7, 'feel_cap', 65, 'listen_cap', 65, 'bridge_base', 30, 'bridge_dmg', 30, 'steps', 5, 'mimic', 60)),
      jsonb_build_object('from', 150, 'name', '바닥 가까이', 'num', jsonb_build_object('room_trap', 11, 'mine_dmg', 60, 'boom', 30, 'boom_dmg', 70, 'mimic_gold', 45, 'mon_hp', 150, 'mon_atk', 140, 'fx_lo', 2, 'fx_hi', 3, 'trap_cells', 7, 'traps', 4, 'trap_s', 7, 'trap_dmg', 70, 'keys', 4, 'key_pct', 25, 'key_dmg', 25, 'gates', 6, 'names', 7, 'read_cap', 55, 'levers', 8, 'feel_cap', 55, 'listen_cap', 55, 'bridge_base', 25, 'bridge_dmg', 35, 'steps', 6, 'mimic', 65)))) x) q);
end $f$;

create or replace function public.world_well_num(p_ru jsonb, p_floor int)
 returns jsonb language sql immutable set search_path to 'pg_catalog', 'public' as $f$
  select (p_ru -> 'num') || coalesce((select d -> 'num' from jsonb_array_elements(p_ru -> 'room_depth') d where (d ->> 'from')::int <= coalesce(p_floor, 1) order by (d ->> 'from')::int desc limit 1), '{}'::jsonb)
$f$;
revoke all on function public.world_well_num(jsonb, int) from public, anon, authenticated;

create or replace function public.world_well_sigs(p_ru jsonb, p_name text, p_floor int, p_boss boolean)
 returns jsonb language plpgsql immutable set search_path to 'pg_catalog', 'public' as $f$
declare ro jsonb := p_ru -> 'roster'; k int; lst text[]; pas text; sev int;
begin
  if p_boss then
    select array_agg(case when p_floor >= (ro ->> 'deep')::int then coalesce(p_ru -> 'kits' -> 'deep_swap' ->> q, q)
        when (p_ru -> 'sig' -> q ->> 'from')::int > p_floor then coalesce(p_ru -> 'kits' -> 'shallow_swap' ->> q, q) else q end order by o) into lst
      from jsonb_array_elements_text(p_ru -> 'kits' -> 'list' -> (((greatest(p_floor, 10) / 10) - 1) % 10)) with ordinality z(q, o);
    if p_floor >= (ro ->> 'deep')::int and coalesce(p_ru -> 'kits' -> 'deep_add' ->> (((greatest(p_floor, 10) / 10) - 1) % 10), '') <> '' then
      lst := lst || (p_ru -> 'kits' -> 'deep_add' ->> (((greatest(p_floor, 10) / 10) - 1) % 10));
    end if;
  else
    select (c ->> 1)::int into k from jsonb_array_elements(ro -> 'sigs') c where (c ->> 0)::int <= p_floor order by (c ->> 0)::int desc limit 1;
    select array_agg(q order by o) into lst from (select q, row_number() over (order by md5(p_name || ':' || q)) o
      from jsonb_object_keys(p_ru -> 'sig') q where (p_ru -> 'sig' -> q ->> 'from')::int <= p_floor and not coalesce((p_ru -> 'sig' -> q ->> 'boss')::boolean, false)
        and (p_ru -> 'sig' -> q ->> 'from')::int > p_floor - (ro ->> 'recent')::int) z where o <= 1;
    lst := coalesce(lst, '{}'::text[]) || array(select q from (select q, row_number() over (order by md5(p_name || ':' || q)) o
      from jsonb_object_keys(p_ru -> 'sig') q where (p_ru -> 'sig' -> q ->> 'from')::int <= p_floor and not coalesce((p_ru -> 'sig' -> q ->> 'boss')::boolean, false)
        and not q = any(coalesce(lst, '{}'::text[]))) z where o <= k - coalesce(array_length(lst, 1), 0) order by o);
  end if;
  if p_boss then pas := case when p_floor >= (ro ->> 'deep')::int then 'doom' end;
  elsif ('x' || substr(md5(p_name || ':pas'), 1, 4))::bit(16)::int % 100 < (ro ->> 'pas_pct')::int or p_floor between (p_ru -> 'worst' ->> 'from')::int and (p_ru -> 'worst' ->> 'to')::int then
    select q into pas from jsonb_object_keys(p_ru -> 'pas') q where not coalesce((p_ru -> 'pas' -> q ->> 'boss')::boolean, false) and (p_ru -> 'pas' -> q ->> 'from')::int <= p_floor order by md5(p_name || ':' || q) limit 1;
  end if;
  select coalesce(max((p_ru -> 'sig' -> q ->> 'sev')::int), 1) into sev from unnest(lst) q;
  if pas in ('rage', 'preb', 'frog') then sev := sev + 1; end if;
  return jsonb_build_object('list', to_jsonb(coalesce(lst, '{}'::text[])), 'pas', pas, 'danger', case when sev <= 1 then 'easy' when sev = 2 then 'warn' else 'deadly' end);
end $f$;
revoke all on function public.world_well_sigs(jsonb, text, int, boolean) from public, anon, authenticated;

create or replace function public.world_well_room_dmg(p_dmg int, p_armor int)
 returns int language sql immutable as $f$
  select greatest(0, round(p_dmg * (1 - least(p_armor, 30) * 0.8 / 100.0)))::int
$f$;

create or replace function public.world_well_faint(p_run uuid, p_uid uuid, p_name text)
 returns void language plpgsql security definer set search_path = public, pg_temp as $f$
declare ru jsonb := public.world_well_rules(); fw jsonb; lv int; nm text;
begin
  select coalesce(well -> 'faint', '{}'::jsonb) into fw from public.world_bijang_members where run_id = p_run and owner_id = p_uid;
  lv := case when coalesce((fw ->> 'left')::int, 0) > 0 then 2 else 1 end;
  nm := ru -> 'faint' -> 'lv' -> (lv - 1) ->> 'name';
  update public.world_bijang_members set well = well || jsonb_build_object('cur', '{}'::jsonb, 'faint', jsonb_build_object('s', lv, 'left', (ru -> 'faint' ->> 'floors')::int))
   where run_id = p_run and owner_id = p_uid;
  perform public.world_bijang_say(p_run, jsonb_build_array(p_name || ' · 쓰러지며 걸려 있던 우물 상태가 씻겨 나갔지만 「' || nm || '」.'));
end $f$;
revoke all on function public.world_well_faint(uuid, uuid, text) from public, anon, authenticated;
