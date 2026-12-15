create or replace function public.world_well_rt()
 returns trigger language plpgsql security definer set search_path to ''
as $function$
declare r uuid;
begin
  if tg_table_name = 'world_bijang_runs' then
    if new.kind is distinct from 'well' then return null; end if;
    r := new.run_id;
  else
    r := coalesce(new.run_id, old.run_id);
    if not exists (select 1 from public.world_bijang_runs x where x.run_id = r and x.kind = 'well') then return null; end if;
  end if;
  if current_setting('yh.well_rt_' || replace(r::text, '-', ''), true) = '1' then return null; end if;
  perform set_config('yh.well_rt_' || replace(r::text, '-', ''), '1', true);
  perform realtime.send(jsonb_build_object('run', r, 'who', public.fn_owner_auth_uid()), 'change', 'well:' || r::text, true);
  return null;
end $function$;
revoke all on function public.world_well_rt() from public, anon, authenticated;
drop trigger if exists trg_world_well_rt on public.world_bijang_runs;
create constraint trigger trg_world_well_rt after update on public.world_bijang_runs deferrable initially deferred for each row
  when (new.kind = 'well' and (new.status, new.updated_at, new.room, new.picks, new.fight_id, new.well) is distinct from (old.status, old.updated_at, old.room, old.picks, old.fight_id, old.well))
  execute function public.world_well_rt();
drop trigger if exists trg_world_well_rt_m on public.world_bijang_members;
create constraint trigger trg_world_well_rt_m after insert or delete or update on public.world_bijang_members deferrable initially deferred for each row execute function public.world_well_rt();
select pg_temp.yh_fix('world_rt_can', array[
  $a$  if k = 'gw' then$a$,
  $a$  if k = 'well' then
    if v !~ '^[0-9a-f-]{36}$' then return false; end if;
    return exists (select 1 from public.world_bijang_members m where m.run_id = v::uuid and m.owner_id = uid)
      or exists (select 1 from public.world_bijang_runs x join public.world_party_members a on a.owner_id = x.leader_id join public.world_party_members b on b.party_id = a.party_id
                 where x.run_id = v::uuid and b.owner_id = uid);
  end if;
  if k = 'gw' then$a$]);
create or replace function public.world_pfight_rt()
 returns trigger language plpgsql security definer set search_path to ''
as $function$
declare f uuid := coalesce(new.fight_id, old.fight_id);
begin
  if current_setting('yh.pf_rt_' || replace(f::text, '-', ''), true) = '1' then return null; end if;
  perform set_config('yh.pf_rt_' || replace(f::text, '-', ''), '1', true);
  perform realtime.send(jsonb_build_object('fight', f, 'who', public.fn_owner_auth_uid()), 'change', 'pfight:' || f::text, true);
  return null;
end $function$;
revoke all on function public.world_pfight_rt() from public, anon, authenticated;
drop trigger if exists trg_world_pfight_rt on public.world_pfights;
create constraint trigger trg_world_pfight_rt after update on public.world_pfights deferrable initially deferred for each row
  when ((new.status, new.round, new.turn_id, new.hp, new.mon_done, new.target_id) is distinct from (old.status, old.round, old.turn_id, old.hp, old.mon_done, old.target_id))
  execute function public.world_pfight_rt();
drop trigger if exists trg_world_pfight_rt_m on public.world_pfight_members;
create constraint trigger trg_world_pfight_rt_m after insert or delete on public.world_pfight_members deferrable initially deferred for each row execute function public.world_pfight_rt();
select pg_temp.yh_fix('world_rt_can', array[
  $a$  if k = 'gw' then$a$,
  $a$  if k = 'pfight' then
    if v !~ '^[0-9a-f-]{36}$' then return false; end if;
    return exists (select 1 from public.world_pfight_members m where m.fight_id = v::uuid and m.owner_id = uid)
      or exists (select 1 from public.world_pfights x join public.world_party_members b on b.party_id = x.party_id where x.fight_id = v::uuid and b.owner_id = uid);
  end if;
  if k = 'gw' then$a$]);
