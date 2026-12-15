alter table public.world_tourney_entrants add column if not exists snap jsonb;

create or replace function public.world_tourney_snap(p_t uuid)
 returns int language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $function$
declare r record; n int := 0; st jsonb;
begin
  perform set_config('yh.duel_nobuff', '1', true);
  for r in select en.owner_id, c.character_name, c.level, c.job_key, c.agility
             from public.world_tourney_entrants en
             join public.world_tourney_entries e on e.entry_id = en.entry_id
             join public.world_characters c on c.owner_id = en.owner_id
            where en.t_id = p_t and e.status = 'in' and en.snap is null loop
    perform set_config('request.jwt.claim.sub', r.owner_id::text, true);
    perform set_config('request.jwt.claims', json_build_object('sub', r.owner_id, 'role', 'authenticated')::text, true);
    st := public.world_combat_stats(r.owner_id);
    update public.world_tourney_entrants set snap = jsonb_build_object('name', r.character_name, 'level', r.level, 'job', r.job_key, 'agility', r.agility, 'stats', st)
     where t_id = p_t and owner_id = r.owner_id;
    n := n + 1;
  end loop;
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claims', '', true);
  perform set_config('yh.duel_nobuff', '', true);
  return n;
end $function$;
revoke all on function public.world_tourney_snap(uuid) from public, anon, authenticated;

do $yh$
declare d text; o text;
begin
  d := pg_get_functiondef('public.world_duel_run'::regproc);
  if position('if ch.owner_id is null and nullif(current_setting(''yh.duel_bots'', true), '''')::jsonb ? uid::text then' in d) = 0 then raise exception 'duel_run: bot branch not found'; end if;
  execute replace(d, 'if ch.owner_id is null and nullif(current_setting(''yh.duel_bots'', true), '''')::jsonb ? uid::text then',
                     'if nullif(current_setting(''yh.duel_bots'', true), '''')::jsonb ? uid::text then');

  d := pg_get_functiondef('public.world_tourney_duel'::regproc);
  if position('perform set_config(''yh.duel_bots'', coalesce((select x.bots::text from public.world_tourneys x where x.t_id = p_t), ''''), true);' in d) = 0 then raise exception 'tourney_duel: bots line not found'; end if;
  execute replace(d, 'perform set_config(''yh.duel_bots'', coalesce((select x.bots::text from public.world_tourneys x where x.t_id = p_t), ''''), true);',
    'perform set_config(''yh.duel_bots'', nullif((coalesce((select x.bots from public.world_tourneys x where x.t_id = p_t), ''{}''::jsonb) || coalesce((select jsonb_object_agg(en.owner_id::text, en.snap) from public.world_tourney_entrants en where en.t_id = p_t and en.snap is not null), ''{}''::jsonb))::text, ''{}''), true);');

  d := pg_get_functiondef('public.world_tourney_tick'::regproc);
  if position('      update public.world_tourneys set status = ''running'', updated_at = now() where t_id = t.t_id;' || chr(10) in d) = 0 then raise exception 'tourney_tick: running line not found'; end if;
  d := replace(d, '      update public.world_tourneys set status = ''running'', updated_at = now() where t_id = t.t_id;' || chr(10),
    '      update public.world_tourneys set status = ''running'', updated_at = now() where t_id = t.t_id;' || chr(10) || '      perform public.world_tourney_snap(t.t_id);' || chr(10));
  execute d;
  select pg_get_userbyid(proowner) into o from pg_proc where oid = 'public.world_tourney_tick'::regproc;
  execute format('grant execute on function public.world_tourney_snap(uuid) to %I', o);
  execute format('grant select, update on public.world_tourney_entrants to %I', o);
end
$yh$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261214010000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
