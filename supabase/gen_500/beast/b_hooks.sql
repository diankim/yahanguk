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

select pg_temp.yh_fix('world_influence_tick', array[
  $a$  rel := public.world_care_rel_tick(t1);$a$,
  $a$  rel := public.world_care_rel_tick(t1);
  perform public.world_beast_move(t1);$a$]);

select pg_temp.yh_fix('world_raid_lock_effect', array[
  $a$  if not exists (select 1 from public.world_raid_locks where until > now()) then return 0; end if;$a$,
  $a$  if not exists (select 1 from public.world_raid_locks where until > now()) then return public.world_beast_fx(p_key); end if;$a$,
  $a$  if p_key in ('rare_loot_pct', 'healing_pct') then return v; end if;$a$,
  $a$  if p_key in ('rare_loot_pct', 'healing_pct') then return v + public.world_beast_fx(p_key); end if;$a$,
  $a$  end loop;
  return v;
end$a$,
  $a$  end loop;
  return v + public.world_beast_fx(p_key);
end$a$]);

select pg_temp.yh_fix('world_safe_regen', array[
  $a$  get diagnostics n = row_count;
  return n;$a$,
  $a$  get diagnostics n = row_count;
  n := n + public.world_beast_regen();
  return n;$a$]);

create or replace function public.world_beast_regen()
 returns integer language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare ru jsonb := public.world_beast_rules() -> 'regen'; rs jsonb := public.world_beast_rules() -> 'rest_seats'; n int;
begin
  with b as (select * from public.world_beast where id = 1),
  s as (select s.owner_id, s.seat, count(*) over (partition by s.seat) - 1 w from public.world_beast_seats s, b
         where s.round = b.round and rs ? s.seat and s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int))
  update public.world_characters c set
      health = least(100, c.health + (ru ->> 'hp')::int + (ru ->> 'per_hp')::int * least(s.w, (ru ->> 'with_max')::int)),
      mental = least(100, c.mental + (ru ->> 'mn')::int + (ru ->> 'per_mn')::int * least(s.w, (ru ->> 'with_max')::int)),
      spiritual_power = least(100, c.spiritual_power + (ru ->> 'sp')::int + (ru ->> 'per_sp')::int * least(s.w, (ru ->> 'with_max')::int))
    from s, b, public.world_map_regions r
   where c.owner_id = s.owner_id and r.region_id = b.region_id and c.location = r.region_name
     and (c.health < 100 or c.mental < 100 or c.spiritual_power < 100) and c.health > 0 and c.downed_at is null and not coalesce(c.is_dead, false)
     and (c.travel_arrives_at is null or c.travel_arrives_at <= now())
     and not exists (select 1 from public.world_expeditions e where e.owner_id = c.owner_id and e.status = 'active');
  get diagnostics n = row_count;
  with so as (select public.world_beast_rules() -> 'soak' r),
  q as (select c.owner_id from public.world_beast_seats s cross join so join public.world_beast b on b.id = 1 and b.round = s.round
          join public.world_characters c on c.owner_id = s.owner_id join public.world_map_regions r on r.region_id = b.region_id and c.location = r.region_name
         where s.inside and s.seat = so.r ->> 'seat' and s.seat_at <= now() - make_interval(mins => (so.r ->> 'min')::int) and s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int)
           and c.health > 0 and c.downed_at is null and not coalesce(c.is_dead, false) and (c.travel_arrives_at is null or c.travel_arrives_at <= now())),
  up as (update public.world_character_statuses t set expires_at = greatest(t.expires_at, now() + make_interval(mins => (so.r ->> 'buff_min')::int))
           from q, so where t.owner_id = q.owner_id and t.status_key = so.r ->> 'status' and t.expires_at > now() returning t.owner_id)
  insert into public.world_character_statuses(owner_id, status_key, potency, source_activity, expires_at)
  select q.owner_id, so.r ->> 'status', 1, 'beast_soak', now() + make_interval(mins => (so.r ->> 'buff_min')::int) from q, so
   where not exists (select 1 from public.world_character_statuses t where t.owner_id = q.owner_id and t.status_key = so.r ->> 'status' and t.expires_at > now())
     and public.world_status_room(q.owner_id, so.r ->> 'status');
  return n;
end $f$;
revoke all on function public.world_beast_regen() from public, anon, authenticated;

select pg_temp.yh_fix('world_rt_can', array[
  $a$  if k = 'gw' then$a$,
  $a$  if k = 'beast' then
    return v = (select b.round::text from public.world_beast b where b.id = 1) and public.world_beast_here(uid);
  end if;
  if k = 'gw' then$a$]);

select pg_temp.yh_fix('world_trade_offer_buy(uuid,integer)', array[
  $a$then 0.10 else 0.05 end)$a$,
  $a$then 0.10 when s.stall_until is not null then (public.world_beast_rules() -> 'stall' ->> case when coalesce(current_setting('yh.beast_stall', true), '') = '1' then 'here_tax' else 'tax' end)::numeric else 0.05 end)$a$,
  $a$insert into public.world_trade_offers(seller_id,item_id,quantity,unit_price,status,created_at,expires_at)
   values(s.seller_id,s.item_id,s.quantity-q,s.unit_price,'open',s.created_at,s.expires_at)$a$,
  $a$insert into public.world_trade_offers(seller_id,item_id,quantity,unit_price,status,created_at,expires_at,stall_until)
   values(s.seller_id,s.item_id,s.quantity-q,s.unit_price,'open',s.created_at,s.expires_at,s.stall_until)$a$]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$  delete from public.world_mount_last where owner_id = p_uid;$a$,
  $a$  delete from public.world_mount_last where owner_id = p_uid;
  delete from public.world_beast_seats where owner_id = p_uid;
  delete from public.world_beast_kinder where owner_id = p_uid;
  delete from public.world_beast_rides where owner_id = p_uid;$a$]);

create or replace function public.world_beast_brief(p_uid uuid)
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare b public.world_beast%rowtype;
begin
  select * into b from public.world_beast where id = 1;
  if b.id is null or not public.world_beast_here(p_uid) then return null; end if;
  return jsonb_build_object('round', b.round, 'leave_at', b.since + make_interval(hours => (public.world_beast_rules() ->> 'stay_h')::int),
    'n', (select count(*) from public.world_beast_seats s where s.round = b.round and s.at > now() - make_interval(mins => (public.world_beast_rules() ->> 'fresh_min')::int)));
end $f$;
revoke all on function public.world_beast_brief(uuid) from public, anon, authenticated;
grant execute on function public.world_beast_brief(uuid) to fn_owner_field;

select pg_temp.yh_fix('world_field_snapshot', array[
  $a$'regular', public.world_regular_brief(uid), $a$,
  $a$'regular', public.world_regular_brief(uid), 'beast', public.world_beast_brief(uid), $a$]);

select pg_temp.yh_fix('world_guard_action_context', array[
  $a$IF k = 'trade' AND (p ? 'unit_price' OR (p ? 'gil' AND NOT (p ? 'trade_id'))) AND (r.region_id IS NULL OR NOT r.is_safe_zone) THEN$a$,
  $a$IF k = 'trade' AND (p ? 'unit_price' OR (p ? 'gil' AND NOT (p ? 'trade_id'))) AND (r.region_id IS NULL OR NOT r.is_safe_zone) AND coalesce(current_setting('yh.beast_stall', true), '') <> '1' AND NOT public.world_beast_inside(new.actor_id) THEN$a$,
  $a$IF k = 'trade' AND p ? 'unit_price' AND public.world_weak_safe(r.region_id) AND NOT public.world_weak_lift(new.actor_id, r.region_id, 'market') THEN$a$,
  $a$IF k = 'trade' AND p ? 'unit_price' AND public.world_weak_safe(r.region_id) AND NOT public.world_weak_lift(new.actor_id, r.region_id, 'market') AND NOT public.world_beast_inside(new.actor_id) THEN$a$]);

select pg_temp.yh_fix('world_storage_check', array[
  $a$if not exists (select 1 from public.world_current_shop(p_uid)) then raise exception '창고는 안전지대에서만 열 수 있습니다.'; end if;
  if public.world_weak_here(p_uid, 'storage') then$a$,
  $a$if not exists (select 1 from public.world_current_shop(p_uid)) and not public.world_beast_inside(p_uid) then raise exception '창고는 안전지대나 큰 짐승 등 위 쉼터에서만 열 수 있습니다.'; end if;
  if public.world_weak_here(p_uid, 'storage') and not public.world_beast_inside(p_uid) then$a$]);

create or replace function public.world_beast_where()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select jsonb_build_object('region', b.region_id, 'mirror', public.world_beast_mirror(b.region_id), 'round', b.round, 'leave_at', b.since + make_interval(hours => (public.world_beast_rules() ->> 'stay_h')::int)) from public.world_beast b where b.id = 1);
end $f$;
revoke all on function public.world_beast_where() from public, anon, authenticated;
grant execute on function public.world_beast_where() to authenticated;

select pg_temp.yh_fix('world_map_me', array[
  $a$'care',care,$a$,
  $a$'care',care,'beast',public.world_beast_where(),$a$]);
select pg_temp.yh_fix('world_map_snapshot', array[
  $a$'current_region_id',current_region);$a$,
  $a$'current_region_id',current_region,'beast',public.world_beast_where());$a$]);


select pg_temp.yh_fix('world_hud_snapshot', array[
  $a$'job_cd', public.world_job_change_until(uid),$a$,
  $a$'job_cd', public.world_job_change_until(uid), 'beast_in', public.world_beast_in_round(),$a$]);
