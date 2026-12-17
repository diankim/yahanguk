do $m$
declare d text; o text; n text;
begin
  d := pg_get_functiondef('public.world_well_floor(uuid,text,jsonb)'::regprocedure);
  o := $o$where ru -> 'mechs' -> q ->> 'kind' in ('room', 'stairs') and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n) a order by wt limit 1)$o$;
  n := $o$where ru -> 'mechs' -> q ->> 'kind' in ('room', 'stairs') and coalesce((ru -> 'mech_from' ->> q)::int, 1) <= n
            and (q <> 'slide' or not (n + 2 > (ru ->> 'bottom')::int or (n + 1) % 10 = 0 or (n + 2) % 10 = 0 or (n + 1) % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int or (n + 2) % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int))) a order by wt limit 1)$o$;
  if position(o in d) = 0 then raise exception 'anchor floor'; end if;
  execute replace(d, o, n);
  d := pg_get_functiondef('public.world_well_act_in(uuid,uuid,text,jsonb)'::regprocedure);
  o := $o$or (t ->> 'floor')::int % 10 = 0 then raise exception$o$;
  n := $o$or (t ->> 'floor')::int % 10 = 0 or (t ->> 'floor')::int % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int or ((t ->> 'floor')::int + 1) % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int then raise exception$o$;
  if position(o in d) = 0 then raise exception 'anchor act'; end if;
  execute replace(d, o, n);
end $m$;
