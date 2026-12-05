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

do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_neol_rules()'::regprocedure);
  if position('"stiff_cap": 2' in d) = 0 then raise exception 'world_neol_rules shape changed'; end if;
  execute replace(d, '"stiff_cap": 2', '"stiff_cap": 2, "stiff_s": 60');
  d := pg_get_functiondef('public.world_neol_beat(uuid, jsonb, boolean, integer, numeric, numeric, integer)'::regprocedure);
  if position($a$'pct', (dr ->> 'stiff')::numeric))$a$ in d) = 0 or position($a$(이 싸움 동안 주는 피해 −' || (dr ->> 'stiff') || '%, 겹침).'$a$ in d) = 0 then raise exception 'world_neol_beat shape changed'; end if;
  d := replace(d, $a$'pct', (dr ->> 'stiff')::numeric))$a$,
    $a$'pct', (dr ->> 'stiff')::numeric, 'lo', true, 't', coalesce((fx -> 'stiff' ->> 't')::numeric, round(extract(epoch from now())::numeric + coalesce((dr ->> 'stiff_s')::numeric, 60), 2))))$a$);
  d := replace(d, $a$(이 싸움 동안 주는 피해 −' || (dr ->> 'stiff') || '%, 겹침).'$a$,
    $a$(주는 피해 −' || (dr ->> 'stiff') || '%, 겹침 · ' || coalesce(dr ->> 'stiff_s', '60') || '초가 지나거나 체력을 다시 ' || (dr ->> 'line') || ' 넘게 채우면 한 겹씩 풀림).'$a$);
  execute d;
end $m$;

create or replace function public.world_neol_after(p_raid uuid, p_uid uuid, p_act text, p_healed boolean)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare dr jsonb := public.world_neol_rules() -> 'mk2' -> 'dry'; line int := (dr ->> 'line')::int; ss numeric := coalesce((dr ->> 'stiff_s')::numeric, 60);
  m record; n int := 0; k int; lo boolean; t numeric; why text; ep numeric := round(extract(epoch from now())::numeric, 2);
begin
  update public.world_raid_members set fx = fx || jsonb_build_object('ng', jsonb_build_object('t', case when p_act = 'guard' then round(extract(epoch from now())::numeric, 2) else coalesce((fx -> 'ng' ->> 't')::numeric, 0) end, 'on', p_act = 'guard'))
   where raid_id = p_raid and owner_id = p_uid;
  for m in select x.owner_id, x.name from public.world_raid_members x join public.world_characters ch on ch.owner_id = x.owner_id
            where x.raid_id = p_raid and x.fx ? 'dry' and ch.health >= line loop
    update public.world_raid_members set fx = fx - 'dry' where raid_id = p_raid and owner_id = m.owner_id;
    if p_healed and m.owner_id <> p_uid then n := n + 1; end if;
    perform public.world_raid_say(p_raid, 'good', m.name || ' — 몸이 다시 젖어 마름이 풀렸습니다.');
  end loop;
  if n > 0 then perform public.world_neol_cnt(p_raid, p_uid, 'd', n); end if;
  for m in select x.owner_id, x.name, x.fx -> 'stiff' st, ch.health hp from public.world_raid_members x join public.world_characters ch on ch.owner_id = x.owner_id
            where x.raid_id = p_raid and x.fx ? 'stiff' loop
    k := coalesce((m.st ->> 'n')::int, 0); lo := coalesce((m.st ->> 'lo')::boolean, false); t := coalesce((m.st ->> 't')::numeric, 0); why := null;
    if t = 0 then t := ep + ss; end if;
    if m.hp >= line and lo then k := k - 1; lo := false; why := '몸을 다시 적셔';
    elsif ep >= t then k := k - 1; why := '시간이 지나'; end if;
    if why is not null then t := ep + ss; end if;
    if m.hp < line then lo := true; end if;
    if k <= 0 then
      update public.world_raid_members set fx = fx - 'stiff' where raid_id = p_raid and owner_id = m.owner_id;
    elsif k is distinct from (m.st ->> 'n')::int or lo is distinct from coalesce((m.st ->> 'lo')::boolean, false) or t is distinct from (m.st ->> 't')::numeric then
      update public.world_raid_members set fx = jsonb_set(fx, '{stiff}', m.st || jsonb_build_object('n', k, 'lo', lo, 't', t)) where raid_id = p_raid and owner_id = m.owner_id;
    end if;
    if why is not null then
      perform public.world_raid_say(p_raid, 'good', m.name || ' — ' || why || ' 굳음이 ' || case when k <= 0 then '모두 풀렸습니다.' else '한 겹 풀렸습니다(남은 ' || k || '겹).' end);
    end if;
  end loop;
end $f$;

update public.world_patch_notes set body = body || $pn$
- [알림 점] 권역 인연·연담·사업에서 오늘 받을 수 있는 몫을 다 채운 날에는 빨간 점·「보고 가능」 표시·채집터 「사업」 칩이 뜨지 않습니다.
- [제작] 「먹비 막이 기름」을 명어 대신 먹비 흑단 4·먹비 이끼 1·부적목 수지 4로 만듭니다(2개). 이 기름이 드는 7단계 방어구 네 벌을 명어 없이 만들 수 있습니다.
- [엉긴 너울] 「굳음」이 이제 풀립니다. 한 겹마다 60초가 지나거나, 굳은 뒤 체력을 다시 90 넘게 채우면 한 겹씩 풀립니다.
- [상점] 건넛누리 안전지대 상점 여섯 곳에서도 「환골탈태 서첩」을 늘 팝니다. 상점에서 쓸 데 없는 화살·편전을 팔던 것을 뺐습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205170000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
