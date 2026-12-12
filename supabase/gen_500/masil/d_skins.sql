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
create index if not exists idx_world_pet_visits_home_all on public.world_pet_visits (home_id);
select pg_temp.yh_fix('world_pet_skin_prog(uuid,jsonb,jsonb)', array[
  $a$  elsif by_ = 'masil' then$a$,
  $a$  elsif by_ = 'masil_trips' then
    select count(*) into v from public.world_pet_visits x where x.owner_id = p_uid and x.done_at is not null;
  elsif by_ = 'masil_guests' then
    select count(*) into v from public.world_pet_visits x where x.home_id in (p_uid, public.world_housing_home(p_uid)) and x.owner_id <> p_uid;
  elsif by_ = 'masil' then$a$]);
select pg_temp.yh_fix('world_pet_masil_settle(uuid)', array[
  $a$  if grew then perform public.world_title_award_check(p_uid, 'home'); perform public.world_pet_skin_check(p_uid, 'masil'); end if;$a$,
  $a$  if grew then perform public.world_title_award_check(p_uid, 'home'); perform public.world_pet_skin_check(p_uid, 'masil'); end if;
  if n > 0 then perform public.world_pet_skin_check(p_uid, 'masil_trips'); end if;$a$]);
select pg_temp.yh_fix('world_pet_masil(text,text,uuid)', array[
  $a$    nm := (select character_name from public.world_characters where owner_id = tgt);$a$,
  $a$    perform public.world_pet_skin_check(u, 'masil_guests') from unnest(array[tgt, public.world_housing_mate(tgt)]) u where u is not null;
    nm := (select character_name from public.world_characters where owner_id = tgt);$a$]);
select pg_temp.yh_ms_setjson('public.world_pet_skin_rules()'::regprocedure, jsonb_set(public.world_pet_skin_rules(), '{skins}', (public.world_pet_skin_rules() -> 'skins') || '{
  "masil_leopard_cat": {"pet": "ink_cat", "name": "아기 삵", "how": "earn", "by": "masil_trips", "n": 10, "src": "동무가 마실을 10번 다녀옴"},
  "masil_jindo": {"pet": "neun_puppy", "name": "아기 진돗개", "how": "earn", "by": "masil_trips", "n": 25, "src": "동무가 마실을 25번 다녀옴"},
  "masil_owlet": {"pet": "little_hawk", "name": "아기 부엉이", "how": "earn", "by": "masil_trips", "n": 50, "src": "동무가 마실을 50번 다녀옴"},
  "masil_flying_squirrel": {"pet": "ug_whitenight_bat", "name": "아기 하늘다람쥐", "how": "earn", "by": "masil_trips", "n": 80, "src": "동무가 마실을 80번 다녀옴"},
  "masil_crayfish": {"pet": "baby_scorpion", "name": "아기 가재", "how": "earn", "by": "masil_trips", "n": 120, "src": "동무가 마실을 120번 다녀옴"},
  "masil_bumblebee": {"pet": "bee_trio", "name": "호박벌 삼형제", "how": "earn", "by": "masil_guests", "n": 5, "src": "내 별채에 마실 손님 동무가 5마리 놀러 옴"},
  "masil_alpaca": {"pet": "baby_girin", "name": "아기 알파카", "how": "earn", "by": "masil_guests", "n": 15, "src": "내 별채에 마실 손님 동무가 15마리 놀러 옴"},
  "masil_red_panda": {"pet": "ug_brush_panda", "name": "아기 레서판다", "how": "earn", "by": "masil_guests", "n": 30, "src": "내 별채에 마실 손님 동무가 30마리 놀러 옴"},
  "masil_snow_leopard": {"pet": "baby_jangsanbeom", "name": "아기 눈표범", "how": "earn", "by": "masil_guests", "n": 60, "src": "내 별채에 마실 손님 동무가 60마리 놀러 옴"},
  "masil_pangolin": {"pet": "ug_tally_hedgehog", "name": "아기 천산갑", "how": "earn", "by": "masil_guests", "n": 100, "src": "내 별채에 마실 손님 동무가 100마리 놀러 옴"}
}'::jsonb));
