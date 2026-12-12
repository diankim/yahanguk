create or replace function pg_temp.yh_ms_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_ms_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, case when (select l.lanname from pg_proc f join pg_language l on l.oid = f.prolang where f.oid = p_fn) = 'plpgsql'
    then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;
select pg_temp.yh_fix('world_pet_skin_prog(uuid,jsonb,jsonb)', array[
  $a$  elsif by_ = 'catch' then$a$,
  $a$  elsif by_ = 'masil' then
    select coalesce(jsonb_array_length(b.homes), 0) into v from public.world_pet_visit_book b where b.owner_id = p_uid;
  elsif by_ = 'catch' then$a$]);
select pg_temp.yh_ms_setjson('public.world_pet_skin_rules()'::regprocedure, jsonb_set(public.world_pet_skin_rules(), '{skins}', (public.world_pet_skin_rules() -> 'skins') || '{
  "masil_white_eye": {"pet": "snow_tit", "name": "동박새", "how": "earn", "by": "masil", "n": 5, "src": "동무가 마실로 처음 다녀온 별채 5곳"},
  "masil_anteater": {"pet": "baby_tapir", "name": "아기 개미핥기", "how": "earn", "by": "masil", "n": 15, "src": "동무가 마실로 처음 다녀온 별채 15곳"},
  "masil_arctic_fox": {"pet": "pink_pomeranian", "name": "아기 북극여우", "how": "earn", "by": "masil", "n": 30, "src": "동무가 마실로 처음 다녀온 별채 30곳"}
}'::jsonb));
