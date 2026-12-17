do $m$
declare d text; o text; n text;
begin
  d := pg_get_functiondef('public.world_well_floor(uuid,text,jsonb)'::regprocedure);
  o := $o$    elsif ru -> 'gk' ? gk then
      gkc := ru -> 'gk' -> gk;$o$;
  n := $o$    else
      gkc := ru -> 'gk' -> case when ru -> 'gk' ? gk then gk when gk = 'mimic_b' or gk ~ '^[0-9.]+$' then 'mimic' else 'gate' end;$o$;
  if position(o in d) = 0 then raise exception 'anchor gkc'; end if;
  d := replace(d, o, n);
  o := $o$w := w || jsonb_build_object('gm', jsonb_build_object('kind', gk, 'list', gl,$o$;
  n := $o$w := w || jsonb_build_object('gm', jsonb_build_object('kind', case when ru -> 'gk' ? gk then gk when gk = 'mimic_b' or gk ~ '^[0-9.]+$' then 'mimic' else 'gate' end, 'list', gl,$o$;
  if position(o in d) = 0 then raise exception 'anchor kind'; end if;
  execute replace(d, o, n);
end $m$;
