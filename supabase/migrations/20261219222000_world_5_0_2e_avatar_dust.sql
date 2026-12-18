drop function if exists public.world_set_avatar_px(text);
create function public.world_set_avatar_px(p_image text, p_dust text default null)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid();
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_image is null or length(p_image) > 40000 or p_image !~ '^data:image/png;base64,[A-Za-z0-9+/]+={0,2}$' then raise exception '얼굴 그림 형식이 올바르지 않습니다.'; end if;
  if p_dust is not null and (length(p_dust) > 40000 or p_dust !~ '^data:image/png;base64,[A-Za-z0-9+/]+={0,2}$') then raise exception '얼굴 그림 형식이 올바르지 않습니다.'; end if;
  update public.world_characters set profile = (coalesce(profile, '{}'::jsonb) - 'avatar_dust') || jsonb_build_object('avatar', p_image, 'avatar_px', true)
      || case when p_dust is null then '{}'::jsonb else jsonb_build_object('avatar_dust', p_dust) end, updated_at = now() where owner_id = uid;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  return jsonb_build_object('ok', true, 'content', '내 모습을 얼굴로 씁니다.');
end $function$;
revoke all on function public.world_set_avatar_px(text, text) from public, anon, authenticated;
grant execute on function public.world_set_avatar_px(text, text) to authenticated, service_role;

do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_set_avatar(text)'::regprocedure);
  n := replace(replace(d, $a$- 'avatar' - 'avatar_px'$a$, $a$- 'avatar' - 'avatar_px' - 'avatar_dust'$a$), $a$- 'avatar_px') ||$a$, $a$- 'avatar_px' - 'avatar_dust') ||$a$);
  if n = d or length(n) - length(d) <> 2 * length($a$ - 'avatar_dust'$a$) then raise exception 'world_set_avatar patch failed'; end if;
  execute n;
  d := pg_get_functiondef('public.world_avatar_px_drop(bigint)'::regprocedure);
  n := replace(d, $a$c.profile - 'avatar' - 'avatar_px'$a$, $a$c.profile - 'avatar' - 'avatar_px' - 'avatar_dust'$a$);
  if n = d then raise exception 'world_avatar_px_drop patch failed'; end if;
  execute n;
  d := pg_get_functiondef('public.world_chat_faces(uuid[])'::regprocedure);
  n := replace(d, $a$'avatar', c.profile ->> 'avatar',$a$, $a$'avatar', c.profile ->> 'avatar', 'avatar_dust', c.profile ->> 'avatar_dust',$a$);
  if n = d then raise exception 'world_chat_faces patch failed'; end if;
  execute n;
end $$;

do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_pet_masil_brief(uuid)'::regprocedure);
  n := replace(d, 'where v.owner_id = p_uid and v.done_at is not null order by v.done_at desc limit', 'where v.owner_id = p_uid and v.done_at is not null and v.done_at > now() - interval ''1 day'' order by v.done_at desc limit');
  if n = d then raise exception 'world_pet_masil_brief patch failed'; end if;
  execute n;
  d := pg_get_functiondef('public.world_housekeeping()'::regprocedure);
  n := replace(d, '  insert into public.world_gil_daily(owner_id, day, gil, at)', '  update public.world_pet_visits set note = null, log = ''{}''::jsonb where done_at < now() - interval ''30 days'' and (note is not null or log <> ''{}''::jsonb);
  insert into public.world_gil_daily(owner_id, day, gil, at)');
  if n = d then raise exception 'world_housekeeping patch failed'; end if;
  execute n;
end $$;

do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_pet_masil(text, text, uuid)'::regprocedure);
  n := replace(d, $q$     where p.owner_id = uid and p.pet_id = p_pet
       and (exists (select 1 from public.world_housing_pets hp where hp.keeper_id = uid and hp.pet_id = p_pet) or exists (select 1 from public.world_pet_profile f where f.owner_id = uid and f.pet_id = p_pet));
    if pn is null then raise exception '별채에 둔 동무나 데리고 다니는 동무만 마실을 보낼 수 있습니다.' using hint = 'masil_pet'; end if;$q$, $q$     where p.owner_id = uid and p.pet_id = p_pet;
    if pn is null then raise exception '가진 동무만 마실을 보낼 수 있습니다.' using hint = 'masil_pet'; end if;$q$);
  if n = d then raise exception 'world_pet_masil patch failed'; end if;
  execute n;
end $$;

update public.world_app_meta set value = '20261219222000' where key = 'db_version';
