do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_project_give(text,jsonb)'::regprocedure);
  a := $a$  if pts <= 0 then raise exception '넘길 물품을 고르세요.'; end if;$a$;
  b := $b$  if pts <= 0 then raise exception '넘길 물품을 고르세요.'; end if;
  pts := least(pts, lim);$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'project cap'; end if;
  execute replace(src, a, b);
end $f$;
update public.world_app_meta set value = '20261230070000' where key = 'db_version';
