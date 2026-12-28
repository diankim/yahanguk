do $f$
declare src text;
begin
  src := pg_get_functiondef('public.world_pet_masil(text,text,uuid)'::regprocedure);
  if position($a$if (vr.log ->> 'pat') is not null then raise exception '이번 마실에는 이미 쓰다듬어 주었습니다.'; end if;$a$ in src) = 0 then raise exception 'masil pat'; end if;
  src := replace(src, $a$if (vr.log ->> 'pat') is not null then raise exception '이번 마실에는 이미 쓰다듬어 주었습니다.'; end if;$a$,
    $b$if vr.log ? ('pat:' || uid::text) or vr.log ->> 'pat' = uid::text then raise exception '이번 마실에는 이미 쓰다듬어 주었습니다.'; end if;$b$);
  if position($a$set log = log || jsonb_build_object('pat', uid) where id = vr.id;$a$ in src) = 0 then raise exception 'masil pat set'; end if;
  src := replace(src, $a$set log = log || jsonb_build_object('pat', uid) where id = vr.id;$a$,
    $b$set log = log || jsonb_build_object('pat', coalesce(log -> 'pat', to_jsonb(uid)), 'pat:' || uid::text, true) where id = vr.id;$b$);
  if position($a$if (vr.log ->> 'fed') is not null then raise exception '이번 마실에는 이미 먹이를 주었습니다.'; end if;$a$ in src) = 0 then raise exception 'masil fed'; end if;
  src := replace(src, $a$if (vr.log ->> 'fed') is not null then raise exception '이번 마실에는 이미 먹이를 주었습니다.'; end if;$a$,
    $b$if vr.log ? ('fed:' || uid::text) or vr.log ->> 'fed' = uid::text then raise exception '이번 마실에는 이미 먹이를 주었습니다.'; end if;$b$);
  if position($a$set log = log || jsonb_build_object('fed', uid) where id = vr.id;$a$ in src) = 0 then raise exception 'masil fed set'; end if;
  src := replace(src, $a$set log = log || jsonb_build_object('fed', uid) where id = vr.id;$a$,
    $b$set log = log || jsonb_build_object('fed', coalesce(log -> 'fed', to_jsonb(uid)), 'fed:' || uid::text, true) where id = vr.id;$b$);
  execute src;

  src := pg_get_functiondef('public.world_pet_masil_guests(uuid)'::regprocedure);
  if position($a$'pat', (v.log ->> 'pat') is not null, 'fed', (v.log ->> 'fed') is not null, 'gift', v.gift is not null)$a$ in src) = 0 then raise exception 'masil guests'; end if;
  src := replace(src, $a$'pat', (v.log ->> 'pat') is not null, 'fed', (v.log ->> 'fed') is not null, 'gift', v.gift is not null)$a$,
    $b$'pat', v.log ? ('pat:' || public.fn_owner_auth_uid()::text) or v.log ->> 'pat' = public.fn_owner_auth_uid()::text, 'fed', v.log ? ('fed:' || public.fn_owner_auth_uid()::text) or v.log ->> 'fed' = public.fn_owner_auth_uid()::text, 'gift', v.gift ->> 'from' = public.fn_owner_auth_uid()::text or v.log -> 'gift2' ->> 'from' = public.fn_owner_auth_uid()::text or (v.gift is not null and v.log ? 'gift2'))$b$);
  execute src;

  src := pg_get_functiondef('public.world_pet_masil_gift(uuid,text,text,integer)'::regprocedure);
  if position($a$  if vr.gift is not null then raise exception '이 동무는 이미 선물을 물고 있습니다.' using hint = 'masil_gift_has'; end if;$a$ in src) = 0 then raise exception 'masil gift has'; end if;
  src := replace(src, $a$  if vr.gift is not null then raise exception '이 동무는 이미 선물을 물고 있습니다.' using hint = 'masil_gift_has'; end if;$a$,
    $b$  if vr.gift ->> 'from' = uid::text or vr.log -> 'gift2' ->> 'from' = uid::text or (vr.gift is not null and vr.log ? 'gift2') then raise exception '이 동무는 이미 선물을 물고 있습니다.' using hint = 'masil_gift_has'; end if;$b$);
  if position($a$  update public.world_pet_visits set gift = jsonb_build_object('item', p_item, 'qty', q, 'from', uid, 'from_name', c.character_name) where id = vr.id;$a$ in src) = 0 then raise exception 'masil gift set'; end if;
  src := replace(src, $a$  update public.world_pet_visits set gift = jsonb_build_object('item', p_item, 'qty', q, 'from', uid, 'from_name', c.character_name) where id = vr.id;$a$,
    $b$  if vr.gift is null then
    update public.world_pet_visits set gift = jsonb_build_object('item', p_item, 'qty', q, 'from', uid, 'from_name', c.character_name) where id = vr.id;
  else
    update public.world_pet_visits set log = log || jsonb_build_object('gift2', jsonb_build_object('item', p_item, 'qty', q, 'from', uid, 'from_name', c.character_name)) where id = vr.id;
  end if;$b$);
  execute src;

  src := pg_get_functiondef('public.world_pet_masil_take(bigint)'::regprocedure);
  if position($a$  update public.world_pet_visits set taken_at = now(), gift_at$a$ in src) = 0 then raise exception 'masil take'; end if;
  src := replace(src, $a$  update public.world_pet_visits set taken_at = now(), gift_at$a$,
    $b$  if vr.log ? 'gift2' then
    it := vr.log -> 'gift2' ->> 'item'; q := (vr.log -> 'gift2' ->> 'qty')::int;
    fit := least(q, greatest(0, public.world_bag_room(inv, it, public.world_bag_limit(uid), uid)));
    if fit > 0 then inv := public.world_inv_add(inv, it, fit); update public.world_characters set inventory = inv, updated_at = now() where owner_id = uid; end if;
    if q - fit > 0 then perform public.world_letter_spill(uid, jsonb_build_object(it, q - fit)); rest := rest + q - fit; end if;
    nm := coalesce((select item_name from public.world_item_catalog where item_id = it), it);
    msg := msg || ' ' || coalesce(vr.log -> 'gift2' ->> 'from_name', '') || '님 집에서 ' || nm || ' ' || q || '개도' || ' 물고 왔습니다.'
      || case when q - fit > 0 and fit > 0 then ' 가방에 ' || fit || '개, 창고에 ' || (q - fit) || '개를 넣었습니다.' when q - fit > 0 then ' 가방이 가득 차 창고에 넣었습니다.' else ' 가방에 넣었습니다.' end;
    if exists (select 1 from public.world_characters where owner_id = (vr.log -> 'gift2' ->> 'from')::uuid) then
      insert into public.world_notifications(user_id, kind, title, content, payload)
      values ((vr.log -> 'gift2' ->> 'from')::uuid, 'masil_gift_got', '마실 선물', c.character_name || '님이 동무 ' || pn || '에게 쥐여 보낸 ' || public.world_josa(nm || ' ' || q || '개', '을', '를') || ' 받았습니다.',
        jsonb_build_object('item', it, 'qty', q, 'to', uid));
    end if;
  end if;
  update public.world_pet_visits set taken_at = now(), gift_at$b$);
  if position($a$'stored', rest, 'from_storage', case when rest > 0 then jsonb_build_object(it, rest) end$a$ in src) = 0 then raise exception 'masil take ret'; end if;
  execute src;

  src := pg_get_functiondef('public.world_pet_masil_gifts(uuid)'::regprocedure);
  if position($a$'home', v.log ->> 'home', 'note', v.note) j$a$ in src) = 0 then raise exception 'masil gifts'; end if;
  src := replace(src, $a$'home', v.log ->> 'home', 'note', v.note) j$a$,
    $b$'home', v.log ->> 'home', 'note', v.note,
      'item2', v.log -> 'gift2' ->> 'item', 'item2_name', (select item_name from public.world_item_catalog where item_id = v.log -> 'gift2' ->> 'item'), 'qty2', (v.log -> 'gift2' ->> 'qty')::int, 'from_name2', v.log -> 'gift2' ->> 'from_name') j$b$);
  execute src;
end $f$;
update public.world_patch_notes set body = body || $N$
- [별채] 마실 온 동무를 한 지붕 정인이 각자 쓰다듬고 먹이를 주고 선물을 쥐여 보낼 수 있습니다.$N$
 where note_id = '5.0.0' and position('마실 온 동무를 한 지붕 정인이 각자' in body) = 0 and right(rtrim(body), 50) like '%그 모습으로 눈을 깜빡입니다.%';
do $$ begin if not exists (select 1 from public.world_patch_notes where note_id = '5.0.0' and position('마실 온 동무를 한 지붕 정인이 각자' in body) > 0) then raise exception 'note'; end if; end $$;
update public.world_app_meta set value = '20261228040000' where key = 'db_version';
