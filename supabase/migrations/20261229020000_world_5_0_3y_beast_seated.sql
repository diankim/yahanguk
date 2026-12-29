do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_beast_view()'::regprocedure);
  a := $a$s.inside and s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int)$a$;
  b := $b$s.inside and (s.seat <> 'walk' or s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int))$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 2 then raise exception 'beast seated a'; end if;
  execute replace(src, a, b);
end $f$;
do $$ begin if position($p$(s.seat <> 'walk' or s.at > now()$p$ in pg_get_functiondef('public.world_beast_view()'::regprocedure)) = 0 then raise exception 'beast seated'; end if; end $$;
update public.world_app_meta set value = '20261229020000' where key = 'db_version';
