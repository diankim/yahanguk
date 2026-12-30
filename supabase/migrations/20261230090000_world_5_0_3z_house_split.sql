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
