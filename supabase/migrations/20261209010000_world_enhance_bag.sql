create or replace function public.world_enhance_list(p_uid uuid, p_inv jsonb)
 returns jsonb language plpgsql stable set search_path to 'pg_catalog', 'public'
as $$
declare eq text := (select e.item_id from public.world_character_equipment e where e.owner_id = p_uid and e.slot = 'weapon');
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', i.item_id, 'name', i.item_name, 'tier', i.tier,
      'level', public.world_enhance_level(p_uid, i.item_id), 'eq', i.item_id = eq)
      order by (i.item_id = eq) desc, i.tier desc, public.world_enhance_level(p_uid, i.item_id) desc, i.item_name)
    from public.world_item_catalog i
    where i.category = 'weapon' and (i.item_id = eq or coalesce((p_inv ->> i.item_id)::int, 0) > 0)), '[]'::jsonb);
end $$;

create or replace function public.world_enhance_pick(p_uid uuid, p_inv jsonb, p_item text, p_soft boolean default false)
 returns text language plpgsql stable set search_path to 'pg_catalog', 'public'
as $$
declare eq text := (select e.item_id from public.world_character_equipment e where e.owner_id = p_uid and e.slot = 'weapon');
begin
  if p_item is not null and p_item <> '' then
    if exists (select 1 from public.world_item_catalog i where i.item_id = p_item and i.category = 'weapon')
       and (p_item = eq or coalesce((p_inv ->> p_item)::int, 0) > 0) then
      return p_item;
    end if;
    if not p_soft then raise exception '가방에 있거나 장착한 무기만 강화할 수 있습니다.'; end if;
  end if;
  if eq is not null then return eq; end if;
  if p_soft then return (public.world_enhance_list(p_uid, p_inv) -> 0 ->> 'id'); end if;
  raise exception '강화할 무기를 고르세요. 장착한 무기나 가방에 든 무기를 강화할 수 있습니다.';
end $$;

revoke all on function public.world_enhance_list(uuid, jsonb) from public, anon, authenticated;
revoke all on function public.world_enhance_pick(uuid, jsonb, text, boolean) from public, anon, authenticated;
grant execute on function public.world_enhance_list(uuid, jsonb) to fn_owner_field, postgres, service_role;
grant execute on function public.world_enhance_pick(uuid, jsonb, text, boolean) to fn_owner_field, postgres, service_role;

do $m$
declare d text; o text;
begin
  d := pg_get_functiondef('public.world_weapon_enhance()'::regprocedure);
  o := $a$  select item_id into w from public.world_character_equipment where owner_id = uid and slot = 'weapon';
  if w is null then raise exception '장착 중인 무기가 없습니다.'; end if;$a$;
  if position(o in d) = 0 then raise exception 'world_weapon_enhance shape changed'; end if;
  d := replace(d, o, $a$  w := public.world_enhance_pick(uid, c.inventory, p_item);$a$);
  d := replace(d, 'public.world_weapon_enhance()', 'public.world_weapon_enhance(p_item text default null)');
  execute 'drop function public.world_weapon_enhance()';
  execute d;

  d := pg_get_functiondef('public.world_enhance_quote()'::regprocedure);
  o := $a$  select item_id into w from public.world_character_equipment where owner_id = uid and slot = 'weapon';
  if w is null then return jsonb_build_object('weapon', null); end if;$a$;
  if position(o in d) = 0 then raise exception 'world_enhance_quote shape changed'; end if;
  d := replace(d, o, $a$  w := public.world_enhance_pick(uid, c.inventory, p_item, true);
  if w is null then return jsonb_build_object('weapon', null, 'list', public.world_enhance_list(uid, c.inventory)); end if;$a$);
  d := replace(d, $a$return jsonb_build_object('weapon', w, 'name', it.item_name, 'tier', it.tier, 'level', lv, 'max', 10, 'power'$a$,
                  $a$return jsonb_build_object('list', public.world_enhance_list(uid, c.inventory), 'weapon', w, 'name', it.item_name, 'tier', it.tier, 'level', lv, 'max', 10, 'power'$a$);
  d := replace(d, $a$  return jsonb_build_object('weapon', w, 'name', it.item_name, 'tier', it.tier, 'level', lv, 'max', 10, 'chance', chance,$a$,
                  $a$  return jsonb_build_object('list', public.world_enhance_list(uid, c.inventory), 'weapon', w, 'name', it.item_name, 'tier', it.tier, 'level', lv, 'max', 10, 'chance', chance,$a$);
  if (length(d) - length(replace(d, 'world_enhance_list(uid', ''))) / length('world_enhance_list(uid') <> 3 then raise exception 'world_enhance_quote list not placed'; end if;
  d := replace(d, 'public.world_enhance_quote()', 'public.world_enhance_quote(p_item text default null)');
  execute 'drop function public.world_enhance_quote()';
  execute d;
end $m$;

revoke all on function public.world_weapon_enhance(text) from public, anon;
revoke all on function public.world_enhance_quote(text) from public, anon;
grant execute on function public.world_weapon_enhance(text) to authenticated, service_role;
grant execute on function public.world_enhance_quote(text) to authenticated, service_role;
grant create on schema public to fn_owner_field;
alter function public.world_weapon_enhance(text) owner to fn_owner_field;
alter function public.world_enhance_quote(text) owner to fn_owner_field;
revoke create on schema public from fn_owner_field;

update public.world_patch_notes set body = body || $n$
## 12월 9일 업데이트
- [강화] 대장간 무기 강화에서 장착하지 않은 무기도 골라 강화할 수 있습니다(가방에 든 무기).
$n$ where note_id = '4.0.0' and position('[강화] 대장간 무기 강화에서 장착하지 않은' in body) = 0;
