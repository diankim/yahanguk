CREATE OR REPLACE FUNCTION public.world_realm_bond_dot_one(p_uid uuid, p_realm text)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare b public.world_realm_bonds%rowtype; nx int; x jsonb;
begin
  select * into b from public.world_realm_bonds where owner_id = p_uid and realm = p_realm;
  if not found then return null; end if;
  nx := case when b.stage < 5 then b.stage + 1 end;
  if nx is not null and b.story < nx and b.pts >= public.world_realm_bond_need(nx)
     and not exists (select 1 from public.world_quest_progress p where p.owner_id = p_uid and p.quest_id = 'rb_' || b.realm || '_' || nx)
     and public.world_realm_bond_story_why(p_uid, 'rb_' || b.realm || '_' || nx) is null then return 'story'; end if;
  if public.world_realm_bond_room(p_uid, b.realm) <= 0 then return null; end if;
  for x in select y from jsonb_array_elements(public.world_realm_bond_board_of(p_uid, b.realm)) y loop
    if (x ->> 'ready')::boolean and not (x ->> 'claimed')::boolean then return 'req'; end if;
  end loop;
  return null;
end $function$;

CREATE OR REPLACE FUNCTION public.world_realm_bond_dot(p_uid uuid)
 RETURNS integer
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  return (select count(*) from public.world_realm_bonds b where b.owner_id = p_uid and public.world_realm_bond_dot_one(p_uid, b.realm) is not null)::int;
end $function$;

CREATE OR REPLACE FUNCTION public.world_realm_bond_list()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare uid uuid := public.fn_owner_auth_uid(); r jsonb := public.world_realm_bond_rules(); k text; out jsonb[] := '{}';
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  for k in select jsonb_array_elements_text(r -> 'order') loop
    out := out || (public.world_realm_bond_card(uid, k) || jsonb_build_object('dot', public.world_realm_bond_dot_one(uid, k)));
  end loop;
  return jsonb_build_object('realms', to_jsonb(out), 'here', public.world_realm_bond_here(uid));
end $function$;

alter function public.world_realm_bond_dot_one(uuid, text) owner to fn_owner_field;
set role fn_owner_field;
revoke all on function public.world_realm_bond_dot_one(uuid, text) from public, anon, authenticated;
reset role;
