create table if not exists public.world_mount_looks (
  owner_id uuid not null,
  realm text not null,
  mount_id text not null,
  set_at timestamptz not null default now(),
  primary key (owner_id, realm)
);
alter table public.world_mount_looks enable row level security;
revoke all on table public.world_mount_looks from public, anon, authenticated;

create or replace function public.world_mount_looks()
 returns jsonb
 language plpgsql
 stable
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid();
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  return coalesce((select jsonb_object_agg(l.realm, l.mount_id) from public.world_mount_looks l
    where l.owner_id = uid and exists (select 1 from public.world_owned_mounts o where o.owner_id = uid and o.mount_id = l.mount_id)), '{}'::jsonb);
end $function$;

create or replace function public.world_mount_look_set(p_realm text, p_mount text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid();
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_realm is null or (p_realm is distinct from (public.world_mount_realm_rules() ->> 'default') and not exists (select 1 from jsonb_each_text(public.world_terr_realms()) t where t.value = p_realm)) then raise exception '알 수 없는 땅입니다.'; end if;
  if p_mount is null then
    delete from public.world_mount_looks where owner_id = uid and realm = p_realm;
    return jsonb_build_object('looks', public.world_mount_looks(), 'content', '탈것 외형을 지금 탄 탈것 그대로 보입니다.');
  end if;
  if not exists (select 1 from public.world_owned_mounts where owner_id = uid and mount_id = p_mount) then raise exception '가진 탈것만 외형으로 고를 수 있습니다.' using hint = 'mount_look_own'; end if;
  if public.world_mount_realm(p_mount) <> p_realm then raise exception '그 땅의 탈것만 외형으로 고를 수 있습니다.' using hint = 'mount_look_realm'; end if;
  insert into public.world_mount_looks(owner_id, realm, mount_id) values (uid, p_realm, p_mount)
    on conflict (owner_id, realm) do update set mount_id = excluded.mount_id, set_at = now();
  return jsonb_build_object('looks', public.world_mount_looks(), 'content', '탈것 외형을 바꿨습니다. 이동할 때 이 모습으로 보입니다.');
end $function$;

revoke all on function public.world_mount_looks() from public, anon, authenticated;
revoke all on function public.world_mount_look_set(text, text) from public, anon, authenticated;
grant execute on function public.world_mount_looks() to authenticated, service_role;
grant execute on function public.world_mount_look_set(text, text) to authenticated, service_role;

do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_character_purge(uuid)'::regprocedure);
  n := replace(d, '  delete from public.world_mount_favorites where owner_id = p_uid;', '  delete from public.world_mount_favorites where owner_id = p_uid;
  delete from public.world_mount_looks where owner_id = p_uid;');
  if n = d then raise exception 'world_character_purge patch failed'; end if;
  execute n;
end $$;

update public.world_app_meta set value = '20261219224000' where key = 'db_version';
