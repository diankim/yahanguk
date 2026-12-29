do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_well_rules()'::regprocedure);
  a := $a$"name": "마지막 해일", "below": 15, "every": 3}$a$;
  b := $b$"name": "마지막 해일", "below": 15, "every": 3, "floors": [110, 150]}$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'doom rules'; end if;
  execute replace(src, a, b);
  src := pg_get_functiondef('public.world_well_sigs(jsonb,text,integer,boolean)'::regprocedure);
  a := $a$if p_boss then pas := case when p_floor >= (ro ->> 'deep')::int then 'doom' end;$a$;
  b := $b$if p_boss then pas := case when p_floor >= (ro ->> 'deep')::int and p_ru -> 'pas' -> 'doom' -> 'floors' @> to_jsonb(p_floor) then 'doom' end;$b$;
  if (length(src) - length(replace(src, a, ''))) / length(a) <> 1 then raise exception 'doom sigs'; end if;
  execute replace(src, a, b);
end $f$;
do $$ begin
  if public.world_well_rules() -> 'pas' -> 'doom' -> 'floors' is null then raise exception 'doom floors'; end if;
  if (public.world_well_sigs(public.world_well_rules(), 'x', 110, true) ->> 'pas') is distinct from 'doom'
     or (public.world_well_sigs(public.world_well_rules(), 'x', 120, true) ->> 'pas') is not null
     or (public.world_well_sigs(public.world_well_rules(), 'x', 150, true) ->> 'pas') is distinct from 'doom'
     or (public.world_well_sigs(public.world_well_rules(), 'x', 10, true) ->> 'pas') is not null then raise exception 'doom check'; end if;
end $$;
update public.world_app_meta set value = '20261229040000' where key = 'db_version';
