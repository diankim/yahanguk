do $f$
declare src text; a text := $a$'party', 'hotbar', 'keys', 'fight')$a$;
begin
  src := pg_get_functiondef('public.world_ui_prefs_set(jsonb)'::regprocedure);
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'ui tiles'; end if;
  execute replace(src, a, $b$'party', 'hotbar', 'keys', 'fight', 'tiles')$b$);
end $f$;
update public.world_app_meta set value = '20261231070000' where key = 'db_version';
