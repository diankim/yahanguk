create or replace function public.world_trade_hold_drop(p_good text, p_qty int)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); here text := public.world_trade_guard_here('짐 버리기'); h public.world_ship_hold%rowtype; n int; nm text;
begin
  perform 1 from public.world_characters where owner_id = uid for update;
  perform public.world_trade_my_ship(uid, here, '짐 버리기');
  select * into h from public.world_ship_hold where owner_id = uid and good_id = p_good for update;
  if not found then raise exception '짐칸에 그 짐이 없습니다.' using hint = 'none'; end if;
  n := least(coalesce(p_qty, 0), h.qty);
  if n <= 0 then raise exception '버릴 수량을 고르세요.' using hint = 'none'; end if;
  if n >= h.qty then delete from public.world_ship_hold where owner_id = uid and good_id = p_good;
  else update public.world_ship_hold set qty = qty - n, cost = cost - cost * n / qty where owner_id = uid and good_id = p_good; end if;
  select item_name into nm from public.world_item_catalog where item_id = p_good;
  return jsonb_build_object('ok', true, 'good', p_good, 'name', nm, 'discarded', n, 'hold', public.world_trade_hold(uid), 'ship', public.world_trade_ship_view(uid));
end $f$;
revoke all on function public.world_trade_hold_drop(text, int) from public, anon;
grant execute on function public.world_trade_hold_drop(text, int) to authenticated;

update public.world_patch_notes set body = body || $pn$
- [교역선] 짐칸의 짐을 버릴 수 있습니다. 배가 대 있는 항구의 짐칸 칸에서 짐마다 「버리기」를 누르면 됩니다(버린 짐은 돌려받을 수 없습니다).
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261206150000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
