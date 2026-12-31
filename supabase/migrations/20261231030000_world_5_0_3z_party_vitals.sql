drop policy if exists yh_rt_send on realtime.messages;
create policy yh_rt_send on realtime.messages for insert to authenticated
  with check (realtime.messages.extension = 'broadcast' and realtime.messages.event = 'vit' and realtime.topic() like 'party:%' and public.world_rt_can(realtime.topic()));

update public.world_app_meta set value = '20261231030000' where key = 'db_version';
