do $m$
declare d text := pg_get_functiondef('public.world_project_brief(uuid)'::regprocedure);
  a text := E'  for x, v in select e.key, e.value from jsonb_each(public.world_project_rules() -> ''projects'') e loop';
  b text := E'  if public.world_project_day_pts(p_uid, today) < (public.world_project_rules() -> ''pay'' ->> ''day_cap'')::int then\n' || a;
  e1 text := E'  end loop;\n  return jsonb_build_object(''here''';
  e2 text := E'  end loop;\n  end if;\n  return jsonb_build_object(''here''';
begin
  if position(a in d) = 0 or position(e1 in d) = 0 then raise exception 'world_project_brief shape changed'; end if;
  d := replace(replace(d, a, b), e1, e2);
  execute d;
end $m$;

update public.world_crafting_recipes set ingredients = '{"meokbi_ebony": 4, "meokbi_moss": 1, "resin": 4}'::jsonb
 where recipe_id = 'r_rainproof_oil' and ingredients = '{"meokbi_salmon": 1}'::jsonb;
do $c$ begin
  if not exists (select 1 from public.world_crafting_recipes where recipe_id = 'r_rainproof_oil' and ingredients ? 'meokbi_ebony') then raise exception 'r_rainproof_oil not updated'; end if;
end $c$;
update public.world_item_catalog set description = '먹비 흑단 진에 이끼를 개어 끓인 방수 기름. 7단계 방어구 재료.' where item_id = 'rainproof_oil';

insert into public.world_shop_catalog(shop_id, item_id, base_price, stock_min, stock_max, daily_cap)
select s.shop_id, c.item_id, c.base_price, c.stock_min, c.stock_max, c.daily_cap
  from (values ('pd_city_shop'), ('bs_town_shop'), ('jb_village_shop'), ('nm_village_shop'), ('dm_city_shop'), ('ho_city_shop')) s(shop_id)
  join public.world_shop_catalog c on c.shop_id = 'capital_market' and c.item_id = 'reset_identity'
on conflict do nothing;
delete from public.world_shop_catalog
 where shop_id in ('pd_city_shop', 'bs_town_shop', 'jb_village_shop', 'nm_village_shop', 'dm_city_shop', 'ho_city_shop') and item_id in ('ammo_arrow', 'ammo_dart');
do $c$ begin
  if (select count(*) from public.world_shop_catalog where item_id = 'reset_identity' and shop_id in ('pd_city_shop', 'bs_town_shop', 'jb_village_shop', 'nm_village_shop', 'dm_city_shop', 'ho_city_shop')) <> 6 then raise exception 'hanul reset_identity missing'; end if;
end $c$;

update public.world_patch_notes set body = body || $pn$
- [알림 점] 권역 인연·연담·사업에서 오늘 받을 수 있는 몫을 다 채운 날에는 빨간 점·「보고 가능」 표시·채집터 「사업」 칩이 뜨지 않습니다.
- [제작] 「먹비 막이 기름」을 명어 대신 먹비 흑단 4·먹비 이끼 1·부적목 수지 4로 만듭니다(2개). 이 기름이 드는 7단계 방어구 네 벌을 명어 없이 만들 수 있습니다.
- [상점] 건넛누리 안전지대 상점 여섯 곳에서도 「환골탈태 서첩」을 늘 팝니다. 상점에서 쓸 데 없는 화살·편전을 팔던 것을 뺐습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205170000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
