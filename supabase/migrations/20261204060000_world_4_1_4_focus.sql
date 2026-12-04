create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;

create table if not exists public.world_gather_focus (
  owner_id uuid primary key references auth.users(id) on delete cascade,
  item_id text not null,
  line text not null,
  left_n int not null default 0,
  day date not null,
  used int not null default 0,
  set_at timestamptz not null default now()
);
alter table public.world_gather_focus enable row level security;
revoke all on public.world_gather_focus from public, anon, authenticated;

create or replace function public.world_gather_focus_rules()
 returns jsonb
 language plpgsql
 immutable
 set search_path to ''
as $function$ begin return '{"name": "눈도장", "n": 30, "day": 3, "mul": 2, "solo_mul": 1.3, "grades": {"common": {"rank": 10, "gil": 100}, "uncommon": {"rank": 24, "gil": 300}, "rare": {"rank": 38, "gil": 800}}}'::jsonb; end $function$;
select pg_temp.yh_share('public.world_gather_focus_rules()');
grant execute on function public.world_gather_focus_rules() to authenticated;

create or replace function public.world_gather_focus_list(p_uid uuid)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare r jsonb := public.world_gather_focus_rules(); sp jsonb;
begin
  select c.skill_progress into sp from public.world_characters c where c.owner_id = p_uid;
  return (with g as (
      select gc.item_id, bool_or(s.category in ('ore', 'relics')) as mine
        from public.world_gather_counts gc
        join public.world_gathering_spots s on s.active and gc.item_id = any (s.loot_items)
       where gc.owner_id = p_uid and gc.n > 0 and not gc.mz
       group by gc.item_id),
    a as (
      select g.item_id as id, 'gather' as kind, case when g.mine then 'mining' else 'foraging' end as line, i.rarity, i.item_name as name
        from g join public.world_item_catalog i on i.item_id = g.item_id
      union all
      select l.fish_id, 'fish', 'fishing', s.rarity, s.fish_name
        from public.world_fish_log l join public.world_fish_species s on s.fish_id = l.fish_id
       where l.owner_id = p_uid and s.active and not s.named)
    select coalesce(jsonb_agg(jsonb_build_object('id', a.id, 'name', a.name, 'kind', a.kind, 'line', a.line, 'grade', a.rarity,
        'need', (r -> 'grades' -> a.rarity ->> 'rank')::int, 'gil', (r -> 'grades' -> a.rarity ->> 'gil')::int,
        'rank', coalesce((sp -> a.line ->> 'rank')::int, 1),
        'ok', coalesce((sp -> a.line ->> 'rank')::int, 1) >= (r -> 'grades' -> a.rarity ->> 'rank')::int)
        order by a.kind, a.line, a.name), '[]'::jsonb)
      from a where r -> 'grades' ? a.rarity);
end $function$;
select pg_temp.yh_share('public.world_gather_focus_list(uuid)');

create or replace function public.world_gather_focus_brief(p_uid uuid)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare f public.world_gather_focus%rowtype;
begin
  select * into f from public.world_gather_focus where owner_id = p_uid;
  if not found then return jsonb_build_object('l', 0, 'd', (public.world_gather_focus_rules() ->> 'day')::int, 'dm', (public.world_gather_focus_rules() ->> 'day')::int); end if;
  return jsonb_build_object('i', case when f.left_n > 0 then f.item_id end,
    'n', case when f.left_n > 0 then coalesce((select item_name from public.world_item_catalog where item_id = f.item_id), f.item_id) end,
    'l', greatest(f.left_n, 0), 'line', f.line, 'dm', (public.world_gather_focus_rules() ->> 'day')::int,
    'd', greatest(0, (public.world_gather_focus_rules() ->> 'day')::int - case when f.day = (now() at time zone 'Asia/Seoul')::date then f.used else 0 end));
end $function$;
select pg_temp.yh_share('public.world_gather_focus_brief(uuid)');

create or replace function public.world_gather_focus_view()
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid(); f public.world_gather_focus%rowtype; r jsonb := public.world_gather_focus_rules();
  today date := (now() at time zone 'Asia/Seoul')::date; used int := 0;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into f from public.world_gather_focus where owner_id = uid;
  if found and f.day = today then used := f.used; end if;
  return jsonb_build_object('rules', r, 'cur', case when found and f.left_n > 0 then public.world_gather_focus_brief(uid) end, 'used', used,
    'day_left', greatest(0, (r ->> 'day')::int - used), 'list', public.world_gather_focus_list(uid));
end $function$;
revoke all on function public.world_gather_focus_view() from public, anon;
grant execute on function public.world_gather_focus_view() to authenticated;

create or replace function public.world_gather_focus_set(p_item text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; f public.world_gather_focus%rowtype; e jsonb;
  r jsonb := public.world_gather_focus_rules(); today date := (now() at time zone 'Asia/Seoul')::date; used int := 0; cost int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  select * into c from public.world_characters where owner_id = uid for update;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  select x into e from jsonb_array_elements(public.world_gather_focus_list(uid)) x where x ->> 'id' = p_item;
  if e is null then raise exception '직접 거둔 범품·양품·진품 채집물이나 낚은 물고기만 고를 수 있습니다.'; end if;
  if not (e ->> 'ok')::boolean then
    raise exception '%', format('%s은(는) %s %s단계부터 고를 수 있습니다(지금 %s단계).', e ->> 'name', public.world_line_name(e ->> 'line'), e ->> 'need', e ->> 'rank')
      using hint = 'focus_rank'; end if;
  select * into f from public.world_gather_focus where owner_id = uid for update;
  if found and f.day = today then used := f.used; end if;
  if used >= (r ->> 'day')::int then
    raise exception '%', format('%s은(는) 하루 %s번까지 찍을 수 있습니다. 내일 다시 찍으세요.', r ->> 'name', r ->> 'day') using hint = 'focus_day'; end if;
  cost := (e ->> 'gil')::int;
  if c.gil < cost then raise exception '전이 모자랍니다(%전 필요).', cost using hint = 'gil'; end if;
  update public.world_characters set gil = gil - cost, updated_at = now() where owner_id = uid;
  insert into public.world_economy_ledger(owner_id, action, currency_delta, sink, details)
  values (uid, 'gather_focus', -cost, true, jsonb_build_object('item', p_item, 'grade', e ->> 'grade'));
  insert into public.world_gather_focus(owner_id, item_id, line, left_n, day, used, set_at)
  values (uid, p_item, e ->> 'line', (r ->> 'n')::int, today, used + 1, now())
  on conflict (owner_id) do update set item_id = excluded.item_id, line = excluded.line, left_n = excluded.left_n,
    day = excluded.day, used = excluded.used, set_at = excluded.set_at;
  return jsonb_build_object('ok', true, 'cost', cost, 'gil', c.gil - cost, 'focus', public.world_gather_focus_brief(uid),
    'day_left', greatest(0, (r ->> 'day')::int - used - 1),
    'content', format('%s에 %s을(를) 찍었습니다. 앞으로 %s번 채집·낚시하는 동안 더 잘 나옵니다.', e ->> 'name', r ->> 'name', r ->> 'n'));
end $function$;
revoke all on function public.world_gather_focus_set(text) from public, anon;
grant execute on function public.world_gather_focus_set(text) to authenticated;

create or replace function public.world_gather_focus_item(p_uid uuid)
 returns text
 language plpgsql
 stable security definer
 set search_path to ''
as $function$ begin return (select item_id from public.world_gather_focus where owner_id = p_uid and left_n > 0); end $function$;
select pg_temp.yh_share('public.world_gather_focus_item(uuid)');

create or replace function public.world_gather_focus_use(p_uid uuid, p_items text[])
 returns text
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare it text;
begin
  update public.world_gather_focus set left_n = left_n - 1
   where owner_id = p_uid and left_n > 0 and item_id = any (p_items) returning item_id into it;
  return it;
end $function$;
select pg_temp.yh_share('public.world_gather_focus_use(uuid, text[])');

select pg_temp.yh_fix('world_field_gather(uuid)', array[
  $q$x text; k text; v int; tool_id text;$q$,
  $q$x text; k text; v int; tool_id text; fc text; fmul numeric := 1;$q$,
  $q$  if v_qw is not null and s.loot_items && v_qw then
    select qwl.v into it from unnest(s.loot_items) qwl(v) order by -ln(greatest(random(), 1e-9)) / (case when qwl.v = any (v_qw) then 3 else 1 end) limit 1;
  else$q$,
  $q$  if cardinality(s.loot_items) > 1 then fc := public.world_gather_focus_use(uid, s.loot_items); end if;
  if fc is not null then fmul := (public.world_gather_focus_rules() ->> 'mul')::numeric; end if;
  if (v_qw is not null and s.loot_items && v_qw) or fc is not null then
    select qwl.v into it from unnest(s.loot_items) qwl(v) order by -ln(greatest(random(), 1e-9))
      / greatest(case when qwl.v = any (coalesce(v_qw, '{}')) then 3 else 1 end, case when qwl.v = fc then fmul else 1 end) limit 1;
  else$q$,
  $q$'ready_at', now() + make_interval(secs => wait_s));$q$,
  $q$'ready_at', now() + make_interval(secs => wait_s), 'focus', case when fc is not null then public.world_gather_focus_brief(uid) end);$q$
]);

select pg_temp.yh_fix('world_fish()', array[
  $q$bsp public.world_fish_species%rowtype;$q$,
  $q$bsp public.world_fish_species%rowtype; fc text; fmul numeric := 1; fcr text; fso boolean := false; smul numeric := 1;$q$,
  $q$  nfl := coalesce((public.world_fish_rules() -> 'named' ->> 'floor')::numeric, 0) / 100.0;$q$,
  $q$  nfl := coalesce((public.world_fish_rules() -> 'named' ->> 'floor')::numeric, 0) / 100.0;
  select x.fish_id, x.rarity, x.k = 1 into fc, fcr, fso from (select s.fish_id, s.rarity, count(*) over (partition by s.rarity) as k from public.world_fish_species s
     where s.habitat = g.habitat and s.active and not s.named and s.min_level <= c.level + 2 and s.fish_id in (select public.world_fish_pool(r.region_id, g.habitat))) x
   where x.fish_id = public.world_gather_focus_item(uid);
  if fc is not null then
    fc := public.world_gather_focus_use(uid, array[fc]);
    fmul := (public.world_gather_focus_rules() ->> 'mul')::numeric;
    if fso then smul := (public.world_gather_focus_rules() ->> 'solo_mul')::numeric; end if;
  end if;
  fso := coalesce(fso, false) and fc is not null;$q$,
  $q$  p as (select f.fish_id, f.named,$q$,
  $q$  sx as (select sv.rarity, sv.cs, case when not fso then sv.v when sv.rarity = fcr then least(100, sv.v * smul)
      else sv.v * (100 - least(100, z.fv * smul)) / nullif(100 - z.fv, 0) end as v
     from sv cross join (select coalesce(max(y.v) filter (where y.rarity = fcr), 0) as fv from sv y) z),
  p as (select f.fish_id, f.named,$q$,
  $q$from f left join sv on sv.rarity = f.rarity$q$,
  $q$from f left join sx sv on sv.rarity = f.rarity$q$,
  $q$else (fr ->> 'miss')::numeric end) as cf from s0),$q$,
  $q$else (fr ->> 'miss')::numeric end) as cf, case when s0.fish_id = fc then fmul else 1 end as fm from s0),$q$,
  $q$sum(f.cf) as cs from f where not f.named group by f.rarity),$q$,
  $q$sum(f.cf * f.fm) as cs from f where not f.named group by f.rarity),$q$,
  $q$else coalesce(sv.v * f.cf / nullif(sv.cs, 0), 0)$q$,
  $q$else coalesce(sv.v * f.cf * f.fm / nullif(sv.cs, 0), 0)$q$,
  $q$'qty', 1 + more, 'stamina', left_st, 'ready_at', now() + make_interval(secs => gap));$q$,
  $q$'qty', 1 + more, 'stamina', left_st, 'ready_at', now() + make_interval(secs => gap), 'focus', case when fc is not null then public.world_gather_focus_brief(uid) end);$q$
]);

select pg_temp.yh_fix('world_hud_snapshot()', array[
  $q$'fight', public.world_my_fight(uid),$q$,
  $q$'fight', public.world_my_fight(uid), 'focus', public.world_gather_focus_brief(uid),$q$
]);

select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $q$world_craft_favorites where owner_id = p_uid;$q$,
  $q$world_craft_favorites where owner_id = p_uid;
  delete from public.world_gather_focus where owner_id = p_uid;$q$
]);

update public.world_patch_notes set body = body || $pn$
- [채집] 「눈도장」 — 직접 거둔 채집물·광물이나 낚아 본 물고기 하나를 골라 찍어 두면, 앞으로 30번 채집·낚시하는 동안 그 재료가 더 잘 나옵니다. 그 재료가 다른 재료와 함께 나오는 채집터, 그 물고기가 사는 낚시터에서 할 때만 횟수가 줄고(물고기는 낚였을 때만), 물고기는 같은 등급의 다른 어종보다 2배 잘 낚이고, 그 낚시터에 같은 등급 어종이 하나뿐이면 그 등급이 걸리는 빈도가 1.3배가 됩니다. 범품 100전·양품 300전·진품 800전, 그 분야 기술 10·24·38단계부터, 하루 3번까지 찍을 수 있으며 다른 재료로 바꾸면 남은 횟수는 사라집니다. 명품·신품과 명어는 고를 수 없습니다. 현장 「지역 살펴보기」 칸에서 고릅니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204060000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
