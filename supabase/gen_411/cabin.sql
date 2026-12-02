create or replace function public.world_cabin_crew(p_owner uuid) returns uuid[]
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare sid uuid := (select s.ship_id from public.world_ships s where s.owner_id = p_owner);
begin
  if sid is null then return '{}'::uuid[]; end if;
  return array(select a.owner_id from public.world_trade_aboard a join public.world_trade_voyages v on v.voyage_id = a.voyage_id
                where v.status in ('board', 'sail', 'raid') and sid = any (v.ships) order by (a.owner_id = p_owner) desc, a.joined_at);
end $f$;

create or replace function public.world_cabin_folks(p_owner uuid) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
begin
  return (select coalesce(jsonb_agg(jsonb_build_object('id', c.owner_id, 'name', c.character_name, 'job', c.job_key, 'look', public.world_avatar_look_of(c.owner_id), 'room', 0) order by o), '[]'::jsonb)
            from unnest(public.world_cabin_crew(p_owner)) with ordinality u(id, o) join public.world_characters c on c.owner_id = u.id);
end $f$;

create or replace function public.world_cabin_card(p_owner uuid) returns boolean
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare uid uuid := public.fn_owner_auth_uid();
begin
  return uid is not null and uid <> p_owner and public.world_cabin_size(p_owner) > 0 and public.world_cabin_can_view(uid, p_owner);
end $f$;

select pg_temp.yh_fix('world_cabin_view(uuid)', array[
  $o$    'pets', '[]'::jsonb, 'avatars', '[]'::jsonb, 'kin', '[]'::jsonb);$o$,
  $n$    'pets', '[]'::jsonb, 'avatars', public.world_cabin_folks(own), 'kin', '[]'::jsonb,
    'avatar_designs', public.world_outfit_design_map(uid, (select coalesce(array_agg(x), '{}'::bigint[]) from jsonb_array_elements(public.world_cabin_folks(own)) r, unnest(public.world_avatar_design_ids(r -> 'look')) x)));$n$
]);

select pg_temp.yh_fix('world_character_card(uuid)', array[
  $o$'kin', public.world_kin_brief(c.owner_id, false),$o$,
  $n$'kin', public.world_kin_brief(c.owner_id, false), 'cabin', public.world_cabin_card(c.owner_id),$n$
]);

select pg_temp.yh_share('public.world_cabin_crew(uuid)');
select pg_temp.yh_share('public.world_cabin_folks(uuid)');
select pg_temp.yh_share('public.world_cabin_card(uuid)');
