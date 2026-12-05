update public.world_crafting_recipes r set required_location = m.region_name
  from public.world_map_regions m where m.region_id = r.required_location;

update public.world_patch_notes set body = body || $pn$
- [제작] 권역 특선 음식과 명장 창 가구의 지정 장소가 지역 이름 대신 글자 코드로 보이고, 그 장소에서 만들어도 품질 덤이 붙지 않던 것을 고쳤습니다.
$pn$ where note_id = '4.0.0';

create or replace function public.world_portrait_cap(p_uid uuid) returns integer
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare hm uuid := public.world_housing_home(p_uid);
begin
  return coalesce((select (1 + (select count(*) from jsonb_object_keys(coalesce(h.rooms, '{}'::jsonb))))::int from public.world_housing h where h.owner_id = hm), 1)
    * public.world_housing_kind_mul(hm);
end $f$;
grant create on schema public to fn_owner_field;
alter function public.world_portrait_cap(uuid) owner to fn_owner_field;
revoke create on schema public from fn_owner_field;
revoke all on function public.world_portrait_cap(uuid) from public, anon, authenticated;

do $$
declare
  p oid := 'public.world_portrait_take(text)'::regprocedure;
  def text := pg_get_functiondef(p);
  o1 text := 'declare uid uuid := public.fn_owner_auth_uid(); r jsonb; it text; nm text;';
  n1 text := 'declare uid uuid := public.fn_owner_auth_uid(); r jsonb; it text; nm text; n int; cap int;';
  o2 text := $o$  if public.world_portrait_have(uid, it) > 0 then
    raise exception '%', public.world_josa(nm, '은', '는') || ' 이미 가방·창고·별채 어딘가에 있습니다.' using hint = 'have';
  end if;
  perform public.world_housing_grant(uid, it, 1, '초상 화첩', true);
  return jsonb_build_object('item', it, 'name', nm);$o$;
  n2 text := $o$  n := public.world_portrait_have(uid, it); cap := public.world_portrait_cap(uid);
  if n >= cap then
    raise exception '%', public.world_josa(nm, '은', '는') || ' 열린 방마다 하나씩, ' || cap || '개까지 꺼낼 수 있습니다. 이미 가방·창고·별채에 ' || n || '개 있습니다.' using hint = 'have';
  end if;
  perform public.world_housing_grant(uid, it, 1, '초상 화첩', true);
  return jsonb_build_object('item', it, 'name', nm, 'n', n + 1, 'cap', cap);$o$;
begin
  if position(o1 in def) = 0 or position(o2 in def) = 0 then raise exception 'portrait_take shape changed'; end if;
  execute replace(replace(def, o1, n1), o2, n2);
end $$;

do $$
declare
  p oid := 'public.world_portrait_book()'::regprocedure;
  def text := pg_get_functiondef(p);
  o0 text := $o$pre text := public.world_portrait_rules() ->> 'item';$o$;
  n0 text := $o$pre text := public.world_portrait_rules() ->> 'item'; cp int := public.world_portrait_cap(public.fn_owner_auth_uid());$o$;
  o1 text := $o$    'house', exists (select 1 from public.world_housing h where h.owner_id = public.world_housing_home(uid)),$o$;
  n1 text := $o$    'house', exists (select 1 from public.world_housing h where h.owner_id = public.world_housing_home(uid)),
    'cap', cp,$o$;
  o2 text := $o$        'have', (c.value ->> 'q') = any(done) and public.world_portrait_have(uid, pre || (c.value ->> 'k')) > 0) order by c.ord)$o$;
  n2 text := $o$        'n', case when (c.value ->> 'q') = any(done) then public.world_portrait_have(uid, pre || (c.value ->> 'k')) else 0 end,
        'have', (c.value ->> 'q') = any(done) and public.world_portrait_have(uid, pre || (c.value ->> 'k')) >= cp) order by c.ord)$o$;
begin
  if position(o0 in def) = 0 or position(o1 in def) = 0 or position(o2 in def) = 0 then raise exception 'portrait_book shape changed'; end if;
  execute replace(replace(replace(def, o0, n0), o1, n1), o2, n2);
end $$;

update public.world_patch_notes set body = body || $pn$
- [별채] 초상 액자를 열린 방마다 하나씩(안채·옆방·2층, 한 지붕이면 두 배) 꺼낼 수 있습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205100000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
