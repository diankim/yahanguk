do $m$
declare d text := pg_get_functiondef('public.world_housing_room_rules()'::regprocedure);
begin
  if position('"store": {"base": 100, "per_size": 20, "per_room": 40}' in d) > 0 then return; end if;
  if position('"store": {"base": 50, "per_size": 10, "per_room": 20}' in d) = 0 then raise exception 'store rule not found'; end if;
  execute replace(d, '"store": {"base": 50, "per_size": 10, "per_room": 20}', '"store": {"base": 100, "per_size": 20, "per_room": 40}');
end $m$;

do $m$
declare d text := pg_get_functiondef('public.world_realm_bond_rules()'::regprocedure);
begin
  if position('한울땅 한식구' in d) > 0 then execute replace(d, '한울땅 한식구', '건넛누리 한식구'); end if;
end $m$;

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 10일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 10일' || E' 업데이트\n' else '' end
  || $n$- [별채] 곳간 칸을 두 배로 늘렸습니다(이미 넓힌 별채에도 바로 적용).
- [화면] 휴대폰에서 요괴를 만나 토벌 화면으로 바뀐 직후 화면이 아래로 밀려 요괴 이름이 가려지던 것을 고쳤습니다.
$n$ where note_id = '4.0.0' and position('[별채] 곳간 칸을 두 배로' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261210020000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
