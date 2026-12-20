alter table public.world_trade_offers alter column expires_at set default 'infinity'::timestamptz;
update public.world_trade_offers set expires_at = 'infinity'::timestamptz where status = 'open' and stall_until is null and expires_at <> 'infinity'::timestamptz;
update public.world_app_meta set value = '20261220010000' where key = 'db_version';
