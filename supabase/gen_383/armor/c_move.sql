create temp table yh_am as
select x.id, x.t, x.line, x.form, x.box from jsonb_to_recordset(:'amap'::jsonb) as x(id text, t int, line text, form text, box text);
create temp table yh_jl(job text primary key, line text);
insert into yh_jl values ('artificer', 'guard'), ('bloodknight', 'guard'), ('spearman', 'blade'), ('analyst', 'blade'), ('exorcist', 'ward'),
  ('sealmaster', 'ward'), ('medic', 'mend'), ('formation', 'mend'), ('scout', 'bow'), ('tamer', 'bow');

create temp table yh_ab as
select a.id || h.s as id, a.box || h.s as box from yh_am a cross join (values (''), ('_hq')) h(s);

create temp table yh_eqmove as
select e.owner_id, e.item_id as old_id, n.id || case when e.item_id like '%\_hq' then '_hq' else '' end as new_id
  from public.world_character_equipment e
  join public.world_characters c on c.owner_id = e.owner_id
  join yh_jl j on j.job = c.job_key
  join yh_am a on a.id = public.world_item_base(e.item_id)
  join yh_am n on n.t = a.t and n.line = j.line and n.form = case when a.form = 'mz' then 'mz' else 'a' end
 where e.slot = 'armor' and a.line <> j.line;

delete from public.world_item_durability d using yh_eqmove m where d.owner_id = m.owner_id and d.item_id = m.new_id;
update public.world_item_durability d set item_id = m.new_id from yh_eqmove m where d.owner_id = m.owner_id and d.item_id = m.old_id;
update public.world_character_equipment e set item_id = m.new_id from yh_eqmove m where e.owner_id = m.owner_id and e.slot = 'armor';
update public.world_characters c set inventory = jsonb_strip_nulls(c.inventory
    || jsonb_build_object(m.old_id, nullif(greatest(0, coalesce((c.inventory ->> m.old_id)::int, 0) - 1), 0))
    || jsonb_build_object(m.new_id, coalesce((c.inventory ->> m.new_id)::int, 0) + 1))
  from yh_eqmove m where c.owner_id = m.owner_id;

create or replace function pg_temp.yh_boxed(p_items jsonb, p_keep text) returns jsonb language sql as $f$
  select coalesce(jsonb_object_agg(k, v), '{}'::jsonb) from (
    select coalesce(b.box, x.key) as k, sum(case when b.box is null then x.value::int else x.value::int - case when x.key = p_keep then 1 else 0 end end) as v
      from jsonb_each_text(coalesce(p_items, '{}'::jsonb)) x left join yh_ab b on b.id = x.key
     where x.value ~ '^-?[0-9]+$'
     group by 1
    union all
    select p_keep, 1 where p_keep is not null and exists (select 1 from yh_ab b where b.id = p_keep) and coalesce((p_items ->> p_keep)::int, 0) > 0
  ) s where v > 0
$f$;

create temp table yh_inv_before as select owner_id, inventory from public.world_characters;
update public.world_characters c set inventory = pg_temp.yh_boxed(c.inventory,
    (select e.item_id from public.world_character_equipment e where e.owner_id = c.owner_id and e.slot = 'armor'))
 where exists (select 1 from jsonb_object_keys(c.inventory) k join yh_ab b on b.id = k);
update public.world_storage s set items = pg_temp.yh_boxed(s.items, null)
 where exists (select 1 from jsonb_object_keys(s.items) k join yh_ab b on b.id = k);
update public.world_letters l set items = pg_temp.yh_boxed(l.items, null)
 where l.claimed_at is null and l.items is not null and exists (select 1 from jsonb_object_keys(l.items) k join yh_ab b on b.id = k);

create temp table yh_of as
select o.owner_id, b.box, sum(o.qty) qty, min(o.source) source, min(o.created_at) created_at
  from public.world_overflow_items o join yh_ab b on b.id = o.item_id group by 1, 2;
delete from public.world_overflow_items o using yh_ab b where b.id = o.item_id;
insert into public.world_overflow_items(owner_id, item_id, qty, source, created_at)
select owner_id, box, qty, source, created_at from yh_of;

update public.world_trade_offers o set item_id = b.box from yh_ab b where o.item_id = b.id and o.status = 'open';
update public.world_direct_trades d set status = 'cancelled', responded_at = now()
 where d.status = 'pending' and exists (
   select 1 from yh_ab b where d.give_items ? b.id or d.want_items ? b.id);

create temp table yh_lk as
select l.owner_id, b.box, sum(coalesce(l.qty, 1)) qty from public.world_item_locks l join yh_ab b on b.id = l.item_id group by 1, 2;
delete from public.world_item_locks l using yh_ab b where b.id = l.item_id;
insert into public.world_item_locks(owner_id, item_id, qty)
select owner_id, box, qty from yh_lk
on conflict (owner_id, item_id) do update set qty = public.world_item_locks.qty + excluded.qty;

delete from public.world_item_durability d using yh_ab b where b.id = d.item_id
  and not exists (select 1 from public.world_character_equipment e where e.owner_id = d.owner_id and e.item_id = d.item_id);

insert into public.world_notifications(user_id, kind, title, content, payload)
select distinct c.owner_id, 'guide', '방어구가 직업 갈래로 나뉘었습니다',
  '입고 있던 방어구는 지금 직업이 입는 같은 단계 방어구로 바뀌었고(우수품·내구도 그대로), 가방·창고·서신·짐 보따리·거래소에 있던 방어구는 같은 단계 「방어구 상자」로 바뀌었습니다. 상자를 열면 지금 직업이 입는 두 벌 가운데 하나를 골라 받습니다.',
  jsonb_build_object('tip', 'armor_line')
  from public.world_characters c
 where exists (select 1 from yh_eqmove m where m.owner_id = c.owner_id)
    or exists (select 1 from yh_inv_before b, jsonb_object_keys(b.inventory) k join yh_ab a on a.id = k where b.owner_id = c.owner_id)
    or exists (select 1 from public.world_storage s, jsonb_object_keys(s.items) k join yh_ab a on a.box = k where s.owner_id = c.owner_id);
