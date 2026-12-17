create or replace function pg_temp.yh_po_setjson(p_fn regprocedure, p_j jsonb) returns void language plpgsql as $f$
declare src text := pg_get_functiondef(p_fn); body text := (select prosrc from pg_proc where oid = p_fn);
begin
  if position(body in src) = 0 then raise exception 'yh_po_setjson %: 본문을 못 찾음', p_fn; end if;
  execute replace(src, body, case when (select l.lanname from pg_proc f join pg_language l on l.oid = f.prolang where f.oid = p_fn) = 'plpgsql'
    then ' begin return ' || quote_literal(p_j::text) || '::jsonb; end ' else ' select ' || quote_literal(p_j::text) || '::jsonb ' end);
end $f$;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, required_stats, required_job, required_faction, minimum_level,
  rarity, acquisition_difficulty, drop_rate_modifier, equipment_traits, crafting_specialization, tradeable, reference_price, stack_size, base_item_id, quality_grade, use_fx, market_only)
values ('of_acc_hw_poop', '똥', 'outfit', 1, '머리 위에 얹는 똥입니다. 건넛누리 장터에서 누가 왜 팔기 시작했는지는 아무도 모릅니다. 가방에서 「옷장에」를 누르면 「내 모습」에서 쓸 수 있습니다.', false, '{}'::jsonb, null, null, 1,
  'common', 1, 1, '{"look": "acc:hw_poop"}'::jsonb, null, true, 300, 1, null, 0, null, false)
on conflict (item_id) do nothing;

do $m$ begin
  if (public.world_avatar_parts() -> 'outfits') ? 'acc:hw_poop' then raise exception 'acc:hw_poop exists'; end if;
end $m$;
select pg_temp.yh_po_setjson('public.world_avatar_parts()'::regprocedure, public.world_avatar_parts()
  || jsonb_build_object('outfits', (public.world_avatar_parts() -> 'outfits') || '{"acc:hw_poop": {"slot": "acc", "name": "똥", "grade": 1}}'::jsonb));
select pg_temp.yh_po_setjson('public.world_outfit_rules()'::regprocedure, jsonb_set(public.world_outfit_rules(), '{src}',
  coalesce(public.world_outfit_rules() -> 'src', '{}'::jsonb) || '{"acc:hw_poop": "건넛누리 상점"}'::jsonb));

insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select r.shop_id, 'of_acc_hw_poop', 300, 0, 5, null
  from public.world_map_regions r
 where r.shop_id is not null and public.world_region_realm(r.region_id) = 'hanul'
on conflict (shop_id, item_id) do nothing;

update public.world_patch_notes set body = body || E'\n- [내 모습] 건넛누리 상점에서 새 장신구를 팝니다.\n- [싸움 화면] PC에서 수법 글이 뜨고 사라질 때 맵이 커졌다 작아지던 것을 고쳤습니다.\n- [별채] 땅거미·삼경에 조명이 아닌 가구까지 빛나던 것을 고쳤습니다.\n- [큰 짐승] 휴대폰에서 쉼터 채팅이 접혀 있어도 「대화 내역 펼치기」로 지난 대화를 볼 수 있습니다.' where note_id = '5.0.0';
update public.world_app_meta set value = '20261219100000' where key = 'db_version';
