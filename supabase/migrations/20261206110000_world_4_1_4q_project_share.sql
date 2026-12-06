create or replace function pg_temp.yh_sub(p_sig text, p_pairs text[]) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_sig::regprocedure); i int;
begin
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    if (length(d) - length(replace(d, p_pairs[2*i-1], ''))) / length(p_pairs[2*i-1]) <> 1 then
      raise exception '% shape changed at piece %', p_sig, i;
    end if;
    d := replace(d, p_pairs[2*i-1], p_pairs[2*i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_sub('public.world_project_rules()', array[
  $a$"help": {"gil_rate": 0.033333}$a$, $a$"help": {"gil_rate": 0.075}$a$,
  $a$"day_cap": 16000,$a$, $a$"day_cap": 16000, "own_cap": 6000,$a$,
  $a$"faction": {"per_merit": 900}$a$, $a$"faction": {"per_merit": 1000}$a$,
  $a$"prog_mul": {"common": 4, "faction": 9}$a$, $a$"prog_mul": {"common": 2.5, "faction": 5.625}$a$
]);

select pg_temp.yh_sub('public.world_project_give(text, jsonb)', array[
  $a$role text; rw text; row_before int; rel numeric := 0; pm numeric;$a$,
  $a$role text; rw text; row_before int; rel numeric := 0; pm numeric; lim int; own int := (public.world_project_rules() -> 'pay' ->> 'own_cap')::int;$a$,
  $a$  allowed := public.world_project_items(p_key, least(pr.stage, 4));$a$,
  $a$  lim := cap - before_pts;
  if rw = 'merit' and own is not null then
    if row_before >= own then raise exception '오늘은 내 세력 사업에 더 넣을 수 없습니다(하루 %몫까지). 남은 몫은 다른 세력 사업 돕기나 공동 사업에 넣을 수 있습니다.', to_char(own, 'FM999,999,990'); end if;
    lim := least(lim, own - row_before);
  end if;
  allowed := public.world_project_items(p_key, least(pr.stage, 4));$a$,
  $a$    if cap - before_pts - pts <= 0 then left_over$a$, $a$    if lim - pts <= 0 then left_over$a$,
  $a$    if q > ceil((cap - before_pts - pts) / ((r -> 'v' ->> base)::numeric * mul)) then
      left_over := left_over || jsonb_build_object(e.key, q - ceil((cap - before_pts - pts) / ((r -> 'v' ->> base)::numeric * mul))::int);
      q := ceil((cap - before_pts - pts) / ((r -> 'v' ->> base)::numeric * mul))::int;$a$,
  $a$    if q > ceil((lim - pts) / ((r -> 'v' ->> base)::numeric * mul)) then
      left_over := left_over || jsonb_build_object(e.key, q - ceil((lim - pts) / ((r -> 'v' ->> base)::numeric * mul))::int);
      q := ceil((lim - pts) / ((r -> 'v' ->> base)::numeric * mul))::int;$a$,
  $a$        when before_pts + pts >= cap then ' · 오늘 상한에 닿았습니다.'$a$,
  $a$        when before_pts + pts >= cap then ' · 오늘 상한에 닿았습니다.'
        when rw = 'merit' and own is not null and row_before + pts >= own then ' · 오늘 내 세력 사업 상한(' || to_char(own, 'FM999,999,990') || '몫)에 닿았습니다. 남은 몫은 돕기·공동 사업에 넣을 수 있습니다.'$a$
]);

select pg_temp.yh_sub('public.world_project_give_merit(integer)', array[
  $a$rid text; th bigint;$a$,
  $a$rid text; th bigint; own int := (public.world_project_rules() -> 'pay' ->> 'own_cap')::int; own_before int; room int;$a$,
  $a$  before_pts := public.world_project_day_pts(uid, today);
  spend := least(p_merit, (mr ->> 'day')::int - used, coalesce(mer, 0), greatest(0, ceil((cap - before_pts)::numeric / per))::int);$a$,
  $a$  before_pts := public.world_project_day_pts(uid, today);
  select case when x.day = today then x.day_pts else 0 end into own_before from public.world_project_contrib x where x.project_key = k and x.owner_id = uid;
  room := least(cap - before_pts, coalesce(own, cap) - coalesce(own_before, 0));
  spend := least(p_merit, (mr ->> 'day')::int - used, coalesce(mer, 0), greatest(0, ceil(room::numeric / per))::int);$a$,
  $a$      when before_pts >= cap then '오늘은 사업 몫이 가득 찼습니다(모든 사업을 합쳐 하루 ' || to_char(cap, 'FM999,999,990') || '몫까지).' else '공훈이 모자랍니다.' end;$a$,
  $a$      when before_pts >= cap then '오늘은 사업 몫이 가득 찼습니다(모든 사업을 합쳐 하루 ' || to_char(cap, 'FM999,999,990') || '몫까지).'
      when room <= 0 then '오늘은 내 세력 사업에 더 넣을 수 없습니다(하루 ' || to_char(own, 'FM999,999,990') || '몫까지).' else '공훈이 모자랍니다.' end;$a$,
  $a$  pts := least(spend::bigint * per, (cap - before_pts)::bigint);$a$,
  $a$  pts := least(spend::bigint * per, room::bigint);$a$
]);

select pg_temp.yh_sub('public.world_project_view(text)', array[
  $a$    when day_all >= cap then '오늘은 더 받지 않습니다(모든 사업을 합쳐 하루 ' || to_char(cap, 'FM999,999,990') || '몫까지).'$a$,
  $a$    when day_all >= cap then '오늘은 더 받지 않습니다(모든 사업을 합쳐 하루 ' || to_char(cap, 'FM999,999,990') || '몫까지).'
    when rw = 'merit' and (r -> 'pay' ->> 'own_cap') is not null and (case when ct.day = today then ct.day_pts else 0 end) >= (r -> 'pay' ->> 'own_cap')::int
      then '오늘은 내 세력 사업에 더 넣을 수 없습니다(하루 ' || to_char((r -> 'pay' ->> 'own_cap')::int, 'FM999,999,990') || '몫까지). 남은 몫은 다른 세력 사업 돕기나 공동 사업에 넣을 수 있습니다.'$a$,
  $a$'today', jsonb_build_object('pts', day_all, 'cap', cap, 'here', case when ct.day = today then ct.day_pts else 0 end),$a$,
  $a$'today', jsonb_build_object('pts', day_all, 'cap', cap, 'here', case when ct.day = today then ct.day_pts else 0 end, 'own_cap', case when rw = 'merit' then (r -> 'pay' ->> 'own_cap')::int end),$a$
]);

select pg_temp.yh_sub('public.world_project_brief(uuid)', array[
  $a$    if (x = 'f:' || coalesce(fac, '')) or (x like 'c:%' and public.world_project_member(p_uid, x)) then$a$,
  $a$    if (x = 'f:' || coalesce(fac, '') and coalesce((select case when ct.day = today then ct.day_pts else 0 end from public.world_project_contrib ct where ct.project_key = x and ct.owner_id = p_uid), 0)
          < coalesce((public.world_project_rules() -> 'pay' ->> 'own_cap')::int, 2147483647))
       or (x like 'c:%' and public.world_project_member(p_uid, x)) then$a$
]);

update public.world_patch_notes set body = body || $pn$
- [거점 사업] 같은 물품이 쌓는 몫을 줄였습니다(공동 사업 ×4 → ×2.5, 세력 사업 ×9 → ×5.625). 받는 전·공훈은 지금처럼 넘긴 몫으로 셉니다.
- [거점 사업] 하루 16,000몫 가운데 내 세력 사업에는 6,000몫까지만 넣을 수 있습니다. 나머지는 다른 세력 사업 돕기나 공동 사업에 넣습니다.
- [거점 사업] 내 세력 사업은 몫 1,000마다 공훈 1(옛 900마다 1), 다른 세력 사업 돕기는 공동 사업과 같이 몫 1,000마다 75전(옛 33전)을 받습니다.
$pn$ where note_id = '4.0.0';

do $c$ declare r jsonb := public.world_project_rules(); begin
  if (r -> 'pay' ->> 'own_cap')::int <> 6000 or (r -> 'pay' -> 'help' ->> 'gil_rate')::numeric <> 0.075
     or (r -> 'pay' -> 'faction' ->> 'per_merit')::int <> 1000 or (r -> 'prog_mul' ->> 'common')::numeric <> 2.5
     or (r -> 'prog_mul' ->> 'faction')::numeric <> 5.625 then raise exception 'project rules not applied'; end if;
end $c$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261206110000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
