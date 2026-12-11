create or replace function public.world_beast_rule_count(p_owner uuid, p_rule jsonb)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return case p_rule ->> 'beast'
    when 'seat' then (select count(*) from public.world_beast_seats s where s.owner_id = p_owner)
    when 'fed' then (select count(*) from public.world_beast_feeds f where f.owner_id = p_owner)
    when 'emotes' then coalesce((select s.emotes from public.world_beast_seats s where s.owner_id = p_owner), 0)
    when 'ride' then (select count(*) from public.world_beast_rides r where r.owner_id = p_owner)
    else 0 end;
end $f$;
revoke all on function public.world_beast_rule_count(uuid, jsonb) from public, anon, authenticated;

select pg_temp.yh_fix('world_title_rule_ok', array[
  $a$ELSIF p_rule ? 'mentor' THEN RETURN public.world_mentor_rule_count(p_owner, p_rule) >= n;$a$,
  $a$ELSIF p_rule ? 'mentor' THEN RETURN public.world_mentor_rule_count(p_owner, p_rule) >= n;
  ELSIF p_rule ? 'beast' THEN RETURN public.world_beast_rule_count(p_owner, p_rule) >= n;$a$]);
select pg_temp.yh_fix('world_title_rule_progress', array[
  $a$elsif p_rule ? 'mentor' then v := public.world_mentor_rule_count(p_owner, p_rule);$a$,
  $a$elsif p_rule ? 'mentor' then v := public.world_mentor_rule_count(p_owner, p_rule); elsif p_rule ? 'beast' then v := public.world_beast_rule_count(p_owner, p_rule);$a$]);
select pg_temp.yh_fix('world_title_award_check', array[
  $a$    IF r ? 'mentor' AND p_event_type IS NOT NULL AND p_event_type <> 'mentor' THEN CONTINUE; END IF;$a$,
  $a$    IF r ? 'mentor' AND p_event_type IS NOT NULL AND p_event_type <> 'mentor' THEN CONTINUE; END IF;
    IF r ? 'beast' AND p_event_type IS NOT NULL AND p_event_type <> 'beast' THEN CONTINUE; END IF;$a$]);

insert into public.world_title_catalog(title_key, title_name, icon, description, condition_text, bonus, active, hidden, rule, sort, category, grade, retired) values
 ('bs_first', '첫 오름', 'route', '흐르는 등 위에 처음 발을 디뎠다.', '큰 짐승의 등 위 쉼터에서 자리를 고른다', '{}', true, false, '{"beast":"seat","n":1}', 4001, '큰 짐승', 1, false),
 ('bs_feed30', '짐승지기', 'leaf', '서른 날, 짐승은 그 손을 알아본다.', '서로 다른 날 짐승에게 먹이를 30번 준다', '{}', true, false, '{"beast":"fed","n":30}', 4002, '큰 짐승', 3, false),
 ('bs_emote100', '등 위의 너스레', 'users', '쉼터에서 나눈 몸짓이 백 번을 넘었다.', '쉼터에서 감정 표현을 100번 한다', '{}', true, false, '{"beast":"emotes","n":100}', 4003, '큰 짐승', 2, false),
 ('bs_ride', '지름길 손님', 'map', '짐승이 먼 길을 한달음에 데려다주었다.', '짐승의 지름길을 탄다', '{}', true, false, '{"beast":"ride","n":1}', 4004, '큰 짐승', 3, false)
on conflict (title_key) do nothing;
