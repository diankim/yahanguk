select pg_temp.yh_fix('world_trade_offer_buy(uuid,integer)', array[
  $o$item public.world_item_catalog%rowtype;$o$,
  $n$item public.world_item_catalog%rowtype; nid uuid;$n$,
  $o$values(s.seller_id,s.item_id,s.quantity-q,s.unit_price,'open',s.created_at,s.expires_at);$o$,
  $n$values(s.seller_id,s.item_id,s.quantity-q,s.unit_price,'open',s.created_at,s.expires_at) returning offer_id into nid;$n$,
  $o$'left',s.quantity-q);$o$,
  $n$'left',s.quantity-q,'offer_id',nid);$n$
]);
