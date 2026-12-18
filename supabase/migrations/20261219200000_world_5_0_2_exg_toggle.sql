create or replace function pg_temp.yh_sub(d text, o text, n text, c int) returns text language plpgsql as $$
begin
  if (length(d) - length(replace(d, o, ''))) / length(o) <> c then raise exception 'anchor % x% : %', c, (length(d) - length(replace(d, o, ''))) / length(o), left(o, 80); end if;
  return replace(d, o, n);
end $$;

create table if not exists public.world_exg_off (
  owner_id uuid primary key references auth.users(id) on delete cascade,
  kinds text[] not null default '{}'::text[],
  updated_at timestamptz not null default now()
);
alter table public.world_exg_off enable row level security;
revoke all on public.world_exg_off from anon, authenticated;
grant select, insert, update, delete on public.world_exg_off to fn_owner_field;

create or replace function public.world_exg_off_of(p_uid uuid)
 returns text[]
 language sql
 stable security definer
 set search_path to ''
as $function$
  select coalesce((select o.kinds from public.world_exg_off o where o.owner_id = p_uid), '{}'::text[])
$function$;
alter function public.world_exg_off_of(uuid) owner to fn_owner_field;
revoke all on function public.world_exg_off_of(uuid) from public, anon, authenticated;

create or replace function public.world_exg_prefs()
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid();
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  return jsonb_build_object('off', to_jsonb(public.world_exg_off_of(uid)));
end $function$;
alter function public.world_exg_prefs() owner to fn_owner_field;
revoke all on function public.world_exg_prefs() from public, anon;
grant execute on function public.world_exg_prefs() to authenticated;

create or replace function public.world_exg_set(p_kind text, p_on boolean)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid(); k text[];
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if not (public.world_exg_rules() -> 'exg') ? coalesce(p_kind, '') then raise exception '알 수 없는 원정 장신구입니다.'; end if;
  insert into public.world_exg_off(owner_id, kinds) values (uid, '{}'::text[]) on conflict (owner_id) do nothing;
  update public.world_exg_off
     set kinds = case when coalesce(p_on, true) then array_remove(kinds, p_kind)
                      else array_append(array_remove(kinds, p_kind), p_kind) end,
         updated_at = now()
   where owner_id = uid returning kinds into k;
  if cardinality(k) = 0 then delete from public.world_exg_off where owner_id = uid; end if;
  return jsonb_build_object('ok', true, 'kind', p_kind, 'on', coalesce(p_on, true), 'off', to_jsonb(k));
end $function$;
alter function public.world_exg_set(text, boolean) owner to fn_owner_field;
revoke all on function public.world_exg_set(text, boolean) from public, anon;
grant execute on function public.world_exg_set(text, boolean) to authenticated;

do $m$
declare d text; o text;
begin
  d := pg_get_functiondef('public.world_expedition_complete(boolean)'::regprocedure);
  if position('public.world_exg_off_of(' in d) = 0 then
    d := pg_temp.yh_sub(d, $q$        continue when nxt is null;$q$, $q$        continue when nxt is null or exk = any(public.world_exg_off_of(uid));$q$, 1);
    execute d;
  end if;
  select pg_get_userbyid(proowner) into o from pg_proc where oid = 'public.world_expedition_complete(boolean)'::regprocedure;
  execute format('grant execute on function public.world_exg_off_of(uuid) to %I', o);

  d := pg_get_functiondef('public.world_character_purge(uuid)'::regprocedure);
  if position('public.world_exg_off ' in d) = 0 then
    d := pg_temp.yh_sub(d, $q$  delete from public.world_mount_last where owner_id = p_uid;$q$, $q$  delete from public.world_mount_last where owner_id = p_uid;
  delete from public.world_exg_off where owner_id = p_uid;$q$, 1);
    execute d;
  end if;
  select pg_get_userbyid(proowner) into o from pg_proc where oid = 'public.world_character_purge(uuid)'::regprocedure;
  execute format('grant select, delete on public.world_exg_off to %I', o);
end $m$;
