create or replace function public.world_well_beat(p_fight uuid, p_kind text, p_round int, p_every int)
 returns boolean language plpgsql immutable set search_path to '' as $f$
declare r int := 0; i int := 0;
begin
  if p_round is null or p_round < 1 then return false; end if;
  if coalesce(p_every, 0) <= 1 then return true; end if;
  loop
    r := r + p_every - 1 + get_byte(decode(md5(p_fight::text || p_kind || r::text), 'hex'), 0) % 3;
    if r = p_round then return true; end if;
    if r > p_round then return false; end if;
    i := i + 1; exit when i > 1000;
  end loop;
  return false;
end $f$;
revoke all on function public.world_well_beat(uuid, text, int, int) from public, anon, authenticated;

select pg_temp.yh_fix('world_well_rules', array[
  $a$"turn_s": 30,$a$, $a$"turn_s": 30, "turn_by": [[1, 20], [51, 15], [101, 10], [151, 7]], "rush": {"pct": 10, "max": 3},$a$,
  $a$넷째 라운드마다 바닥이 꺼진다. 그 라운드에$a$, $a$3~5라운드마다 바닥이 꺼진다(한 라운드 전에 알림). 그 라운드에$a$,
  $a$셋째 라운드마다 숨이 막힌다.$a$, $a$2~4라운드마다 숨이 막힌다(한 라운드 전에 알림).$a$,
  $a$파수꾼이 되살아난 뒤에는 셋째 라운드마다 바닥이 꺼진다.$a$, $a$파수꾼이 되살아난 뒤에는 2~4라운드마다 바닥이 꺼진다.$a$]);

select pg_temp.yh_fix('world_well_hook', array[
  $a$when 'fast' = any(mon) then (num ->> 'fast_s')::int else (num ->> 'turn_s')::int end);$a$,
  $a$when 'fast' = any(mon) then least((num ->> 'fast_s')::int, coalesce((select (x ->> 1)::int from jsonb_array_elements(num -> 'turn_by') x where (x ->> 0)::int <= coalesce((w ->> 'floor')::int, 1) order by (x ->> 0)::int desc limit 1), (num ->> 'turn_s')::int)) else coalesce((select (x ->> 1)::int from jsonb_array_elements(num -> 'turn_by') x where (x ->> 0)::int <= coalesce((w ->> 'floor')::int, 1) order by (x ->> 0)::int desc limit 1), (num ->> 'turn_s')::int) end);$a$,
  $a$'due', (select coalesce(jsonb_agg(jsonb_build_object('k', d.k, 'text', d.t)), '[]'::jsonb) from (select 'collapse' k, '이번 라운드에 바닥이 꺼진다 — 「방어」로 버텨야 한다.' t, (num ->> 'collapse_every')::int e union all select 'suffocate', '이번 라운드에 숨이 막힌다 — 「방어」나 「물품」으로 숨을 골라야 한다.', (num ->> 'breath_every')::int) d
          where d.k = any(mon) and coalesce((select x.round from public.world_pfights x where x.fight_id = p_fight), 0) % d.e = 0),$a$, $a$'due', (select coalesce(jsonb_agg(jsonb_build_object('k', d.k, 'text', d.t) order by d.o), '[]'::jsonb) from (values
            ('collapse', '이번 라운드에 바닥이 꺼진다 — 「방어」로 버텨야 한다.', 'collapse', 0, 1),
            ('suffocate', '이번 라운드에 숨이 막힌다 — 「방어」나 「물품」으로 숨을 골라야 한다.', 'breath', 0, 2),
            ('collapse', '다음 라운드에 바닥이 꺼진다 — 「방어」를 준비하자.', 'collapse', 1, 3),
            ('suffocate', '다음 라운드에 숨이 막힌다 — 「방어」나 「물품」을 준비하자.', 'breath', 1, 4)) d(k, t, b, off, o)
          where d.k = any(mon) and public.world_well_beat(p_fight, d.b, coalesce((select x.round from public.world_pfights x where x.fight_id = p_fight), 0) + d.off,
            case when d.b = 'breath' then (num ->> 'breath_every')::int when 'collapse_revive' = any(tg_on) and coalesce((w ->> 'revived')::int, 0) > 0 then (num ->> 'collapse_rv')::int else (num ->> 'collapse_every')::int end)),$a$,
  $a$'poison_suffocate' = any(tg_on) and f.round % (num ->> 'breath_every')::int = 0 then 2$a$,
  $a$'poison_suffocate' = any(tg_on) and public.world_well_beat(p_fight, 'breath', f.round, (num ->> 'breath_every')::int) then 2$a$,
  $a$'suffocate' = any(mon) and f.round % (num ->> 'breath_every')::int = 0 and a not in$a$,
  $a$'suffocate' = any(mon) and public.world_well_beat(p_fight, 'breath', f.round, (num ->> 'breath_every')::int) and a not in$a$,
  $a$'collapse' = any(mon) and f.round % (case when 'collapse_revive' = any(tg_on) and coalesce((w ->> 'revived')::int, 0) > 0 then (num ->> 'collapse_rv')::int else (num ->> 'collapse_every')::int end) = 0 and a <> 'guard'$a$,
  $a$'collapse' = any(mon) and public.world_well_beat(p_fight, 'collapse', f.round, case when 'collapse_revive' = any(tg_on) and coalesce((w ->> 'revived')::int, 0) > 0 then (num ->> 'collapse_rv')::int else (num ->> 'collapse_every')::int end) and a <> 'guard'$a$]);

create or replace function public.world_well_rush_ok(p_run uuid, p_floor int)
 returns int language plpgsql security definer set search_path to '' as $f$
declare ru jsonb := public.world_well_rules(); nm jsonb; best int; k int := 0; n int;
begin
  nm := public.world_well_num(ru, p_floor) -> 'rush';
  if nm is null or random() * 100 >= (nm ->> 'pct')::numeric then return 0; end if;
  select min(coalesce((s.got ->> 'tbest')::int, 0)) into best from public.world_bijang_members b left join public.world_well_state s on s.owner_id = b.owner_id
   where b.run_id = p_run and b.entered and b.well ->> 'out' is null;
  for n in p_floor + 1 .. p_floor + (nm ->> 'max')::int loop
    exit when n > coalesce(best, 0) or n % 10 = 0 or n % (ru -> 'rest' ->> 'every')::int = (ru -> 'rest' ->> 'at')::int or n + 1 > (ru ->> 'bottom')::int;
    k := k + 1;
  end loop;
  return k;
end $f$;
revoke all on function public.world_well_rush_ok(uuid, int) from public, anon, authenticated;

select pg_temp.yh_fix('world_well_floor', array[
  $a$    t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (w ->> 'floor')::int + 1));
    update public.world_bijang_runs set well = w || jsonb_build_object('next', t), updated_at = now() where run_id = p_run;$a$,
  $a$    t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (w ->> 'floor')::int + 1));
    t := t || jsonb_build_object('rush', public.world_well_rush_ok(p_run, (w ->> 'floor')::int));
    update public.world_bijang_runs set well = w || jsonb_build_object('next', t), updated_at = now() where run_id = p_run;$a$]);

select pg_temp.yh_fix('world_well_act_in', array[
  $a$if p_act in ('descend', 'slide') then$a$, $a$if p_act in ('descend', 'slide', 'rush') then$a$,
  $a$    if p_act = 'slide' then
      if not 'slide' = any(mon)$a$,
  $a$    if p_act = 'rush' then
      if coalesce((t ->> 'rush')::int, 0) < 1 then raise exception '이 층에는 빠른 물길이 없습니다.'; end if;
      perform public.world_bijang_say(p_run, jsonb_build_array('빠른 물길에 몸을 맡겨 이미 지나 본 ' || (t ->> 'rush') || '층을 단숨에 건너뛰었다.'));
      t := public.world_well_floor(p_run, 'gen', jsonb_build_object('floor', (t ->> 'floor')::int + (t ->> 'rush')::int));
    elsif p_act = 'slide' then
      if not 'slide' = any(mon)$a$]);

select pg_temp.yh_fix('world_well_view', array[
  $a$'slide', 'slide' = any(mon)) end,$a$, $a$'slide', 'slide' = any(mon), 'rush', coalesce((nx ->> 'rush')::int, 0)) end,$a$]);

select pg_temp.yh_fix('world_pfight_snapshot', array[
  $a$'monster', f.monster_name, 'rank', f.rank,$a$, $a$'monster', f.monster_name, 'kind', (select rm.kind from public.world_region_monsters rm where rm.monster_id = f.monster_id limit 1), 'rank', f.rank,$a$,
  $a$'turn_id', f.turn_id,$a$, $a$'turn_id', f.turn_id, 'turn_ends', case when f.status = 'fight' then f.round_ends end, 'turn_len', case when f.status = 'fight' and exists (select 1 from public.world_bijang_fights bf where bf.fight_id = f.fight_id) then coalesce((public.world_well_hook(f.fight_id, null, 'secs', null) ->> 's')::int, 30) end,$a$]);

do $g$ declare r record; begin
  for r in select distinct o.rolname owner, q.oid::regprocedure fn from pg_proc p join pg_roles o on o.oid = p.proowner
    join pg_proc q on q.proname in ('world_well_beat', 'world_well_rush_ok') and q.pronamespace = 'public'::regnamespace
   where p.pronamespace = 'public'::regnamespace and p.proname in ('world_well_hook', 'world_well_floor', 'world_well_act_in', 'world_well_view') and o.rolname <> 'postgres'
     and not has_function_privilege(o.rolname, q.oid, 'execute')
  loop execute format('grant execute on function %s to %I', r.fn, r.owner); end loop;
end $g$;

do $wtx$ declare d text := pg_get_functiondef('public.world_well_rules()'::regprocedure); n text; begin
  n := replace(replace(replace(d,
    $a${who} 한 사람의 이름을 물밑으로 부르기 시작한다 — 셋을 세면 끌려 들어간다.$a$, $a${who} 이름 하나를 물밑으로 부른다. 셋을 세면 끌려간다.$a$),
    $a${who} 우물물을 한껏 머금는다. 다음 라운드에 쏟아 낸다.$a$, $a${who} 우물물을 한껏 머금는다.$a$),
    $a$맞은 사람이 「물품」 쓰기 · 누구든 정화 향·바람 부채$a$, $a$맞은 사람 「물품」 · 정화 향·바람 부채$a$);
  if n = d or position('셋을 세면 끌려 들어간다' in n) > 0 or position('다음 라운드에 쏟아 낸다' in n) > 0 or position('맞은 사람이 「물품」 쓰기' in n) > 0 then raise exception 'well text fix failed'; end if;
  execute n;
end $wtx$;
