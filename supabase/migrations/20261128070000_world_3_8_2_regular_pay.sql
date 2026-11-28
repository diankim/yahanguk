create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_fix('world_regular_rules()', array[
$a$"gil": {"base": 30, "rate": 0.3}$a$,
$a$"gil": {"tiers": [150, 200, 250, 300, 350, 400, 450, 500, 550], "hq_mul": 1.3, "rank_tier": [1, 5, 10, 15, 20, 25, 33, 38, 44]}$a$
]);

create or replace function public.world_regular_pay(p_tier integer, p_hq boolean) returns integer language plpgsql stable set search_path to 'pg_catalog', 'public' as $f$
declare g jsonb := public.world_regular_rules() -> 'gil'; n int := jsonb_array_length(g -> 'tiers');
begin
  return round((g -> 'tiers' ->> (greatest(1, least(n, coalesce(p_tier, 1))) - 1))::numeric * case when coalesce(p_hq, false) then (g ->> 'hq_mul')::numeric else 1 end)::int;
end $f$;

create or replace function public.world_regular_rank_tier(p_rank integer) returns integer language plpgsql stable set search_path to 'pg_catalog', 'public' as $f$
begin
  return greatest(1, (select count(*)::int from jsonb_array_elements_text(public.world_regular_rules() -> 'gil' -> 'rank_tier') x where x::int <= coalesce(p_rank, 0)));
end $f$;

create or replace function public.world_regular_cgil(p_uid uuid, p_npc text, p_rank integer) returns integer language plpgsql stable set search_path to 'pg_catalog', 'public' as $f$
begin
  return public.world_regular_pay(public.world_regular_rank_tier(p_rank), false);
end $f$;

revoke all on function public.world_regular_pay(integer, boolean) from public, anon, authenticated;
revoke all on function public.world_regular_rank_tier(integer) from public, anon, authenticated;

select pg_temp.yh_fix('world_regular_give', array[
$a$    v_gil := floor(coalesce((select reference_price from public.world_item_catalog where item_id = o ->> 'id'), 0) * q * (r -> 'gil' ->> 'rate')::numeric + (r -> 'gil' ->> 'base')::numeric)::int;$a$,
$a$    v_gil := public.world_regular_pay((select tier from public.world_item_catalog where item_id = o ->> 'id'), coalesce(p_fine, false));$a$
]);

select pg_temp.yh_fix('world_regular_view', array[
$a$'gil', floor(coalesce(i.reference_price, 0) * (o ->> 'qty')::int * (r -> 'gil' ->> 'rate')::numeric + (r -> 'gil' ->> 'base')::numeric)::int)$a$,
$a$'gil', public.world_regular_pay(i.tier, false), 'gil_fine', public.world_regular_pay(i.tier, true))$a$
]);

do $d$
declare o text;
begin
  for o in select distinct pg_get_userbyid(p.proowner) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('world_regular_give', 'world_regular_view', 'world_regular_cgil') loop
    execute format('grant execute on function public.world_regular_pay(integer, boolean) to %I', o);
    execute format('grant execute on function public.world_regular_rank_tier(integer) to %I', o);
  end loop;
end $d$;

insert into public.world_item_catalog(item_id, item_name, category, tier, stackable, stack_size, tradeable, market_only, reference_price, minimum_level, description, use_fx)
values ('apology_apple', '달큰한 꿀사과', 'consumable', 2, true, 50, false, false, 0, 1,
  '꿀을 입혀 졸인 사과 한 알. 운영진이 사과의 뜻으로 건넨 것입니다. 먹으면 체력과 정신이 조금 돌아옵니다.',
  '{"er": 0, "hp": 40, "mn": 20, "sp": 0, "stam": 0, "buffs": [], "cures": []}'::jsonb)
on conflict (item_id) do nothing;

select pg_temp.yh_fix('world_storage_expand', array[
$a$  update public.world_storage set bought = bought + 1, updated_at = now() where owner_id = uid;$a$,
$a$  update public.world_storage set bought = bought + 1, updated_at = now() where owner_id = uid;
  insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details)
  values (uid, 'storage_expand', -price, true, jsonb_build_object('step', s.bought + 1));$a$
]);

update public.world_patch_notes set body = body || E'\n- [연담] 연담 주문 보상 전을 물품 시세 대신 주문 등급마다 정해진 값으로 바꿨습니다. 물품 주문은 그 물품의 단계, 싸움 쪽 연담의 행동·처치 주문은 그 기술 단계로 등급을 봅니다(1등급 150전부터 9등급 550전까지, 우수품은 ×1.3). 막기 연담의 행동·처치 주문이 물품 시세를 따라 지나치게 많이 주던 것을 바로잡았습니다.\n- [퀘스트] 처치·탐색·채집·낚시로 할 일이 오르면 퀘스트 칸 숫자가 그 자리에서 바로 오릅니다.\n- [물품 고르기] 서신 붙이기·직접 거래·기부 창에서 수량 −·+ 단추를 꾹 누르면 계속 오르내립니다.'
where note_id = '3.8.0' and position('## 3.8.2' in body) > 0 and position('[연담] 연담 주문 보상 전을' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261128070000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
