create or replace function public.world_housing_roll(p_owner uuid, p_source text, p_p numeric, p_note text)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $$
declare got text; nm text; room int;
begin
  if p_p <= 0 or random() >= p_p then return; end if;
  if not exists (select 1 from public.world_housing where owner_id = p_owner) then return; end if;
  select item_id into got from public.world_furniture_sources where source = p_source and chance > 0 order by -ln(greatest(random(), 1e-9)) / chance limit 1;
  if got is null then return; end if;
  select greatest(0, public.world_bag_room(c.inventory, got, public.world_bag_limit(p_owner), p_owner)) into room from public.world_characters c where c.owner_id = p_owner;
  if coalesce(room, 0) > 0 then
    select item_name into nm from public.world_item_catalog where item_id = got;
    update public.world_characters set inventory = public.world_inv_add(inventory, got, 1), updated_at = now() where owner_id = p_owner;
    perform public.world_title_award_check(p_owner, 'home');
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (p_owner, 'housing_item', '별채 가구 · ' || nm, coalesce(p_note || ' · ', '') || public.world_josa(nm, '을', '를') || ' 가방에 넣었습니다. 별채 곳간에 넣거나 필요 없으면 가방에서 버리세요.', jsonb_build_object('item', got, 'qty', 1, 'bag', true));
    return;
  end if;
  perform public.world_housing_grant(p_owner, got, 1, p_note, false);
end $$;

update public.world_patch_notes set body = body || $n$- [별채] 토벌·원정에서 나온 가구는 곳간 대신 가방에 먼저 들어옵니다(가방이 가득 차면 예전처럼 곳간으로).
$n$ where note_id = '4.0.0' and position('[별채] 토벌·원정에서 나온 가구는' in body) = 0;
