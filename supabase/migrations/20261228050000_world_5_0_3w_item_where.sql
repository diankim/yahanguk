create or replace function public.world_item_where(p_item text)
returns jsonb
language plpgsql
stable security definer
set search_path to 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); base text; c public.world_characters%rowtype; home uuid; out jsonb := '[]'::jsonb; iid text; t jsonb; hk text;
  st jsonb; hs jsonb; hi jsonb; row jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  base := public.world_item_base(p_item);
  if base is null or not exists (select 1 from public.world_item_catalog where item_id = base) then raise exception '없는 물품입니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  select items into st from public.world_storage where owner_id = uid;
  home := public.world_housing_home(uid);
  select items into hs from public.world_housing_store where owner_id = home;
  select coalesce(h.items, '[]'::jsonb) || coalesce(h.wall, '[]'::jsonb) into hi from public.world_housing h where h.owner_id = home;
  foreach iid in array array[base, base || '_hq'] loop
    select equipment_traits into t from public.world_item_catalog where item_id = iid;
    if not found then continue; end if;
    hk := t ->> 'hk';
    row := jsonb_build_object('id', iid,
      'bag', coalesce((c.inventory ->> iid)::int, 0),
      'worn', exists (select 1 from public.world_character_equipment e where e.owner_id = uid and e.item_id = iid),
      'storage', coalesce((st ->> iid)::int, 0),
      'overflow', coalesce((select sum(qty) from public.world_overflow_items o where o.owner_id = uid and o.item_id = iid), 0)::int,
      'market', coalesce((select sum(quantity) from public.world_trade_offers o where o.seller_id = uid and o.item_id = iid and o.status = 'open'), 0)::int,
      'letter', coalesce((select sum((l.items ->> iid)::int) from public.world_letters l where l.recipient_id = uid and l.claimed_at is null and l.items ? iid), 0)::int,
      'house', case when hk is null then null else coalesce((hs ->> iid)::int, 0) end,
      'placed', case when hk is null then null else (select count(*) from jsonb_array_elements(coalesce(hi, '[]'::jsonb)) x where x ->> 'k' = hk)::int end,
      'wardrobe', case when t ->> 'look' is null then null else exists (select 1 from public.world_wardrobe w where w.owner_id = uid and w.look_key = t ->> 'look') end);
    if iid <> base and (row ->> 'bag')::int + (row ->> 'storage')::int + (row ->> 'overflow')::int + (row ->> 'market')::int + (row ->> 'letter')::int + coalesce((row ->> 'house')::int, 0) = 0 then continue; end if;
    out := out || row;
  end loop;
  return jsonb_build_object('item', base, 'rows', out);
end $function$;
revoke all on function public.world_item_where(text) from public, anon;
grant execute on function public.world_item_where(text) to authenticated;
update public.world_patch_notes set body = body || $N$
- [채팅] 채팅에 「/"물품 이름"」을 쓰면 그 물품 링크가 되고, 누르면 물품 정보가 뜹니다. 「/"」 뒤에 글자를 치면 맞는 물품을 골라 넣을 수 있고, 물품 정보 창의 「채팅에 붙이기」로도 넣을 수 있습니다.
- [채팅] 「/아이템 "물품 이름"」으로 그 물품이 가방·창고·거래소 등록·짐 보따리·받지 않은 서신·별채에 몇 개 있는지 볼 수 있습니다.$N$
 where note_id = '5.0.0' and position('「/아이템 "물품 이름"」' in body) = 0 and right(rtrim(body), 50) like '%선물을 쥐여 보낼 수 있습니다.%';
do $$ begin if not exists (select 1 from public.world_patch_notes where note_id = '5.0.0' and position('「/아이템 "물품 이름"」' in body) > 0) then raise exception 'note'; end if; end $$;
update public.world_app_meta set value = '20261228050000' where key = 'db_version';
