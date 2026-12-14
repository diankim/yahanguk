create or replace function public.world_tourney_job_guard(p_uid uuid, p_what text)
 returns void language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
begin
  if exists (select 1 from public.world_tourney_entrants en
               join public.world_tourney_entries e on e.entry_id = en.entry_id
               join public.world_tourneys t on t.t_id = en.t_id
              where en.owner_id = p_uid and t.status = 'running' and e.status = 'in') then
    raise exception '비무회에 나가 있는 동안에는 % 수 없습니다. 비무회를 마친 뒤에 하세요.', p_what using hint = 'in_tourney';
  end if;
end $function$;
revoke all on function public.world_tourney_job_guard(uuid, text) from public, anon, authenticated;

do $yh$
declare d text; o text; f text; w text;
begin
  foreach f in array array['public.world_reset_identity(text,text)', 'public.world_reset_stats()'] loop
    w := case when f like '%identity%' then '직업을 바꿀' else '세심단을 쓸' end;
    d := pg_get_functiondef(f::regprocedure);
    if position('  perform public.world_fight_guard(uid, ''' || w || ''');' || chr(10) in d) = 0 then raise exception 'fight guard not found: %', f; end if;
    d := replace(d, '  perform public.world_fight_guard(uid, ''' || w || ''');' || chr(10),
      '  perform public.world_fight_guard(uid, ''' || w || ''');' || chr(10) || '  perform public.world_tourney_job_guard(uid, ''' || w || ''');' || chr(10));
    execute d;
    select pg_get_userbyid(proowner) into o from pg_proc where oid = f::regprocedure;
    execute format('grant execute on function public.world_tourney_job_guard(uuid, text) to %I', o);
  end loop;
end
$yh$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261214010000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
