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

do $do$
declare r jsonb := public.world_project_rules(); sw jsonb := '{
  "c:gwiheo": {"1": {"ashwhisker_herbal_soup": "dish_crab_porridge", "ashwhisker_catfish": "yellowtail"}},
  "c:mukjeok": {"2": {"rainproof_oil": "mist_crucian_steam"},
                "3": {"register_eel_grill": "dish_mushroom_hotpot", "salmon_ink_grill": "dish_fern_bibim", "bamboo_eel": "river_rapidsfish", "meokbi_salmon": "marsh_reedcatfish"},
                "4": {"name_carving_soup": "dish_pheasant_soup", "doorplate_carp": "lake_humptrout"},
                "5": {"tuna_ink_feast": "dish_chicken_baeksuk", "inkscale_tuna": "sea_rockcod"}},
  "f:southern_remnant": {"2": {"dried_croaker": "dish_root_hotpot"},
                         "3": {"hairtail_braise": "dish_boar_suyuk", "croaker_soup": "dish_spice_skewer"},
                         "5": {"ember_gall_pill": "dish_crab_rice"}},
  "f:river_alliance": {"2": {"eel_tonic": "dish_boar_smoke"},
                       "3": {"catfish_braise": "dish_spice_skewer", "carp_broth": "dish_root_hotpot"},
                       "4": {"yellowtail_sashimi": "dish_spice_rice"},
                       "5": {"koi_broth": "dish_great_table", "bream_sashimi": "dish_white_rice_cake"}},
  "f:north_league": {"3": {"salmon_grill": "dish_boar_smoke", "cod_soup": "dish_boar_suyuk"},
                     "4": {"char_grill": "dish_spice_rice"}},
  "f:black_lotus": {"4": {"goby_soup": "dish_white_rice_cake"}}}'::jsonb;
  k text; n text; m jsonb; st jsonb; g text; i int; a jsonb; o text;
begin
  for k, n, m in select p.key, s.key, s.value from jsonb_each(sw) p, jsonb_each(p.value) s loop
    st := r -> 'projects' -> k -> 'stages' -> (n::int - 1);
    for o in select jsonb_object_keys(m) loop
      if not (st -> 'craft' ? o or st -> 'gather' ? o) then raise exception '사업 % %단계에 % 없음', k, n, o; end if;
    end loop;
    foreach g in array array['craft', 'gather'] loop
      a := '[]'::jsonb;
      for o in select jsonb_array_elements_text(st -> g) loop a := a || to_jsonb(coalesce(m ->> o, o)); end loop;
      st := jsonb_set(st, array[g], a);
    end loop;
    if (select count(distinct x) from (select jsonb_array_elements_text(st -> 'craft') x union all select jsonb_array_elements_text(st -> 'gather')) y) <> 8 then
      raise exception '사업 % %단계 품목이 겹칩니다', k, n; end if;
    r := jsonb_set(r, array['projects', k, 'stages', (n::int - 1)::text], st);
  end loop;
  if exists (select 1 from jsonb_each(public.world_project_rules() -> 'projects') p, jsonb_array_elements(p.value -> 'stages') x,
      lateral (select y from jsonb_array_elements_text(x -> 'craft') y union all select y from jsonb_array_elements_text(x -> 'gather') y) z(y)
      where z.y in (select jsonb_path_query(sw, '$.*.*.*') #>> '{}')) then raise exception '새 납품 품목이 이미 다른 사업에 있습니다'; end if;
  r := jsonb_set(r, '{v}', (r -> 'v') || '{"yellowtail": 90, "river_rapidsfish": 95, "marsh_reedcatfish": 95, "lake_humptrout": 95, "sea_rockcod": 95, "mist_crucian_steam": 69, "dish_crab_porridge": 73, "dish_mushroom_hotpot": 77, "dish_fern_bibim": 79, "dish_pheasant_soup": 94, "dish_chicken_baeksuk": 81, "dish_crab_rice": 80, "dish_boar_smoke": 42, "dish_root_hotpot": 75, "dish_spice_skewer": 44, "dish_boar_suyuk": 68, "dish_spice_rice": 48, "dish_white_rice_cake": 59, "dish_great_table": 165}'::jsonb);
  r := r || '{"prog_mul": {"faction": 9, "common": 4}}'::jsonb;
  r := jsonb_set(r, '{pay,faction,per_merit}', '900');
  r := jsonb_set(r, '{pay,common,gil_rate}', '0.075');
  r := jsonb_set(r, '{pay,help,gil_rate}', '0.033333');
  execute format($f$create or replace function public.world_project_rules() returns jsonb language plpgsql immutable set search_path to '' as $b$ begin return (%L)::jsonb; end $b$$f$, r::text);
end $do$;

select pg_temp.yh_fix('world_project_give', array[
  $q$rel numeric := 0;$q$, $q$rel numeric := 0; pm numeric;$q$,
  $q$fac := p ->> 'kind' = 'faction';$q$, $q$fac := p ->> 'kind' = 'faction'; pm := coalesce((r -> 'prog_mul' ->> (p ->> 'kind'))::numeric, 1);$q$,
  $q$    mul := least($q$, $q$    mul := pm * least($q$
]);

select pg_temp.yh_fix('world_project_view', array[
  $q$'v', (r -> 'v' ->> x.id)::int,$q$, $q$'v', floor((r -> 'v' ->> x.id)::numeric * coalesce((r -> 'prog_mul' ->> (p ->> 'kind'))::numeric, 1))::int,$q$
]);

update public.world_patch_notes set body = body || $pn$
- [사업] 납품 몫이 커졌습니다. 같은 물품이 공동 사업에는 4배, 세력 사업에는 9배 몫으로 쌓여 더 적은 수로 단계와 하루 상한을 채웁니다. 물품 한 개를 넘기고 받는 전·공훈은 그대로라, 하루 상한까지 넘겼을 때 받는 전·공훈은 줄어듭니다.
- [사업] 명어와 명어로 만든 물품을 납품 목록에서 빼고 다른 물고기와 요리로 바꿨습니다.
- [사업] 물고기 요리가 몰려 있던 세력 사업(수향·남명·북령·흑련)의 납품 품목 일부를 고기·채소 요리로 바꿨습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204050000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
