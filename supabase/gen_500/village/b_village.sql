create or replace function public.world_village_pick(p_key text, p_avoid jsonb)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare a text[]; c int[]; i int;
begin
  select l.lines into a from public.world_village_lines l where l.k = p_key;
  if a is null or array_length(a, 1) is null then return null; end if;
  select array_agg(g) into c from generate_series(1, array_length(a, 1)) g where not coalesce(p_avoid, '[]'::jsonb) ? (p_key || '#' || g);
  if c is null then c := array(select generate_series(1, array_length(a, 1))); end if;
  i := c[1 + floor(random() * array_length(c, 1))::int];
  return jsonb_build_object('id', p_key || '#' || i, 't', a[i]);
end $f$;

create or replace function public.world_village_house_of(p_village text)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select v from jsonb_array_elements(public.world_village_rules() -> 'villages') v where v ->> 'key' = p_village);
end $f$;

create or replace function public.world_village_stage(p_village text)
 returns int language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return least((public.world_village_house_of(p_village) ->> 'stages')::int,
    (select count(*)::int from public.world_village_houses h where h.village = p_village and h.round = 1 and h.moved_at is not null));
end $f$;

create or replace function public.world_village_open_next()
 returns bigint language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); n int; s int; e jsonb; vk text; kd text; rd int; v jsonb; nat text; jb text; nm text;
  sl jsonb := '{}'::jsonb; x jsonb; mi int := 0; ck text; jitem text; nid bigint; act jsonb; area jsonb; it jsonb;
begin
  perform pg_advisory_xact_lock(hashtext('world_village'));
  select h.id into nid from public.world_village_houses h where h.moved_at is null order by h.seq limit 1;
  if nid is not null then return nid; end if;
  n := jsonb_array_length(ru -> 'order');
  s := coalesce((select max(h.seq) from public.world_village_houses h), 0) + 1;
  e := ru -> 'order' -> ((s - 1) % n); vk := e ->> 0; kd := e ->> 1; rd := (s - 1) / n + 1;
  v := public.world_village_house_of(vk);
  select a.k, b.k into nat, jb from jsonb_object_keys(ru -> 'natures') a(k), jsonb_object_keys(ru -> 'jobs') b(k)
   where not exists (select 1 from public.world_village_houses h where h.kind = kd and h.nature = a.k and h.job = b.k)
   order by (exists (select 1 from public.world_village_houses h where h.village = vk and h.left_at is null and h.nature = a.k))::int
          + (exists (select 1 from public.world_village_houses h where h.village = vk and h.left_at is null and h.job = b.k))::int, random() limit 1;
  if nat is null then
    select a.k, b.k into nat, jb from jsonb_object_keys(ru -> 'natures') a(k), jsonb_object_keys(ru -> 'jobs') b(k) order by random() limit 1;
  end if;
  select t into nm from jsonb_array_elements_text(ru -> 'names' -> kd) t
   where not exists (select 1 from public.world_village_houses h where h.village = vk and h.left_at is null and h.name = t) order by random() limit 1;
  if nm is null then nm := (ru -> 'names' -> kd) ->> floor(random() * jsonb_array_length(ru -> 'names' -> kd))::int; end if;
  ck := (v -> 'cook') ->> (s % jsonb_array_length(v -> 'cook'));
  select t into jitem from jsonb_array_elements_text(ru -> 'jobs' -> jb -> 'items') with ordinality o(t, i) where t <> ck order by (i + s) % 7, i limit 1;
  area := v -> 'area'; act := ru -> 'kinds' -> kd -> 'act';
  for x in select * from jsonb_array_elements(ru -> 'slots') loop
    it := jsonb_build_object('g', x ->> 'g', 'need', (x ->> 'need')::int, 'got', 0);
    if x ->> 'g' = 'mat' then it := it || jsonb_build_object('item', (ru -> 'kinds' -> kd -> 'mats') ->> mi); mi := mi + 1;
    elsif x ->> 'g' = 'cook' then it := it || jsonb_build_object('item', ck);
    elsif x ->> 'g' = 'job' then it := it || jsonb_build_object('item', jitem);
    elsif x ->> 'g' = 'ship' then it := it || jsonb_build_object('item', ru -> 'kinds' -> kd ->> 'ship');
    elsif x ->> 'g' = 'area' then it := it || jsonb_build_object('task', jsonb_build_object('t', 'search', 'r', area) || case when act ? 'quiet' then jsonb_build_object('quiet', false) else '{}'::jsonb end);
    elsif x ->> 'g' = 'kind' then it := it || jsonb_build_object('task', act || jsonb_build_object('r', area));
    end if;
    sl := sl || jsonb_build_object(x ->> 'k', it);
  end loop;
  insert into public.world_village_houses(seq, village, round, kind, nature, job, look, name, slots)
  values (s, vk, rd, kd, nat, jb, floor(random() * 4)::int, nm, sl) returning id into nid;
  return nid;
end $f$;

create or replace function public.world_village_current()
 returns bigint language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare nid bigint;
begin
  select h.id into nid from public.world_village_houses h where h.moved_at is null order by h.seq limit 1;
  if nid is null then nid := public.world_village_open_next(); end if;
  return nid;
end $f$;

create or replace function public.world_village_letter(p_uid uuid, p_house bigint, p_kind text)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); h public.world_village_houses%rowtype; v jsonb; v_mem jsonb; nm text; sc text; ks text[]; k text; x jsonb;
  parts text[] := '{}'; open_t text; close_t text; habit text; body text; title text; item text; grp text; nb public.world_village_houses%rowtype;
  ph text := public.world_time_phase(now()); wx text; ct public.world_village_contrib%rowtype; st int; lid bigint; sec text; vn text;
begin
  select * into h from public.world_village_houses where id = p_house;
  if h.id is null then return; end if;
  v := public.world_village_house_of(h.village);
  wx := public.world_weather_key(v ->> 'terr', now());
  select c.character_name into nm from public.world_characters c where c.owner_id = p_uid;
  if nm is null then return; end if;
  insert into public.world_village_me(owner_id) values (p_uid) on conflict do nothing;
  select m.mem into v_mem from public.world_village_me m where m.owner_id = p_uid for update;
  sc := case p_kind when 'move' then 'move' when 'bye' then 'bye' else 'bond' end;
  st := public.world_village_stage(h.village);
  select * into nb from public.world_village_houses o where o.village = h.village and o.id <> h.id and o.moved_at is not null and o.left_at is null order by random() limit 1;
  if p_kind = 'move' then
    select * into ct from public.world_village_contrib where house_id = h.id and owner_id = p_uid;
    select s.value ->> 'g', s.value ->> 'item' into grp, item from jsonb_each(h.slots) s
     order by coalesce((ct.got ->> s.key)::numeric, 0) / greatest(1, (s.value ->> 'need')::numeric) desc, s.key limit 1;
    ks := array['s:' || coalesce(ru -> 'group_of' ->> grp, 'hand'), 'v:' || h.village || ':' || st,
                case when random() < 0.5 then 'j:' || h.job || ':story' else 't:' || case when random() < 0.5 then ph else wx end end];
  elsif p_kind = 'bye' then
    ks := array['j:' || h.job || ':story', 'v:' || h.village || ':' || st];
  else
    ks := array['j:' || h.job || ':story', 't:' || case when random() < 0.5 then ph else wx end,
                case when nb.id is not null then 'e:' || nb.kind else 'v:' || h.village || ':' || st end];
  end if;
  x := public.world_village_pick('o:' || h.nature || ':' || sc, v_mem); open_t := x ->> 't'; v_mem := v_mem || jsonb_build_array(x ->> 'id');
  foreach k in array ks loop
    x := public.world_village_pick(k, v_mem);
    if x is not null then parts := parts || (x ->> 't'); v_mem := v_mem || jsonb_build_array(x ->> 'id'); end if;
  end loop;
  x := public.world_village_pick('c:' || h.nature || ':' || sc, v_mem); close_t := x ->> 't'; v_mem := v_mem || jsonb_build_array(x ->> 'id');
  x := public.world_village_pick('k:' || h.kind, v_mem); habit := x ->> 't'; v_mem := v_mem || jsonb_build_array(x ->> 'id');
  body := coalesce(open_t, '') || E'\n\n' || array_to_string(parts, ' ') || E'\n\n' || coalesce(close_t, '') || E'\n\n— ' || h.name || coalesce(E'\n(' || habit || ')', '');
  body := replace(replace(replace(replace(body, '{이름}', nm), '{주민}', coalesce(nb.name, h.name)), '{마을}', v ->> 'name'),
    '{물품}', coalesce((select i.item_name from public.world_item_catalog i where i.item_id = item), '보내 주신 것'));
  vn := (v ->> 'name') || ' 마을';
  title := vn || ' 소식';
  sec := '【' || h.name || case p_kind when 'move' then ' · 이사' when 'bye' then ' · 작별' else '' end || '】' || E'\n' || body;
  select l.id into lid from public.world_letters l
   where l.recipient_id = p_uid and l.sender_id is null and l.sender_name = vn and l.title = vn || ' 소식'
     and l.created_at >= ((now() at time zone 'Asia/Seoul')::date::timestamp at time zone 'Asia/Seoul')
   order by l.created_at desc limit 1 for update;
  if lid is not null then
    update public.world_letters w set body = w.body || E'\n\n· · ·\n\n' || sec, read_at = null where w.id = lid;
  else
    insert into public.world_letters(recipient_id, sender_id, sender_name, title, body) values (p_uid, null, vn, title, sec);
  end if;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (p_uid, 'letter', title, (v ->> 'name') || ' ' || (ru -> 'kinds' -> h.kind ->> 'name') || ' 주민 ' || public.world_josa(h.name, '이', '가') || case when lid is not null then ' 오늘 마을 소식에 한마디를 더했습니다.' else ' 마을 소식을 보냈습니다.' end,
    jsonb_build_object('village', h.village, 'house', h.id, 'letter', p_kind));
  if jsonb_array_length(v_mem) > (ru -> 'talk' ->> 'mem')::int then
    v_mem := (select jsonb_agg(e order by o) from jsonb_array_elements(v_mem) with ordinality q(e, o) where o > jsonb_array_length(v_mem) - (ru -> 'talk' ->> 'mem')::int);
  end if;
  update public.world_village_me set mem = v_mem where owner_id = p_uid;
end $f$;

create or replace function public.world_village_share(p_house bigint, p_uid uuid)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select coalesce(sum(least(1, coalesce((ct.got ->> s.key)::numeric, 0) / greatest(1, (s.value ->> 'need')::numeric))), 0) / greatest(1, count(*))
    from public.world_village_houses h cross join jsonb_each(h.slots) s left join public.world_village_contrib ct on ct.house_id = h.id and ct.owner_id = p_uid
   where h.id = p_house);
end $f$;

create or replace function public.world_village_movein(p_house bigint)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); h public.world_village_houses%rowtype; v jsonb; r record; b record; nx bigint; nh public.world_village_houses%rowtype;
  who uuid; mn numeric := (ru ->> 'share_min')::numeric; nv jsonb; gone text[] := '{}';
begin
  select * into h from public.world_village_houses where id = p_house for update;
  if h.moved_at is not null then return null; end if;
  v := public.world_village_house_of(h.village);
  update public.world_village_houses set moved_at = now() where id = h.id;
  update public.world_village_contrib ct set share = public.world_village_share(h.id, ct.owner_id) where ct.house_id = h.id;
  for r in select ct.owner_id from public.world_village_contrib ct where ct.house_id = h.id and ct.share >= mn loop
    perform public.world_village_letter(r.owner_id, h.id, 'move');
    perform public.world_title_award_check(r.owner_id, 'village');
  end loop;
  for r in select o.* from public.world_village_houses o where o.village = h.village and o.moved_at is not null and o.left_at is null
            order by o.moved_at desc, o.seq desc offset (v ->> 'cap')::int loop
    update public.world_village_houses set left_at = now() where id = r.id;
    gone := gone || r.name;
    for b in select bd.owner_id from public.world_village_bonds bd where bd.house_id = r.id and bd.aff >= ((ru -> 'aff' -> 'stages') ->> -1)::int loop
      perform public.world_village_letter(b.owner_id, r.id, 'bye');
    end loop;
  end loop;
  if h.round = 1 and h.kind = (v -> 'kinds') ->> -1 then
    for r in select distinct ct.owner_id from public.world_village_contrib ct join public.world_village_houses x on x.id = ct.house_id
              where x.village = h.village and x.round = 1 and ct.share >= mn loop
      perform public.world_housing_grant_once(r.owner_id, 'village:' || h.village, (v ->> 'name') || ' 마을을 되살린 기념');
    end loop;
    if h.seq = jsonb_array_length(ru -> 'order') then
      for r in select distinct ct.owner_id from public.world_village_contrib ct join public.world_village_houses x on x.id = ct.house_id
                where x.round = 1 and ct.share >= mn loop
        perform public.world_housing_grant_once(r.owner_id, 'village:all', '네 마을을 모두 되살린 기념');
      end loop;
    end if;
  end if;
  nx := public.world_village_open_next();
  select * into nh from public.world_village_houses where id = nx;
  nv := public.world_village_house_of(nh.village);
  who := coalesce((select owner_id from public.world_staff order by owner_id limit 1), (select owner_id from public.world_characters order by owner_id limit 1));
  if who is not null then
    insert into public.world_chat_messages(channel_type, sender_id, sender_name, content) values ('global', who, '마을 소식',
      (v ->> 'name') || '에 ' || (ru -> 'kinds' -> h.kind ->> 'name') || ' 주민 ' || public.world_josa(h.name, '이', '가') || ' 이사 왔습니다.'
      || case when array_length(gone, 1) > 0 then ' ' || public.world_josa(array_to_string(gone, '·'), '은', '는') || ' 짐을 꾸려 떠났습니다.' else '' end
      || ' 다음은 ' || (nv ->> 'name') || ' ' || (ru -> 'kinds' -> nh.kind ->> 'name') || ' 주민 ' || nh.name || '의 집입니다.');
  end if;
  return jsonb_build_object('moved', h.name, 'village', h.village, 'next', nh.name, 'next_village', nh.village, 'gone', to_jsonb(gone));
end $f$;

create or replace function public.world_village_slot_rows(p_uid uuid, p_house bigint, p_counts boolean)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); h public.world_village_houses%rowtype; ct public.world_village_contrib%rowtype; inv jsonb; st jsonb;
  today date := (now() at time zone 'Asia/Seoul')::date; out jsonb[] := '{}'; s record; it text; cap int; dg jsonb;
begin
  select * into h from public.world_village_houses where id = p_house;
  select * into ct from public.world_village_contrib where house_id = p_house and owner_id = p_uid;
  dg := case when ct.day = today then ct.day_got else '{}'::jsonb end;
  select coalesce(c.inventory, '{}'::jsonb) into inv from public.world_characters c where c.owner_id = p_uid;
  select coalesce(x.items, '{}'::jsonb) into st from public.world_storage x where x.owner_id = p_uid;
  st := coalesce(st, '{}'::jsonb);
  for s in select key, value from jsonb_each(h.slots) order by (select o from jsonb_array_elements(ru -> 'slots') with ordinality q(x, o) where x ->> 'k' = key) loop
    it := s.value ->> 'item'; cap := ceil((s.value ->> 'need')::numeric / (ru ->> 'day_div')::numeric)::int;
    out := out || (jsonb_build_object('k', s.key, 'g', s.value ->> 'g', 'need', (s.value ->> 'need')::int, 'got', (s.value ->> 'got')::int,
      'mine', coalesce((ct.got ->> s.key)::int, 0), 'today', coalesce((dg ->> s.key)::int, 0), 'cap', cap)
      || case when it is not null then jsonb_build_object('item', it, 'name', (select i.item_name from public.world_item_catalog i where i.item_id = it),
             'tier', (select i.tier from public.world_item_catalog i where i.item_id = it),
             'have', coalesce((inv ->> it)::int, 0) + coalesce((inv ->> (it || '_hq'))::int, 0), 'have_st', coalesce((st ->> it)::int, 0) + coalesce((st ->> (it || '_hq'))::int, 0))
         else jsonb_build_object('task', s.value -> 'task', 'act', case when s.value -> 'task' ? 'quiet' and (s.value -> 'task' ->> 'quiet')::boolean then 'quiet' else s.value -> 'task' ->> 't' end,
             'avail', case when p_counts then greatest(0, public.world_quest_task_count(p_uid, s.value -> 'task', h.opened_at) - coalesce((ct.got ->> s.key)::int, 0)) end) end);
  end loop;
  return to_jsonb(out);
end $f$;

create or replace function public.world_village_liked(p_job text, p_item text)
 returns boolean language sql stable as $f$
  select exists (select 1 from public.world_crafting_recipes r where r.output_item = public.world_item_base(p_item)
    and r.craft_field = public.world_village_rules() -> 'jobs' -> p_job ->> 'field')
$f$;

create or replace function public.world_village_view(p_village text default null)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_village_rules(); cur bigint; h public.world_village_houses%rowtype; v jsonb; rid text; here text;
  sel text; opn boolean; at_hub boolean; at_hq boolean; me public.world_village_me%rowtype; today date := (now() at time zone 'Asia/Seoul')::date; story text; a text[]; inv jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  cur := public.world_village_current();
  select coalesce(c.inventory, '{}'::jsonb) into inv from public.world_characters c where c.owner_id = uid;
  select * into h from public.world_village_houses where id = cur;
  v := public.world_village_house_of(h.village);
  select (public.world_region_at(c.location)).region_id into rid from public.world_characters c where c.owner_id = uid;
  select x ->> 'key' into here from jsonb_array_elements(ru -> 'villages') x where x ->> 'region' = rid;
  sel := coalesce(nullif(p_village, ''), here, h.village);
  if public.world_village_house_of(sel) is null then sel := h.village; end if;
  opn := public.world_region_open(uid, v ->> 'region');
  at_hub := rid = v ->> 'region'; at_hq := rid = ru ->> 'hq';
  select * into me from public.world_village_me where owner_id = uid;
  select l.lines into a from public.world_village_lines l where l.k = 'j:' || h.job || ':story';
  story := a[1 + h.seq % greatest(1, coalesce(array_length(a, 1), 1))];
  return jsonb_build_object(
    'villages', (select jsonb_agg(jsonb_build_object('key', x ->> 'key', 'name', x ->> 'name', 'region', x ->> 'region', 'stage', public.world_village_stage(x ->> 'key'),
        'stages', (x ->> 'stages')::int, 'cap', (x ->> 'cap')::int, 'why', x ->> 'why', 'open', public.world_region_open(uid, x ->> 'region'), 'cur', x ->> 'key' = h.village,
        'n', (select count(*) from public.world_village_houses y where y.village = x ->> 'key' and y.moved_at is not null and y.left_at is null)) order by o)
      from jsonb_array_elements(ru -> 'villages') with ordinality q(x, o)),
    'cur', jsonb_build_object('id', h.id, 'seq', h.seq, 'village', h.village, 'round', h.round, 'kind', h.kind, 'nature', h.nature, 'job', h.job, 'look', h.look, 'name', h.name,
      'opened_at', h.opened_at, 'story', story, 'why', v ->> 'why', 'givers', (select count(*) from public.world_village_contrib ct where ct.house_id = h.id),
      'share', round(public.world_village_share(h.id, uid) * 100, 1),
      'slots', public.world_village_slot_rows(uid, h.id, at_hub and opn)),
    'where', jsonb_build_object('here', here, 'hub', at_hub, 'hq', at_hq, 'open', opn, 'full', at_hub and opn, 'ship', at_hq or (at_hub and opn),
      'storage', public.world_project_st_ok(uid),
      'why', case when at_hub and opn then null when at_hub then (v ->> 'name') || '이 아직 열리지 않아 뱃짐만 보탤 수 있습니다.'
                  when at_hq then '본부 정청에서는 뱃짐 칸만 보탭니다. 나머지 칸은 ' || (v ->> 'name') || '에서 보탭니다.'
                  else (v ->> 'name') || '이나 본부 정청에서 보탭니다.' end),
    'sel', sel,
    'folks', (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'name', y.name, 'kind', y.kind, 'nature', y.nature, 'job', y.job, 'look', y.look, 'moved_at', y.moved_at,
        'aff', coalesce(b.aff, 0), 'stage', coalesce(b.stage, 0), 'talked', b.talk_day = today, 'gifted', b.gift_day = today,
        'ask', case when b.ask is not null and coalesce(b.ask_day, '1900-01-01') <> today then b.ask || jsonb_build_object('name', (select i.item_name from public.world_item_catalog i where i.item_id = b.ask ->> 'item')) end,
        'asked', b.ask_day = today, 'like_name', public.world_name_rules() -> 'field' ->> (ru -> 'jobs' -> y.job ->> 'field'),
        'likes', (select coalesce(jsonb_agg(distinct public.world_item_base(k.key)), '[]'::jsonb) from jsonb_each_text(inv) k
           where k.value ~ '^[0-9]+$' and k.value::int > 0 and public.world_village_liked(y.job, k.key))) order by y.moved_at), '[]'::jsonb)
      from public.world_village_houses y left join public.world_village_bonds b on b.house_id = y.id and b.owner_id = uid
     where y.village = sel and y.moved_at is not null and y.left_at is null),
    'album', (select coalesce(jsonb_agg(jsonb_build_object('name', y.name, 'kind', y.kind, 'nature', y.nature, 'job', y.job, 'look', y.look, 'village', y.village, 'moved_at', y.moved_at, 'left_at', y.left_at) order by y.left_at desc), '[]'::jsonb)
      from public.world_village_houses y join public.world_village_bonds b on b.house_id = y.id and b.owner_id = uid
     where y.left_at is not null and b.aff >= ((ru -> 'aff' -> 'stages') ->> -1)::int),
    'sel_here', here = sel and public.world_region_open(uid, public.world_village_house_of(sel) ->> 'region'),
    'today', case when me.day = today then jsonb_build_object('house', me.house_id, 'name', (select y.name from public.world_village_houses y where y.id = me.house_id)) end);
end $f$;

create or replace function public.world_village_give(p_items jsonb default '{}'::jsonb, p_report boolean default false)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_village_rules(); cur bigint; h public.world_village_houses%rowtype; v jsonb; c public.world_characters%rowtype;
  ct public.world_village_contrib%rowtype; today date := (now() at time zone 'Asia/Seoul')::date; rid text; v_full boolean; v_ship boolean; st jsonb; st_ok boolean;
  inv jsonb; e record; base text; sk text; slot jsonb; q int; q2 int; cap int; dg jsonb; v_got jsonb; v_its jsonb; left_over jsonb := '{}'::jsonb; st_take jsonb := '{}'::jsonb;
  free_inv int; take_inv int; take_st int; used_st boolean := false; n_items int := 0; acts jsonb := '{}'::jsonb; nm text; mv jsonb; done boolean; s record; av int; sl jsonb;
begin
  perform public.world_travel_guard('마을 일감');
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if (p_items is null or p_items = '{}'::jsonb) and not coalesce(p_report, false) then raise exception '보탤 물품을 고르세요.'; end if;
  cur := public.world_village_current();
  select * into h from public.world_village_houses where id = cur for update;
  if h.moved_at is not null then raise exception '방금 집이 다 지어졌습니다. 다음 집을 확인하세요.' using hint = 'village_moved'; end if;
  v := public.world_village_house_of(h.village);
  select * into c from public.world_characters where owner_id = uid for update;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  if coalesce(c.is_dead, false) or c.health <= 0 or c.downed_at is not null then raise exception '전투불능 상태에서는 보탤 수 없습니다.'; end if;
  rid := (public.world_region_at(c.location)).region_id;
  v_full := rid = v ->> 'region' and public.world_region_open(uid, v ->> 'region');
  v_ship := v_full or rid = ru ->> 'hq';
  if not v_ship then raise exception '%이나 본부 정청에서 보탭니다.', v ->> 'name' using hint = 'village_far'; end if;
  st_ok := public.world_project_st_ok(uid);
  if st_ok then
    insert into public.world_storage(owner_id) values (uid) on conflict do nothing;
    select x.items into st from public.world_storage x where x.owner_id = uid for update;
  end if;
  insert into public.world_village_contrib(house_id, owner_id, day) values (h.id, uid, today) on conflict do nothing;
  select * into ct from public.world_village_contrib where house_id = h.id and owner_id = uid for update;
  dg := case when ct.day = today then ct.day_got else '{}'::jsonb end;
  v_got := ct.got; v_its := ct.items; sl := h.slots;
  inv := coalesce(c.inventory, '{}'::jsonb);
  for e in select key, value from jsonb_each(coalesce(p_items, '{}'::jsonb)) loop
    if jsonb_typeof(e.value) <> 'number' or (e.value)::text::numeric <> floor((e.value)::text::numeric) or (e.value)::text::int < 1 or (e.value)::text::int > 999 then
      raise exception '수량이 올바르지 않습니다.'; end if;
    q := (e.value)::text::int;
    base := public.world_item_base(e.key);
    nm := coalesce((select item_name from public.world_item_catalog where item_id = e.key), e.key);
    sk := null;
    select x.key into sk from jsonb_each(sl) x where x.value ->> 'item' = base and (v_full or x.value ->> 'g' = 'ship')
     order by ((x.value ->> 'got')::int >= (x.value ->> 'need')::int)::int, x.key limit 1;
    if sk is null then
      if exists (select 1 from jsonb_each(sl) x where x.value ->> 'item' = base) then raise exception '「%」은(는) %에서만 보탤 수 있습니다.', nm, v ->> 'name' using hint = 'village_far'; end if;
      raise exception '「%」은(는) 지금 짓는 집에 드는 물품이 아닙니다.', nm;
    end if;
    slot := sl -> sk;
    cap := ceil((slot ->> 'need')::numeric / (ru ->> 'day_div')::numeric)::int;
    q2 := least(q, greatest(0, cap - coalesce((dg ->> sk)::int, 0)), greatest(0, (slot ->> 'need')::int - (slot ->> 'got')::int));
    if q2 < q then left_over := left_over || jsonb_build_object(e.key, coalesce((left_over ->> e.key)::int, 0) + q - q2); end if;
    continue when q2 <= 0;
    free_inv := public.world_give_check(uid, e.key, inv);
    perform public.world_item_lock_guard(uid, e.key, coalesce((inv ->> e.key)::int, 0), q2);
    take_inv := least(q2, free_inv); take_st := q2 - take_inv;
    if take_st > 0 and (not st_ok or coalesce((st ->> e.key)::int, 0) < take_st) then
      raise exception '「%」이(가) 모자랍니다(보탤 수 있는 것 %개 — 장착 중·강화한 것은 빠집니다).', nm, take_inv + case when st_ok then greatest(0, coalesce((st ->> e.key)::int, 0)) else 0 end;
    end if;
    if take_inv > 0 then inv := public.world_inv_add(inv, e.key, -take_inv); end if;
    if take_st > 0 then
      st := case when coalesce((st ->> e.key)::int, 0) - take_st <= 0 then st - e.key else jsonb_set(st, array[e.key], to_jsonb(coalesce((st ->> e.key)::int, 0) - take_st)) end;
      used_st := true; st_take := st_take || jsonb_build_object(e.key, coalesce((st_take ->> e.key)::int, 0) + take_st);
    end if;
    sl := jsonb_set(sl, array[sk, 'got'], to_jsonb((slot ->> 'got')::int + q2));
    v_got := v_got || jsonb_build_object(sk, coalesce((v_got ->> sk)::int, 0) + q2);
    dg := dg || jsonb_build_object(sk, coalesce((dg ->> sk)::int, 0) + q2);
    v_its := v_its || jsonb_build_object(base, coalesce((v_its ->> base)::int, 0) + q2);
    n_items := n_items + q2;
  end loop;
  if coalesce(p_report, false) and v_full then
    for s in select key, value from jsonb_each(sl) where value ? 'task' loop
      cap := ceil((s.value ->> 'need')::numeric / (ru ->> 'day_div')::numeric)::int;
      av := greatest(0, public.world_quest_task_count(uid, s.value -> 'task', h.opened_at) - coalesce((v_got ->> s.key)::int, 0));
      q2 := least(av, greatest(0, cap - coalesce((dg ->> s.key)::int, 0)), greatest(0, (s.value ->> 'need')::int - (s.value ->> 'got')::int));
      continue when q2 <= 0;
      sl := jsonb_set(sl, array[s.key, 'got'], to_jsonb((s.value ->> 'got')::int + q2));
      v_got := v_got || jsonb_build_object(s.key, coalesce((v_got ->> s.key)::int, 0) + q2);
      dg := dg || jsonb_build_object(s.key, coalesce((dg ->> s.key)::int, 0) + q2);
      acts := acts || jsonb_build_object(s.key, q2);
    end loop;
  end if;
  if n_items = 0 and acts = '{}'::jsonb then
    if left_over <> '{}'::jsonb then raise exception '오늘 그 칸에 보탤 수 있는 만큼 다 보탰습니다(칸마다 하루 목표의 1/%까지). 내일 다시 오세요.', ru ->> 'day_div' using hint = 'village_cap'; end if;
    raise exception '보탤 것이 없습니다.' using hint = 'village_none';
  end if;
  if n_items > 0 then
    perform set_config('yh.wear_leaves', 'on', true);
    update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
    if used_st then update public.world_storage set items = st, updated_at = now() where owner_id = uid; end if;
  end if;
  update public.world_village_contrib set got = v_got, day = today, day_got = dg, items = v_its, updated_at = now() where house_id = h.id and owner_id = uid;
  update public.world_village_houses set slots = sl where id = h.id;
  done := not exists (select 1 from jsonb_each(sl) x where (x.value ->> 'got')::int < (x.value ->> 'need')::int);
  if done then mv := public.world_village_movein(h.id); end if;
  return jsonb_build_object('n', n_items, 'acts', acts, 'left', left_over, 'from_storage', st_take, 'moved', mv,
    'content', concat_ws(' · ',
      case when n_items > 0 then to_char(n_items, 'FM999,990') || '개를 보탰습니다' end,
      case when acts <> '{}'::jsonb then '손 보태기 ' || (select to_char(sum((x.value)::text::int), 'FM999,990') from jsonb_each(acts) x) || '회를 알렸습니다' end,
      case when left_over <> '{}'::jsonb then (select sum((x.value)::text::int) from jsonb_each(left_over) x) || '개는 칸이 차거나 오늘 몫이 다 차 돌려받았습니다' end,
      case when mv is not null then public.world_josa(mv ->> 'moved', '이', '가') || ' 이사 왔습니다!' end),
    'view', public.world_village_view(h.village));
end $f$;

create or replace function public.world_village_talk_line(p_uid uuid, h public.world_village_houses, b public.world_village_bonds, mem jsonb)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules() -> 'talk'; c public.world_characters%rowtype; k text; rv numeric := random(); arr timestamptz;
begin
  select * into c from public.world_characters where owner_id = p_uid;
  select max(e.created_at) into arr from public.world_events e where e.actor_id = p_uid and e.event_type = 'travel' and e.created_at > now() - make_interval(mins => (ru ->> 'far_min')::int);
  k := case
    when h.moved_at > now() - interval '1 day' and b.talk_day is null then 'w:moved'
    when b.talk_day is null then 'w:first'
    when b.talk_day < (now() at time zone 'Asia/Seoul')::date - (ru ->> 'long_days')::int then 'w:long'
    when c.health < (ru ->> 'tired_hp')::int then 'w:tired'
    when coalesce(c.erosion, 0) >= (ru ->> 'erosion')::int then 'w:erosion'
    when arr is not null then 'w:far'
    when b.gift_day = (now() at time zone 'Asia/Seoul')::date then 'w:gift'
    when rv < (ru ->> 'time_p')::numeric then 'w:' || public.world_time_phase(now())
    when rv < (ru ->> 'time_p')::numeric + (ru ->> 'weather_p')::numeric then 'w:' || public.world_weather_key(public.world_village_house_of(h.village) ->> 'terr', now())
    else 'z:' || h.nature end;
  return coalesce(public.world_village_pick(k, mem), public.world_village_pick('z:' || h.nature, mem));
end $f$;

create or replace function public.world_village_act(p_house bigint, p_act text, p_item text default null)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_village_rules(); a jsonb := public.world_village_rules() -> 'aff'; h public.world_village_houses%rowtype; v jsonb;
  c public.world_characters%rowtype; b public.world_village_bonds%rowtype; me public.world_village_me%rowtype; today date := (now() at time zone 'Asia/Seoul')::date;
  rid text; gain int := 0; line jsonb; ask_line jsonb; liked boolean := false; base text; free_inv int; inv jsonb; nm text; ns int; v_mem jsonb; need int; v_ask jsonb; stg jsonb := a -> 'stages'; tk text;
begin
  perform public.world_travel_guard('마을 주민');
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if p_act not in ('talk', 'gift', 'ask') then raise exception '알 수 없는 행동입니다.'; end if;
  select * into h from public.world_village_houses where id = p_house;
  if h.id is null or h.moved_at is null or h.left_at is not null then raise exception '그 주민은 지금 마을에 살지 않습니다.'; end if;
  v := public.world_village_house_of(h.village);
  select * into c from public.world_characters where owner_id = uid for update;
  if coalesce(c.is_dead, false) or c.health <= 0 or c.downed_at is not null then raise exception '전투불능 상태에서는 찾아갈 수 없습니다.'; end if;
  rid := (public.world_region_at(c.location)).region_id;
  if rid is distinct from v ->> 'region' or not public.world_region_open(uid, v ->> 'region') then raise exception '%에 가야 주민을 만날 수 있습니다.', v ->> 'name' using hint = 'village_far'; end if;
  insert into public.world_village_me(owner_id) values (uid) on conflict do nothing;
  select * into me from public.world_village_me where owner_id = uid for update;
  if me.day = today and me.house_id is distinct from h.id then
    raise exception '오늘은 %과(와) 마음을 나눴습니다. 교감은 하루에 한 주민과 합니다.', (select y.name from public.world_village_houses y where y.id = me.house_id) using hint = 'village_day';
  end if;
  insert into public.world_village_bonds(owner_id, house_id) values (uid, h.id) on conflict do nothing;
  select * into b from public.world_village_bonds where owner_id = uid and house_id = h.id for update;
  v_mem := me.mem; inv := coalesce(c.inventory, '{}'::jsonb);
  if p_act = 'talk' then
    if b.talk_day = today then raise exception '오늘은 이미 말을 걸었습니다.' using hint = 'village_done'; end if;
    line := public.world_village_talk_line(uid, h, b, v_mem); v_mem := v_mem || jsonb_build_array(line ->> 'id');
    gain := (a ->> 'talk')::int;
    if b.stage >= (a ->> 'ask_from')::int and b.ask is null and coalesce(b.ask_day, '1900-01-01') <> today and random() < (a ->> 'ask_p')::numeric then
      ask_line := public.world_village_pick('j:' || h.job || ':ask', v_mem); v_mem := v_mem || jsonb_build_array(ask_line ->> 'id');
      v_ask := jsonb_build_object('item', (ru -> 'jobs' -> h.job -> 'ask') ->> floor(random() * jsonb_array_length(ru -> 'jobs' -> h.job -> 'ask'))::int,
        'n', ((a -> 'ask_n') ->> 0)::int + floor(random() * (((a -> 'ask_n') ->> 1)::int - ((a -> 'ask_n') ->> 0)::int + 1))::int, 'line', ask_line ->> 't');
    end if;
    update public.world_village_bonds set talk_day = today, ask = coalesce(v_ask, public.world_village_bonds.ask) where owner_id = uid and house_id = h.id;
  elsif p_act = 'gift' then
    if b.gift_day = today then raise exception '오늘은 이미 선물을 건넸습니다.' using hint = 'village_done'; end if;
    if p_item is null then raise exception '건넬 물품을 고르세요.'; end if;
    nm := coalesce((select item_name from public.world_item_catalog where item_id = p_item), p_item);
    if not coalesce((select i.tradeable from public.world_item_catalog i where i.item_id = p_item), false) then raise exception '「%」은(는) 건넬 수 없는 물품입니다.', nm; end if;
    free_inv := public.world_give_check(uid, p_item, inv);
    if free_inv < 1 then raise exception '「%」을(를) 건넬 수 없습니다(가방에 없거나 장착 중·잠금·강화한 것).', nm; end if;
    perform public.world_item_lock_guard(uid, p_item, coalesce((inv ->> p_item)::int, 0), 1);
    base := public.world_item_base(p_item);
    liked := public.world_village_liked(h.job, base);
    gain := case when liked then (a ->> 'liked')::int else (a ->> 'gift')::int end;
    inv := public.world_inv_add(inv, p_item, -1);
    perform set_config('yh.wear_leaves', 'on', true);
    update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
    update public.world_village_bonds set gift_day = today where owner_id = uid and house_id = h.id;
  else
    if b.ask is null or coalesce(b.ask_day, '1900-01-01') = today then raise exception '지금 받은 부탁이 없습니다.' using hint = 'village_done'; end if;
    tk := b.ask ->> 'item'; need := (b.ask ->> 'n')::int; nm := coalesce((select item_name from public.world_item_catalog where item_id = tk), tk);
    free_inv := public.world_give_check(uid, tk, inv);
    if free_inv < need then raise exception '「%」이(가) 모자랍니다(가방에 %개 필요).', nm, need; end if;
    perform public.world_item_lock_guard(uid, tk, coalesce((inv ->> tk)::int, 0), need);
    inv := public.world_inv_add(inv, tk, -need);
    perform set_config('yh.wear_leaves', 'on', true);
    update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid;
    gain := (a ->> 'ask')::int;
    update public.world_village_bonds set ask = null, ask_day = today where owner_id = uid and house_id = h.id;
  end if;
  select * into b from public.world_village_bonds where owner_id = uid and house_id = h.id;
  ns := (select count(*)::int - 1 from jsonb_array_elements_text(stg) x where x::int <= b.aff + gain);
  update public.world_village_bonds set aff = aff + gain, stage = greatest(stage, ns), last_at = now() where owner_id = uid and house_id = h.id;
  update public.world_village_me set day = today, house_id = h.id, mem = case when jsonb_array_length(v_mem) > (ru -> 'talk' ->> 'mem')::int
      then (select jsonb_agg(e order by o) from jsonb_array_elements(v_mem) with ordinality q(e, o) where o > jsonb_array_length(v_mem) - (ru -> 'talk' ->> 'mem')::int) else v_mem end,
    talks = talks + 1 where owner_id = uid;
  if ns > b.stage then
    perform public.world_village_letter(uid, h.id, 'bond');
    if ns >= jsonb_array_length(stg) - 1 then
      perform public.world_title_award_check(uid, 'village');
      if public.world_village_rule_count(uid, '{"village":"kinds"}'::jsonb) >= jsonb_array_length(ru -> 'order')
         and not exists (select 1 from public.world_faction_unlocks u where u.owner_id = uid and u.unlock_key = ru ->> 'style') then
        insert into public.world_faction_unlocks(owner_id, unlock_key) values (uid, ru ->> 'style');
        insert into public.world_notifications(user_id, kind, title, content, payload)
        values (uid, 'reward', '이름 색 「' || (ru ->> 'style_name') || '」', '열세 갈래 주민 모두와 오랜 벗이 되어 이름 색 「' || (ru ->> 'style_name') || '」을 받았습니다.', jsonb_build_object('name_style', ru ->> 'style'));
      end if;
    end if;
  end if;
  return jsonb_build_object('act', p_act, 'gain', gain, 'liked', liked, 'aff', b.aff + gain, 'stage', greatest(b.stage, ns), 'up', ns > b.stage,
    'line', case when line is not null then replace(line ->> 't', '{이름}', c.character_name) end,
    'ask', case when v_ask is not null then v_ask || jsonb_build_object('name', (select item_name from public.world_item_catalog where item_id = v_ask ->> 'item')) end,
    'content', case p_act when 'talk' then public.world_josa(h.name, '과', '와') || ' 이야기를 나눴습니다' when 'gift' then h.name || '에게 「' || nm || '」을(를) 건넸습니다' || case when liked then ' · 반가워합니다' else '' end
      else h.name || '의 부탁을 들어주었습니다' end || ' · 친밀도 +' || gain || case when ns > b.stage then ' · 사이가 한 단계 가까워졌습니다' else '' end,
    'view', public.world_village_view(h.village));
end $f$;

create or replace function public.world_village_brief(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); rid text; x jsonb; h public.world_village_houses%rowtype;
begin
  select (public.world_region_at(c.location)).region_id into rid from public.world_characters c where c.owner_id = p_uid;
  select y into x from jsonb_array_elements(ru -> 'villages') y where y ->> 'region' = rid;
  if x is null and rid is distinct from ru ->> 'hq' then return null; end if;
  select * into h from public.world_village_houses where moved_at is null order by seq limit 1;
  return jsonb_build_object('key', x ->> 'key', 'name', x ->> 'name', 'stage', case when x is not null then public.world_village_stage(x ->> 'key') end, 'stages', (x ->> 'stages')::int,
    'hq', x is null, 'open', x is null or public.world_region_open(p_uid, x ->> 'region'),
    'n', case when x is not null then (select count(*) from public.world_village_houses y where y.village = x ->> 'key' and y.moved_at is not null and y.left_at is null) end,
    'cur', case when h.id is not null then jsonb_build_object('village', h.village, 'name', h.name, 'kind', h.kind,
      'pct', (select floor(100 * sum(least(1, (s.value ->> 'got')::numeric / greatest(1, (s.value ->> 'need')::numeric))) / count(*)) from jsonb_each(h.slots) s)) end);
end $f$;

create or replace function public.world_village_where()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_village_rules(); h public.world_village_houses%rowtype;
begin
  select * into h from public.world_village_houses where moved_at is null order by seq limit 1;
  return jsonb_build_object('cur', public.world_village_house_of(h.village) ->> 'region', 'name', h.name, 'kind', h.kind,
    'stages', (select jsonb_object_agg(x ->> 'region', jsonb_build_array(public.world_village_stage(x ->> 'key'), (x ->> 'stages')::int)) from jsonb_array_elements(ru -> 'villages') x));
end $f$;

create or replace function public.world_village_rule_count(p_owner uuid, p_rule jsonb)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare top int := ((public.world_village_rules() -> 'aff' -> 'stages') ->> -1)::int;
begin
  return case p_rule ->> 'village'
    when 'bond' then (select count(*) from public.world_village_bonds b join public.world_village_houses h on h.id = b.house_id where b.owner_id = p_owner and b.aff >= top and h.village = p_rule ->> 'v')
    when 'kinds' then (select count(distinct h.kind) from public.world_village_bonds b join public.world_village_houses h on h.id = b.house_id where b.owner_id = p_owner and b.aff >= top)
    when 'houses' then (select count(*) from public.world_village_contrib ct where ct.owner_id = p_owner and ct.share >= (public.world_village_rules() ->> 'share_min')::numeric)
    else 0 end;
end $f$;

do $d$ declare f text; begin
  foreach f in array array['world_village_liked(text,text)', 'world_village_pick(text,jsonb)', 'world_village_house_of(text)', 'world_village_stage(text)', 'world_village_open_next()', 'world_village_current()',
    'world_village_letter(uuid,bigint,text)', 'world_village_share(bigint,uuid)', 'world_village_movein(bigint)', 'world_village_slot_rows(uuid,bigint,boolean)',
    'world_village_talk_line(uuid,world_village_houses,world_village_bonds,jsonb)', 'world_village_brief(uuid)', 'world_village_rule_count(uuid,jsonb)', 'world_village_rules()'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
  end loop;
  foreach f in array array['world_village_view(text)', 'world_village_give(jsonb,boolean)', 'world_village_act(bigint,text,text)', 'world_village_where()'] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $d$;
grant execute on function public.world_village_brief(uuid) to fn_owner_field;
