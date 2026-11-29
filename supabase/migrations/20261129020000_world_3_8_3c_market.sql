create or replace function public.world_market_rules() returns jsonb language sql immutable set search_path = '' as $f$
  select '{"open_max": 20}'::jsonb
$f$;
revoke all on function public.world_market_rules() from public, anon, authenticated;
grant execute on function public.world_market_rules() to fn_owner_field;

create or replace function public.world_trade_listing_guard(p_owner uuid, p_item_id text, p_unit_price bigint)
 returns void language plpgsql stable security definer set search_path to ''
as $function$
declare open_n int; cap int := (public.world_market_rules() ->> 'open_max')::int;
begin
  select count(*) into open_n from public.world_trade_offers where seller_id = p_owner and status = 'open' and expires_at > now();
  if open_n >= cap then raise exception '거래소에는 한 사람이 동시에 %건까지 올려 둘 수 있습니다. 팔리거나 취소된 뒤 다시 등록하세요. (지금 %건)', cap, open_n; end if;
end $function$;

update public.world_patch_notes set body = body || E'\n- [거래소] 한 사람이 동시에 올려 둘 수 있는 판매 등록을 20건으로 늘렸습니다.'
where note_id = '3.8.0' and position('[거래소] 한 사람이 동시에 올려 둘 수 있는 판매 등록을 20건' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261129020000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
