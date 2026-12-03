create or replace function public.world_static_titles() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
begin
  return jsonb_build_object('titles', coalesce((select jsonb_agg(jsonb_build_object('key', tc.title_key, 'hidden', false, 'category', coalesce(tc.category, '기타'), 'icon', tc.icon, 'grade', tc.grade,
      'name', tc.title_name, 'description', tc.description, 'condition', tc.condition_text, 'bonus', tc.bonus, 'o', tc.sort) order by tc.sort, tc.title_key)
    from public.world_title_catalog tc
   where tc.active and not tc.hidden and coalesce(tc.category, '') not in ('운영', '레거시') and not tc.retired), '[]'::jsonb));
end $f$;
revoke all on function public.world_static_titles() from public, anon, authenticated;

create or replace function public.world_title_me() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := public.fn_owner_auth_uid(); out jsonb; disp text; prog jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select profile ->> 'title' into disp from public.world_characters where owner_id = uid;
  prog := public.world_title_progress_all(uid);
  select jsonb_build_object(
    'earned_count', count(*) filter (where ct.owner_id is not null),
    'equipped_count', count(*) filter (where ct.owner_id is not null and ct.is_equipped),
    'max_equipped', 3, 'display', disp, 'preset_slots', public.world_title_preset_slots(uid),
    'preset_unlocks', (select jsonb_agg(jsonb_build_object('name', tc.title_name, 'condition', tc.condition_text, 'earned', exists (select 1 from public.world_character_titles x where x.owner_id = uid and x.title_key = tc.title_key)) order by tc.sort) from public.world_title_catalog tc where tc.title_key in ('commission_50', 'gather_500', 'craft_200')),
    'presets', (select coalesce(jsonb_agg(jsonb_build_object('slot', p.slot, 'name', p.name, 'titles', p.titles, 'display', p.display) order by p.slot), '[]'::jsonb) from public.world_title_presets p where p.owner_id = uid),
    'total', count(*), 'visible_total', count(*) filter (where not tc.hidden), 'hidden_total', count(*) filter (where tc.hidden),
    'hidden_earned', count(*) filter (where tc.hidden and ct.owner_id is not null),
    'mine', coalesce(jsonb_object_agg(tc.title_key, jsonb_build_object('new', ct.seen_at is null, 'earned_at', ct.earned_at, 'equipped', coalesce(ct.is_equipped, false))) filter (where ct.owner_id is not null and s.st), '{}'::jsonb),
    'prog', coalesce(jsonb_object_agg(tc.title_key, prog -> tc.title_key) filter (where ct.owner_id is null and s.st and prog ? tc.title_key), '{}'::jsonb),
    'hph', jsonb_build_object('hidden', true, 'name', '숨겨진 칭호', 'description', '어떤 조건으로 얻는지 알려지지 않았습니다.', 'condition', '???', 'bonus', null, 'progress', null, 'earned', false, 'new', false, 'earned_at', null, 'equipped', false),
    'hid', coalesce(jsonb_agg(jsonb_build_object('key', tc.title_key, 'category', coalesce(tc.category, '기타'), 'icon', tc.icon, 'grade', tc.grade, 'o', tc.sort) order by tc.sort, tc.title_key) filter (where not s.st and tc.hidden and ct.owner_id is null), '[]'::jsonb),
    'extra', coalesce(jsonb_agg(jsonb_build_object(
      'key', tc.title_key, 'hidden', tc.hidden, 'category', coalesce(tc.category, '기타'), 'icon', tc.icon, 'grade', tc.grade,
      'name', tc.title_name, 'description', tc.description, 'condition', tc.condition_text, 'bonus', tc.bonus,
      'progress', case when ct.owner_id is null and not tc.hidden then prog -> tc.title_key end,
      'earned', ct.owner_id is not null, 'new', ct.owner_id is not null and ct.seen_at is null, 'earned_at', ct.earned_at,
      'equipped', coalesce(ct.is_equipped, false), 'o', tc.sort) order by tc.sort, tc.title_key) filter (where not s.st and not (tc.hidden and ct.owner_id is null)), '[]'::jsonb))
  into out
  from public.world_title_catalog tc left join public.world_character_titles ct on ct.title_key = tc.title_key and ct.owner_id = uid
  cross join lateral (select (not tc.hidden and coalesce(tc.category, '') not in ('운영', '레거시') and not tc.retired) st) s
  where tc.active and ((coalesce(tc.category, '') not in ('운영', '레거시') and not tc.retired) or ct.owner_id is not null);
  return out;
end $f$;
revoke all on function public.world_title_me() from public, anon;
grant execute on function public.world_title_me() to authenticated, service_role;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203240000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
