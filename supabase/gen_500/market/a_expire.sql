create or replace function public.world_trade_offer_expire_tick(p_max int default 300)
returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare s uuid; o record; c public.world_characters%rowtype; inv jsonb; room int; spill jsonb; got jsonb; names text; n int := 0; ppl int := 0;
begin
  for s in select distinct x.seller_id from (select t.seller_id from public.world_trade_offers t
             where t.status = 'open' and t.expires_at <= now() order by t.expires_at limit p_max) x loop
    select * into c from public.world_characters where owner_id = s for update;
    if not found then
      update public.world_trade_offers set status = 'expired' where seller_id = s and status = 'open' and expires_at <= now();
      continue;
    end if;
    inv := coalesce(c.inventory, '{}'::jsonb); spill := '{}'::jsonb; got := '{}'::jsonb;
    for o in select * from public.world_trade_offers where seller_id = s and status = 'open' and expires_at <= now()
             order by expires_at for update skip locked loop
      room := greatest(0, least(o.quantity, public.world_bag_room(inv, o.item_id, public.world_bag_limit(s), s)));
      if room > 0 then inv := jsonb_set(inv, array[o.item_id], to_jsonb(coalesce((inv->>o.item_id)::int, 0) + room), true); end if;
      if o.quantity > room then spill := jsonb_set(spill, array[o.item_id], to_jsonb(coalesce((spill->>o.item_id)::int, 0) + o.quantity - room), true); end if;
      got := jsonb_set(got, array[o.item_id], to_jsonb(coalesce((got->>o.item_id)::int, 0) + o.quantity), true);
      update public.world_trade_offers set status = 'expired' where offer_id = o.offer_id;
      n := n + 1;
    end loop;
    if got = '{}'::jsonb then continue; end if;
    if inv is distinct from coalesce(c.inventory, '{}'::jsonb) then
      update public.world_characters set inventory = inv where owner_id = s;
    end if;
    perform public.world_letter_spill(s, spill);
    select string_agg(coalesce(ic.item_name, g.k) || ' ×' || g.v, ', ' order by g.k) into names
      from jsonb_each_text(got) g(k, v) left join public.world_item_catalog ic on ic.item_id = g.k;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (s, 'trade_result', '거래소 등록 기한 끝',
      '등록 기한이 지나 팔리지 않은 물품을 돌려받았습니다: ' || names
        || case when spill <> '{}'::jsonb then ' (가방 자리가 모자란 몫은 창고로 갔습니다)' else '' end,
      jsonb_build_object('expired', got, 'storage', spill));
    ppl := ppl + 1;
  end loop;
  return jsonb_build_object('offers', n, 'sellers', ppl);
end $f$;
revoke all on function public.world_trade_offer_expire_tick(int) from public, anon, authenticated;

create or replace function public.world_minute_tick()
returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare o jsonb := '{}'::jsonb;
begin
  begin perform public.world_feast_tick(); o := o || '{"feast":true}';
  exception when others then o := o || jsonb_build_object('feast', sqlerrm); end;
  begin o := o || jsonb_build_object('tourney', public.world_tourney_tick());
  exception when others then o := o || jsonb_build_object('tourney', sqlerrm); end;
  if extract(minute from now())::int % 10 = 7 then
    begin o := o || jsonb_build_object('market', public.world_trade_offer_expire_tick());
    exception when others then o := o || jsonb_build_object('market', sqlerrm); end;
  end if;
  return o;
end $f$;

select public.world_trade_offer_expire_tick(100000);
