update public.world_skill_catalog set skill_name = '목재 다듬기', description = '택일 기술 · 목공으로 재료(다듬은 목재·강화 목재·옻·송진 등)를 만들면 만드는 개수 +25%(올림)'
 where skill_id = 'carpentry_c24b';

select pg_temp.yh_fix('world_craft_item', array[
  $o$    if line = 'carpentry' and 'carpentry_c24b' = any (sk) and r.output_item in ('ammo_arrow', 'ammo_bolt', 'ammo_dart') then
      out_qty := ceil(out_qty * 1.25)::int; notes := notes || '「살대 다듬기」 25% 더 만들었습니다'::text; end if;$o$,
  $n$    if line = 'carpentry' and 'carpentry_c24b' = any (sk) and ocat = 'material' then
      out_qty := ceil(out_qty * 1.25)::int; notes := notes || '「목재 다듬기」 25% 더 만들었습니다'::text; end if;$n$
]);
