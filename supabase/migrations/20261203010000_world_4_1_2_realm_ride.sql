CREATE OR REPLACE FUNCTION public.world_travel_plan(p_uid uuid, p_dest text, p_lv integer)
 RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'pg_catalog', 'public' AS $f$
DECLARE c public.world_characters%rowtype; here public.world_map_regions%rowtype; dest public.world_map_regions%rowtype;
  ids text[]; xs float8[]; ys float8[]; el float8[]; tc float8[]; terr text[]; lv int[]; lk jsonb[]; d float8[]; prv int[]; done boolean[];
  nn int; i int; u int; v int; best float8; si int; ti int; w float8; speed float8 := 1; path int[] := '{}'; secs float8 := 0; hop float8;
  vis int; fare_per int; fare int := 0; need int := 0; walked boolean := false; names text[] := '{}'; nb text; sk text[]; n_free int := 0;
  oc text := current_setting('request.jwt.claims', true); os text := current_setting('request.jwt.claim.sub', true); swap boolean; pr jsonb; mr text; rl text[]; rides int := 0; ws float8 := 1; raw_s float8 := 0; fam int := 0; fr jsonb := public.world_travel_rules() -> 'fam';
  r0 text; r2 text; m2 text; speed2 float8 := 1; fare2 int := 0; rides2 int := 0; n_free2 int := 0; sp float8;
BEGIN
  SELECT * INTO c FROM public.world_characters WHERE owner_id = p_uid;
  IF NOT FOUND THEN RAISE EXCEPTION '캐릭터를 먼저 만드세요.'; END IF;
  here := public.world_field_region(c.location);
  SELECT * INTO dest FROM public.world_map_regions WHERE region_id = p_dest AND active;
  IF dest.region_id IS NULL THEN RAISE EXCEPTION '지도에 없는 지역입니다.'; END IF;
  IF here.region_id IS NULL THEN RAISE EXCEPTION '지금 있는 곳의 좌표를 알 수 없습니다.'; END IF;
  IF here.region_id = dest.region_id THEN RAISE EXCEPTION '이미 그 지역에 있습니다.'; END IF;
  SELECT array_agg(region_id ORDER BY region_id), array_agg(world_x::float8 ORDER BY region_id), array_agg(world_y::float8 ORDER BY region_id),
         array_agg(coalesce(elevation, 0)::float8 ORDER BY region_id), array_agg(coalesce(terrain_cost, 1)::float8 ORDER BY region_id),
         array_agg(territory_id ORDER BY region_id), array_agg(min_level ORDER BY region_id), array_agg(to_jsonb(coalesce(travel_from, '{}')) ORDER BY region_id)
    INTO ids, xs, ys, el, tc, terr, lv, lk FROM public.world_map_regions WHERE active;
  nn := cardinality(ids);
  si := array_position(ids, here.region_id); ti := array_position(ids, dest.region_id);
  d := array_fill(1e18::float8, ARRAY[nn]); prv := array_fill(0, ARRAY[nn]); done := array_fill(false, ARRAY[nn]);
  d[si] := 0;
  SELECT coalesce(m.speed_multiplier, 1) INTO speed FROM public.world_mount_catalog m WHERE m.mount_id = c.mount_id;
  speed := coalesce(speed, 1) * (1 + 0.04 * coalesce((SELECT o.training FROM public.world_owned_mounts o WHERE o.owner_id = p_uid AND o.mount_id = c.mount_id), 0)) * public.world_river_boat_speed(p_uid, c.mount_id);
  LOOP
    u := NULL; best := 1e18;
    FOR i IN 1..nn LOOP IF NOT done[i] AND d[i] < best THEN best := d[i]; u := i; END IF; END LOOP;
    EXIT WHEN u IS NULL OR u = ti;
    done[u] := true;
    FOR nb IN SELECT jsonb_array_elements_text(lk[u]) LOOP
      v := array_position(ids, nb);
      CONTINUE WHEN v IS NULL OR done[v] OR (lv[v] > p_lv);
      w := (public.world_hop_dist(xs[u], ys[u], xs[v], ys[v], terr[u], terr[v]) * 1.4 + abs(el[u] - el[v]) * 6 + 12) * greatest(tc[u], tc[v])
           * CASE WHEN terr[u] IS DISTINCT FROM terr[v] THEN 1.2 ELSE 1 END;
      IF d[u] + w < d[v] THEN d[v] := d[u] + w; prv[v] := u; END IF;
    END LOOP;
  END LOOP;
  IF d[ti] >= 1e17 THEN RAISE EXCEPTION '그곳으로 이어진 길이 없습니다. 레벨이 모자란 지역이 길을 막고 있습니다.'; END IF;
  v := ti;
  WHILE v <> si LOOP path := v || path; v := prv[v]; END LOOP;
  path := si || path;
  mr := public.world_mount_realm(c.mount_id);
  SELECT array_agg(public.world_terr_realm(t) ORDER BY o) INTO rl FROM unnest(terr) WITH ORDINALITY u(t, o);
  IF c.mount_id IS NOT NULL THEN
    FOR i IN 2..cardinality(path) LOOP IF rl[path[i - 1]] = mr AND rl[path[i]] = mr THEN rides := rides + 1; END IF; END LOOP;
  END IF;
  r0 := rl[si];
  SELECT rl[p] INTO r2 FROM unnest(path) WITH ORDINALITY q(p, o) WHERE rl[p] IS NOT NULL AND rl[p] IS DISTINCT FROM r0 ORDER BY o LIMIT 1;
  IF r2 IS NOT NULL AND (c.mount_id IS NULL OR mr IS DISTINCT FROM r2) THEN
    m2 := public.world_mount_last_pick(p_uid, r2);
  END IF;
  IF m2 IS NOT NULL THEN
    SELECT coalesce(m.speed_multiplier, 1) INTO speed2 FROM public.world_mount_catalog m WHERE m.mount_id = m2;
    speed2 := coalesce(speed2, 1) * (1 + 0.04 * coalesce((SELECT o.training FROM public.world_owned_mounts o WHERE o.owner_id = p_uid AND o.mount_id = m2), 0)) * public.world_river_boat_speed(p_uid, m2);
    FOR i IN 2..cardinality(path) LOOP IF rl[path[i - 1]] = r2 AND rl[path[i]] = r2 THEN rides2 := rides2 + 1; END IF; END LOOP;
    SELECT CASE WHEN coalesce(m.fare_free, false) OR public.world_river_boat_member(p_uid, m.mount_id) THEN 0 ELSE greatest(0, coalesce(m.fare_tokens, 1)) END INTO fare2 FROM public.world_mount_catalog m WHERE m.mount_id = m2;
    fare2 := coalesce(fare2, 0);
  END IF;
  SELECT CASE WHEN coalesce(m.fare_free, false) OR public.world_river_boat_member(p_uid, m.mount_id) THEN 0 ELSE greatest(0, coalesce(m.fare_tokens, 1)) END INTO fare_per FROM public.world_mount_catalog m WHERE m.mount_id = c.mount_id;
  sk := public.world_skill_procs(p_uid);
  IF 'tracking_c24b' = ANY (sk) AND coalesce(fare_per, 0) > 0 THEN SELECT count(*) INTO n_free FROM generate_series(1, rides) WHERE random() < 0.1; END IF;
  IF 'tracking_c24b' = ANY (sk) AND fare2 > 0 THEN SELECT count(*) INTO n_free2 FROM generate_series(1, rides2) WHERE random() < 0.1; END IF;
  fare := coalesce(fare_per, 0) * greatest(0, rides - n_free) + fare2 * greatest(0, rides2 - n_free2);
  n_free := n_free + n_free2;
  pr := public.world_project_route(p_uid, here.region_id, dest.region_id);
  IF coalesce((pr ->> 'free')::boolean, false) THEN fare := 0; n_free := 0; END IF;
  need := fare;
  IF fare > 0 AND c.mount_tokens < fare THEN speed := 1; speed2 := 1; walked := true; fare := 0; n_free := 0; END IF;
  IF (walked OR c.mount_id IS NULL) AND 'tracking_c43b' = ANY (sk) THEN speed := speed / 0.75; END IF;
  IF walked AND 'tracking_c43b' = ANY (sk) THEN speed2 := speed2 / 0.75; END IF;
  IF 'tracking_c43b' = ANY (sk) THEN ws := 1 / 0.75; END IF;
  FOR i IN 2..cardinality(path) LOOP
    sp := CASE WHEN rl[path[i - 1]] = mr AND rl[path[i]] = mr AND (c.mount_id IS NOT NULL OR m2 IS NULL OR mr IS DISTINCT FROM r2) THEN speed
               WHEN m2 IS NOT NULL AND rl[path[i - 1]] = r2 AND rl[path[i]] = r2 THEN speed2 ELSE ws END;
    hop := (public.world_hop_dist(xs[path[i - 1]], ys[path[i - 1]], xs[path[i]], ys[path[i]], terr[path[i - 1]], terr[path[i]]) * 1.4 + abs(el[path[i - 1]] - el[path[i]]) * 6 + 12)
           * greatest(tc[path[i - 1]], tc[path[i]]) * CASE WHEN terr[path[i - 1]] IS DISTINCT FROM terr[path[i]] THEN 1.2 ELSE 1 END / sp;
    SELECT coalesce(visits, 0) INTO vis FROM public.world_region_intel WHERE owner_id = p_uid AND region_id = ids[path[i]];
    raw_s := raw_s + greatest(12, hop);
    hop := hop * (1 - least((fr ->> 'cap')::float8 / 100, coalesce(vis, 0) * (fr ->> 'per')::float8 / 100));
    secs := secs + greatest(12, hop);
    names := names || (SELECT region_name FROM public.world_map_regions WHERE region_id = ids[path[i]]);
  END LOOP;
  fam := CASE WHEN raw_s > 0 THEN round((1 - secs / raw_s) * 100)::int ELSE 0 END;
  IF cardinality(path) > 2 THEN secs := secs * 0.9; END IF;
  swap := public.fn_owner_auth_uid() IS DISTINCT FROM p_uid;
  IF swap THEN
    PERFORM set_config('request.jwt.claim.sub', p_uid::text, true);
    PERFORM set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true);
  END IF;
  secs := secs * greatest(0.5, 1 + public.world_status_effect_total('travel_time_pct') / 100.0 + least(0, public.world_title_bonus('travel_time_pct')) / 100.0);
  IF swap THEN
    PERFORM set_config('request.jwt.claims', coalesce(oc, ''), true);
    PERFORM set_config('request.jwt.claim.sub', coalesce(os, ''), true);
  END IF;
  secs := secs * (1 - coalesce((pr ->> 'cut')::numeric, 0));
  secs := secs * (1 + public.world_realm_bond_route(p_uid, here.region_id, dest.region_id) / 100.0);
  secs := greatest(12, least(10800, secs));
  RETURN jsonb_build_object('hops', cardinality(path) - 1, 'secs', secs, 'names', to_jsonb(names), 'fare', fare, 'need', need, 'fare_per', coalesce(fare_per, 0),
    'n_free', n_free, 'walked', walked, 'project', pr ->> 'key', 'mount_id', c.mount_id, 'rides', rides, 'fam', fam,
    'mount2', m2, 'rides2', rides2, 'fare2', fare2);
END $f$;

update public.world_patch_notes set body = body || $pn$
- [이동] 본토와 건넛누리를 한 번에 건너가는 길은 이제 땅마다 그 땅의 탈것으로 걸리는 시간을 셉니다. 지금 탄 탈것은 지금 땅에서, 건너편 땅에서는 거기서 마지막으로 탔던 탈것(도착하면 다시 타는 것)으로 셉니다. 땅을 건너는 구간은 걸어서 갑니다. 운임도 탈것마다 탄 구간만큼 냅니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203010000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
