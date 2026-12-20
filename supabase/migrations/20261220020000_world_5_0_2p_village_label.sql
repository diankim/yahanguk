do $$
declare d text := pg_get_functiondef('public.world_faction_task_label(jsonb)'::regprocedure);
begin
  if (length(d) - length(replace(d, $o$when 'village' then '마을 일 돕기'$o$, ''))) <> length($o$when 'village' then '마을 일 돕기'$o$) then raise exception 'village label not found once'; end if;
  execute replace(d, $o$when 'village' then '마을 일 돕기'$o$, $n$when 'village' then '마을 일 돕기(지금 짓는 주민 집에 보태기)'$n$);
end $$;
select public.world_quest_label_refresh();
update public.world_app_meta set value = '20261220020000' where key = 'db_version';
