create or replace function pg_temp.yh_sub(p_sig text, p_pairs text[]) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_sig::regprocedure); i int;
begin
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    if (length(d) - length(replace(d, p_pairs[2*i-1], ''))) / length(p_pairs[2*i-1]) <> 1 then
      raise exception '% shape changed at piece %', p_sig, i;
    end if;
    d := replace(d, p_pairs[2*i-1], p_pairs[2*i]);
  end loop;
  execute d;
end $f$;

lock table public.world_characters, public.world_character_equipment, public.world_storage, public.world_item_durability,
  public.world_gear_enhance, public.world_item_locks, public.world_gear_sets, public.world_overflow_items, public.world_letters,
  public.world_trade_offers, public.world_direct_trades, public.world_item_acquired in share row exclusive mode;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, stack_size, tradeable, minimum_level,
  required_stats, equipment_traits, reference_price, quality_grade)
values
  ('k_mzf_wood', '흐름 서린 명목 탈', 'mask', 9, '흐름 서린 명목으로 깎은 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.',
   false, 1, true, 53, '{}'::jsonb, '{"trait": "탈", "presence": -80, "encounter_pct": -26, "mz_soil_pct": 30}'::jsonb, 0, 0),
  ('n_mzf', '흐름 서린 명소 노리개', 'norigae', 9, '흐름 서린 명소 재료를 꿴 노리개다. 어느 명소에서든 「…의 정」을 더 잘 가려낸다.',
   false, 1, true, 53, '{}'::jsonb, '{"trait": "노리개", "rare_loot_pct": 13, "mz_j_all": 10}'::jsonb, 0, 0)
on conflict (item_id) do nothing;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, stack_size, tradeable, minimum_level,
  required_stats, equipment_traits, reference_price, quality_grade, base_item_id)
select b.item_id || '_hq', b.item_name || ' (우수)', b.category, b.tier, b.description || ' ' || public.world_item_hq_note(b.item_id, b.category),
  false, 1, true, b.minimum_level, '{}'::jsonb, public.world_item_hq_traits(b.equipment_traits), 0, 1, b.item_id
  from public.world_item_catalog b where b.item_id in ('k_mzf_wood', 'n_mzf')
on conflict (item_id) do nothing;

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, craft_field, required_skill, required_skill_rank,
  minimum_level, recipe_difficulty, required_location, required_tool_tier, quality_bonus, description)
values
  ('r_k_mzf_wood', '흐름 서린 명목 탈 만들기', 'k_mzf_wood', 1, '{"mz_wood_f": 1, "mz_wood_j": 1, "flow_essence": 3}'::jsonb, 'sealing', 'wardcraft', 50,
   53, 9, '달맞이성', 1, 0, '흐름 서린 명목 탈을(를) 만든다.'),
  ('r_n_mzf', '흐름 서린 명소 노리개 만들기', 'n_mzf', 1, '{"mz_herb_f": 1, "mz_herb_n": 1, "flow_essence": 3}'::jsonb, 'weaving', 'weaving', 50,
   53, 9, '달맞이성', 1, 0, '흐름 서린 명초로 흐름 서린 명소 노리개를 만든다.'),
  ('r_n_mzf_stone', '흐름 서린 명소 노리개 만들기(명석)', 'n_mzf', 1, '{"mz_stone_f": 1, "mz_stone_n": 1, "flow_essence": 3}'::jsonb, 'smithing', 'smithing', 50,
   53, 9, '달맞이성', 1, 0, '흐름 서린 명석으로 흐름 서린 명소 노리개를 만든다.')
on conflict (recipe_id) do nothing;

update public.world_item_catalog i set reference_price = greatest(
    ceil(1.2 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)),
    ceil(1.15 * (select max(f.reference_price) from public.world_item_catalog f where f.tier = 8 and f.category = i.category and f.base_item_id is null)))
 where i.item_id in ('k_mzf_wood', 'n_mzf');

create temp table yh_acc(id text primary key, fx jsonb, descr text);
insert into yh_acc values
  ('h_mz_herb', '{}', '명초의 정으로 물들인 관모.'),
  ('k_mz_wood', '{"mz_soil_pct": 10}', null),
  ('n_mz_herb', '{"mz_j_all": 10}', null),
  ('n_mz_iron', '{"mz_j_all": 10}', '명석 쇠고리를 꿴 노리개. 어느 명소에서든 「…의 정」을 더 잘 가려낸다.'),
  ('m_mz_stone', '{"mz_n_pct": 2}', null),
  ('m_mz_wood', '{"mz_n_pct": 2}', '명목의 정을 넣어 꿰맨 가죽 부적낭. 지니면 명소에서 「이름 서린」 재료가 더 잘 보인다.'),
  ('s_mz_herb', '{"mz_extra_pct": 10}', '명초 줄기를 꼬아 삼은 미투리. 명소에서 캘 때 명소 재료가 가끔 하나 더 나온다.'),
  ('s_mz_stone', '{"mz_extra_pct": 10}', '바닥에 명석 징을 박은 장화. 명소에서 캘 때 명소 재료가 가끔 하나 더 나온다.'),
  ('h_mzl_herb', '{}', '등불 서린 명초로 물들인 관이다.'),
  ('k_mzl_wood', '{"mz_soil_pct": 20}', '등불 서린 명목으로 깎은 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.'),
  ('n_mzl_night', '{"mz_j_all": 10}', '등불 서린 명초와 별 기록 동판을 꿴 노리개다. 어느 명소에서든 「…의 정」을 더 잘 가려낸다.'),
  ('m_mzl_stone', '{"mz_n_pct": 2}', null),
  ('s_mzl_wood', '{"mz_extra_pct": 15}', '등불 서린 명목 껍질을 꼬아 삼은 짚신이다. 명소에서 캘 때 명소 재료가 가끔 하나 더 나온다.'),
  ('k_mzf_wood', '{"mz_soil_pct": 30}', null),
  ('n_mzf', '{"mz_j_all": 10}', null);

update public.world_item_catalog i set
  equipment_traits = (select coalesce(jsonb_object_agg(k, v), '{}'::jsonb) from jsonb_each(i.equipment_traits) e(k, v) where k not like 'mz\_%') || a.fx,
  description = coalesce(a.descr, i.description)
  from yh_acc a where i.item_id = a.id;

create temp table yh_mzmap(old text primary key, new text, slot text, tier int, repl text);
insert into yh_mzmap(old, new, slot, tier)
select i.item_id,
       case when i.category = 'armor' then (array['k_mz_wood', 'k_mzl_wood', 'k_mzf_wood'])[i.tier - 6]
            else (array['n_mz_herb', 'n_mzl_night', 'n_mzf'])[i.tier - 6] end,
       i.category, i.tier
  from public.world_item_catalog i
 where i.base_item_id is null and i.category in ('armor', 'weapon')
   and exists (select 1 from jsonb_object_keys(i.equipment_traits) k where k like 'mz\_%');

update yh_mzmap m set repl = (select a.item_id from public.world_item_catalog a, public.world_item_catalog o
   where o.item_id = m.old and a.category = 'armor' and a.tier = m.tier and a.base_item_id is null
     and a.equipment_traits ->> 'armor_line' = o.equipment_traits ->> 'armor_line' and a.equipment_traits ->> 'armor_form' = 'a')
 where m.slot = 'armor';
update yh_mzmap m set repl = (select a.item_id from public.world_item_catalog a, public.world_item_catalog o
   where o.item_id = m.old and a.category = 'weapon' and a.tier = m.tier and a.base_item_id is null and a.item_id <> o.item_id
     and a.equipment_traits -> 'jobs' = o.equipment_traits -> 'jobs'
     and (a.equipment_traits - 'hk' - 'ammo') = (select jsonb_object_agg(k, v) from jsonb_each(o.equipment_traits) e(k, v) where k not like 'mz\_%' and k not in ('hk', 'ammo'))
   order by a.item_id limit 1)
 where m.slot = 'weapon';
do $c$ begin
  if (select count(*) from yh_mzmap) <> 45 or exists (select 1 from yh_mzmap where repl is null or new is null) then
    raise exception 'mz map: % rows, missing %', (select count(*) from yh_mzmap), (select string_agg(old, ',') from yh_mzmap where repl is null or new is null);
  end if;
end $c$;

create temp table yh_mz(id text primary key, new text, slot text, repl text);
insert into yh_mz select old || h.s, new || h.s, slot, repl || h.s from yh_mzmap cross join (values (''), ('_hq')) h(s);
insert into yh_mz values ('ar_box_mz7', 'k_mz_wood', 'box', null), ('ar_box_mz7_hq', 'k_mz_wood_hq', 'box', null),
  ('ar_box_mz8', 'k_mzl_wood', 'box', null), ('ar_box_mz8_hq', 'k_mzl_wood_hq', 'box', null);

create temp table yh_eq as
select e.owner_id, e.slot, e.item_id as old, m.new, m.repl,
  (coalesce((select sum(case when x.value ~ '^[0-9]+$' then x.value::int else 0 end) from jsonb_each_text(c.inventory) x
     join public.world_item_catalog ic on ic.item_id = x.key where ic.category = e.slot
       and (ic.equipment_traits -> 'jobs' is null or ic.equipment_traits -> 'jobs' ? c.job_key)), 0) - 1) = 0 as give_repl
  from public.world_character_equipment e
  join yh_mz m on m.id = e.item_id
  join public.world_characters c on c.owner_id = e.owner_id
 where e.slot in ('armor', 'weapon');

create temp table yh_who as
select distinct owner_id from (
  select c.owner_id from public.world_characters c, jsonb_object_keys(c.inventory) k where k in (select id from yh_mz)
  union all select s.owner_id from public.world_storage s, jsonb_object_keys(s.items) k where k in (select id from yh_mz)
  union all select o.owner_id from public.world_overflow_items o where o.item_id in (select id from yh_mz)
  union all select l.recipient_id from public.world_letters l, jsonb_object_keys(coalesce(l.items, '{}'::jsonb)) k where l.claimed_at is null and k in (select id from yh_mz)
  union all select t.seller_id from public.world_trade_offers t where t.status = 'open' and t.item_id in (select id from yh_mz)) s;

update public.world_gear_enhance g set item_id = q.repl
  from yh_eq q where g.owner_id = q.owner_id and g.item_id = q.old and q.give_repl and q.slot = 'weapon'
   and not exists (select 1 from public.world_gear_enhance g2 where g2.owner_id = q.owner_id and g2.item_id = q.repl);

delete from public.world_item_durability d using yh_mz m where d.item_id = m.id;

update public.world_character_equipment e set item_id = q.repl, equipped_at = now()
  from yh_eq q where e.owner_id = q.owner_id and e.slot = q.slot and q.give_repl;
delete from public.world_character_equipment e using yh_eq q where e.owner_id = q.owner_id and e.slot = q.slot and not q.give_repl;

update public.world_characters c set inventory = c.inventory || jsonb_build_object(q.repl, coalesce((c.inventory ->> q.repl)::int, 0) + 1)
  from yh_eq q where c.owner_id = q.owner_id and q.give_repl;

create or replace function pg_temp.yh_swap(p_items jsonb) returns jsonb language sql as $f$
  select coalesce(jsonb_object_agg(k, v), '{}'::jsonb) from (
    select coalesce(m.new, x.key) as k, sum(x.value::int) as v
      from jsonb_each_text(coalesce(p_items, '{}'::jsonb)) x left join yh_mz m on m.id = x.key
     where x.value ~ '^-?[0-9]+$'
     group by 1) s where v > 0
$f$;

update public.world_characters c set inventory = pg_temp.yh_swap(c.inventory)
 where exists (select 1 from jsonb_object_keys(c.inventory) k join yh_mz m on m.id = k);
update public.world_storage s set items = pg_temp.yh_swap(s.items)
 where exists (select 1 from jsonb_object_keys(s.items) k join yh_mz m on m.id = k);
update public.world_letters l set items = pg_temp.yh_swap(l.items)
 where l.claimed_at is null and l.items is not null and exists (select 1 from jsonb_object_keys(l.items) k join yh_mz m on m.id = k);

create temp table yh_of as
select o.owner_id, m.new, sum(o.qty) qty, min(o.source) source, min(o.created_at) created_at
  from public.world_overflow_items o join yh_mz m on m.id = o.item_id group by 1, 2;
delete from public.world_overflow_items o using yh_mz m where m.id = o.item_id;
insert into public.world_overflow_items(owner_id, item_id, qty, source, created_at)
select owner_id, new, qty, source, created_at from yh_of;

update public.world_trade_offers o set item_id = m.new from yh_mz m where o.item_id = m.id and o.status = 'open';
update public.world_direct_trades d set status = 'cancelled', responded_at = now()
 where d.status = 'pending' and exists (select 1 from yh_mz m where d.give_items ? m.id or d.want_items ? m.id);

create temp table yh_lk as
select l.owner_id, m.new, sum(coalesce(l.qty, 1)) qty from public.world_item_locks l join yh_mz m on m.id = l.item_id group by 1, 2;
delete from public.world_item_locks l using yh_mz m where m.id = l.item_id;
insert into public.world_item_locks(owner_id, item_id, qty)
select owner_id, new, qty from yh_lk
on conflict (owner_id, item_id) do update set qty = public.world_item_locks.qty + excluded.qty;

update public.world_gear_sets g set items = (select coalesce(jsonb_object_agg(x.key,
    coalesce((select q.repl from yh_eq q where q.owner_id = g.owner_id and q.old = x.value and q.give_repl), x.value)), '{}'::jsonb)
  from jsonb_each_text(g.items) x
 where x.value not in (select id from yh_mz) or exists (select 1 from yh_eq q where q.owner_id = g.owner_id and q.old = x.value and q.give_repl))
 where exists (select 1 from jsonb_each_text(g.items) x join yh_mz m on m.id = x.value);

delete from public.world_item_acquired a using yh_mz m where a.item_id = m.id;

delete from public.world_gear_drops d using yh_mz m where d.item_id = m.id;
delete from public.world_crafting_recipes r using yh_mzmap m where r.output_item = m.old;

select pg_temp.yh_sub('public.world_armor_rules()', array[
  $a$"mz_fx": {"7": {"mz_soil_pct": 10}, "8": {"mz_soil_pct": 20}, "9": {"mz_soil_pct": 30}}, $a$, ''
]);
select pg_temp.yh_sub('public.world_meisho_rules()', array[
  $a$"mz_extra": "명소 재료 덤", $a$, $a$"mz_extra": "명소 재료 덤", "mz_extra_pct": "명소 재료가 하나 더 나올 확률", $a$
]);
select pg_temp.yh_sub('public.world_meisho_dig(text)', array[
  $a$  ex := least((ru ->> 'extra_cap')::int, floor(public.world_meisho_gear(uid, 'mz_extra'))::int);$a$,
  $a$  ex := least((ru ->> 'extra_cap')::int, floor(public.world_meisho_gear(uid, 'mz_extra'))::int
    + case when random() * 100 < public.world_meisho_gear(uid, 'mz_extra_pct') then 1 else 0 end);$a$
]);

insert into public.world_notifications(user_id, kind, title, content, payload)
select w.owner_id, 'guide', '명장 무기·방어구가 명장 장신구로 바뀌었습니다',
  '명소 효과는 이제 직업과 상관없이 낄 수 있는 명장 장신구에만 붙습니다. 가지고 있던 명장 방어구는 같은 단계 명장 탈(비장고가 열릴 확률)로, 명장 무기는 같은 단계 명장 노리개(「…의 정」 확률)로 바뀌었습니다(우수품은 우수품으로).'
  || case when exists (select 1 from yh_eq q where q.owner_id = w.owner_id and q.give_repl)
       then ' 끼고 있던 명장 무기·방어구 대신 쓸 것이 가방에 없어, 수치가 같은 단계 일반 장비를 끼워 드렸습니다(무기에 강화가 있었다면 그 무기로 옮겼습니다).' else '' end,
  jsonb_build_object('tip', 'mz_move')
  from yh_who w;

update public.world_patch_notes set body = body || $pn$
- [명장 장비] 명소 효과를 직업과 상관없이 낄 수 있는 명장 장신구로 모았습니다. 탈 = 비장고가 열릴 확률, 노리개 = 「…의 정」 확률, 호신부 = 「이름 서린」 확률, 신 = 명소 재료가 하나 더 나올 확률(7단계 10%·8단계 15%, 옛 「하나 더」를 확률로 바꿈), 관모는 명소 효과가 없습니다.
- [명장 장비] 명장 무기·방어구는 없앴습니다. 가지고 있던 것은 같은 단계 명장 탈(방어구)·명장 노리개(무기)로 바뀌었고, 끼고 있었는데 가방에 대신 쓸 무기·방어구가 없으면 수치가 같은 단계 일반 장비를 끼워 드렸습니다(무기 강화도 옮김).
- [명장 장비] 9단계 명장 탈 「흐름 서린 명목 탈」·명장 노리개 「흐름 서린 명소 노리개」(명초 또는 명석으로)를 달맞이성에서 만들 수 있습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261207100000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
