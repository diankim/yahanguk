-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;
create or replace function public.world_static_prices()
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
begin
  return jsonb_build_object('prices', coalesce((select jsonb_agg(jsonb_build_object('item_id', i.item_id, 'item_name', i.item_name, 'category', i.category, 'tier', i.tier, 'rarity', i.rarity,
    'acquisition_difficulty', i.acquisition_difficulty, 'tradeable', i.tradeable, 'reference_price', i.reference_price,
    'npc_buy_price', coalesce((select min(s.base_price) from public.world_shop_catalog s where s.item_id = i.item_id), i.reference_price),
    'npc_sell_price', case when not public.world_shop_sellable(i.item_id) then 0 else greatest(1, round(public.world_shop_sell_unit(i.item_id) * 0.95))::bigint end)
    order by i.category, i.tier, i.item_name, i.item_id) from public.world_item_catalog i), '[]'::jsonb));
end $function$;
revoke all on function public.world_static_prices() from public, anon, authenticated;
grant execute on function public.world_static_prices() to authenticated, service_role;

create or replace function public.world_economy_price_snapshot()
 returns jsonb
 language plpgsql
 set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid();
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  return public.world_static_prices() -> 'prices';
end $function$;

CREATE OR REPLACE FUNCTION public.world_craft_batch(p_recipe_id text, p_times integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare uid uuid := public.fn_owner_auth_uid(); n int; i int; r jsonb; last jsonb; done int := 0; hq int := 0; qsum int := 0;
  outs jsonb := '{}'::jsonb; why text; nm text; parts text[] := '{}'; k text; v text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  n := coalesce(p_times, 1);
  if n < 1 then raise exception '한 번 이상 만들어야 합니다.'; end if;
  n := least(n, 50);
  perform set_config('yh.defer_award', '1', true);
  perform set_config('yh.cqb', '', true);
  for i in 1 .. n loop
    begin
      r := public.world_craft_item(p_recipe_id);
    exception when others then
      why := sqlerrm; exit;
    end;
    done := done + 1; last := r;
    qsum := qsum + coalesce((r ->> 'qty')::int, 0);
    if coalesce((r ->> 'hq')::boolean, false) then hq := hq + 1; end if;
    outs := outs || jsonb_build_object(r ->> 'output', coalesce((outs ->> (r ->> 'output'))::int, 0) + coalesce((r ->> 'qty')::int, 0));
  end loop;
  perform set_config('yh.defer_award', '', true);
  perform set_config('yh.cqb', '', true);
  if done > 0 then
    perform set_config('request.jwt.claim.sub', uid::text, true);
    perform set_config('yh.title_ev', coalesce((select e.payload::text from public.world_events e where e.actor_id = uid and e.event_type = 'craft' order by e.created_at desc, e.id desc limit 1), ''), true);
    perform public.world_title_award_check(uid, 'craft');
    perform set_config('yh.title_ev', '', true);
  end if;
  if done = 0 then raise exception '%', coalesce(why, '제작하지 못했습니다.'); end if;
  for k, v in select key, value::text from jsonb_each(outs) loop
    select item_name into nm from public.world_item_catalog where item_id = k;
    parts := parts || (coalesce(nm, k) || ' ×' || v);
  end loop;
  return (last - 'content') || jsonb_build_object(
    'content', '제작 ' || done || '번: ' || array_to_string(parts, ' · ')
      || case when hq > 0 then ' · 우수품 ' || hq || '번' else '' end
      || case when done < n then ' · ' || n || '번 가운데 ' || done || '번에서 멈춤(' || coalesce(why, '') || ')' else '' end,
    'done', done, 'asked', n, 'hq_count', hq, 'outputs', outs, 'total_qty', qsum, 'stopped', why);
end $function$

;

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 10일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 10일' || E' 업데이트\n' else '' end
  || $n$- [화면] 제작 목록·가방·퀘스트·칭호·도감처럼 긴 목록을 다시 그리는 시간을 줄였습니다.
- [제작] 여러 개를 한 번에 만들 때 더 빨리 끝납니다.
- [일지] 퀘스트 진행이 바뀌지 않은 행동 뒤에는 일지를 다시 불러오지 않습니다.
$n$ where note_id = '4.0.0' and position('[화면] 제작 목록·가방·퀘스트·칭호·도감처럼' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261210010000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
do $m$
declare d text := pg_get_functiondef('public.world_housing_room_rules()'::regprocedure);
begin
  if position('"store": {"base": 100, "per_size": 20, "per_room": 40}' in d) > 0 then return; end if;
  if position('"store": {"base": 50, "per_size": 10, "per_room": 20}' in d) = 0 then raise exception 'store rule not found'; end if;
  execute replace(d, '"store": {"base": 50, "per_size": 10, "per_room": 20}', '"store": {"base": 100, "per_size": 20, "per_room": 40}');
end $m$;

do $m$
declare d text := pg_get_functiondef('public.world_realm_bond_rules()'::regprocedure);
begin
  if position('한울땅 한식구' in d) > 0 then execute replace(d, '한울땅 한식구', '건넛누리 한식구'); end if;
end $m$;

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 10일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 10일' || E' 업데이트\n' else '' end
  || $n$- [별채] 곳간 칸을 두 배로 늘렸습니다(이미 넓힌 별채에도 바로 적용).
- [화면] 휴대폰에서 요괴를 만나 토벌 화면으로 바뀐 직후 화면이 아래로 밀려 요괴 이름이 가려지던 것을 고쳤습니다.
$n$ where note_id = '4.0.0' and position('[별채] 곳간 칸을 두 배로' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261210020000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
