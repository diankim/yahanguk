create or replace function public.world_minute_tick() returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare o jsonb := '{}'::jsonb;
begin
  begin perform public.world_feast_tick(); o := o || '{"feast":true}';
  exception when others then o := o || jsonb_build_object('feast', sqlerrm); end;
  begin o := o || jsonb_build_object('tourney', public.world_tourney_tick());
  exception when others then o := o || jsonb_build_object('tourney', sqlerrm); end;
  return o;
end $f$;
revoke all on function public.world_minute_tick() from public, anon, authenticated;

select cron.unschedule('yh-feast') where exists (select 1 from cron.job where jobname = 'yh-feast');
select cron.unschedule('yh-tourney') where exists (select 1 from cron.job where jobname = 'yh-tourney');
select cron.unschedule('yh-minute') where exists (select 1 from cron.job where jobname = 'yh-minute');
select cron.schedule('yh-minute', '* * * * *', 'select public.world_minute_tick()');

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203270000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
