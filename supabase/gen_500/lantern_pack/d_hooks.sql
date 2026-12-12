select pg_temp.yh_fix('world_mentor_board()', array[
$q$    'owned', coalesce((select jsonb_agg(s ->> 'key')$q$,
$q$    'gift', public.world_mentor_gift_view(uid),
    'owned', coalesce((select jsonb_agg(s ->> 'key')$q$]);
select pg_temp.yh_fix('world_notify_group(text)', array[
$q$when p_kind in ('regular_stage', 'hfeast') then 'reward'$q$,
$q$when p_kind in ('regular_stage', 'hfeast', 'mentor_gift', 'mentor_gift_sent') then 'reward'$q$]);
select pg_temp.yh_fix('world_character_purge(uuid)', array[
$q$  delete from public.world_mentor_posts where owner_id = p_uid;$q$,
$q$  delete from public.world_mentor_posts where owner_id = p_uid;
  delete from public.world_mentor_gifts where buyer_id = p_uid or recv_id = p_uid;
  delete from public.world_mentor_gift_day where owner_id = p_uid;$q$]);
select pg_temp.yh_fix('world_housekeeping()', array[
$q$  delete from public.world_mentor_posts where until < now() - interval '2 days';$q$,
$q$  delete from public.world_mentor_posts where until < now() - interval '2 days';
  perform public.world_mentor_gift_tick();$q$]);
