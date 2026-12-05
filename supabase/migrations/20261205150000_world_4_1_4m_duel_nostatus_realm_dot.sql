do $$
declare
  p oid := 'public.world_status_effect_total(text)'::regprocedure;
  def text := pg_get_functiondef(p);
  o1 text := $o$and (not yh_nf or coalesce(cat.polarity, '') <> 'positive')$o$;
  n1 text := $o$and not yh_nf$o$;
begin
  if position(o1 in def) = 0 then raise exception 'status_effect_total shape changed'; end if;
  execute replace(def, o1, n1);
end $$;

do $$
declare
  p oid := 'public.world_status_self(uuid,text)'::regprocedure;
  def text := pg_get_functiondef(p);
  o1 text := $o$or coalesce(cat.polarity, '') <> 'positive')$o$;
  n1 text := $o$)$o$;
begin
  if position(o1 in def) = 0 then raise exception 'status_self shape changed'; end if;
  execute replace(def, o1, n1);
end $$;

create or replace function public.world_realm_bond_dot_of(p_uid uuid, p_realm text) returns text
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare b public.world_realm_bonds%rowtype; nx int; x jsonb;
begin
  select * into b from public.world_realm_bonds where owner_id = p_uid and realm = p_realm;
  if not found then return null; end if;
  nx := case when b.stage < 5 then b.stage + 1 end;
  if nx is not null and b.story < nx and b.pts >= public.world_realm_bond_need(nx)
     and not exists (select 1 from public.world_quest_progress q where q.owner_id = p_uid and q.quest_id = 'rb_' || b.realm || '_' || nx)
     and public.world_realm_bond_story_why(p_uid, 'rb_' || b.realm || '_' || nx) is null then return 'story'; end if;
  if public.world_realm_bond_room(p_uid, b.realm) <= 0 then return null; end if;
  for x in select y from jsonb_array_elements(public.world_realm_bond_board_of(p_uid, b.realm)) y loop
    if (x ->> 'ready')::boolean and not (x ->> 'claimed')::boolean then return 'req'; end if;
  end loop;
  return null;
end $f$;
revoke all on function public.world_realm_bond_dot_of(uuid, text) from public, anon, authenticated;

create or replace function public.world_realm_bond_dot(p_uid uuid) returns integer
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select count(*) from public.world_realm_bonds b where b.owner_id = p_uid and public.world_realm_bond_dot_of(p_uid, b.realm) is not null);
end $f$;

do $$
declare
  p oid := 'public.world_realm_bond_card(uuid,text)'::regprocedure;
  def text := pg_get_functiondef(p);
  o1 text := $o$'opened', true, 'opened_at', b.opened_at,$o$;
  n1 text := $o$'opened', true, 'opened_at', b.opened_at, 'dot', public.world_realm_bond_dot_of(p_uid, p_realm),$o$;
begin
  if position(o1 in def) = 0 then raise exception 'realm_bond_card shape changed'; end if;
  execute replace(def, o1, n1);
end $$;

do $$
declare r text; begin
  for r in select distinct pg_get_userbyid(proowner) from pg_proc where oid in ('public.world_realm_bond_card(uuid,text)'::regprocedure, 'public.world_realm_bond_dot(uuid)'::regprocedure) loop
    execute format('grant execute on function public.world_realm_bond_dot_of(uuid, text) to %I', r);
  end loop;
end $$;

update public.world_patch_notes set body = replace(body, '음식·비약·행사 등으로 얻은 이로운 상태는 비무에 들어가지 않습니다.', '음식·비약·행사 등으로 얻은 기운과 흉한 상태는 비무에 들어가지 않습니다.') || $pn$
- [권역 인연] 권역 칸에 빨간 점이 뜨면, 어느 권역에 받을 이야기나 보고할 의뢰가 있는지 그 권역 카드에 함께 표시합니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205150000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
