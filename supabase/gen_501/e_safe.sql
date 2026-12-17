do $sf$
declare v_n int := 0; r record;
begin
  for r in select * from (values
    ('nk_isle','어귀의 산호석 담 아래', array['coral_stone','fd_hw_dried_tuna']),
    ('rb_spring','어귀의 대추야자 그늘', array['red_spice_pod','red_salt']),
    ('bu_town','어귀의 포도 말림 벽', array['fd_hw_raisin']),
    ('gr_city','어귀의 호두나무 돌담', array['fd_hw_pomegranate'])) v(reg, nm, items)
  loop
    if exists (select 1 from unnest(r.items) i where not exists (select 1 from public.world_item_catalog c where c.item_id = i)) then
      raise exception 'safe spot item missing %', r.items;
    end if;
    update public.world_gathering_spots g
       set loot_items = g.loot_items || array(select i from unnest(r.items) i where not (i = any(g.loot_items)))
      from public.world_exploration_nodes n
     where n.node_id = g.node_id and n.region_id = r.reg and g.spot_name = r.nm;
    if not found then raise exception 'safe spot not found % %', r.reg, r.nm; end if;
    v_n := v_n + 1;
  end loop;
  if v_n <> 4 then raise exception 'safe spot count %', v_n; end if;
end $sf$;
