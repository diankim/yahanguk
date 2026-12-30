do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_battle_action(text,text)'::regprocedure);
  a := $a$    IF a.current_hp <= 0 THEN ended := 'victory'; END IF;$a$;
  b := $b$    IF a.current_hp <= 0 AND coalesce(current_setting('yh.well_hold', true), '') = '1' THEN a.current_hp := 1; END IF;
    IF a.current_hp <= 0 THEN ended := 'victory'; END IF;$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'well counter'; end if;
  execute replace(src, a, b);
end $f$;
do $$ declare src text := pg_get_functiondef('public.world_battle_action(text,text)'::regprocedure); begin
  if (length(src) - length(replace(src, 'yh.well_hold', ''))) / length('yh.well_hold') <> 2 then raise exception 'well counter check'; end if;
end $$;
update public.world_app_meta set value = '20261230030000' where key = 'db_version';
