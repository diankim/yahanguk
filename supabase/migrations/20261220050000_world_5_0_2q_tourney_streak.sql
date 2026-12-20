do $$ declare r jsonb := public.world_tourney_rules();
begin
  if r ? 'streak' then raise exception 'streak already set'; end if;
  r := r || jsonb_build_object('streak', jsonb_build_object('from', 2, 'pct', 5, 'max', 3));
  execute format('create or replace function public.world_tourney_rules() returns jsonb language plpgsql immutable set search_path to ''pg_catalog, public'' as $f$ begin return (%L)::jsonb; end $f$', r::text);
end $$;

create or replace function public.world_tourney_streak(p_uid uuid, p_mode text, p_before timestamptz)
returns int language plpgsql stable security definer set search_path to '' as $$
declare s int := 0; w boolean; rs jsonb := public.world_tourney_rules() -> 'streak';
begin
  if p_uid is null then return 0; end if;
  for w in select coalesce(e.place, 0) = 1 from public.world_tourneys t join public.world_tourney_entries e on e.t_id = t.t_id
            where t.mode = p_mode and t.status = 'done' and t.starts_at < p_before and p_uid = any (e.members) and e.status <> 'absent'
            order by t.starts_at desc limit 10 loop
    exit when not w;
    s := s + 1;
  end loop;
  return least(coalesce((rs ->> 'max')::int, 3), greatest(0, s - coalesce((rs ->> 'from')::int, 2) + 1));
end $$;
revoke all on function public.world_tourney_streak(uuid, text, timestamptz) from public, anon, authenticated;
grant execute on function public.world_tourney_streak(uuid, text, timestamptz) to fn_owner_field;

do $$
declare d text := pg_get_functiondef('public.world_tourney_duel(uuid, uuid, uuid)'::regprocedure);
  o text := $o$  perform set_config('yh.duel_bots',$o$;
  n text := $n$  perform set_config('yh.duel_streak', (select coalesce(jsonb_object_agg(u, public.world_tourney_streak(u, t.mode, t.starts_at)), '{}'::jsonb)::text from unnest(ids) u, public.world_tourneys t where t.t_id = p_t), true);
  perform set_config('yh.duel_bots',$n$;
begin
  if (length(d) - length(replace(d, o, ''))) <> length(o) then raise exception 'duel hook not found once'; end if;
  d := replace(d, o, n);
  execute d;
end $$;

do $$
declare d text := pg_get_functiondef('public.world_duel_run(uuid[], integer[], jsonb[])'::regprocedure);
  c int;
begin
  c := (select count(*) from regexp_matches(d, $r$coalesce\(\(jm -> job\[\w+\] ->> 'dealt'\)::numeric, 1\)$r$, 'g'));
  if c <> 3 then raise exception 'dealt terms %', c; end if;
  c := (select count(*) from regexp_matches(d, $r$coalesce\(\(jm -> job\[\w+\] ->> 'taken'\)::numeric, 1\)$r$, 'g'));
  if c <> 3 then raise exception 'taken terms %', c; end if;
  d := regexp_replace(d, $r$coalesce\(\(jm -> job\[(\w+)\] ->> 'dealt'\)::numeric, 1\)$r$, $s$coalesce((jm -> job[\1] ->> 'dealt')::numeric, 1) * dk[\1]$s$, 'g');
  d := regexp_replace(d, $r$coalesce\(\(jm -> job\[(\w+)\] ->> 'taken'\)::numeric, 1\)$r$, $s$coalesce((jm -> job[\1] ->> 'taken')::numeric, 1) * tk[\1]$s$, 'g');
  d := replace(d, $o$hits int[] := '{}'; crits int[] := '{}'; whistle boolean[] := '{}';$o$,
    $n$hits int[] := '{}'; crits int[] := '{}'; whistle boolean[] := '{}'; dk numeric[] := '{}'; tk numeric[] := '{}'; skj jsonb := coalesce(nullif(current_setting('yh.duel_streak', true), '')::jsonb, '{}'::jsonb); skl int;$n$);
  d := replace(d, $o$    hits := hits || 0; crits := crits || 0; whistle := whistle || false;$o$,
    $n$    hits := hits || 0; crits := crits || 0; whistle := whistle || false;
    skl := coalesce((skj ->> uid::text)::int, 0);
    dk := dk || (1 - skl * coalesce((tr #>> '{streak,pct}')::numeric, 5) / 100); tk := tk || (1 + skl * coalesce((tr #>> '{streak,pct}')::numeric, 5) / 100);$n$);
  d := replace(d, $o$  perform set_config('yh.duel_nobuff', '', true);$o$, $n$  perform set_config('yh.duel_nobuff', '', true);
  perform set_config('yh.duel_streak', '', true);$n$);
  if position('dk numeric[]' in d) = 0 or position('skl := coalesce' in d) = 0 or position('yh.duel_streak'', '''', true)' in d) = 0 then raise exception 'duel_run patch incomplete'; end if;
  execute d;
end $$;

do $$
declare d text := pg_get_functiondef('public.world_tourney_view(uuid)'::regprocedure);
  o text := $o$'seed', e.seed, 'mine', uid = any (e.members))$o$;
  n text := $n$'seed', e.seed, 'mine', uid = any (e.members), 'streak', (select max(public.world_tourney_streak(m, t.mode, t.starts_at)) from unnest(e.members) m))$n$;
begin
  if (length(d) - length(replace(d, o, ''))) <> length(o) then raise exception 'view entries not found once'; end if;
  execute replace(d, o, n);
end $$;

update public.world_app_meta set value = '20261220050000' where key = 'db_version';
