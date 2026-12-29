create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

create or replace function public.world_rt_party(p_uid uuid, p_k text) returns void
language plpgsql security definer set search_path to 'pg_catalog', 'public' as $$
declare pid uuid;
begin
  select m.party_id into pid from public.world_party_members m where m.owner_id = p_uid;
  if pid is not null then
    perform realtime.send(jsonb_build_object('who', p_uid, 'k', p_k, 'at', now()), 'move', 'party:' || pid::text, true);
  end if;
end $$;
select pg_temp.yh_share('public.world_rt_party(uuid, text)');

create or replace function public.world_travel_eta(p_uid uuid) returns timestamptz
language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $$
begin
  return (select c.travel_arrives_at from public.world_characters c where c.owner_id = p_uid);
end $$;
select pg_temp.yh_share('public.world_travel_eta(uuid)');

create or replace function public.world_rt_travel() returns trigger
language plpgsql security definer set search_path to 'pg_catalog', 'public' as $$
begin
  if tg_op = 'INSERT' then perform public.world_rt_party(new.owner_id, 'go');
  elsif new.cancelled_at is not null and old.cancelled_at is null then perform public.world_rt_party(new.owner_id, 'cancel');
  elsif new.completed_at is not null and old.completed_at is null then perform public.world_rt_party(new.owner_id, 'arrive');
  end if;
  return null;
end $$;
revoke all on function public.world_rt_travel() from public, anon, authenticated;
drop trigger if exists trg_world_rt_travel on public.world_travel_history;
create trigger trg_world_rt_travel after insert or update of completed_at, cancelled_at on public.world_travel_history
  for each row execute function public.world_rt_travel();

create or replace function public.world_rt_offer() returns trigger
language plpgsql security definer set search_path to 'pg_catalog', 'public' as $$
declare r int;
begin
  if old.status = 'open' and new.status = 'completed' then
    perform realtime.send(jsonb_build_object('k', 'sold', 'offer', new.offer_id, 'item', new.item_id, 'qty', new.quantity, 'stall', new.stall_until is not null,
      'gil', (select c.gil from public.world_characters c where c.owner_id = new.seller_id), 'at', now()), 'sold', 'note:' || new.seller_id::text, true);
  end if;
  if new.stall_until is not null then
    select b.round into r from public.world_beast b where b.id = 1;
    if r is not null then perform realtime.send(jsonb_build_object('k', 'stall', 'who', new.seller_id), 'act', 'beast:' || r, true); end if;
  end if;
  return null;
end $$;
revoke all on function public.world_rt_offer() from public, anon, authenticated;
drop trigger if exists trg_world_rt_offer on public.world_trade_offers;
create trigger trg_world_rt_offer after update of status, stall_until on public.world_trade_offers
  for each row when (old.status is distinct from new.status or old.stall_until is distinct from new.stall_until)
  execute function public.world_rt_offer();

select pg_temp.yh_fix('world_notify_downed', array[
  $x$  insert into public.world_events(actor_id,actor_name,event_type,content,payload) values(new.owner_id,new.character_name,'downed'$x$,
  $x$  perform public.world_rt_party(new.owner_id, 'down');
  insert into public.world_events(actor_id,actor_name,event_type,content,payload) values(new.owner_id,new.character_name,'downed'$x$,
  $x$ elsif old.downed_at is not null and new.downed_at is null and new.health > 0 and not coalesce(new.is_dead, false) then$x$,
  $x$ elsif old.downed_at is not null and new.downed_at is null and new.health > 0 and not coalesce(new.is_dead, false) then
  perform public.world_rt_party(new.owner_id, 'up');$x$]);

select pg_temp.yh_fix('world_party_overview', array[
  $x$'traveling', c.travel_destination,$x$,
  $x$'traveling', case when public.world_travel_eta(c.owner_id) <= now() then null else c.travel_destination end,
        'arrived', case when public.world_travel_eta(c.owner_id) <= now() then c.travel_destination end, 'arrives_at', public.world_travel_eta(c.owner_id),$x$]);

update public.world_app_meta set value = '20261230020000' where key = 'db_version';
