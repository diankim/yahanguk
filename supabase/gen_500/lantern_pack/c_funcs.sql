create or replace function public.world_mentor_gift_give(p_id bigint)
 returns uuid language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare gr jsonb := public.world_mentor_rules() -> 'gift'; g public.world_mentor_gifts%rowtype; pk jsonb; feast boolean;
  d date := public.world_mentor_today(); wk date := d - (extract(isodow from d)::int - 1);
  rid uuid; mk int; inv jsonb; cap int; room int; k int; spill jsonb := '{}'::jsonb; x record; got text[] := '{}'; v_gil int;
begin
  select * into g from public.world_mentor_gifts where id = p_id and status = 'wait' for update;
  if not found then return null; end if;
  select p into pk from jsonb_array_elements(gr -> 'packs') p where p ->> 'key' = g.pack;
  if pk is null then return null; end if;
  feast := coalesce((pk ->> 'feast')::boolean, false);
  with cand as (
    select c.owner_id, c.level, c.gil from public.world_characters c
     where c.owner_id <> g.buyer_id and not coalesce(c.is_dead, false)
       and c.updated_at > now() - make_interval(days => (gr ->> 'active_days')::int)
       and not exists (select 1 from public.world_staff s where s.owner_id = c.owner_id)
       and not exists (select 1 from public.world_blocks b where (b.owner_id = g.buyer_id and b.blocked_id = c.owner_id) or (b.owner_id = c.owner_id and b.blocked_id = g.buyer_id))
       and (g.feast_id is null or not exists (select 1 from public.world_mentor_gifts o where o.feast_id = g.feast_id and o.recv_id = c.owner_id))
       and case when feast then coalesce((select y.recv_feast from public.world_mentor_gift_day y where y.owner_id = c.owner_id and y.day = d), 0) < (gr ->> 'recv_feast_day')::int
         else coalesce((select y.recv from public.world_mentor_gift_day y where y.owner_id = c.owner_id and y.day = d), 0) < (gr ->> 'recv_day')::int
          and coalesce((select sum(y.recv) from public.world_mentor_gift_day y where y.owner_id = c.owner_id and y.day >= wk), 0) < (gr ->> 'recv_week')::int end)
  select coalesce(
    (select owner_id from cand where level <= (gr ->> 'max_lv')::int order by random() limit 1),
    (select owner_id from (select owner_id from cand order by gil, owner_id limit (gr ->> 'poor_n')::int) p order by random() limit 1)) into rid;
  if rid is null then return null; end if;
  select coalesce(inventory, '{}'::jsonb) into inv from public.world_characters where owner_id = rid for update;
  cap := public.world_bag_limit(rid);
  for x in select key, value::int n from jsonb_each_text(pk -> 'items') order by key loop
    room := public.world_bag_room(inv, x.key, cap, rid);
    k := greatest(0, least(room, x.n));
    if k > 0 then inv := public.world_inv_add(inv, x.key, k); end if;
    if x.n > k then spill := spill || jsonb_build_object(x.key, x.n - k); end if;
    got := got || ((select item_name from public.world_item_catalog where item_id = x.key) || ' ' || x.n);
  end loop;
  v_gil := coalesce((pk ->> 'gil')::int, 0);
  update public.world_characters set inventory = inv, gil = gil + v_gil, updated_at = now() where owner_id = rid;
  perform public.world_letter_spill(rid, spill);
  if v_gil > 0 then
    insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (rid, 'mentor_gift_get', v_gil, false, jsonb_build_object('pack', g.pack));
  end if;
  insert into public.world_mentor_gift_day(owner_id, day, recv, recv_feast) values (rid, d, case when feast then 0 else 1 end, case when feast then 1 else 0 end)
  on conflict (owner_id, day) do update set recv = world_mentor_gift_day.recv + excluded.recv, recv_feast = world_mentor_gift_day.recv_feast + excluded.recv_feast;
  update public.world_mentor_gifts set recv_id = rid, status = 'sent', done_at = now() where id = p_id;
  mk := greatest(0, least((pk ->> 'merit')::int / coalesce((pk ->> 'n')::int, 1),
    (public.world_mentor_rules() ->> 'day_cap')::int - coalesce((select sum(l.merit) from public.world_mentor_log l where l.day = d and l.mentor_id = g.buyer_id), 0)));
  insert into public.world_mentor_log(day, mentor_id, mentee_id, kind, n, merit, xp) values (d, g.buyer_id, g.buyer_id, 'gift', 1, mk, 0)
  on conflict (day, mentor_id, mentee_id, kind) do update set n = world_mentor_log.n + 1, merit = world_mentor_log.merit + excluded.merit;
  if mk > 0 then
    insert into public.world_mentor_merit(owner_id, merit, total) values (g.buyer_id, mk, mk)
    on conflict (owner_id) do update set merit = world_mentor_merit.merit + excluded.merit, total = world_mentor_merit.total + excluded.total, updated_at = now();
  end if;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (rid, 'mentor_gift', case when feast then '익명의 선배가 차린 잔칫상' else '익명의 선배가 보낸 꾸러미' end,
    public.world_josa(pk ->> 'name', '이', '가') || ' 닿았습니다. ' || array_to_string(got, ' · ')
      || case when v_gil > 0 then ' · ' || v_gil || '전' else '' end
      || case when spill <> '{}'::jsonb then ' (가방이 차서 일부는 창고에 넣었습니다)' else '' end,
    jsonb_build_object('pack', g.pack, 'feast', feast, 'stored', spill <> '{}'::jsonb));
  return rid;
end $f$;

create or replace function public.world_mentor_gift_buy(p_pack text)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); r jsonb := public.world_mentor_rules(); gr jsonb := public.world_mentor_rules() -> 'gift'; pk jsonb;
  c record; d date := public.world_mentor_today(); dy public.world_mentor_gift_day%rowtype; feast boolean; n int; price int; i int;
  gid bigint; last_id bigint; fid bigint; sent int := 0; m0 int; mk int; msg text; staff uuid;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if exists (select 1 from public.world_staff s where s.owner_id = uid) then raise exception '운영진은 등롱 꾸러미를 보낼 수 없습니다.'; end if;
  select p into pk from jsonb_array_elements(gr -> 'packs') p where p ->> 'key' = p_pack;
  if pk is null then raise exception '없는 꾸러미입니다.'; end if;
  feast := coalesce((pk ->> 'feast')::boolean, false);
  n := coalesce((pk ->> 'n')::int, 1);
  price := (pk ->> 'price')::int;
  perform pg_advisory_xact_lock(hashtextextended('mentor_gift', 0));
  m0 := coalesce((select total from public.world_mentor_merit where owner_id = uid), 0);
  select gil, health, downed_at into c from public.world_characters where owner_id = uid for update;
  if c.gil is null then raise exception '캐릭터가 없습니다.'; end if;
  if c.health <= 0 or c.downed_at is not null then raise exception '전투불능 상태에서는 꾸러미를 보낼 수 없습니다.'; end if;
  select * into dy from public.world_mentor_gift_day where owner_id = uid and day = d;
  if feast and coalesce(dy.feasts, 0) >= (gr ->> 'feast_day')::int then raise exception '잔칫상은 하루 %번까지 차릴 수 있습니다.', gr ->> 'feast_day' using hint = 'gift_day'; end if;
  if not feast and coalesce(dy.buys, 0) >= (gr ->> 'buy_day')::int then raise exception '꾸러미는 하루 %개까지 보낼 수 있습니다.', gr ->> 'buy_day' using hint = 'gift_day'; end if;
  if c.gil < price then raise exception '전이 모자랍니다(필요 %전).', price using hint = 'gil'; end if;
  update public.world_characters set gil = gil - price, updated_at = now() where owner_id = uid;
  insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (uid, 'mentor_gift_buy', -price, true, jsonb_build_object('pack', p_pack));
  insert into public.world_mentor_gift_day(owner_id, day, buys, feasts) values (uid, d, case when feast then 0 else 1 end, case when feast then 1 else 0 end)
  on conflict (owner_id, day) do update set buys = world_mentor_gift_day.buys + excluded.buys, feasts = world_mentor_gift_day.feasts + excluded.feasts;
  for i in 1 .. n loop
    insert into public.world_mentor_gifts(buyer_id, pack, feast_id, refund) values (uid, p_pack, fid, price / n + case when i = 1 then price % n else 0 end) returning id into last_id;
    if feast and fid is null then fid := last_id; update public.world_mentor_gifts set feast_id = last_id where id = last_id; end if;
  end loop;
  for gid in select id from public.world_mentor_gifts where buyer_id = uid and status = 'wait' and (id = last_id or (fid is not null and feast_id = fid)) order by id loop
    if public.world_mentor_gift_give(gid) is not null then sent := sent + 1; end if;
  end loop;
  mk := coalesce((select total from public.world_mentor_merit where owner_id = uid), 0) - m0;
  if feast then
    select s.owner_id into staff from public.world_staff s order by s.owner_id limit 1;
    if staff is not null and sent > 0 then
      insert into public.world_chat_messages(channel_type, sender_id, sender_name, content)
      values ('global', staff, '선배 소식', replace(gr ->> 'chat', '{n}', sent || '명'));
    end if;
  end if;
  if mk > 0 or feast then perform public.world_title_award_check(uid, 'mentor'); end if;
  msg := '익명으로 ' || public.world_josa(pk ->> 'name', '을', '를') || ' 보냈습니다.' || case when sent > 0 then ' ' || sent || '명에게 닿았습니다.' else '' end;
  if sent < n then msg := msg || ' ' || case when n > 1 then (n - sent) || '몫은 ' else '' end || '받을 사람을 기다립니다(' || (gr ->> 'wait_days') || '일 안에 닿지 않으면 전을 돌려받고, 챙김은 닿을 때 셉니다).'; end if;
  if mk > 0 then msg := msg || ' 챙김 +' || mk || '.'; end if;
  return jsonb_build_object('ok', true, 'content', msg, 'sent', sent, 'wait', n - sent, 'merit', mk);
end $f$;

create or replace function public.world_mentor_gift_tick()
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare gr jsonb := public.world_mentor_rules() -> 'gift'; g record; sent int := 0; back int := 0; nm text;
begin
  perform pg_advisory_xact_lock(hashtextextended('mentor_gift', 0));
  for g in select * from public.world_mentor_gifts where status = 'wait' order by id loop
    nm := (select p ->> 'name' from jsonb_array_elements(gr -> 'packs') p where p ->> 'key' = g.pack);
    if public.world_mentor_gift_give(g.id) is not null then
      sent := sent + 1;
      perform public.world_title_award_check(g.buyer_id, 'mentor');
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values (g.buyer_id, 'mentor_gift_sent', '꾸러미가 닿았습니다', '기다리던 ' || public.world_josa(coalesce(nm, '꾸러미'), '이', '가') || ' 받을 사람에게 닿았습니다.', jsonb_build_object('pack', g.pack));
    elsif g.created_at < now() - make_interval(days => (gr ->> 'wait_days')::int) then
      update public.world_mentor_gifts set status = 'back', done_at = now() where id = g.id;
      update public.world_characters set gil = gil + g.refund, updated_at = now() where owner_id = g.buyer_id;
      if found and g.refund > 0 then
        insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details) values (g.buyer_id, 'mentor_gift_refund', g.refund, false, jsonb_build_object('pack', g.pack));
        insert into public.world_notifications(user_id, kind, title, content, payload)
        values (g.buyer_id, 'mentor_gift_sent', '꾸러미 값을 돌려받았습니다', public.world_josa(coalesce(nm, '꾸러미'), '이', '가') || ' ' || (gr ->> 'wait_days') || '일 동안 받을 사람을 찾지 못해 ' || g.refund || '전을 돌려받았습니다.', jsonb_build_object('pack', g.pack, 'back', g.refund));
      end if;
      back := back + 1;
    end if;
  end loop;
  delete from public.world_mentor_gift_day where day < public.world_mentor_today() - 14;
  return jsonb_build_object('sent', sent, 'back', back);
end $f$;

create or replace function public.world_mentor_gift_view(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare gr jsonb := public.world_mentor_rules() -> 'gift'; d date := public.world_mentor_today(); dy public.world_mentor_gift_day%rowtype;
begin
  select * into dy from public.world_mentor_gift_day where owner_id = p_uid and day = d;
  return jsonb_build_object(
    'buys', coalesce(dy.buys, 0), 'feasts', coalesce(dy.feasts, 0),
    'sent', (select count(*) from public.world_mentor_gifts where buyer_id = p_uid and status = 'sent'),
    'wait', (select count(*) from public.world_mentor_gifts where buyer_id = p_uid and status = 'wait'),
    'got', (select count(*) from public.world_mentor_gifts where recv_id = p_uid),
    'recent', coalesce((select jsonb_agg(jsonb_build_object('pack', x.pack, 'at', x.done_at) order by x.done_at desc)
      from (select pack, done_at from public.world_mentor_gifts where recv_id = p_uid order by done_at desc limit (gr ->> 'recent')::int) x), '[]'::jsonb));
end $f$;

create or replace function public.world_mentor_rule_count(p_owner uuid, p_rule jsonb)
 returns numeric
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  select case p_rule ->> 'mentor'
    when 'total' then coalesce((select total from public.world_mentor_merit where owner_id = p_owner), 0)
    when 'mentees' then (select count(*) from public.world_mentor_pairs where mentor_id = p_owner)
    when 'follows' then coalesce((select sum(n) from public.world_mentor_pairs where mentee_id = p_owner), 0)
    when 'grad' then case when exists (select 1 from public.world_mentor_pairs where mentee_id = p_owner)
      then coalesce((select total from public.world_mentor_merit where owner_id = p_owner), 0) else 0 end
    when 'feast' then (select count(*) from public.world_mentor_gifts where buyer_id = p_owner and pack = 'feast' and id = feast_id)
    else 0 end::numeric
$function$;
