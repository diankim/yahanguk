create or replace function pg_temp.yh_sub(d text, o text, n text, c int) returns text language plpgsql as $$
begin
  if (length(d) - length(replace(d, o, ''))) / length(o) <> c then raise exception 'anchor % x% : %', c, (length(d) - length(replace(d, o, ''))) / length(o), left(o, 80); end if;
  return replace(d, o, n);
end $$;

do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_well_act_in(uuid, uuid, text, jsonb)'::regprocedure);
  if position($q$where x <> p_arg ->> 'drop');$q$ in d) = 0 then
    d := pg_temp.yh_sub(d, $q$hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where o <> (select min(o2) from jsonb_array_elements_text(hand) with ordinality z2(x2, o2) where x2 = p_arg ->> 'drop'));$q$,
      $q$hand := (select coalesce(jsonb_agg(x order by o), '[]'::jsonb) from jsonb_array_elements_text(hand) with ordinality z(x, o) where x <> p_arg ->> 'drop');$q$, 2);
  end if;
  d := pg_temp.yh_sub(d, $q$select min(o2) from jsonb_array_elements_text($q$, $q$select max(o2) from jsonb_array_elements_text($q$, 3);
  execute d;

  d := pg_get_functiondef('public.world_well_hook(uuid, uuid, text, jsonb)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$gwn text;$q$, $q$gwn text; aix int;$q$, 1);
  d := pg_temp.yh_sub(d, $q$'adds', (select jsonb_agg(jsonb_build_object('name', x ->> 'name', 'h', greatest(0, (x ->> 'h')::int), 'hp', (x ->> 'hp')::int)) from jsonb_array_elements(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) x),$q$,
    $q$'adds', (select jsonb_agg(jsonb_build_object('id', coalesce((x ->> 'id')::int, o::int), 'name', x ->> 'name', 'h', greatest(0, (x ->> 'h')::int), 'hp', (x ->> 'hp')::int,
          'aim', coalesce(coalesce((x ->> 'id')::int, o::int) = (mw ->> 'aim')::int, false), 'kind', x ->> 'kind') order by o) from jsonb_array_elements(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) with ordinality z(x, o)),
        'adds_kind', w -> 'adds' ->> 'kind',
        'adds_left', case when w ? 'adds' and w -> 'adds' ->> 'kind' <> 'lure' then greatest(0, (ru -> 'adds' ->> 'limit')::int - coalesce((w -> 'adds' ->> 'age')::int, 0)) end,$q$, 1);
  d := pg_temp.yh_sub(d, $q$jsonb_agg(jsonb_build_object('name', ru -> 'adds' ->> 'boss_name',$q$, $q$jsonb_agg(jsonb_build_object('id', g, 'name', ru -> 'adds' ->> 'boss_name',$q$, 1);
  d := pg_temp.yh_sub(d, $q$f.max_hp * (ru -> 'adds' ->> 'hp_pct')$q$, $q$f.base_hp * (ru -> 'adds' ->> 'hp_pct')$q$, 2);
  d := pg_temp.yh_sub(d, $q$'n_extra')::int)));$q$, $q$'n_extra')::int) g));
        update public.world_bijang_members set well = well - 'aim' where run_id = rid;$q$, 1);
  d := pg_temp.yh_sub(d, $q$    if greatest(dm, coalesce((rr ->> 'damage')::int, 0)) > 0 and a in ('attack', 'skill') and jsonb_array_length(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) > 0 then
      ad := w -> 'adds'; gmv := ad -> 'list' -> 0; mh := mb;$q$,
    $q$    aix := null;
    if greatest(dm, coalesce((rr ->> 'damage')::int, 0)) > 0 and a in ('attack', 'skill') and jsonb_array_length(coalesce(w -> 'adds' -> 'list', '[]'::jsonb)) > 0 then
      select z.o::int - 1 into aix from jsonb_array_elements(w -> 'adds' -> 'list') with ordinality z(x, o), public.world_bijang_members bm
        where bm.run_id = rid and bm.owner_id = p_uid and coalesce((z.x ->> 'id')::int, z.o::int) = (bm.well ->> 'aim')::int limit 1;
      if aix is null and w -> 'adds' ->> 'kind' = 'lure' then aix := 0; end if;
    end if;
    if aix is not null then
      ad := w -> 'adds'; gmv := ad -> 'list' -> aix; mh := mb;$q$, 1);
  d := pg_temp.yh_sub(d, $q$ad := jsonb_set(ad, '{list}', (ad -> 'list') - 0);$q$, $q$ad := jsonb_set(ad, '{list}', (ad -> 'list') - aix);$q$, 1);
  d := pg_temp.yh_sub(d, $q$ad := jsonb_set(ad, '{list,0}', gmv);$q$, $q$ad := jsonb_set(ad, array['list', aix::text], gmv);$q$, 1);
  d := pg_temp.yh_sub(d, $q$replace(ru -> 'adds' ->> 'block', '{name}', gmv ->> 'name')$q$,
    $q$replace(replace(ru -> 'adds' ->> case when w -> 'adds' ->> 'kind' = 'lure' then 'block' else 'aim_hit' end, '{name}', gmv ->> 'name'), '{h}', (gmv ->> 'h'))$q$, 1);
  execute d;

  d := pg_get_functiondef('public.world_well_floor(uuid, text, jsonb)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$jsonb_agg(jsonb_build_object('name', q.monster_name,$q$, $q$jsonb_agg(jsonb_build_object('id', q.rn, 'kind', q.kind, 'name', q.monster_name,$q$, 1);
  d := pg_temp.yh_sub(d, $q$(select x.monster_name from public.world_region_monsters x where abs$q$, $q$(select x.monster_name, x.kind, row_number() over () rn from public.world_region_monsters x where abs$q$, 1);
  execute d;

  d := pg_get_functiondef('public.world_well_act(text, jsonb)'::regprocedure);
  d := pg_temp.yh_sub(d, $q$  select x.fight_id into fid from public.world_bijang_runs x where x.run_id = rid and x.kind = 'well';$q$,
    $q$  if p_act = 'aim' then
    update public.world_bijang_members set well = case when nullif(p_arg ->> 'id', '') is null then well - 'aim' else well || jsonb_build_object('aim', (p_arg ->> 'id')::int) end
     where run_id = rid and owner_id = uid and entered and well ->> 'out' is null;
    if not found then raise exception '이 우물 길에 함께하지 않았습니다.'; end if;
    return jsonb_build_object('ok', true);
  end if;
  select x.fight_id into fid from public.world_bijang_runs x where x.run_id = rid and x.kind = 'well';$q$, 1);
  execute d;

  d := pg_get_functiondef('public.world_well_rules()'::regprocedure);
  d := pg_temp.yh_sub(d, $q$"hp_pct": 0$q$, $q$"hp_pct": 15, "aim_hit": "{name}을(를) 쳤다(남은 체력 {h})."$q$, 1);
  execute d;
end $m$;

update public.world_app_meta set value = '20261219140000' where key = 'db_version';
