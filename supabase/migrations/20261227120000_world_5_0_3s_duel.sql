do $$ declare r jsonb := public.world_tourney_rules();
begin
  if (r #>> '{streak,from}')::int <> 2 then raise exception 'streak from %', r #> '{streak}'; end if;
  r := jsonb_set(r, '{streak,from}', '1'::jsonb);
  r := r || jsonb_build_object('pet_mul', 0.85, 'judge', jsonb_build_object('team', jsonb_build_object('remain', 0.5, 'dealt', 0.5)));
  execute format('create or replace function public.world_tourney_rules() returns jsonb language plpgsql immutable set search_path to ''pg_catalog, public'' as $f$ begin return (%L)::jsonb; end $f$', r::text);
end $$;

do $$ declare d text := pg_get_functiondef('public.world_duel_run'::regproc); a text; b text;
begin
  a := E'* coalesce((jm -> job[i] ->> ''dealt'')::numeric, 1) * dk[i] * coalesce((jm -> job[tgt] ->> ''taken'')::numeric, 1) * tk[tgt]\n                  * (1 - red[tgt] / 100.0)));\n          hp[tgt] := greatest(0, hp[tgt] - heal);\n          lg := lg || jsonb_build_array(jsonb_build_object(''x'', x, ''k'', ''hit'', ''pet'', true';
  b := E'* coalesce((jm -> job[i] ->> ''dealt'')::numeric, 1) * dk[i] * coalesce((jm -> job[tgt] ->> ''taken'')::numeric, 1) * tk[tgt]\n                  * coalesce((tr ->> ''pet_mul'')::numeric, 1) * (1 - red[tgt] / 100.0)));\n          hp[tgt] := greatest(0, hp[tgt] - heal);\n          lg := lg || jsonb_build_array(jsonb_build_object(''x'', x, ''k'', ''hit'', ''pet'', true';
  if (length(d) - length(replace(d, a, ''))) / length(a) <> 1 then raise exception 'duel pet pattern'; end if;
  d := replace(d, a, b);
  a := E'  win := case when alive[1] > 0 and alive[2] = 0 then 1 when alive[2] > 0 and alive[1] = 0 then 2 when sum_r[1] >= sum_r[2] then 1 else 2 end;\n';
  b := E'  if n > 2 and alive[1] > 0 and alive[2] > 0 and tr #> ''{judge,team}'' is not null then\n'
    || E'    select array_agg(coalesce(dd, 0) order by sd) into dealt_s from (select g.sd, (select sum((l ->> ''d'')::numeric) from jsonb_array_elements(lg) l where l ->> ''k'' in (''hit'', ''crit'', ''coop'') and (l ->> ''w'')::int = g.sd) dd from generate_series(1, 2) g(sd)) z;\n'
    || E'    for i in 1..2 loop\n'
    || E'      sum_r[i] := coalesce((tr #>> ''{judge,team,remain}'')::numeric, 0.5) * sum_r[i] / greatest(1, (select count(*) from generate_series(1, n) o where side[o] = i))\n'
    || E'        + coalesce((tr #>> ''{judge,team,dealt}'')::numeric, 0.5) * dealt_s[i] / greatest(1, dealt_s[1] + dealt_s[2]);\n'
    || E'    end loop;\n'
    || E'  end if;\n' || a;
  if position(a in d) = 0 then raise exception 'duel judge pattern'; end if;
  d := replace(d, a, b);
  a := E'  hits int[] := ''{}'';';
  if position(a in d) = 0 then raise exception 'duel decl pattern'; end if;
  d := replace(d, a, E'  dealt_s numeric[];\n' || a);
  execute d;
end $$;

do $$ declare d text := pg_get_functiondef('public.world_tourney_duel'::regproc); a text; b text;
begin
  a := 'jsonb_object_agg(u, public.world_tourney_streak(u, t.mode, t.starts_at))';
  b := 'jsonb_object_agg(u, (select max(public.world_tourney_streak(m, t.mode, t.starts_at)) from public.world_tourney_entries e, unnest(e.members) m where e.t_id = p_t and u = any (e.members)))';
  if position(a in d) = 0 then raise exception 'tourney_duel streak pattern'; end if;
  execute replace(d, a, b);
end $$;
