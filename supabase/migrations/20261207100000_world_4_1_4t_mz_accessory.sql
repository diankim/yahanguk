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
  public.world_trade_offers, public.world_direct_trades, public.world_item_acquired in access exclusive mode;

create temp table yh_new(id text primary key, name text, slot text, tier int, mat text, fx jsonb, descr text);
insert into yh_new values
  ('k_mz_stone', '명석 탈', 'mask', 7, 'stone', '{"trait": "탈", "presence": -70, "encounter_pct": -22, "mz_soil_pct": 10}',
   '명석을 갈아 붙인 탈. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.'),
  ('k_mz_herb', '명초 탈', 'mask', 7, 'herb', '{"trait": "탈", "presence": -70, "encounter_pct": -22, "mz_soil_pct": 10}',
   '명초 섬유를 겹쳐 굳힌 탈. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.'),
  ('k_mzl_stone', '등불 서린 명석 탈', 'mask', 8, 'stone', '{"trait": "탈", "presence": -75, "encounter_pct": -24, "mz_soil_pct": 20}',
   '등불 서린 명석을 갈아 붙인 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.'),
  ('k_mzl_herb', '등불 서린 명초 탈', 'mask', 8, 'herb', '{"trait": "탈", "presence": -75, "encounter_pct": -24, "mz_soil_pct": 20}',
   '등불 서린 명초 섬유를 겹쳐 굳힌 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.'),
  ('k_mzf_stone', '흐름 서린 명석 탈', 'mask', 9, 'stone', '{"trait": "탈", "presence": -80, "encounter_pct": -26, "mz_soil_pct": 30}',
   '흐름 서린 명석을 갈아 붙인 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.'),
  ('k_mzf_wood', '흐름 서린 명목 탈', 'mask', 9, 'wood', '{"trait": "탈", "presence": -80, "encounter_pct": -26, "mz_soil_pct": 30}',
   '흐름 서린 명목으로 깎은 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.'),
  ('k_mzf_herb', '흐름 서린 명초 탈', 'mask', 9, 'herb', '{"trait": "탈", "presence": -80, "encounter_pct": -26, "mz_soil_pct": 30}',
   '흐름 서린 명초 섬유를 겹쳐 굳힌 탈이다. 쓰고 비장도를 펼치면 비장고를 가리키는 자리가 더 잘 보인다.'),
  ('n_mzw_stone', '명석 구슬 노리개', 'norigae', 7, 'stone', '{"trait": "노리개", "rare_loot_pct": 22, "mz_j_stone": 10}',
   '명석을 깎은 구슬을 꿴 노리개. 명석 명소에서 「명석의 정」을 더 잘 가려낸다.'),
  ('n_mzw_wood', '명목 패 노리개', 'norigae', 7, 'wood', '{"trait": "노리개", "rare_loot_pct": 22, "mz_j_wood": 10}',
   '명목을 얇게 깎은 패를 단 노리개. 명목 명소에서 「명목의 정」을 더 잘 가려낸다.'),
  ('n_mzw_herb', '명초 술 노리개', 'norigae', 7, 'herb', '{"trait": "노리개", "rare_loot_pct": 22, "mz_j_herb": 10}',
   '명초 실로 술을 드리운 노리개. 명초 명소에서 「명초의 정」을 더 잘 가려낸다.'),
  ('n_mzlw_stone', '등불 서린 명석 구슬 노리개', 'norigae', 8, 'stone', '{"trait": "노리개", "rare_loot_pct": 24, "mz_j_stone": 10}',
   '등불 서린 명석 구슬을 꿴 노리개다. 명석 명소에서 「명석의 정」을 더 잘 가려낸다.'),
  ('n_mzlw_wood', '등불 서린 명목 패 노리개', 'norigae', 8, 'wood', '{"trait": "노리개", "rare_loot_pct": 24, "mz_j_wood": 10}',
   '등불 서린 명목 패를 단 노리개다. 명목 명소에서 「명목의 정」을 더 잘 가려낸다.'),
  ('n_mzlw_herb', '등불 서린 명초 술 노리개', 'norigae', 8, 'herb', '{"trait": "노리개", "rare_loot_pct": 24, "mz_j_herb": 10}',
   '등불 서린 명초 실로 술을 드리운 노리개다. 명초 명소에서 「명초의 정」을 더 잘 가려낸다.'),
  ('n_mzfw_stone', '흐름 서린 명석 구슬 노리개', 'norigae', 9, 'stone', '{"trait": "노리개", "rare_loot_pct": 26, "mz_j_stone": 10}',
   '흐름 서린 명석 구슬을 꿴 노리개다. 명석 명소에서 「명석의 정」을 더 잘 가려낸다.'),
  ('n_mzfw_wood', '흐름 서린 명목 패 노리개', 'norigae', 9, 'wood', '{"trait": "노리개", "rare_loot_pct": 26, "mz_j_wood": 10}',
   '흐름 서린 명목 패를 단 노리개다. 명목 명소에서 「명목의 정」을 더 잘 가려낸다.'),
  ('n_mzfw_herb', '흐름 서린 명초 술 노리개', 'norigae', 9, 'herb', '{"trait": "노리개", "rare_loot_pct": 26, "mz_j_herb": 10}',
   '흐름 서린 명초 실로 술을 드리운 노리개다. 명초 명소에서 「명초의 정」을 더 잘 가려낸다.');

do $c$ begin
  if exists (select 1 from public.world_item_catalog i join yh_new n on i.item_id = n.id or i.item_name = n.name) then
    raise exception 'mz new item clash: %', (select string_agg(n.id, ',') from public.world_item_catalog i join yh_new n on i.item_id = n.id or i.item_name = n.name);
  end if;
end $c$;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, stack_size, tradeable, minimum_level,
  required_stats, equipment_traits, reference_price, quality_grade)
select n.id, n.name, n.slot, n.tier, n.descr, false, 1, true, (array[42, 47, 53])[n.tier - 6], '{}'::jsonb, n.fx, 0, 0 from yh_new n;

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, stack_size, tradeable, minimum_level,
  required_stats, equipment_traits, reference_price, quality_grade, base_item_id)
select b.item_id || '_hq', b.item_name || ' (우수)', b.category, b.tier, b.description || ' ' || public.world_item_hq_note(b.item_id, b.category),
  false, 1, true, b.minimum_level, '{}'::jsonb, public.world_item_hq_traits(b.equipment_traits), 0, 1, b.item_id
  from public.world_item_catalog b where b.item_id in (select id from yh_new);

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
  ('s_mzl_wood', '{"mz_extra_pct": 15}', '등불 서린 명목 껍질을 꼬아 삼은 짚신이다. 명소에서 캘 때 명소 재료가 가끔 하나 더 나온다.');

update public.world_item_catalog i set
  equipment_traits = (select coalesce(jsonb_object_agg(k, v), '{}'::jsonb) from jsonb_each(i.equipment_traits) e(k, v) where k not like 'mz\_%') || a.fx,
  description = coalesce(a.descr, i.description)
  from yh_acc a where i.item_id = a.id;

create or replace function pg_temp.yh_mat(p_ing jsonb) returns text language sql as $f$
  select m from (select substring(x.key from '^mz_(stone|wood|herb)') m, sum(x.value::int) q
    from jsonb_each_text(p_ing) x where x.key ~ '^mz_(stone|wood|herb)' group by 1) s order by q desc, m limit 1
$f$;

create temp table yh_tgt as select id, name, slot, tier, mat from yh_new;
insert into yh_tgt values ('k_mz_wood', '명목 탈', 'mask', 7, 'wood'), ('k_mzl_wood', '등불 서린 명목 탈', 'mask', 8, 'wood');

create temp table yh_mzmap(old text primary key, new text, slot text, tier int, repl text);
insert into yh_mzmap(old, new, slot, tier)
select i.item_id, n.id, i.category, i.tier
  from public.world_item_catalog i
  left join public.world_crafting_recipes r on r.output_item = i.item_id
  join yh_tgt n on n.tier = i.tier
       and n.slot = case i.category when 'armor' then 'mask' else 'norigae' end
       and n.mat = coalesce(case when i.item_name like '%명석%' then 'stone' when i.item_name like '%명목%' then 'wood' when i.item_name like '%명초%' then 'herb' end,
                            pg_temp.yh_mat(r.ingredients))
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

create temp table yh_rc as
select r.recipe_id, n.id as out, n.name,
       row_number() over (partition by n.id, r.ingredients order by r.recipe_id) as dup,
       dense_rank() over (partition by n.id order by r.ingredients::text) as k
  from public.world_crafting_recipes r
  join public.world_item_catalog i on i.item_id = r.output_item
  join yh_tgt n on n.tier = i.tier and n.slot = case i.category when 'armor' then 'mask' else 'norigae' end and n.mat = pg_temp.yh_mat(r.ingredients)
 where r.output_item in (select old from yh_mzmap);
do $c$ begin
  if (select count(*) from yh_rc) <> 45 or exists (select 1 from yh_new n where n.slot = 'norigae' and not exists (select 1 from yh_rc c where c.out = n.id)) then
    raise exception 'mz recipes: % rows', (select count(*) from yh_rc);
  end if;
end $c$;
delete from public.world_crafting_recipes r using yh_rc c where c.recipe_id = r.recipe_id and c.dup > 1;
update public.world_crafting_recipes r set output_item = c.out,
  recipe_name = c.name || ' 만들기' || case when c.k > 1 or exists (select 1 from public.world_crafting_recipes o where o.output_item = c.out and o.recipe_id not in (select recipe_id from yh_rc))
      then '(' || (select ic.item_name from jsonb_each_text(r.ingredients) x join public.world_item_catalog ic on ic.item_id = x.key
                    where x.key !~ '^(mz_|flow_essence|lamp_wick_core|drifting_name_thread)' order by x.value::int desc, x.key limit 1) || ')' else '' end,
  description = c.name || '을(를) 만든다.'
  from yh_rc c where c.recipe_id = r.recipe_id and c.dup = 1;

update public.world_item_catalog i set reference_price = greatest(
    ceil(1.2 * (select min(t.v) from (select sum(m.reference_price * (x.value)::int) v from public.world_crafting_recipes cr, jsonb_each_text(cr.ingredients) x
      join public.world_item_catalog m on m.item_id = x.key where cr.output_item = i.item_id group by cr.recipe_id) t)),
    ceil(1.15 * (select max(f.reference_price) from public.world_item_catalog f where f.tier = i.tier - 1 and f.category = i.category and f.base_item_id is null)))
 where i.item_id in (select id from yh_new);
do $c$ begin
  if exists (select 1 from public.world_item_catalog i join yh_new n on n.id = i.item_id where coalesce(i.reference_price, 0) <= 0) then
    raise exception 'mz price missing';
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

create temp table yh_enh as
select g.owner_id, m.repl, g.level,
       exists (select 1 from yh_eq q where q.owner_id = g.owner_id and q.old = g.item_id and q.give_repl) as worn
  from public.world_gear_enhance g join yh_mz m on m.id = g.item_id
 where m.slot = 'weapon' and g.level > 0;
select public.world_letter_spill(s.owner_id, s.items)
  from (select owner_id, jsonb_object_agg(repl, n) items from (select owner_id, repl, count(*) n from yh_enh where not worn group by 1, 2) t group by 1) s;
insert into public.world_gear_enhance(owner_id, item_id, level)
select owner_id, repl, max(level) from yh_enh group by 1, 2
on conflict (owner_id, item_id) do update set level = greatest(public.world_gear_enhance.level, excluded.level), updated_at = now();
delete from public.world_gear_enhance g using yh_mz m where m.id = g.item_id;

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
  '명소 효과는 이제 직업과 상관없이 낄 수 있는 명장 장신구에만 붙습니다. 가지고 있던 명장 방어구는 같은 단계·같은 재료(명석·명목·명초)의 명장 탈(비장고가 열릴 확률)로, 명장 무기는 같은 단계·같은 재료의 명장 노리개(그 재료의 「…의 정」 확률)로 바뀌었습니다(우수품은 우수품으로). 옛 제작법도 같은 재료로 그 장신구를 만드는 제작법이 되었습니다.'
  || case when exists (select 1 from yh_eq q where q.owner_id = w.owner_id and q.give_repl)
       then ' 끼고 있던 명장 무기·방어구 대신 쓸 것이 가방에 없어, 수치가 같은 단계 일반 장비를 끼워 드렸습니다(무기에 강화가 있었다면 그 무기로 옮겼습니다).' else '' end
  || case when exists (select 1 from yh_enh e where e.owner_id = w.owner_id and not e.worn)
       then ' 강화해 둔 명장 무기 대신, 수치가 같은 단계 일반 무기를 강화 그대로 창고에 넣어 드렸습니다.' else '' end,
  jsonb_build_object('tip', 'mz_move')
  from yh_who w;

update public.world_patch_notes set body = body || $pn$
- [명장 장비] 명소 효과를 명장 장신구로 옮겼습니다. 무기·방어구는 직업마다 갈래가 나뉘어 있어, 직업을 바꾸면 명장 장비를 낄 수 없게 되고 그동안 모은 명소 효과도 함께 잃었습니다. 효과를 무기·방어구에 그대로 두려면 열 직업 갈래마다, 단계마다 명장 장비를 따로 만들어야 해서 갈래가 끝없이 늘어납니다. 장신구는 어느 직업이든 낄 수 있으므로, 앞으로 명소 효과는 명장 장신구에만 붙습니다.
  - 명장 방어구는 같은 단계·같은 재료(명석·명목·명초)의 명장 탈(비장고가 열릴 확률)로 바뀌었습니다.
  - 명장 무기는 같은 단계·같은 재료의 명장 노리개(그 재료의 「…의 정」 확률)로 바뀌었습니다. 우수품은 우수품으로 바뀝니다.
  - 옛 제작법은 재료를 그대로 둔 채 그 장신구를 만드는 제작법이 되었습니다.
  - 끼고 있던 명장 무기·방어구를 대신할 장비가 가방에 없으면, 수치가 같은 단계 일반 장비를 끼워 드렸습니다. 무기 강화도 그 무기로 옮겼습니다.
  - 강화해 둔 명장 무기를 끼지 않았거나 대신할 무기가 있었다면, 수치가 같은 단계 일반 무기를 강화 그대로 창고에 넣어 드렸습니다.
  - 장신구는 칸마다 명소 효과 하나만 맡습니다. 탈은 비장고, 노리개는 「…의 정」, 호신부는 「이름 서린」, 신은 명소 재료가 하나 더 나올 확률(7단계 10%·8단계 15%, 옛 「하나 더」를 바꿈)이고, 관모에는 명소 효과가 없습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261207100000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
