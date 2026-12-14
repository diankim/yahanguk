create or replace function public.world_tourney_job_guard(p_uid uuid)
 returns void language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
begin
  if exists (select 1 from public.world_tourney_entrants en
               join public.world_tourney_entries e on e.entry_id = en.entry_id
               join public.world_tourneys t on t.t_id = en.t_id
              where en.owner_id = p_uid and t.status = 'running' and e.status = 'in') then
    raise exception '비무회에 나가 있는 동안에는 직업을 바꿀 수 없습니다. 비무회를 마친 뒤에 바꾸세요.' using hint = 'in_tourney';
  end if;
end $function$;
revoke all on function public.world_tourney_job_guard(uuid) from public, anon, authenticated;

do $yh$
declare d text; o text;
begin
  d := pg_get_functiondef('public.world_reset_identity(text,text)'::regprocedure);
  if position('  perform public.world_fight_guard(uid, ''직업을 바꿀'');' || chr(10) in d) = 0 then raise exception 'reset_identity: fight guard not found'; end if;
  d := replace(d, '  perform public.world_fight_guard(uid, ''직업을 바꿀'');' || chr(10),
    '  perform public.world_fight_guard(uid, ''직업을 바꿀'');' || chr(10) || '  perform public.world_tourney_job_guard(uid);' || chr(10));
  execute d;
  select pg_get_userbyid(proowner) into o from pg_proc where oid = 'public.world_reset_identity(text,text)'::regprocedure;
  execute format('grant execute on function public.world_tourney_job_guard(uuid) to %I', o);
end
$yh$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261214010000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
