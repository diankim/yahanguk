create or replace function public.world_item_sources_plain(p_item text)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare s jsonb; uid uuid := public.fn_owner_auth_uid(); shut text[]; k text; cut int;
begin
  perform set_config('yh.src_nodist', '1', true);
  s := public.world_item_sources_all(p_item);
  perform set_config('yh.src_nodist', '', true);
  s := s - 'near';
  select coalesce(array_agg(r.region_name), '{}') into shut from public.world_map_regions r
   where r.region_name in (select jsonb_array_elements_text(coalesce(s -> x, '[]')) from unnest(array['gather','meisho','sites','monsters','fish']) x
                           union select g ->> 'r' from jsonb_array_elements(coalesce(s -> 'spots', '[]')) g)
     and not public.world_region_open(uid, r.region_id);
  if cardinality(shut) > 0 then
    foreach k in array array['gather','meisho','sites','monsters','fish'] loop
      s := jsonb_set(s, array[k], coalesce((select jsonb_agg(v) from jsonb_array_elements_text(s -> k) v where v <> all (shut)), '[]'));
      s := jsonb_set(s, array[k || '_n'], to_jsonb(jsonb_array_length(s -> k)));
    end loop;
    select coalesce(sum((g ->> 'k')::int), 0) into cut from jsonb_array_elements(s -> 'spots') g where g ->> 'r' = any (shut);
    s := jsonb_set(s, '{spots}', coalesce((select jsonb_agg(g) from jsonb_array_elements(s -> 'spots') g where g ->> 'r' <> all (shut)), '[]'));
    s := jsonb_set(s, '{spots_n}', to_jsonb(greatest(0, (s ->> 'spots_n')::int - cut)));
  end if;
  return s || jsonb_build_object('shut_n', cardinality(shut));
end $function$;

update public.world_patch_notes set body = body || $n$- [얻는 곳] 아직 열리지 않은 지역은 「얻는 곳」에 이름이 나오지 않고 「아직 열리지 않은 곳 n곳」으로만 보입니다.
$n$ where note_id = '4.0.0' and position('[얻는 곳] 아직 열리지 않은' in body) = 0;
