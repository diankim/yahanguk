-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;
lock table public.world_active_encounters, public.world_app_meta, public.world_bijang_runs, public.world_character_statuses, public.world_characters, public.world_chat_messages, public.world_circle_messages, public.world_drawing_made, public.world_economy_ledger, public.world_events, public.world_expeditions, public.world_garden_plots, public.world_gardens, public.world_gil_daily, public.world_gw_fights, public.world_gw_log, public.world_hidden_trails, public.world_housing, public.world_housing_pets, public.world_housing_shared, public.world_housing_store, public.world_item_catalog, public.world_letter_sends, public.world_mentor_log, public.world_mentor_posts, public.world_notifications, public.world_party_messages, public.world_pet_visits, public.world_pfight_members, public.world_pfights, public.world_raid_log, public.world_raids, public.world_region_event_progress, public.world_region_site_discoveries, public.world_ride_requests, public.world_spars, public.world_status_catalog, public.world_story_progress, public.world_trade_offers, public.world_trade_requests, public.world_trade_voyages, public.world_travel_history, public.world_patch_notes in access exclusive mode;
do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_project_give(text,jsonb)'::regprocedure);
  a := $a$  if pts <= 0 then raise exception '넘길 물품을 고르세요.'; end if;$a$;
  b := $b$  if pts <= 0 then raise exception '넘길 물품을 고르세요.'; end if;
  pts := least(pts, lim);$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'project cap'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_app_meta set value = '20261230070000' where key = 'db_version';
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_fix('world_home_rule_count', array[
  $x$when 'yard' then (select coalesce((rooms -> '3' ->> 'size')::int, 0) from public.world_housing where owner_id = p_owner)$x$,
  $x$when 'yard' then (select coalesce((rooms -> '3' ->> 'size')::int, 0) from public.world_housing where owner_id = public.world_housing_home(p_owner))$x$,
  $x$when 'size' then (select max(size) from public.world_housing where owner_id = p_owner)$x$,
  $x$when 'size' then (select max(size) from public.world_housing where owner_id in (p_owner, public.world_housing_home(p_owner)))$x$,
  $x$when 'visits' then (select max(visits_total) from public.world_housing where owner_id = p_owner)$x$,
  $x$when 'visits' then (select max(visits_total) from public.world_housing where owner_id in (p_owner, public.world_housing_home(p_owner)))$x$,
  $x$when 'guest' then (select count(distinct writer_id) from public.world_housing_guestbook where owner_id = p_owner and writer_id <> p_owner)$x$,
  $x$when 'guest' then (select count(distinct writer_id) from public.world_housing_guestbook where owner_id = public.world_housing_home(p_owner) and writer_id not in (p_owner, public.world_housing_home(p_owner)))$x$]);

select pg_temp.yh_fix('world_title_award_check(uuid,text)', array[
  $x$  BEGIN PERFORM public.world_cosmetic_award_check(p_owner_id, p_event_type); EXCEPTION WHEN others THEN NULL; END; RETURN got;$x$,
  $x$  BEGIN PERFORM public.world_cosmetic_award_check(p_owner_id, p_event_type); EXCEPTION WHEN others THEN NULL; END;
  IF p_event_type = 'home' AND coalesce(current_setting('yh.home_mate', true), '') = '' THEN
    PERFORM set_config('yh.home_mate', '1', true);
    PERFORM public.world_title_award_check(x, 'home') FROM (SELECT CASE WHEN s.home_id = p_owner_id THEN s.mate_id ELSE s.home_id END x FROM public.world_housing_shared s WHERE s.home_id = p_owner_id OR s.mate_id = p_owner_id) m WHERE m.x IS NOT NULL;
    PERFORM set_config('yh.home_mate', '', true);
  END IF;
  RETURN got;$x$]);

select public.world_title_award_check(s.mate_id, 'home'), public.world_title_award_check(s.home_id, 'home') from public.world_housing_shared s;

update public.world_app_meta set value = '20261230080000' where key = 'db_version';
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_fix('world_housing_room_rules', array[
  $x$"first_view":true}}$J$$x$,
  $x$"first_view":true},"split":{"give":0.5,"gil":0.5}}$J$$x$]);

grant execute on function public.world_furn_foot(jsonb, integer) to fn_owner_field;

select pg_temp.yh_fix('world_housing_unshare(uuid,text)', array[
  $x$total int := 0; v_paper text; v_ground text; v_rooms jsonb; rm int;
begin$x$,
  $x$total int := 0; v_paper text; v_ground text; v_rooms jsonb; rm int;
  ru jsonb := public.world_housing_room_rules(); gv numeric; mh public.world_housing%rowtype; lo int[]; ko int[]; mo int[]; ml int[]; af jsonb; a int; need int;
  nsz int; cap int; base int; t jsonb; gx int; gy int; r int; w int; dd int; ft text[]; ok boolean; drop_i int[]; drop_w int[]; keep_i int[]; keep_w int[];
  tops text[]; back jsonb := '{}'::jsonb; moved int := 0; shrunk boolean := false; grew boolean := false; o int;
  gr jsonb := public.world_garden_rules(); hg public.world_gardens%rowtype; mg int; cst numeric[]; ex int[]; mk int; bi int; kk int[]; mm int[];
  vk numeric; vm numeric; bd numeric; bge boolean; gsz int; seeds jsonb := '{}'::jsonb; gshrunk boolean := false; ggrew boolean := false;
begin$x$,
  $x$  delete from public.world_housing_shared where home_id = p_home;
$x$,
  $x$  gv := coalesce((ru -> 'split' ->> 'give')::numeric, 0.5);
  base := (select min(c::int) from jsonb_object_keys(ru -> 'cap') c);
  select * into h from public.world_housing where owner_id = p_home for update;
  select * into mh from public.world_housing where owner_id = sh.mate_id for update;
  select * into hg from public.world_gardens where owner_id = p_home for update;
  select g.size into mg from public.world_gardens g where g.owner_id = sh.mate_id for update;
  lo := array[0, 0, 0, 0, 0, 0]; ko := lo; mo := lo; ml := lo;
  cst := array_fill(0::numeric, array[60]);
  for rm in 0 .. 5 loop
    i := 0;
    for x in select q.v from (select s.value v, s.key::int o from jsonb_each(ru -> 'rooms' -> rm -> 'steps') s where rm < 5
             union all select e.value, (e.value ->> 'size')::int from jsonb_array_elements(gr -> 'expand') e where rm = 5) q order by q.o loop
      i := i + 1;
      cst[rm * 10 + i] := coalesce((x ->> 'gil')::numeric, 0)
        + coalesce((select sum(q.value::numeric * coalesce(c.reference_price, 0)) from jsonb_each_text(x -> 'items') q left join public.world_item_catalog c on c.item_id = q.key), 0);
    end loop;
  end loop;
  for rm in 0 .. 4 loop
    lo[rm + 1] := case when rm = 0 then (select count(*) from jsonb_object_keys(ru -> 'rooms' -> 0 -> 'steps') v where v::int <= h.size)
      when coalesce(h.rooms, '{}'::jsonb) ? rm::text then (select count(*) from jsonb_object_keys(ru -> 'rooms' -> rm -> 'steps') v where v::int <= (h.rooms -> rm::text ->> 'size')::int) else 0 end;
    mo[rm + 1] := case when mh.owner_id is null then 0
      when rm = 0 then (select count(*) from jsonb_object_keys(ru -> 'rooms' -> 0 -> 'steps') v where v::int <= mh.size)
      when coalesce(mh.rooms, '{}'::jsonb) ? rm::text then (select count(*) from jsonb_object_keys(ru -> 'rooms' -> rm -> 'steps') v where v::int <= (mh.rooms -> rm::text ->> 'size')::int) else 0 end;
  end loop;
  lo[6] := case when hg.owner_id is null then 0 else (select count(*) from jsonb_array_elements(gr -> 'expand') e where (e ->> 'size')::int <= hg.size) end;
  mo[6] := case when mg is null then 0 else (select count(*) from jsonb_array_elements(gr -> 'expand') e where (e ->> 'size')::int <= mg) end;
  ex := '{}';
  for rm in 0 .. 5 loop
    if lo[rm + 1] - 2 * floor(lo[rm + 1] * gv)::int > 0 then ex := ex || rm; end if;
  end loop;
  for mk in 0 .. (1 << cardinality(ex)) - 1 loop
    kk := lo; mm := lo;
    for rm in 0 .. 5 loop kk[rm + 1] := floor(lo[rm + 1] * gv)::int; mm[rm + 1] := kk[rm + 1]; end loop;
    for bi in 1 .. cardinality(ex) loop
      if (mk >> (bi - 1)) & 1 = 1 then kk[ex[bi] + 1] := lo[ex[bi] + 1] - mm[ex[bi] + 1]; else mm[ex[bi] + 1] := lo[ex[bi] + 1] - kk[ex[bi] + 1]; end if;
    end loop;
    for rm in reverse 4 .. 1 loop
      af := ru -> 'rooms' -> rm -> 'after';
      continue when af is null;
      a := (af ->> 'room')::int;
      need := case when af ? 'size' then (select count(*) from jsonb_object_keys(ru -> 'rooms' -> a -> 'steps') v where v::int <= (af ->> 'size')::int) when a = 0 then 0 else 1 end;
      if kk[rm + 1] > 0 then kk[a + 1] := greatest(kk[a + 1], need); end if;
      if mm[rm + 1] > 0 then mm[a + 1] := greatest(mm[a + 1], need); end if;
    end loop;
    vk := 0; vm := 0;
    for rm in 0 .. 5 loop
      for i in 1 .. kk[rm + 1] loop vk := vk + cst[rm * 10 + i]; end loop;
      for i in 1 .. mm[rm + 1] loop vm := vm + cst[rm * 10 + i]; end loop;
    end loop;
    if bd is null or abs(vk - vm) < bd or (abs(vk - vm) = bd and vm >= vk and not bge) then
      bd := abs(vk - vm); bge := vm >= vk; ko := kk; ml := mm;
    end if;
  end loop;
  for rm in 0 .. 5 loop ml[rm + 1] := greatest(mo[rm + 1], ml[rm + 1]); end loop;
  for rm in 0 .. 4 loop
    continue when ko[rm + 1] >= lo[rm + 1];
    shrunk := true;
    nsz := case when ko[rm + 1] = 0 then case when rm = 0 then base end
      else (select v::int from jsonb_object_keys(ru -> 'rooms' -> rm -> 'steps') v order by v::int offset ko[rm + 1] - 1 limit 1) end;
    if rm = 0 then h.size := nsz;
    elsif nsz is null then
      if h.rooms -> rm::text ->> 'paper' is not null then back := public.world_inv_add(back, 'hp_' || (h.rooms -> rm::text ->> 'paper'), 1); moved := moved + 1; end if;
      if h.rooms -> rm::text ->> 'ground' is not null then back := public.world_inv_add(back, 'hg_' || (h.rooms -> rm::text ->> 'ground'), 1); moved := moved + 1; end if;
      h.rooms := h.rooms - rm::text;
    else h.rooms := jsonb_set(h.rooms, array[rm::text], (h.rooms -> rm::text) || jsonb_build_object('size', nsz));
    end if;
    cap := case when nsz is null then 0 when rm = 0 then public.world_housing_cap(nsz) else coalesce((ru -> 'rooms' -> rm -> 'cap' ->> nsz::text)::int, public.world_housing_cap(nsz)) end;
    drop_i := '{}'; drop_w := '{}'; keep_i := '{}'; keep_w := '{}'; tops := '{}';
    for x, o in select e.x, e.o::int from jsonb_array_elements(coalesce(h.items, '[]'::jsonb)) with ordinality e(x, o) loop
      continue when public.world_housing_in_room(jsonb_build_array(x), rm) = '[]'::jsonb;
      ok := nsz is not null;
      if ok then
        select equipment_traits into t from public.world_item_catalog where item_id = 'hf_' || (x ->> 'k');
        gx := (x ->> 'x')::numeric::int; gy := (x ->> 'y')::numeric::int; r := coalesce((x ->> 'r')::numeric::int, 0);
        w := coalesce((t ->> 'w')::int, 1); dd := coalesce((t ->> 'd')::int, 1);
        if r % 2 = 1 then i := w; w := dd; dd := i; end if;
        ft := public.world_furn_foot(t, r);
        if ft is null or cardinality(ft) = 0 then ok := gx + w <= nsz and gy + dd <= nsz;
        else ok := not exists (select 1 from unnest(ft) c where gx + split_part(c, ':', 1)::int > nsz - 1 or gy + split_part(c, ':', 2)::int > nsz - 1); end if;
      end if;
      if ok then keep_i := keep_i || o; else drop_i := drop_i || o; end if;
    end loop;
    for x, o in select e.x, e.o::int from jsonb_array_elements(coalesce(h.wall, '[]'::jsonb)) with ordinality e(x, o) loop
      continue when public.world_housing_in_room(jsonb_build_array(x), rm) = '[]'::jsonb;
      ok := nsz is not null and (x ->> 't')::numeric + coalesce((select (c.equipment_traits ->> 'ww')::numeric from public.world_item_catalog c where c.item_id = 'hf_' || (x ->> 'k')), 1) <= nsz;
      if ok then keep_w := keep_w || o; else drop_w := drop_w || o; end if;
    end loop;
    while cardinality(keep_i) + cardinality(keep_w) > cap loop
      if cardinality(keep_w) > 0 then drop_w := drop_w || keep_w[cardinality(keep_w)]; keep_w := keep_w[1 : cardinality(keep_w) - 1];
      else drop_i := drop_i || keep_i[cardinality(keep_i)]; keep_i := keep_i[1 : cardinality(keep_i) - 1]; end if;
    end loop;
    for x in select e.x from jsonb_array_elements(coalesce(h.items, '[]'::jsonb)) with ordinality e(x, o) where e.o::int = any (keep_i) loop
      select equipment_traits into t from public.world_item_catalog where item_id = 'hf_' || (x ->> 'k');
      continue when t ->> 'kind' <> 'floor' or coalesce((t ->> 'top')::numeric, 0) <= 0 or x ? 'e';
      gx := (x ->> 'x')::numeric::int; gy := (x ->> 'y')::numeric::int; r := coalesce((x ->> 'r')::numeric::int, 0);
      w := coalesce((t ->> 'w')::int, 1); dd := coalesce((t ->> 'd')::int, 1);
      if r % 2 = 1 then i := w; w := dd; dd := i; end if;
      ft := public.world_furn_foot(t, r);
      for i in gx .. gx + w - 1 loop for j in gy .. gy + dd - 1 loop
        continue when ft is not null and not ((i - gx) || ':' || (j - gy)) = any (ft);
        tops := tops || (i || ':' || j);
      end loop; end loop;
    end loop;
    for x, o in select e.x, e.o::int from jsonb_array_elements(coalesce(h.items, '[]'::jsonb)) with ordinality e(x, o) where e.o::int = any (keep_i) loop
      if (select c.equipment_traits ->> 'kind' from public.world_item_catalog c where c.item_id = 'hf_' || (x ->> 'k')) = 'surface'
         and not ((x ->> 'x')::numeric::int || ':' || (x ->> 'y')::numeric::int) = any (tops) then
        drop_i := drop_i || o;
      end if;
    end loop;
    for x in select e.x from jsonb_array_elements(coalesce(h.items, '[]'::jsonb)) with ordinality e(x, o) where e.o::int = any (drop_i) loop
      back := public.world_inv_add(back, 'hf_' || (x ->> 'k'), 1); moved := moved + 1;
    end loop;
    for x in select e.x from jsonb_array_elements(coalesce(h.wall, '[]'::jsonb)) with ordinality e(x, o) where e.o::int = any (drop_w) loop
      back := public.world_inv_add(back, 'hf_' || (x ->> 'k'), 1); moved := moved + 1;
    end loop;
    h.items := (select coalesce(jsonb_agg(e.x order by e.o), '[]'::jsonb) from jsonb_array_elements(coalesce(h.items, '[]'::jsonb)) with ordinality e(x, o) where e.o::int <> all (drop_i));
    h.wall := (select coalesce(jsonb_agg(e.x order by e.o), '[]'::jsonb) from jsonb_array_elements(coalesce(h.wall, '[]'::jsonb)) with ordinality e(x, o) where e.o::int <> all (drop_w));
  end loop;
  if shrunk then
    update public.world_housing set size = h.size, items = h.items, wall = h.wall, rooms = h.rooms, updated_at = now() where owner_id = p_home;
    for k, n in select key, value::int from jsonb_each_text(back) loop
      update public.world_housing_store set items = public.world_inv_add(items, k, n), updated_at = now() where owner_id = p_home;
    end loop;
  end if;
  if hg.owner_id is not null and ko[6] < lo[6] then
    gshrunk := true;
    gsz := case when ko[6] = 0 then (gr ->> 'start')::int else (select (e ->> 'size')::int from jsonb_array_elements(gr -> 'expand') e order by (e ->> 'size')::int offset ko[6] - 1 limit 1) end;
    for k, n in select p.item_id, count(*)::int from public.world_garden_plots p where p.owner_id = p_home and not public.world_garden_cell_ok(gsz, p.cell) group by p.item_id loop
      seeds := public.world_inv_add(seeds, k, n);
    end loop;
    delete from public.world_garden_plots p where p.owner_id = p_home and not public.world_garden_cell_ok(gsz, p.cell);
    update public.world_gardens g set size = gsz,
      scare_cell = case when public.world_garden_cell_ok(gsz, g.scare_cell) then g.scare_cell end,
      scare_until = case when public.world_garden_cell_ok(gsz, g.scare_cell) then g.scare_until end,
      crow_cell = case when public.world_garden_cell_ok(gsz, g.crow_cell) then g.crow_cell end,
      crow_at = case when public.world_garden_cell_ok(gsz, g.crow_cell) then g.crow_at end
     where g.owner_id = p_home;
    perform public.world_letter_spill(p_home, seeds);
  end if;
  if ml <> mo then
    grew := ml[1:5] <> mo[1:5];
    if mh.owner_id is null then
      perform public.world_housing_open(sh.mate_id);
      select * into mh from public.world_housing where owner_id = sh.mate_id for update;
    end if;
    if ml[6] > mo[6] then
      ggrew := true;
      gsz := (select (e ->> 'size')::int from jsonb_array_elements(gr -> 'expand') e order by (e ->> 'size')::int offset ml[6] - 1 limit 1);
      insert into public.world_gardens(owner_id, size) values (sh.mate_id, gsz)
      on conflict (owner_id) do update set size = greatest(public.world_gardens.size, excluded.size);
    end if;
    mh.size := greatest(mh.size, case when ml[1] = 0 then base else (select v::int from jsonb_object_keys(ru -> 'rooms' -> 0 -> 'steps') v order by v::int offset ml[1] - 1 limit 1) end);
    mh.rooms := coalesce(mh.rooms, '{}'::jsonb);
    for rm in 1 .. 4 loop
      continue when ml[rm + 1] <= mo[rm + 1];
      mh.rooms := jsonb_set(mh.rooms, array[rm::text], coalesce(mh.rooms -> rm::text, '{}'::jsonb)
        || jsonb_build_object('size', (select v::int from jsonb_object_keys(ru -> 'rooms' -> rm -> 'steps') v order by v::int offset ml[rm + 1] - 1 limit 1)));
    end loop;
    update public.world_housing set size = mh.size, rooms = mh.rooms, updated_at = now() where owner_id = sh.mate_id;
  end if;
  delete from public.world_housing_shared where home_id = p_home;
  if grew or ggrew then
    perform public.world_housing_stair_keep(sh.mate_id);
    perform public.world_title_award_check(sh.mate_id, 'home');
  end if;
  update public.world_housing hh set look_room = 0 where hh.owner_id in (p_home, sh.mate_id) and public.world_housing_room_ok(hh.owner_id, coalesce(hh.look_room, 0)::int) is not null;
  update public.world_housing hh set look_rooms = nullif(array(select v from unnest(hh.look_rooms) v where public.world_housing_room_ok(hh.owner_id, v) is null), '{}'::int[])
   where hh.owner_id in (p_home, sh.mate_id) and hh.look_rooms is not null and exists (select 1 from unnest(hh.look_rooms) v where public.world_housing_room_ok(hh.owner_id, v) is not null);
  update public.world_housing_pets p set room = 0 where p.keeper_id in (p_home, sh.mate_id) and public.world_housing_room_ok(p.keeper_id, coalesce(p.room, 0)::int) is not null;
  update public.world_housing_pets p set rooms = nullif(array(select v from unnest(p.rooms) v where public.world_housing_room_ok(p.keeper_id, v) is null), '{}'::int[])
   where p.keeper_id in (p_home, sh.mate_id) and p.rooms is not null and exists (select 1 from unnest(p.rooms) v where public.world_housing_room_ok(p.keeper_id, v) is not null);
$x$,
  $x$    case when u = sh.mate_id then case when total > 0 then '들여온 가구 ' || total || '점이 내 별채 곳간으로 돌아왔습니다.' else '내 별채로 돌아왔습니다.' end
         else case when total > 0 then '정인이 들여온 가구 ' || total || '점은 정인에게 돌아갔습니다.' else '별채는 그대로입니다.' end end,$x$,
  $x$    case when u = sh.mate_id then case when total > 0 then '들여온 가구 ' || total || '점이 내 별채 곳간으로 돌아왔습니다.' else '내 별채로 돌아왔습니다.' end
           || case when grew or ggrew then ' 함께 넓힌 집과 뒤뜰 밭을 넓힌 값이 같게 반씩 나눠 내 별채가 그만큼 넓어졌습니다.' else '' end
         else case when total > 0 then '정인이 들여온 가구 ' || total || '점은 정인에게 돌아갔습니다.' || case when shrunk or gshrunk then ' ' else '' end when not (shrunk or gshrunk) then '별채는 그대로입니다.' else '' end
           || case when shrunk or gshrunk then '함께 넓힌 집과 뒤뜰 밭은 넓힌 값이 같게 반씩 나눠 그만큼 줄었습니다.' || case when moved > 0 then ' 줄어든 방 밖의 가구 ' || moved || '점은 곳간에 넣었습니다.' else '' end
             || case when seeds <> '{}'::jsonb then ' 줄어든 밭 칸의 작물은 심은 식재료로 창고에 돌려 두었습니다.' else '' end else '' end end,$x$]);

select pg_temp.yh_fix('world_housing_split', array[
  $x$'각자 별채로 돌아갔습니다. 정인이 들여온 가구는 정인의 곳간으로 돌아갑니다.'$x$,
  $x$'각자 별채로 돌아갔습니다. 정인이 들여온 가구는 정인의 곳간으로 돌아가고, 함께 넓힌 집과 뒤뜰 밭은 넓힌 값이 같게 반씩 나눴습니다.'$x$]);

update public.world_app_meta set value = '20261230090000' where key = 'db_version';
do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_quest_report(text)'::regprocedure);
  a := $a$  if coalesce((s.need ->> 'gil')::int, 0) > 0 then
    perform public.world_quest_fee($a$;
  b := $b$  if p_quest = 'hs_byeolchae' and exists (select 1 from public.world_housing h where h.owner_id in (uid, public.world_housing_home(uid))) then s.need := s.need - 'gil'; end if;
  if coalesce((s.need ->> 'gil')::int, 0) > 0 then
    perform public.world_quest_fee($b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'house quest fee'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_app_meta set value = '20261230100000' where key = 'db_version';
do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_housing_unshare(uuid,text)'::regprocedure);
  a := $a$  delete from public.world_housing_shared where home_id = p_home;
  if grew or ggrew then$a$;
  b := $b$  delete from public.world_housing_shared where home_id = p_home;
  if coalesce(floor(bd * coalesce((ru -> 'split' ->> 'gil')::numeric, 0.5)), 0) >= 1 then
    update public.world_characters set gil = gil + floor(bd * coalesce((ru -> 'split' ->> 'gil')::numeric, 0.5))::bigint, updated_at = now()
     where owner_id = case when bge then p_home else sh.mate_id end;
    insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details)
    values (case when bge then p_home else sh.mate_id end, 'house_split', floor(bd * coalesce((ru -> 'split' ->> 'gil')::numeric, 0.5))::bigint, false, jsonb_build_object('home', p_home, 'diff', bd));
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (case when bge then p_home else sh.mate_id end, 'housing_merge', '집 나눔 보전',
      '함께 넓힌 집을 반씩 나누고 남은 차이의 절반 ' || to_char(floor(bd * coalesce((ru -> 'split' ->> 'gil')::numeric, 0.5)), 'FM999,999,990') || '전을 받았습니다.', jsonb_build_object('home', p_home));
  end if;
  if grew or ggrew then$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'split gil'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_app_meta set value = '20261230110000' where key = 'db_version';
lock table public.world_events, public.world_gathering_spots, public.world_gw_fights, public.world_trade_offers in access exclusive mode;

create or replace function public.world_housekeeping()
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare a int; u int; k int; b int; c int; t int; m int; p int; tv int; gf int; bj int; sp int; tof int;
begin
  delete from public.world_mentor_log where day < public.world_mentor_today() - 60;
  delete from public.world_mentor_posts where until < now() - interval '2 days';
  perform public.world_mentor_gift_tick();
  delete from public.world_notifications where read_at is not null and read_at < now() - interval '14 days';
  get diagnostics a = row_count;
  delete from public.world_notifications where read_at is null and created_at < now() - interval '30 days';
  get diagnostics u = row_count;
  delete from cron.job_run_details where end_time < now() - interval '3 days';
  get diagnostics k = row_count;
  delete from public.world_chat_messages where created_at < now() - interval '2 days';
  get diagnostics b = row_count;
  delete from public.world_circle_messages where created_at < now() - interval '2 days';
  get diagnostics m = row_count;
  delete from public.world_party_messages where created_at < now() - interval '2 days';
  get diagnostics p = row_count;
  delete from public.world_economy_ledger where created_at < now() - interval '60 days';
  get diagnostics c = row_count;
  delete from public.world_hidden_trails where expires_at < now() - interval '1 day';
  get diagnostics t = row_count;
  delete from public.world_travel_history where coalesce(completed_at, cancelled_at) < now() - interval '30 days';
  get diagnostics tv = row_count;
  delete from public.world_gw_fights f
   where f.status in ('won', 'failed') and coalesce(f.ended_at, f.updated_at) < now() - interval '30 days'
     and not exists (select 1 from public.world_gw_members gm
                       join public.world_characters ch on ch.owner_id = gm.owner_id
                       left join public.world_task_base_runs r on r.owner_id = gm.owner_id
                      where gm.fight_id = f.fight_id and gm.bot is null
                        and (r.upto is null or r.upto < coalesce(f.ended_at, f.updated_at)));
  get diagnostics gf = row_count;
  delete from public.world_bijang_runs x
   where x.status = 'end' and coalesce(x.ended_at, x.updated_at) < now() - interval '30 days'
     and not exists (select 1 from public.world_bijang_members bm
                       join public.world_characters ch on ch.owner_id = bm.owner_id
                       left join public.world_task_base_runs r on r.owner_id = bm.owner_id
                      where bm.run_id = x.run_id
                        and (r.upto is null or r.upto < coalesce(x.ended_at, x.updated_at)));
  get diagnostics bj = row_count;
  delete from public.world_spars where status <> 'done' and created_at < now() - interval '30 days';
  get diagnostics sp = row_count;
  delete from public.world_trade_offers where status <> 'open' and greatest(created_at, expires_at) < now() - interval '30 days';
  get diagnostics tof = row_count;
  perform public.world_letter_prune(x.recipient_id) from (select distinct recipient_id from public.world_letters where not pinned and created_at < now() - interval '3 days') x;
  delete from public.world_letter_sends where day < (now() at time zone 'Asia/Seoul')::date - 2;
  delete from public.world_drawing_made where made_at < now() - interval '2 days';
  delete from public.world_trade_voyages where status in ('done', 'cancelled') and coalesce(finished_at, created_at) < now() - interval '2 days';
  update public.world_pet_visits set note = null, log = '{}'::jsonb where done_at < now() - interval '30 days' and (note is not null or log <> '{}'::jsonb);
  insert into public.world_gil_daily(owner_id, day, gil, at)
  select c.owner_id, (now() at time zone 'Asia/Seoul')::date, c.gil, now() from public.world_characters c
  on conflict (owner_id, day) do update set gil = excluded.gil, at = excluded.at;
  delete from public.world_gil_daily where day < (now() at time zone 'Asia/Seoul')::date - 120;
  return jsonb_build_object('notifications', a, 'unread', u, 'cron', k, 'chat', b, 'circle', m, 'party', p, 'ledger', c, 'trails', t,
    'travel', tv, 'gw_fights', gf, 'bijang', bj, 'spars', sp, 'offers', tof, 'trim', public.world_events_trim());
end $function$;

create or replace function public.world_events_trim()
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_events_keep_rules(); d interval := make_interval(days => (public.world_events_keep_rules() ->> 'days')::int);
  n int; g int; rl int; j int; pf int; tk jsonb;
begin
  tk := public.world_task_base_tick(date_trunc('minute', now() - d));
  with keep_from as (select c.owner_id, public.world_events_keep_from(c.owner_id) as t from public.world_characters c),
  last_travel as (
    select distinct on (e.actor_id) e.id from public.world_events e
     where e.event_type = 'travel' and e.payload ? 'travel_history_id' order by e.actor_id, e.created_at desc),
  gone as (
    select e.id from public.world_events e left join keep_from k on k.owner_id = e.actor_id
     where e.created_at < coalesce(k.t, now() - d) and e.created_at < now() - d
       and e.id not in (select id from last_travel)
     order by e.created_at limit (r ->> 'cap')::int)
  delete from public.world_events e using gone where e.id = gone.id;
  get diagnostics n = row_count;
  delete from public.world_gw_log l using public.world_gw_fights f
   where l.fight_id = f.fight_id and f.status in ('won', 'failed') and coalesce(f.ended_at, f.updated_at) < now() - d;
  get diagnostics g = row_count;
  delete from public.world_raid_log l using public.world_raids x
   where l.raid_id = x.raid_id and x.status in ('won', 'failed') and coalesce(x.ended_at, x.updated_at) < now() - d;
  get diagnostics rl = row_count;
  update public.world_expeditions x set journal = '[]'::jsonb
   where x.status = 'done' and x.journal is not null and x.journal <> '[]'::jsonb and x.finished_at < now() - d
     and x.finished_at < public.world_events_keep_from(x.owner_id);
  get diagnostics j = row_count;
  update public.world_pfights x set log = '[]'::jsonb
   where x.status in ('won', 'lost', 'fled', 'cancelled') and x.log is not null and x.log <> '[]'::jsonb and x.updated_at < now() - d;
  get diagnostics pf = row_count;
  return jsonb_build_object('tasks', tk, 'events', n, 'gw_log', g, 'raid_log', rl, 'journals', j, 'pf_log', pf);
end $function$;

do $f$
declare src text; a text; s text[] := array[
  '  DELETE FROM public.world_ride_requests WHERE driver_id = uid OR passenger_id = uid;' || chr(10),
  '  DELETE FROM public.world_trade_requests WHERE proposer_id = uid OR partner_id = uid;' || chr(10),
  '  DELETE FROM public.world_region_event_progress WHERE owner_id = uid;' || chr(10),
  '  DELETE FROM public.world_region_site_discoveries WHERE owner_id = uid;' || chr(10),
  '  DELETE FROM public.world_story_progress WHERE owner_id = uid;' || chr(10)];
begin
  src := pg_get_functiondef('public.world_character_delete(text)'::regprocedure);
  foreach a in array s loop
    if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'character_delete: %', a; end if;
    src := replace(src, a, '');
  end loop;
  execute src;
end $f$;

drop function public.world_faction_spread_mult(text, text);
drop function public.world_apply_event_progress();
drop function public.world_award_progression_from_event();
drop function public.world_track_specialized_skill();
drop function public.world_track_major_faction_reputation();
drop function public.world_award_mount_tokens();
drop function public.world_invite_distribute();
drop function public.world_invite_admin(integer);
drop function public.world_invite_make(integer);
drop function public.world_pet_walk(boolean);
drop function public.world_faction_boost(text);
drop function public.world_contrib_score(jsonb, numeric, numeric);
drop function public.world_app_version();
drop function public.world_quest_first_tasks(text);
drop function public.world_banyo_here(uuid);
drop function public.world_store_count(jsonb, uuid);
drop function public.world_kind_job_ok(text, text);
drop function public.world_realm_bond_row(uuid, text);
drop function public.world_bag_room(jsonb, text, integer);
drop function public.world_bag_count(jsonb);
drop function public.world_quest_lines_for(jsonb, text, text);
drop function public.world_stamina_now(integer, timestamp with time zone, integer);

drop table public.world_region_influence, public.world_event_choices, public.world_name_vocab, public.world_spot_vocab,
  public.world_combat_state, public.world_title_seen_migrated, public.world_case_state,
  public.world_region_event_progress, public.world_region_site_discoveries, public.world_ride_requests,
  public.world_story_progress, public.world_trade_requests, public.world_region_contest;

drop index public.idx_fk_world_events_actor_id_fkey;
drop index public.world_gathering_spots_node_idx;
drop index public.idx_world_events_k_use_item_item_id;
drop index public.idx_world_events_k_combat_line;
drop index public.idx_world_events_k_combat_wick;
drop index public.idx_world_events_k_travel_region_id;
drop index public.idx_world_events_k_gather_item_id;
drop index public.idx_world_events_k_explore_wn_alone;

create index world_gw_fights_live_idx on public.world_gw_fights (status) where status in ('wait', 'fight');
create index world_trade_offers_open_item_idx on public.world_trade_offers (item_id) where status = 'open';

revoke all on public.world_commissions, public.world_corpses, public.world_story_chapters, public.world_story_clues, public.world_story_combos from anon, authenticated;
grant select on public.world_story_chapters to anon, authenticated;

alter role authenticator set idle_in_transaction_session_timeout = '60s';

update public.world_app_meta set value = '20261231020000' where key = 'db_version';
drop policy if exists yh_rt_send on realtime.messages;
create policy yh_rt_send on realtime.messages for insert to authenticated
  with check (realtime.messages.extension = 'broadcast' and realtime.messages.event = 'vit' and realtime.topic() like 'party:%' and public.world_rt_can(realtime.topic()));

update public.world_app_meta set value = '20261231030000' where key = 'db_version';
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

lock table public.world_status_catalog, public.world_item_catalog in share row exclusive mode;

delete from public.world_status_catalog where status_key in ('careful_notes', 'well_tuned', 'warded') and not exists (select 1 from public.world_character_statuses s where s.status_key = world_status_catalog.status_key);

update public.world_status_catalog set active = false where status_key in ('st_meat_power', 'st_root_warm', 'st_grain_full', 'hw_butter_warm', 'hw_coconut_full', 'hw_spice_heat', 'hw_sweet_rest');

update public.world_status_catalog set duration_minutes = 60, effects = '{"training_xp_pct":22}'::jsonb, description = '붓끝처럼 정신이 모여 기술이 잘 늡니다.', active = true where status_key = 'brush_mind';
update public.world_status_catalog set duration_minutes = 60, effects = '{"party_only":1,"erosion_pct":-20,"mental_loss_pct":-12}'::jsonb, description = '같은 지역에 파티원이 있으면 서로를 부르는 소리가 닿아 요기에 덜 물들고 마음이 덜 흔들립니다.', active = true where status_key = 'calling_night';
update public.world_status_catalog set duration_minutes = 60, effects = '{"erosion_pct":-24,"mental_loss_pct":-14}'::jsonb, description = '땅속 저자 음식이 속을 데워 요기가 덜 스밉니다.', active = true where status_key = 'fs_bamul';
update public.world_status_catalog set duration_minutes = 60, effects = '{"rare_loot_pct":8,"gather_qty_pct":3}'::jsonb, description = '뒷골목 맛을 알고 나니 손이 빨라지고 귀한 것이 눈에 잘 띕니다.', active = true where status_key = 'fs_black_lotus';
update public.world_status_catalog set duration_minutes = 60, effects = '{"combat_damage_pct":12,"crit_pct":6}'::jsonb, description = '불씨 고추 열기가 온몸에 돌아 기세가 오릅니다.', active = true where status_key = 'fs_bulssi';
update public.world_status_catalog set duration_minutes = 60, effects = '{"craft_quality":11,"action_quality_pct":6}'::jsonb, description = '장터 골목 음식을 먹고 나니 손끝이 야무집니다.', active = true where status_key = 'fs_dalmaji';
update public.world_status_catalog set duration_minutes = 60, effects = '{"travel_time_pct":-19}'::jsonb, description = '망루 저녁 밥상을 받고 나니 걸음이 가볍습니다.', active = true where status_key = 'fs_gureum';
update public.world_status_catalog set duration_minutes = 60, effects = '{"healing_pct":16,"mental_loss_pct":-8}'::jsonb, description = '사원 앞 상을 받고 나니 몸이 잘 아뭅니다.', active = true where status_key = 'fs_haeoreum';
update public.world_status_catalog set duration_minutes = 60, effects = '{"encounter_pct":-15,"clue_bonus_pct":8}'::jsonb, description = '숲 사람들의 밥을 먹고 나니 눈이 밝고 걸음이 조용해 요괴와 덜 마주칩니다.', active = true where status_key = 'fs_jaebit';
update public.world_status_catalog set duration_minutes = 60, effects = '{"clue_bonus_pct":7,"encounter_pct":-3}'::jsonb, description = '별빛 아래 차린 약선이 눈을 밝혀 단서가 잘 보입니다.', active = true where status_key = 'fs_mandate_court';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_rare_pct":15,"fish_bite_pct":10}'::jsonb, description = '섬 밥상을 받고 나니 입질이 잦고 귀한 물고기가 잘 걸립니다.', active = true where status_key = 'fs_neoul';
update public.world_status_catalog set duration_minutes = 60, effects = '{"healing_pct":7,"mental_loss_pct":-4}'::jsonb, description = '격식 있는 보양 밥상을 받아 몸이 잘 아뭅니다.', active = true where status_key = 'fs_night_office';
update public.world_status_catalog set duration_minutes = 60, effects = '{"erosion_pct":-9,"mental_loss_pct":-6}'::jsonb, description = '설원 사람들의 밥심으로 요기를 버팁니다.', active = true where status_key = 'fs_north_league';
update public.world_status_catalog set duration_minutes = 60, effects = '{"incoming_damage_pct":-12,"evasion_pct":6}'::jsonb, description = '수유 든 밥으로 눈바람을 버텨 몸이 덜 다칩니다.', active = true where status_key = 'fs_nunmaru';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_bite_pct":13,"fish_rare_pct":9}'::jsonb, description = '물 위 장터 밥상을 받아 입질이 잦아집니다.', active = true where status_key = 'fs_pado';
update public.world_status_catalog set duration_minutes = 60, effects = '{"gather_qty_pct":19,"rare_loot_pct":7}'::jsonb, description = '대상 밥을 든든히 먹어 손이 빠릅니다.', active = true where status_key = 'fs_pulbaram';
update public.world_status_catalog set duration_minutes = 60, effects = '{"combat_damage_pct":6,"crit_pct":3}'::jsonb, description = '화덕 불맛이 속을 덥혀 기세가 오릅니다.', active = true where status_key = 'fs_red_moon_cult';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_bite_pct":7,"fish_rare_pct":4}'::jsonb, description = '물길 사람들의 밥상을 받아 입질이 잦아집니다.', active = true where status_key = 'fs_river_alliance';
update public.world_status_catalog set duration_minutes = 60, effects = '{"craft_quality":5,"action_quality_pct":3}'::jsonb, description = '잔불 대장간 밥상의 매운 불맛에 손끝이 야무집니다.', active = true where status_key = 'fs_southern_remnant';
update public.world_status_catalog set duration_minutes = 60, effects = '{"travel_time_pct":-13}'::jsonb, description = '물길이 순해진 듯 길이 빨라집니다.', active = true where status_key = 'gentle_tide';
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_atk_3', '끓는 기세', 'positive', '뜨거운 한 그릇이 속에서 끓어 기세가 오릅니다.', 60, '{}', '{"combat_damage_pct":6,"crit_pct":3}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_atk_5', '솟는 기세', 'positive', '든든한 요리의 기운이 솟아 공격이 날카롭습니다.', 60, '{}', '{"combat_damage_pct":8,"crit_pct":4}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_atk_5f', '해룡 잔치', 'positive', '해룡 잔칫상의 기운이 차올라 공격이 거셉니다.', 60, '{}', '{"combat_damage_pct":10,"crit_pct":5}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_atk_6', '맹렬한 기세', 'positive', '귀한 요리의 기운이 온몸에 돌아 공격이 매섭습니다.', 60, '{}', '{"combat_damage_pct":10,"crit_pct":5}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_atk_8', '범 같은 기세', 'positive', '범처럼 기세가 올라 공격이 거셉니다.', 60, '{}', '{"combat_damage_pct":12,"crit_pct":6}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_atk_9', '하늘 찌르는 기세', 'positive', '하늘을 찌를 듯 기세가 올라 공격이 매섭습니다.', 60, '{}', '{"combat_damage_pct":14,"crit_pct":7}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_craft_1', '차분한 손', 'positive', '손이 차분해 만드는 것이 고릅니다.', 60, '{}', '{"craft_quality":3,"action_quality_pct":2}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_craft_3', '고른 손끝', 'positive', '손끝이 골라 만드는 것이 고릅니다.', 60, '{}', '{"craft_quality":5,"action_quality_pct":3}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_craft_6', '야무진 손끝', 'positive', '손끝이 야무져 만드는 것이 좋아집니다.', 60, '{}', '{"craft_quality":9,"action_quality_pct":5}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_craft_9', '신묘한 손끝', 'positive', '손끝이 신묘해 만드는 것이 훨씬 좋아집니다.', 60, '{}', '{"craft_quality":13,"action_quality_pct":7}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_def_1', '단단한 몸', 'positive', '든든히 먹어 몸이 단단해집니다. 덜 다치고 잘 피합니다.', 60, '{}', '{"incoming_damage_pct":-4,"evasion_pct":2}'::jsonb, 1, true, 'shield')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_def_3', '무쇠 뱃심', 'positive', '뱃심이 무쇠 같아 맞아도 덜 다칩니다.', 60, '{}', '{"incoming_damage_pct":-6,"evasion_pct":3}'::jsonb, 1, true, 'shield')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_def_5', '굳센 몸', 'positive', '몸이 굳세어져 맞아도 덜 다치고 잘 피합니다.', 60, '{}', '{"incoming_damage_pct":-8,"evasion_pct":4}'::jsonb, 1, true, 'shield')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_def_5f', '흑룡 잔치', 'positive', '흑룡 잔칫상의 기운이 몸을 감싸 덜 다치고 잘 피합니다.', 60, '{}', '{"incoming_damage_pct":-10,"evasion_pct":5}'::jsonb, 1, true, 'shield')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_def_8', '철갑 같은 몸', 'positive', '귀한 요리 덕에 몸이 철갑처럼 단단합니다.', 60, '{}', '{"incoming_damage_pct":-12,"evasion_pct":6}'::jsonb, 1, true, 'shield')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_def_9', '금강 같은 몸', 'positive', '몸이 금강처럼 굳어 맞아도 덜 다치고 잘 피합니다.', 60, '{}', '{"incoming_damage_pct":-14,"evasion_pct":7}'::jsonb, 1, true, 'shield')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_fish_1', '물맛', 'positive', '물맛을 알아 물고기 기척이 잘 느껴집니다.', 60, '{}', '{"fish_bite_pct":5,"fish_rare_pct":3}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_fish_8', '물살 읽기', 'positive', '물살을 읽어 입질이 잦고 귀한 물고기가 잘 걸립니다.', 60, '{}', '{"fish_bite_pct":13,"fish_rare_pct":9}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_gather_3', '바지런한 손', 'positive', '든든히 먹어 손이 바지런합니다.', 60, '{}', '{"gather_qty_pct":8,"rare_loot_pct":3}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_gather_5', '부지런한 손', 'positive', '손이 부지런해 채집거리를 잘 챙깁니다.', 60, '{}', '{"gather_qty_pct":10,"rare_loot_pct":4}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_gather_6', '재빠른 손', 'positive', '손이 재빨라 채집거리가 늘고 귀한 것이 잘 보입니다.', 60, '{}', '{"gather_qty_pct":13,"rare_loot_pct":5}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_gather_8', '날랜 손', 'positive', '귀한 요리 덕에 손이 날래 채집거리를 잘 챙깁니다.', 60, '{}', '{"gather_qty_pct":16,"rare_loot_pct":6}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_gather_9', '귀신 같은 손', 'positive', '손이 귀신같이 빨라 채집거리가 늘고 귀한 것이 잘 보입니다.', 60, '{}', '{"gather_qty_pct":19,"rare_loot_pct":7}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_gather_9f', '연꽃 잔치', 'positive', '연꽃 잔칫상을 비워 손이 바쁘고 귀한 것이 잘 보입니다.', 60, '{}', '{"gather_qty_pct":20,"rare_loot_pct":8}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_heal_1', '훈훈한 속', 'positive', '속이 훈훈해 몸이 잘 아물고 마음이 덜 흔들립니다.', 60, '{}', '{"healing_pct":5,"mental_loss_pct":-3}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_heal_3', '보양', 'positive', '보양 음식 덕에 몸이 잘 아뭅니다.', 60, '{}', '{"healing_pct":7,"mental_loss_pct":-4}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_heal_3f', '용린 잔치', 'positive', '용린 잔칫상의 기운이 온몸을 채워 상처가 잘 아뭅니다.', 60, '{}', '{"healing_pct":10,"mental_loss_pct":-5}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_heal_5', '든든한 보양', 'positive', '든든한 보양 음식이 몸을 채워 상처가 잘 아뭅니다.', 60, '{}', '{"healing_pct":10,"mental_loss_pct":-5}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_heal_9', '넘치는 보양', 'positive', '보양 기운이 넘쳐 상처가 빨리 아물고 마음이 덜 흔들립니다.', 60, '{}', '{"healing_pct":19,"mental_loss_pct":-9}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_hold_3', '요기 막이', 'positive', '속을 단단히 데워 요기가 덜 스밉니다.', 60, '{}', '{"erosion_pct":-9,"mental_loss_pct":-6}'::jsonb, 1, true, 'flame')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_hold_5', '요기 걷이', 'positive', '뜨끈한 기운이 요기를 걷어 내 마음이 덜 흔들립니다.', 60, '{}', '{"erosion_pct":-12,"mental_loss_pct":-8}'::jsonb, 1, true, 'flame')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_hold_6', '맑은 속', 'positive', '속이 맑아 요기에 덜 물들고 마음이 덜 흔들립니다.', 60, '{}', '{"erosion_pct":-16,"mental_loss_pct":-10}'::jsonb, 1, true, 'flame')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_hold_8', '맑게 갠 넋', 'positive', '넋이 맑게 개어 요기에 덜 물들고 마음이 덜 흔들립니다.', 60, '{}', '{"erosion_pct":-20,"mental_loss_pct":-12}'::jsonb, 1, true, 'flame')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_move_1', '가벼운 봇짐', 'positive', '봇짐이 가벼운 듯 걸음이 빨라집니다.', 60, '{}', '{"travel_time_pct":-6}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_move_3', '잰걸음', 'positive', '든든히 먹고 나니 걸음이 잽니다.', 60, '{}', '{"travel_time_pct":-8}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_move_5', '바쁜 걸음', 'positive', '걸음이 바빠져 길이 빨라집니다.', 60, '{}', '{"travel_time_pct":-10}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_move_8', '날랜 걸음', 'positive', '걸음이 날래 길이 한결 빨라집니다.', 60, '{}', '{"travel_time_pct":-16}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_move_9', '바람 같은 걸음', 'positive', '바람처럼 걸음이 빨라 길이 한결 빨라집니다.', 60, '{}', '{"travel_time_pct":-19}'::jsonb, 1, true, 'leaf')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_search_1', '밝은 귀', 'positive', '귀가 밝아져 작은 흔적과 기척을 잘 잡습니다.', 60, '{}', '{"clue_bonus_pct":5,"encounter_pct":-2}'::jsonb, 1, true, 'eye')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_search_3', '밝은 눈', 'positive', '눈이 밝아져 단서가 잘 보입니다.', 60, '{}', '{"clue_bonus_pct":7,"encounter_pct":-3}'::jsonb, 1, true, 'eye')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_search_6', '매서운 눈', 'positive', '눈이 매서워 단서를 놓치지 않고 요괴를 비켜 갑니다.', 60, '{}', '{"clue_bonus_pct":12,"encounter_pct":-6}'::jsonb, 1, true, 'eye')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_search_8', '꿰뚫는 눈', 'positive', '꿰뚫는 눈으로 단서를 찾고 요괴를 비켜 갑니다.', 60, '{}', '{"clue_bonus_pct":15,"encounter_pct":-8}'::jsonb, 1, true, 'eye')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_search_9', '천리안', 'positive', '천 리를 내다보듯 단서를 찾고 요괴를 비켜 갑니다.', 60, '{}', '{"clue_bonus_pct":18,"encounter_pct":-9}'::jsonb, 1, true, 'eye')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_train_1', '글 읽는 밤', 'positive', '글 읽는 밤처럼 마음이 가라앉아 기술이 잘 늡니다.', 60, '{}', '{"training_xp_pct":10}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_train_3', '되새김', 'positive', '배운 것을 되새겨 기술이 잘 늡니다.', 60, '{}', '{"training_xp_pct":15}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
insert into public.world_status_catalog(status_key, status_name, polarity, description, duration_minutes, triggers, effects, max_stacks, active, icon) values ('meal_train_5', '깨침', 'positive', '깨침이 와 기술이 잘 늡니다.', 60, '{}', '{"training_xp_pct":18}'::jsonb, 1, true, 'spark')
  on conflict (status_key) do update set status_name = excluded.status_name, description = excluded.description, duration_minutes = 60, effects = excluded.effects, active = true, icon = excluded.icon;
update public.world_status_catalog set duration_minutes = 60, effects = '{"craft_quality":15,"action_quality_pct":9}'::jsonb, description = '이름 서린 재료로 차린 잔칫상 덕에 손끝이 살아납니다.', active = true where status_key = 'mz_feast';
update public.world_status_catalog set duration_minutes = 60, effects = '{"gather_qty_pct":21,"rare_loot_pct":9}'::jsonb, description = '명초 산채 정식으로 배를 채워 손이 부지런하고 귀한 것이 잘 보입니다.', active = true where status_key = 'mz_full';
update public.world_status_catalog set duration_minutes = 60, effects = '{"incoming_damage_pct":-16,"evasion_pct":9}'::jsonb, description = '명목 연기에 익힌 한 상이 몸을 단단히 데워 덜 다치고 잘 피합니다.', active = true where status_key = 'mz_smoke';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_bite_pct":11,"fish_rare_pct":7}'::jsonb, description = '눈앞의 먹비가 걷힌 듯 물고기가 잘 보입니다.', active = true where status_key = 'rain_clear';
update public.world_status_catalog set duration_minutes = 60, effects = '{"fish_bite_pct":7,"fish_rare_pct":4}'::jsonb, description = '용왕의 복이 따라 입질이 잦고 귀한 물고기가 잘 걸립니다.', active = true where status_key = 'sea_luck';
update public.world_status_catalog set duration_minutes = 60, effects = '{"combat_damage_pct":14,"crit_pct":7}'::jsonb, description = '잘 차린 큰상을 비워 온몸에 기세가 돕니다.', active = true where status_key = 'st_great_table';
update public.world_status_catalog set duration_minutes = 60, effects = '{"combat_damage_pct":4,"crit_pct":2}'::jsonb, description = '보양식 덕에 몸에 힘이 넘쳐 공격이 날카로워집니다.', active = true where status_key = 'vigor';
update public.world_status_catalog set duration_minutes = 60, effects = '{"erosion_pct":-6,"mental_loss_pct":-4}'::jsonb, description = '뜨끈한 국물에 속이 데워져 요기를 덜 탑니다.', active = true where status_key = 'warm_belly';
update public.world_status_catalog set duration_minutes = 60, effects = '{"gather_qty_pct":6,"rare_loot_pct":2}'::jsonb, description = '배가 든든해 손이 부지런합니다.', active = true where status_key = 'well_fed';
update public.world_status_catalog set duration_minutes = 60 where status_key = 'clear_name';
update public.world_status_catalog set effects = '{"fish_bite_pct":8,"fish_rare_pct":4}'::jsonb where status_key = 'hfeast_sea';

update public.world_item_catalog i set use_fx = jsonb_set(i.use_fx, '{buffs}', jsonb_build_array(v.k)) from (values
  ('alfonsino_salt_grill', 'meal_fish_1'),
  ('ashwhisker_herbal_soup', 'meal_train_5'),
  ('bark_stew', 'meal_train_5'),
  ('belltower_catfish_steam', 'meal_search_1'),
  ('bream_sashimi', 'sea_luck'),
  ('carp_broth', 'meal_heal_1'),
  ('catfish_braise', 'warm_belly'),
  ('char_grill', 'sea_luck'),
  ('cheong_carp_steam', 'meal_craft_6'),
  ('cod_soup', 'meal_def_3'),
  ('comet_dolphinfish_grill', 'meal_gather_5'),
  ('croaker_soup', 'meal_heal_3'),
  ('crucian_reed_porridge', 'meal_gather_5'),
  ('dish_beast_grill', 'vigor'),
  ('dish_boar_smoke', 'meal_atk_3'),
  ('dish_boar_suyuk', 'meal_def_5'),
  ('dish_buckwheat_jelly', 'meal_train_3'),
  ('dish_chestnut_rice', 'meal_craft_1'),
  ('dish_chicken_baeksuk', 'meal_heal_5'),
  ('dish_chicken_porridge', 'meal_heal_1'),
  ('dish_chicken_skewer', 'vigor'),
  ('dish_crab_porridge', 'meal_heal_3'),
  ('dish_crab_rice', 'meal_move_5'),
  ('dish_deodeok_grill', 'meal_atk_3'),
  ('dish_fern_bibim', 'meal_gather_6'),
  ('dish_ginger_tea', 'meal_search_3'),
  ('dish_great_table', 'st_great_table'),
  ('dish_greens', 'meal_search_1'),
  ('dish_lotus_braise', 'meal_train_1'),
  ('dish_lotus_rice', 'meal_move_3'),
  ('dish_minari_pancake', 'meal_move_1'),
  ('dish_mushroom_hotpot', 'meal_hold_6'),
  ('dish_mushroom_soup', 'warm_belly'),
  ('dish_pheasant_dumpling', 'meal_def_3'),
  ('dish_pheasant_soup', 'meal_heal_5'),
  ('dish_potato_braise', 'meal_def_1'),
  ('dish_potato_grill', 'well_fed'),
  ('dish_root_hotpot', 'meal_heal_3'),
  ('dish_spice_rice', 'meal_atk_6'),
  ('dish_spice_skewer', 'meal_atk_5'),
  ('dish_sweet_candy', 'meal_craft_3'),
  ('dish_sweet_potato', 'meal_heal_1'),
  ('dish_white_rice_cake', 'meal_craft_6'),
  ('dish_yofish_salt', 'warm_belly'),
  ('dish_yofish_stew', 'meal_def_5'),
  ('dragon_feast', 'meal_def_5f'),
  ('dried_croaker', 'meal_move_3'),
  ('eel_tonic', 'vigor'),
  ('flounder_sashimi', 'meal_fish_1'),
  ('goby_braise', 'meal_gather_6'),
  ('goldcarp_feast', 'calling_night'),
  ('grilled_fish', 'meal_fish_1'),
  ('grouper_steam', 'meal_def_5'),
  ('haeryong_feast', 'meal_atk_5f'),
  ('hagfish_grill', 'meal_atk_5'),
  ('hairtail_braise', 'meal_gather_3'),
  ('herb_fish_steam', 'meal_heal_1'),
  ('herb_rice', 'well_fed'),
  ('hw_arch_carp_braise', 'meal_craft_9'),
  ('hw_barley_ball', 'meal_def_9'),
  ('hw_bream_salt', 'meal_fish_8'),
  ('hw_butter_tea', 'meal_heal_9'),
  ('hw_char_soup', 'meal_hold_8'),
  ('hw_chili_fried_rice', 'meal_atk_8'),
  ('hw_coconut_fish', 'meal_gather_8'),
  ('hw_eel_braise', 'meal_move_9'),
  ('hw_flatbread', 'meal_move_9'),
  ('hw_goby_crisp', 'meal_fish_8'),
  ('hw_gold_offering', 'meal_gather_9f'),
  ('hw_grouper_steam', 'meal_def_8'),
  ('hw_hag_smoke', 'meal_def_8'),
  ('hw_highland_dumpling', 'meal_move_9'),
  ('hw_icecod_salt', 'meal_hold_8'),
  ('hw_lantern_skewer', 'meal_search_8'),
  ('hw_leaf_rice', 'meal_move_8'),
  ('hw_lotus_porridge', 'meal_heal_9'),
  ('hw_perch_curry', 'meal_search_8'),
  ('hw_ray_ember', 'meal_atk_9'),
  ('hw_ray_feast', 'st_great_table'),
  ('hw_rice_cookie', 'meal_hold_8'),
  ('hw_rice_noodle', 'meal_move_8'),
  ('hw_snakehead_grill', 'meal_gather_9'),
  ('hw_spice_milk_tea', 'meal_craft_9'),
  ('hw_spice_table', 'meal_heal_9'),
  ('hw_sweet_sticky_rice', 'meal_gather_9'),
  ('hw_trout_butter', 'meal_search_9'),
  ('hw_tuna_feast', 'meal_move_8'),
  ('ice_char_broth', 'meal_hold_3'),
  ('inkline_eel_grill', 'meal_craft_6'),
  ('koi_broth', 'meal_heal_3f'),
  ('mackerel_grill', 'meal_gather_3'),
  ('marlin_grill', 'meal_move_5'),
  ('minnow_fritter', 'meal_craft_6'),
  ('mirror_soup', 'meal_hold_3'),
  ('mist_crucian_steam', 'meal_hold_5'),
  ('moonglass_sashimi', 'meal_search_3'),
  ('moss_porridge', 'meal_hold_3'),
  ('mz_meal_feast', 'mz_feast'),
  ('mz_meal_herb', 'mz_full'),
  ('mz_meal_wood', 'mz_smoke'),
  ('paperboat_spicy_stew', 'warm_belly'),
  ('proj_rice_cake', 'well_fed'),
  ('ray_steam', 'meal_atk_5'),
  ('register_eel_grill', 'brush_mind'),
  ('rockfish_stew', 'meal_def_1'),
  ('salmon_grill', 'meal_move_3'),
  ('salmon_ink_grill', 'rain_clear'),
  ('skate_ferment', 'meal_search_3'),
  ('smelt_clear_soup', 'meal_search_6'),
  ('snakehead_broth', 'vigor'),
  ('spicy_stew', 'warm_belly'),
  ('spirit_gukbap', 'meal_craft_1'),
  ('sweetfish_grill', 'meal_fish_1'),
  ('trout_sashimi', 'meal_search_3'),
  ('tuna_ink_feast', 'gentle_tide'),
  ('yellowtail_sashimi', 'sea_luck')) v(id, k) where i.item_id = v.id;

update public.world_item_catalog i set description = regexp_replace(i.description, ', (든든함|속이 따뜻함|기운 충천|바다의 복|맑은 정신|고기 힘|뿌리 온기|곡기 든든|큰상 기운|예리한 감각|행운|충분한 휴식|수유차 온기|가리 든든|향신 열기|달콤한 쉼|물때 맞춤|길한 상태 넷)(·(든든함|속이 따뜻함|기운 충천|바다의 복|맑은 정신|고기 힘|뿌리 온기|곡기 든든|큰상 기운|예리한 감각|행운|충분한 휴식|수유차 온기|가리 든든|향신 열기|달콤한 쉼|물때 맞춤|길한 상태 넷))*\.$', ', ' || s.status_name || '.') from public.world_status_catalog s where s.status_key = i.use_fx -> 'buffs' ->> 0 and i.base_item_id is null and (i.item_id = 'proj_rice_cake' or exists (select 1 from public.world_crafting_recipes rc where rc.output_item = i.item_id and rc.craft_field = 'cooking')) and i.description ~ ', (든든함|속이 따뜻함|기운 충천|바다의 복|맑은 정신|고기 힘|뿌리 온기|곡기 든든|큰상 기운|예리한 감각|행운|충분한 휴식|수유차 온기|가리 든든|향신 열기|달콤한 쉼|물때 맞춤|길한 상태 넷)(·(든든함|속이 따뜻함|기운 충천|바다의 복|맑은 정신|고기 힘|뿌리 온기|곡기 든든|큰상 기운|예리한 감각|행운|충분한 휴식|수유차 온기|가리 든든|향신 열기|달콤한 쉼|물때 맞춤|길한 상태 넷))*\.$';

update public.world_item_catalog set description = replace(description, '채우고 기운을 북돋운다.', '채우고 기술이 잘 늘게 한다.') where item_id = 'bark_stew';
update public.world_item_catalog set description = replace(description, '2시간 동안 같은 지역에 파티원이 있으면 주는 피해가 늘고 마음이 덜 흔들린다.', '1시간 동안 같은 지역에 파티원이 있으면 요기에 덜 물들고 마음이 덜 흔들린다.') where item_id = 'goldcarp_feast';
update public.world_item_catalog set description = replace(description, '채우고 든든하다.', '채우고 속이 따뜻해진다.') where item_id = 'paperboat_spicy_stew';
update public.world_item_catalog set description = replace(description, '채우고 속이 따뜻해진다.', '채우고 귀가 밝아진다.') where item_id = 'smelt_clear_soup';
update public.world_item_catalog set description = replace(description, '2시간 동안 입질과 채집량이 는다.', '1시간 동안 입질이 잦고 귀한 물고기가 잘 걸린다.') where item_id = 'salmon_ink_grill';
update public.world_item_catalog set description = replace(description, '2시간 동안', '1시간 동안') where item_id = 'register_eel_grill';
update public.world_item_catalog set description = replace(description, '2시간 동안 길이 빠르고 받는 피해가 준다.', '1시간 동안 길이 빨라진다.') where item_id = 'tuna_ink_feast';
update public.world_item_catalog set description = replace(description, '여덟 시간 든든하다.', '한 시간 든든해 손이 부지런하다.') where item_id = 'mz_meal_herb';
update public.world_item_catalog set description = replace(description, '여덟 시간 몸이 단단하다.', '한 시간 몸이 단단하다.') where item_id = 'mz_meal_wood';
update public.world_item_catalog set description = replace(description, '2시간 동안', '1시간 동안') where item_id = 'name_carving_soup';
update public.world_item_catalog set description = replace(description, '물살에 덜 휩쓸리고 걸음이 빠르다.', '걸음이 빠르다.') where item_id = 'hw_tuna_feast';
update public.world_item_catalog set description = replace(description, '마음이 맑아진다.', '눈이 밝아진다.') where item_id = 'hw_trout_butter';

do $$ begin
  execute format('create or replace function public.world_food_rules() returns jsonb language plpgsql immutable as $b$ begin return %L::jsonb; end $b$',
    (public.world_food_rules() - 'buffs' - 'lines' - 'buff_line' - 'bands') || jsonb_build_object('buffs', '["brush_mind","calling_night","clear_name","fs_bamul","fs_black_lotus","fs_bulssi","fs_dalmaji","fs_gureum","fs_haeoreum","fs_jaebit","fs_mandate_court","fs_neoul","fs_night_office","fs_north_league","fs_nunmaru","fs_pado","fs_pulbaram","fs_red_moon_cult","fs_river_alliance","fs_southern_remnant","gentle_tide","meal_atk_3","meal_atk_5","meal_atk_5f","meal_atk_6","meal_atk_8","meal_atk_9","meal_craft_1","meal_craft_3","meal_craft_6","meal_craft_9","meal_def_1","meal_def_3","meal_def_5","meal_def_5f","meal_def_8","meal_def_9","meal_fish_1","meal_fish_8","meal_gather_3","meal_gather_5","meal_gather_6","meal_gather_8","meal_gather_9","meal_gather_9f","meal_heal_1","meal_heal_3","meal_heal_3f","meal_heal_5","meal_heal_9","meal_hold_3","meal_hold_5","meal_hold_6","meal_hold_8","meal_move_1","meal_move_3","meal_move_5","meal_move_8","meal_move_9","meal_search_1","meal_search_3","meal_search_6","meal_search_8","meal_search_9","meal_train_1","meal_train_3","meal_train_5","mz_feast","mz_full","mz_smoke","rain_clear","sea_luck","st_great_table","vigor","warm_belly","well_fed"]'::jsonb, 'lines', '{"atk":"전투·공격","def":"전투·막기","rest":"회복·버팀","gather":"채집","fish":"낚시","move":"이동","craft":"제작","search":"탐색","train":"수련"}'::jsonb, 'buff_line', '{"well_fed":["gather",1],"meal_heal_1":["rest",1],"meal_fish_1":["fish",1],"meal_search_1":["search",1],"warm_belly":["rest",1],"vigor":["atk",1],"meal_move_1":["move",1],"meal_def_1":["def",1],"meal_craft_1":["craft",1],"meal_train_1":["train",1],"meal_train_3":["train",3],"meal_search_3":["search",3],"meal_move_3":["move",3],"meal_atk_3":["atk",3],"meal_def_3":["def",3],"meal_hold_3":["rest",3],"meal_heal_3":["rest",3],"meal_gather_3":["gather",3],"meal_craft_3":["craft",3],"meal_hold_5":["rest",5],"meal_gather_5":["gather",5],"meal_gather_6":["gather",6],"meal_craft_6":["craft",6],"meal_search_6":["search",6],"meal_fish_8":["fish",8],"meal_move_8":["move",8],"meal_hold_8":["rest",8],"meal_def_9":["def",9],"meal_move_9":["move",9],"sea_luck":["fish",3],"meal_atk_5":["atk",5],"meal_heal_5":["rest",5],"meal_train_5":["train",5],"meal_def_5":["def",5],"meal_move_5":["move",5],"meal_gather_8":["gather",8],"meal_atk_8":["atk",8],"meal_def_8":["def",8],"meal_search_8":["search",8],"meal_heal_9":["rest",9],"meal_craft_9":["craft",9],"meal_gather_9":["gather",9],"meal_hold_6":["rest",6],"meal_atk_6":["atk",6],"st_great_table":["atk",8.5],"meal_atk_9":["atk",9],"meal_heal_3f":["rest",3.5],"meal_atk_5f":["atk",5.5],"meal_def_5f":["def",5.5],"brush_mind":["train",6],"rain_clear":["fish",6],"gentle_tide":["move",6],"calling_night":["rest",8],"meal_search_9":["search",9],"meal_gather_9f":["gather",9.5],"mz_full":["gather",10],"mz_smoke":["def",10],"mz_feast":["craft",10],"fs_red_moon_cult":["atk",3],"fs_north_league":["rest",3],"fs_river_alliance":["fish",3],"fs_southern_remnant":["craft",3],"fs_night_office":["rest",3],"fs_black_lotus":["gather",3],"fs_mandate_court":["search",3],"fs_pado":["fish",8],"fs_neoul":["fish",9],"fs_bulssi":["atk",8],"fs_nunmaru":["def",8],"fs_bamul":["rest",9],"fs_haeoreum":["rest",8],"fs_jaebit":["search",8],"fs_gureum":["move",9],"fs_dalmaji":["craft",8],"fs_pulbaram":["gather",9]}'::jsonb, 'bands', '[[1,1],[10,3],[20,5],[32,6],[47,8],[53,9]]'::jsonb));
end $$;

select pg_temp.yh_fix('world_use_item(text)', array[
  $q$bname text; cbfx jsonb; v_sk text[];
$q$,
  $q$bname text; cbfx jsonb; v_sk text[];
  v_fr jsonb := public.world_food_rules(); v_bl jsonb; v_xk text; v_m int;
$q$,
  $q$  v_meal := (case when 'cooking_c43b' = any (public.world_skill_procs(uid)) then 1.5 else 1 end) * (1 + public.world_title_bonus('food_dur_pct') / 100.0);
$q$,
  $q$  v_meal := (case when 'cooking_c43b' = any (public.world_skill_procs(uid)) then 1.5 else 1 end) * (1 + public.world_title_bonus('food_dur_pct') / 100.0);
  FOREACH buff IN ARRAY buffs LOOP
    v_bl := v_fr -> 'buff_line' -> buff;
    CONTINUE WHEN v_bl IS NULL;
    SELECT x.status_key INTO v_xk FROM public.world_character_statuses x
     WHERE x.owner_id = uid AND x.expires_at > now() AND x.status_key <> buff
       AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_bl ->> 0
       AND (v_fr -> 'buff_line' -> x.status_key ->> 1)::numeric > (v_bl ->> 1)::numeric
     ORDER BY (v_fr -> 'buff_line' -> x.status_key ->> 1)::numeric DESC LIMIT 1;
    IF v_xk IS NOT NULL THEN
      RAISE EXCEPTION '%', format('%s 갈래의 더 센 기운 「%s」이(가) 걸려 있어 「%s」은(는) 받을 수 없습니다. 그 기운이 끝난 뒤에 드세요.',
        v_fr -> 'lines' ->> (v_bl ->> 0), (SELECT status_name FROM public.world_status_catalog WHERE status_key = v_xk),
        (SELECT status_name FROM public.world_status_catalog WHERE status_key = buff)) USING HINT = 'buff_weaker';
    END IF;
  END LOOP;
$q$,
  $q$OR EXISTS (SELECT 1 FROM public.world_character_statuses x WHERE x.owner_id = uid AND x.status_key = b AND x.expires_at > now())) THEN$q$,
  $q$OR EXISTS (SELECT 1 FROM public.world_character_statuses x WHERE x.owner_id = uid AND x.expires_at > now()
                                 AND (x.status_key = b OR (v_fr -> 'buff_line' ? b AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_fr -> 'buff_line' -> b ->> 0)))) THEN$q$,
  $q$    IF EXISTS (SELECT 1 FROM public.world_character_statuses WHERE owner_id = uid AND status_key = buff AND expires_at > now()) THEN
      UPDATE public.world_character_statuses SET expires_at = least(expires_at + make_interval(mins => ceil((SELECT duration_minutes FROM public.world_status_catalog WHERE status_key = buff) * v_dur * (CASE WHEN (buff IN ('well_fed', 'warm_belly', 'vigor', 'sea_luck') OR public.world_food_rules() -> 'buffs' ? buff) THEN v_meal ELSE 1 END))::int), now() + make_interval(mins => ceil((SELECT duration_minutes FROM public.world_status_catalog WHERE status_key = buff) * v_dur * (CASE WHEN (buff IN ('well_fed', 'warm_belly', 'vigor', 'sea_luck') OR public.world_food_rules() -> 'buffs' ? buff) THEN v_meal ELSE 1 END))::int) * 2)
       WHERE owner_id = uid AND status_key = buff AND expires_at > now();
    ELSIF NOT public.world_status_room(uid, buff) THEN
      v_full := v_full || buff;
    ELSE
      INSERT INTO public.world_character_statuses(owner_id, status_key, source_activity, expires_at, metadata)
      VALUES (uid, buff, 'meal', now() + make_interval(mins => ceil((SELECT duration_minutes FROM public.world_status_catalog WHERE status_key = buff) * v_dur * (CASE WHEN (buff IN ('well_fed', 'warm_belly', 'vigor', 'sea_luck') OR public.world_food_rules() -> 'buffs' ? buff) THEN v_meal ELSE 1 END))::int), jsonb_build_object('item', p_item_id));
    END IF;
$q$,
  $q$    v_m := ceil((SELECT duration_minutes FROM public.world_status_catalog WHERE status_key = buff) * v_dur * (CASE WHEN v_fr -> 'buffs' ? buff THEN v_meal ELSE 1 END))::int;
    IF EXISTS (SELECT 1 FROM public.world_character_statuses WHERE owner_id = uid AND status_key = buff AND expires_at > now()) THEN
      UPDATE public.world_character_statuses SET expires_at = least(expires_at + make_interval(mins => v_m), now() + make_interval(mins => v_m) * 2)
       WHERE owner_id = uid AND status_key = buff AND expires_at > now();
    ELSE
      IF v_fr -> 'buff_line' ? buff THEN
        DELETE FROM public.world_character_statuses x WHERE x.owner_id = uid AND x.status_key <> buff
           AND v_fr -> 'buff_line' -> x.status_key ->> 0 = v_fr -> 'buff_line' -> buff ->> 0;
      END IF;
      IF NOT public.world_status_room(uid, buff) THEN
        v_full := v_full || buff;
      ELSE
        INSERT INTO public.world_character_statuses(owner_id, status_key, source_activity, expires_at, metadata)
        VALUES (uid, buff, 'meal', now() + make_interval(mins => v_m), jsonb_build_object('item', p_item_id));
      END IF;
    END IF;
$q$]);
select pg_temp.yh_fix('world_combat_stats(uuid,jsonb)', array[
  $q$g_eva := public.world_gear_total(p_owner, 'evasion_pct') + public.world_title_bonus_of(p_owner, 'evasion_pct');$q$,
  $q$g_eva := public.world_gear_total(p_owner, 'evasion_pct') + public.world_title_bonus_of(p_owner, 'evasion_pct') + public.world_status_self(p_owner, 'evasion_pct');$q$,
  $q$g_crit := public.world_gear_total(p_owner, 'crit_pct') + public.world_title_bonus_of(p_owner, 'crit_pct');$q$,
  $q$g_crit := public.world_gear_total(p_owner, 'crit_pct') + public.world_title_bonus_of(p_owner, 'crit_pct') + public.world_status_self(p_owner, 'crit_pct');$q$]);
select pg_temp.yh_fix('world_harbor_feast_rules', array[
  $q$'effects', jsonb_build_object('gather_qty_pct', 8, 'fish_bite_pct', 5))),$q$,
  $q$'effects', jsonb_build_object('fish_bite_pct', 8, 'fish_rare_pct', 4))),$q$]);
update public.world_app_meta set value = '20261231040000' where key = 'db_version';
create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

alter table public.world_pfight_members add column if not exists target uuid, add column if not exists aheal integer not null default 0;

create or replace function public.world_pf_ally_job(p_job text) returns boolean
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select coalesce(p_job in ('medic', 'formation'), false) $f$;
revoke all on function public.world_pf_ally_job(text) from public, anon, authenticated;
grant execute on function public.world_pf_ally_job(text) to fn_owner_field, service_role;

create or replace function public.world_pf_heal_ally(p_from uuid, p_to uuid, p_kind text, p_v jsonb) returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare nm text; h0 int; h int := 0; cured boolean := false;
begin
  if p_from is null or p_to is null or p_from = p_to then return null; end if;
  if not exists (select 1 from public.world_pfight_members a join public.world_pfight_members b on b.fight_id = a.fight_id join public.world_pfights f on f.fight_id = a.fight_id
      where a.owner_id = p_from and b.owner_id = p_to and f.status = 'fight' and a.out_reason is null and b.out_reason is null) then return null; end if;
  select character_name, health into nm, h0 from public.world_characters
   where owner_id = p_to and health > 0 and downed_at is null and not coalesce(is_dead, false) for update;
  if not found then return null; end if;
  if p_kind = 'medic' then
    h := greatest(0, least(100, h0 + coalesce((p_v ->> 'hp')::int, 0)) - h0);
    if h > 0 then update public.world_characters set health = health + h, updated_at = now() where owner_id = p_to; end if;
    update public.world_character_statuses set expires_at = now() where status_id = (select cs.status_id from public.world_character_statuses cs join public.world_status_catalog sc using (status_key)
      where cs.owner_id = p_to and cs.expires_at > now() and sc.polarity = 'negative' and cs.status_key not in ('yohwa', 'yohwa_seal') order by cs.expires_at limit 1);
    cured := found;
    perform set_config('yh.pf_aheal', h::text, true);
  elsif p_kind = 'formation' then
    update public.world_active_encounters set pfx = (coalesce(pfx, '{}'::jsonb) - 'zin_k' - 'zin_h' - 'zin_r' - 'zin_s' - 'zin_by') || p_v
     where owner_id = p_to and not defeated and not coalesce(fled, false);
    if not found then return null; end if;
  else return null;
  end if;
  return jsonb_build_object('name', nm, 'heal', h, 'cured', cured);
end $f$;
revoke all on function public.world_pf_heal_ally(uuid, uuid, text, jsonb) from public, anon, authenticated;
grant execute on function public.world_pf_heal_ally(uuid, uuid, text, jsonb) to fn_owner_field, service_role;

select pg_temp.yh_fix('world_battle_action(text,text)', array[
  $q$  pt jsonb; pgr jsonb; pr jsonb := public.world_pet_partner_rules(); pet_d int := 0; pet_brk int := 0; pet_x numeric; pet_eff boolean;
BEGIN$q$,
  $q$  pt jsonb; pgr jsonb; pr jsonb := public.world_pet_partner_rules(); pet_d int := 0; pet_brk int := 0; pet_x numeric; pet_eff boolean;
  pf_tgt uuid := CASE WHEN coalesce(current_setting('yh.pf_resolve', true), '') = '1' THEN nullif(current_setting('yh.pf_target', true), '')::uuid END; pfh jsonb;
BEGIN$q$,
  $q$  IF act = 'skill' AND c.job_key = 'bloodknight' THEN$q$,
  $q$  IF act = 'skill' AND c.job_key = 'formation' AND pf_tgt IS NOT NULL AND pf_tgt <> uid THEN
    pfh := public.world_pf_heal_ally(uid, pf_tgt, 'formation', jsonb_build_object('zin', CASE WHEN 'formation_c13a' = ANY (sk) THEN 4 ELSE 3 END,
      'zin_k', CASE WHEN 'formation_c24a' = ANY (sk) THEN 0.65 ELSE 0.75 END, 'zin_r', 'formation_c30a' = ANY (sk),
      'zin_h', round(10 * CASE WHEN 'formation_m50' = ANY (sk) THEN 2 ELSE 1 END * (1 + public.world_status_effect_total('healing_pct') / 100.0)),
      'zin_s', CASE WHEN 'formation_m50' = ANY (sk) THEN round(15 * (1 + public.world_status_effect_total('shield_pct') / 100.0)) ELSE 0 END, 'zin_by', uid));
  END IF;
  IF act = 'skill' AND c.job_key = 'bloodknight' THEN$q$,
  $q$  ELSIF act = 'skill' AND c.job_key = 'formation' THEN
    v_pfx := v_pfx || jsonb_build_object('zin',$q$,
  $q$  ELSIF act = 'skill' AND c.job_key = 'formation' AND pfh ? 'name' THEN
    v_pfx := v_pfx || jsonb_build_object('fm_hit', true);
    lines := lines || jsonb_build_array((public.world_job_skill_rules() -> 'formation' ->> 'name') || ': ' || (pfh ->> 'name') || '이(가) 다칠 자리를 셈해 진을 쳐 주며 산가지를 날렸다. 세 턴 동안 ' || (pfh ->> 'name') || '이(가) 받는 피해가 줄어든다.');
    act := 'attack';
  ELSIF act = 'skill' AND c.job_key = 'formation' THEN
    v_pfx := (v_pfx - 'zin_k' - 'zin_h' - 'zin_r' - 'zin_s' - 'zin_by') || jsonb_build_object('zin',$q$,
  $q$    heal := round(heal * (1 + public.world_status_effect_total('healing_pct') / 100.0)); hp := least(100, hp + heal); v_pfx := v_pfx || jsonb_build_object('u_fa', coalesce((v_pfx ->> 'u_fa')::int, 0) + 1, 'med_used', true);$q$,
  $q$    heal := round(heal * (1 + public.world_status_effect_total('healing_pct') / 100.0)); v_pfx := v_pfx || jsonb_build_object('u_fa', coalesce((v_pfx ->> 'u_fa')::int, 0) + 1, 'med_used', true);
    IF pf_tgt IS NOT NULL AND pf_tgt <> uid THEN pfh := public.world_pf_heal_ally(uid, pf_tgt, 'medic', jsonb_build_object('hp', round(heal * 1.4))); END IF;
    IF pfh ? 'name' THEN
      heal := (pfh ->> 'heal')::int;
      lines := lines || jsonb_build_array((public.world_job_skill_rules() -> 'medic' ->> 'name') || ': ' || (pfh ->> 'name') || ' 체력 ' || heal || ' 회복' || CASE WHEN (pfh ->> 'cured')::boolean THEN ', 흉한 상태 하나를 걷어냈다.' ELSE '.' END);
    ELSE
    hp := least(100, hp + heal);$q$,
  $q$CASE WHEN FOUND THEN ', 흉한 상태 하나를 걷어냈다.' ELSE '.' END);
  ELSIF act = 'skill' AND c.job_key = 'analyst' THEN$q$,
  $q$CASE WHEN FOUND THEN ', 흉한 상태 하나를 걷어냈다.' ELSE '.' END);
    END IF;
  ELSIF act = 'skill' AND c.job_key = 'analyst' THEN$q$,
  $q$IF coalesce((v_pfx ->> 'zin')::int, 0) > 0 THEN mdmg := round(mdmg * CASE WHEN 'formation_c24a' = ANY (sk) THEN 0.65 ELSE 0.75 END); END IF;$q$,
  $q$IF coalesce((v_pfx ->> 'zin')::int, 0) > 0 THEN mdmg := round(mdmg * CASE WHEN v_pfx ? 'zin_k' THEN (v_pfx ->> 'zin_k')::numeric WHEN 'formation_c24a' = ANY (sk) THEN 0.65 ELSE 0.75 END); END IF;$q$,
  $q$    IF 'formation_c30a' = ANY (sk) AND hp < 100 THEN hp := least(100, hp + 3); END IF;$q$,
  $q$    IF (CASE WHEN v_pfx ? 'zin_r' THEN (v_pfx ->> 'zin_r')::boolean ELSE 'formation_c30a' = ANY (sk) END) AND hp < 100 THEN hp := least(100, hp + 3); END IF;$q$,
  $q$      v_pfx := v_pfx - 'zin'; extra := round(10 * CASE WHEN 'formation_m50' = ANY (sk) THEN 2 ELSE 1 END * (1 + public.world_status_effect_total('healing_pct') / 100.0)); hp := least(100, hp + extra);
      IF 'formation_m50' = ANY (sk) THEN$q$,
  $q$      extra := coalesce((v_pfx ->> 'zin_h')::int, round(10 * CASE WHEN 'formation_m50' = ANY (sk) THEN 2 ELSE 1 END * (1 + public.world_status_effect_total('healing_pct') / 100.0)));
      IF v_pfx ? 'zin_by' THEN PERFORM set_config('yh.pf_zin', (v_pfx ->> 'zin_by') || ':' || (least(100, hp + extra) - hp), true); END IF;
      hp := least(100, hp + extra);
      IF coalesce((v_pfx ->> 'zin_s')::int, 0) > 0 THEN v_pfx := v_pfx || jsonb_build_object('pshield_t', 3, 'pshield', greatest(coalesce((v_pfx ->> 'pshield')::int, 0), (v_pfx ->> 'zin_s')::int)); END IF;
      IF NOT (v_pfx ? 'zin_h') AND 'formation_m50' = ANY (sk) THEN$q$,
  $q$      lines := lines || jsonb_build_array('산가지 진이 걷히며 체력 +' || extra);$q$,
  $q$      v_pfx := v_pfx - 'zin' - 'zin_k' - 'zin_h' - 'zin_r' - 'zin_s' - 'zin_by';
      lines := lines || jsonb_build_array('산가지 진이 걷히며 체력 +' || extra);$q$]);

select pg_temp.yh_fix('world_pfight_resolve(uuid)', array[
  $q$      perform set_config('yh.pf_cost', '', true); perform set_config('yh.pf_leech', '', true);$q$,
  $q$      perform set_config('yh.pf_cost', '', true); perform set_config('yh.pf_leech', '', true);
      perform set_config('yh.pf_aheal', '', true); perform set_config('yh.pf_zin', '', true);
      perform set_config('yh.pf_target', case when coalesce(mm.action, 'guard') = 'skill' and mm.target is not null and mm.target <> mm.owner_id
        and exists (select 1 from public.world_pfight_members t where t.fight_id = p_fight and t.owner_id = mm.target and t.out_reason is null) then mm.target::text else '' end, true);$q$,
  $q$        end;
        wx := public.world_well_hook(p_fight, mm.owner_id, 'post'$q$,
  $q$        end;
        perform set_config('yh.pf_target', '', true);
        wx := public.world_well_hook(p_fight, mm.owner_id, 'post'$q$,
  $q$(c.health - coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0))$q$,
  $q$(c.health - coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0) - coalesce(nullif(split_part(coalesce(current_setting('yh.pf_zin', true), ''), ':', 2), '')::int, 0))$q$,
  $q$        heal = pm.heal + greatest(0, c.health - coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0) - coalesce(nullif(current_setting('yh.pf_hb', true), '')::int, c.health)) + coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0)
        from public.world_characters c where c.owner_id = mm.owner_id and pm.fight_id = p_fight and pm.owner_id = mm.owner_id;$q$,
  $q$        heal = pm.heal + greatest(0, c.health - coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0) - coalesce(nullif(split_part(coalesce(current_setting('yh.pf_zin', true), ''), ':', 2), '')::int, 0) - coalesce(nullif(current_setting('yh.pf_hb', true), '')::int, c.health)) + coalesce(nullif(current_setting('yh.pf_leech', true), '')::int, 0) + coalesce(nullif(current_setting('yh.pf_aheal', true), '')::int, 0),
        aheal = pm.aheal + coalesce(nullif(current_setting('yh.pf_aheal', true), '')::int, 0)
        from public.world_characters c where c.owner_id = mm.owner_id and pm.fight_id = p_fight and pm.owner_id = mm.owner_id;
        if coalesce(nullif(split_part(coalesce(current_setting('yh.pf_zin', true), ''), ':', 2), '')::int, 0) > 0 then
          update public.world_pfight_members set heal = heal + split_part(current_setting('yh.pf_zin', true), ':', 2)::int, aheal = aheal + split_part(current_setting('yh.pf_zin', true), ':', 2)::int
           where fight_id = p_fight and owner_id = nullif(split_part(current_setting('yh.pf_zin', true), ':', 1), '')::uuid and owner_id <> mm.owner_id;
        end if;
        perform set_config('yh.pf_aheal', '', true); perform set_config('yh.pf_zin', '', true);$q$,
  $q$      update public.world_pfight_members set action = null, item = null where fight_id = p_fight and owner_id = mm.owner_id;$q$,
  $q$      update public.world_pfight_members set action = null, item = null, target = null where fight_id = p_fight and owner_id = mm.owner_id;$q$,
  $q$    perform set_config('yh.pf_resolve', '', true); perform set_config('yh.pf_skip', '', true);$q$,
  $q$    perform set_config('yh.pf_resolve', '', true); perform set_config('yh.pf_skip', '', true); perform set_config('yh.pf_target', '', true);$q$]);

create or replace function public.world_pfight_shares(p_fight uuid)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  select public.world_contrib_shares(coalesce(jsonb_agg(jsonb_build_object('id', pm.owner_id,
        'cr', case when pm.dmg > 0 or pm.taken > 0 or pm.aheal > 0 then jsonb_build_object('dmg', pm.dmg, 'taken', pm.taken, 'hit1', pm.taken, 'heal', pm.aheal) else '{}'::jsonb end,
        'atk', (select (o ->> 'atk')::numeric from jsonb_array_elements(coalesce(f.turn_order, '[]'::jsonb)) o where (o ->> 'id')::uuid = pm.owner_id limit 1))), '[]'::jsonb))
    from public.world_pfight_members pm join public.world_pfights f on f.fight_id = pm.fight_id where pm.fight_id = p_fight
$function$;

select pg_temp.yh_fix('world_pfight_snapshot(uuid)', array[
  $q$jsonb_build_object('action', me.action, 'item', me.item, 'out', me.out_reason) end,$q$,
  $q$jsonb_build_object('action', me.action, 'item', me.item, 'out', me.out_reason, 'target', me.target) end,
    'ally', public.world_pf_ally_job((select ch.job_key from public.world_characters ch where ch.owner_id = uid)),$q$]);

drop function public.world_pfight_act(uuid, text, text);
create function public.world_pfight_act(p_fight uuid, p_action text, p_item text default null::text, p_target uuid default null::uuid)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid(); f public.world_pfights%rowtype; a public.world_active_encounters%rowtype; c public.world_characters%rowtype; act text := lower(coalesce(p_action, ''));
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if act not in ('attack', 'skill', 'guard', 'item', 'flee') then raise exception '알 수 없는 행동입니다.'; end if;
  select * into f from public.world_pfights where fight_id = p_fight for update;
  if not found or f.status <> 'fight' then raise exception '지금은 행동을 고를 수 없습니다.'; end if;
  if not exists (select 1 from public.world_pfight_members where fight_id = p_fight and owner_id = uid and out_reason is null) then raise exception '이 싸움의 참가자가 아닙니다.'; end if;
  if f.turn_id is distinct from uid then raise exception '아직 차례가 아닙니다. 앞 사람이 행동하면 차례가 옵니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  select * into a from public.world_active_encounters where owner_id = uid;
  if act = 'item' and coalesce((c.inventory ->> coalesce(p_item, ''))::int, 0) < 1 then raise exception '가방에 그 물품이 없습니다.'; end if;
  if act = 'skill' and coalesce((a.pfx ->> 'skill_ready')::int, 0) > coalesce(a.turn_count, 0) + 1 then
    raise exception '%', format('기술은 %s차례 뒤에 다시 쓸 수 있습니다.', (a.pfx ->> 'skill_ready')::int - a.turn_count - 1); end if;
  if act = 'skill' and c.job_key = 'medic' and (a.pfx ->> 'med_used') is not null then raise exception '%은(는) 한 전투에 한 번만 쓸 수 있습니다.', public.world_job_skill_rules() -> 'medic' ->> 'name'; end if;
  if act = 'skill' and p_target is not null and p_target <> uid and public.world_pf_ally_job(c.job_key)
     and not exists (select 1 from public.world_pfight_members t join public.world_characters tc on tc.owner_id = t.owner_id
       where t.fight_id = p_fight and t.owner_id = p_target and t.out_reason is null and tc.health > 0 and tc.downed_at is null) then
    raise exception '그 동료에게는 지금 기술을 쓸 수 없습니다.' using hint = 'pf_target'; end if;
  update public.world_pfight_members set action = act, item = case when act = 'item' then p_item end,
    target = case when act = 'skill' and p_target is distinct from uid and public.world_pf_ally_job(c.job_key) then p_target end
   where fight_id = p_fight and owner_id = uid;
  perform public.world_pfight_resolve(p_fight);
  return public.world_pfight_snapshot(p_fight);
end $function$;
grant create on schema public to fn_owner_field;
alter function public.world_pfight_act(uuid, text, text, uuid) owner to fn_owner_field;
revoke create on schema public from fn_owner_field;
revoke all on function public.world_pfight_act(uuid, text, text, uuid) from public, anon;
grant execute on function public.world_pfight_act(uuid, text, text, uuid) to fn_owner_field, authenticated, service_role;

create or replace function public.world_leech_of(p_uid uuid, p_dmg numeric)
 returns integer
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
begin
  if coalesce(p_dmg, 0) <= 0 then return 0; end if;
  return greatest(1, round(least(case when 'bloodcraft_m50' = any (public.world_skill_procs(p_uid)) then 8 else 4 end,
               greatest(1, round(p_dmg * (5 + least(6, public.world_eff_as(p_uid, 'leech_pct'))) / 100.0)))
           * (1 + public.world_eff_as(p_uid, 'healing_pct') / 100.0)))::int;
end $function$;

select pg_temp.yh_fix('world_raid_action(uuid,text,text,uuid,text)', array[
  $q$    k := sk.effect ->> 'type'; v := sk.effect;
$q$,
  $q$    k := sk.effect ->> 'type'; v := sk.effect;
    if k in ('heal', 'cleanse_heal', 'heal_all') and v ? 'amt' then v := v || jsonb_build_object('amt', round((v ->> 'amt')::numeric * (1 + coalesce((st ->> 'heal')::numeric, 0) / 100.0))); end if;
    if v ? 'heal' then v := v || jsonb_build_object('heal', round((v ->> 'heal')::numeric * (1 + coalesce((st ->> 'heal')::numeric, 0) / 100.0))); end if;
$q$]);

select pg_temp.yh_fix('world_gw_resolve(uuid)', array[
  $q$    end if;
    case e ->> 'type'
      when 'ward' then$q$,
  $q$    end if;
    if e ->> 'type' in ('heal', 'heal_all', 'cleanse_heal') and e ? 'amt' then e := e || jsonb_build_object('amt', round((e ->> 'amt')::numeric * (1 + coalesce((m.stats ->> 'heal')::numeric, 0) / 100.0))); end if;
    if e ? 'heal' then e := e || jsonb_build_object('heal', round((e ->> 'heal')::numeric * (1 + coalesce((m.stats ->> 'heal')::numeric, 0) / 100.0))); end if;
    case e ->> 'type'
      when 'ward' then$q$]);

select pg_temp.yh_fix('world_expedition_settle(uuid,integer)', array[
  $q$      hp := least(100, hp + (skf ->> 'heal')::int);$q$,
  $q$      hp := least(100, hp + greatest(1, round((skf ->> 'heal')::int * (1 + g_heal / 100.0)))::int);$q$,
  $q$      hp := least(100, hp + coalesce((cfx ->> 'heal')::int, 0));$q$,
  $q$      hp := least(100, hp + round(coalesce((cfx ->> 'heal')::int, 0) * (1 + g_heal / 100.0))::int);$q$]);

select pg_temp.yh_fix('world_shadow_rules()', array[
  $q$"hp_mul": 450, $q$,
  $q$"hp_mul": 450, "small_n": [[5, 1.25], [6, 1.2], [7, 1.15], [8, 1.1], [9, 1.05]], $q$]);

create or replace function public.world_raid_size_mul(p_rules jsonb, p_n integer) returns numeric
 language sql immutable set search_path to 'pg_catalog', 'public'
as $f$ select coalesce((select (x ->> 1)::numeric from jsonb_array_elements(coalesce(p_rules -> 'small_n', '[]'::jsonb)) x
  where coalesce(p_n, 0) <= (x ->> 0)::int order by (x ->> 0)::int limit 1), 1) $f$;
revoke all on function public.world_raid_size_mul(jsonb, integer) from public, anon, authenticated;
grant execute on function public.world_raid_size_mul(jsonb, integer) to fn_owner_field, service_role;

select pg_temp.yh_fix('world_raid_begin_fight(uuid)', array[
  $q$hpv := case when rd.kind = 'world' then greatest((public.world_raid_boss_rules(p_raid) ->> 'hp_min')::numeric, round(s * (public.world_raid_boss_rules(p_raid) ->> 'hp_mul')::numeric))$q$,
  $q$hpv := case when rd.kind = 'world' then round(greatest((public.world_raid_boss_rules(p_raid) ->> 'hp_min')::numeric, round(s * (public.world_raid_boss_rules(p_raid) ->> 'hp_mul')::numeric)) * public.world_raid_size_mul(public.world_raid_boss_rules(p_raid), n))$q$,
  $q$  update public.world_raids set status = 'fight', hp = hpv, max_hp = hpv,$q$,
  $q$  update public.world_raids set status = 'fight', hp = hpv, max_hp = hpv,
    fx = case when kind = 'world' then coalesce(fx, '{}'::jsonb) || jsonb_build_object('szm', public.world_raid_size_mul(public.world_raid_boss_rules(p_raid), n)) else fx end,$q$]);

select pg_temp.yh_fix('world_raid_join(uuid)', array[
  $q$here text; hp_add int;$q$,
  $q$here text; hp_add int; szm numeric;$q$,
  $q$    if not exists (select 1 from public.world_raid_members where raid_id = p_raid and owner_id <> uid) then hp_add := greatest(0, hp_add - rd.max_hp); end if;
    update public.world_raids set hp = hp + hp_add, max_hp = max_hp + hp_add, updated_at = now() where raid_id = p_raid;$q$,
  $q$    if not exists (select 1 from public.world_raid_members where raid_id = p_raid and owner_id <> uid) then hp_add := greatest(0, hp_add - round(rd.max_hp / coalesce(nullif(rd.fx ->> 'szm', '')::numeric, 1))::int); end if;
    if rd.kind = 'world' and coalesce(rd.fx, '{}'::jsonb) ? 'szm' then
      szm := public.world_raid_size_mul(public.world_raid_boss_rules(p_raid), (select count(*)::int from public.world_raid_members where raid_id = p_raid and left_at is null));
      hp_add := round(hp_add * szm);
      update public.world_raids set max_hp = round(max_hp * szm / (fx ->> 'szm')::numeric) + hp_add,
        hp = case when hp > 0 then greatest(1, round(hp * szm / (fx ->> 'szm')::numeric)) else hp end + hp_add,
        fx = fx || jsonb_build_object('szm', szm), updated_at = now() where raid_id = p_raid
      returning max_hp - rd.max_hp into hp_add;
    else
      update public.world_raids set hp = hp + hp_add, max_hp = max_hp + hp_add, updated_at = now() where raid_id = p_raid;
    end if;$q$,
  $q$' 체력 +' || hp_add$q$,
  $q$' 체력 ' || case when hp_add < 0 then '' else '+' end || hp_add$q$]);

update public.world_app_meta set value = '20261231050000' where key = 'db_version';
update public.world_patch_notes set body = body || $pn$

## 12월 31일 업데이트
- [파티 토벌] PC에서도 다른 싸움처럼 단축바·키 지정·싸움 화면 배치를 쓸 수 있습니다. 요괴 판은 맵 자리에 놓이고, 나가기·달아나기는 머리줄로 옮겼습니다.
- [파티 토벌] 의무관 응급 처방·진법가 산가지 진을 동료에게 쓸 수 있습니다. 참가자 칸에서 대상을 고르면 됩니다.
- [파티 토벌] 휴대폰 세로·가로 화면에서 파티 토벌·깊은 우물이 한 화면에 들어오게 정돈했습니다.
- [회복] 회복량 보정이 협동 기술 회복·피흡·원정 회복에도 들어갑니다.
- [그림자·너울] 적은 인원으로 싸울 때 우두머리 체력을 조정했습니다.
- [싸움 화면] 맞을 때 흔들리면서 체력바 크기가 바뀌던 것, 판이 새로 그려질 때마다 판 크기가 흔들리던 것을 고쳤습니다.
- [싸움 화면] 그림자 맵이 칸보다 크게 그려지거나 머리줄 밑으로 들어가던 것, 체력 칸을 세로로 쌓으면 체력·기력 막대가 사라지던 것, 수법 표시가 우두머리 칸 뒤에 가려지던 것을 고쳤습니다.
- [싸움 화면] 세로가 낮은 화면에서는 싸움 창들을 화면에 맞게 함께 줄입니다.
- [싸움 화면] 파티 창의 「바탕」을 끄면 참가자 줄 바탕도 투명해집니다.
- [파티] 현장 파티 칸을 직업 아이콘과 체력·정신·영력 막대로 바꾸고, 파티원 수치가 바뀌면 바로 보이게 했습니다.
- [상태] 상태판·캐릭터 상태의 상태 칸을 아이콘으로 보이고, 마우스를 올리면 효과를 알려 줍니다.
- [요리] 음식 기운을 음식 하나에 한 갈래로 정돈하고, 높은 단계 요리일수록 기운이 세지게 맞췄습니다.
- [제작] 제작 거르기를 줄마다 접고 펼 수 있고, 가구 종류를 더 잘게 나눴습니다. 별채 곳간의 가구 종류 줄도 접어 둡니다.
- [별채] 한 지붕을 갈라서면 함께 넓힌 집을 넓힌 값이 같게 나누고, 남는 차이는 적게 받은 쪽에 전으로 보전합니다.
- [별채] 한 지붕에 들어온 정인도 같이 사는 집으로 별채 칭호를 셉니다.
- [별채] 이미 별채가 있는 사람은 「객사 별채」 마지막 장면에서 전을 내지 않습니다.
- [사업] 하루 상한을 넘기는 마지막 물품을 넘기면 그 몫이 상한을 넘겨 통째로 쌓이던 것을 고쳤습니다.
- [접속] 이동·도착·화면 복귀 때 서버에 다시 묻던 요청을 여러 군데에서 줄였습니다.
- 새해 복 많이 받으세요. 지난 한 해 야행국의 밤길을 함께 걸어 주셔서 고맙습니다. 올해도 잘 부탁드립니다.$pn$ where note_id = '5.0.0';

-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
