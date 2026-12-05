update public.world_crafting_recipes r set required_location = m.region_name
  from public.world_map_regions m where m.region_id = r.required_location;

update public.world_patch_notes set body = body || $pn$
- [제작] 권역 특선 음식과 명장 창 가구의 지정 장소가 지역 이름 대신 글자 코드로 보이고, 그 장소에서 만들어도 품질 덤이 붙지 않던 것을 고쳤습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
