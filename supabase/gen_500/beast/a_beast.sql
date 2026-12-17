create or replace function public.world_beast_rules()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return (select jsonb_build_object(
    'realm', 'hanul', 'open_quest', null, 'stay_h', 72, 'next_n', 3,
    'seats', jsonb_build_object('walk', '걷게 두기', 'fire', '모닥불', 'onsen', '온천', 'head', '짐승 머리맡', 'rail', '난간', 'table', '함께 먹는 식탁', 'bench', '별 보는 평상', 'brush', '털 빗질 자리'),
    'rest_seats', jsonb_build_array('fire', 'onsen'),
    'soak', jsonb_build_object('seat', 'onsen', 'min', 30, 'status', 'well_rested', 'buff_min', 60),
    'regen', jsonb_build_object('hp', 6, 'mn', 3, 'sp', 6, 'per_hp', 2, 'per_mn', 1, 'per_sp', 3, 'with_max', 3, 'fresh_min', 30),
    'show', 30, 'fresh_min', 30, 'gap_s', 3, 'per_min', 12, 'same_s', 30,
    'emotes', jsonb_build_object(
      'hug', jsonb_build_object('name', '포옹하기', 'to', true), 'hand', jsonb_build_object('name', '손 잡기', 'to', true), 'pat', jsonb_build_object('name', '머리 쓰다듬기', 'to', true),
      'tease', jsonb_build_object('name', '장난치기', 'to', true), 'praise', jsonb_build_object('name', '칭찬하기', 'to', true), 'comfort', jsonb_build_object('name', '위로하기', 'to', true),
      'five', jsonb_build_object('name', '하이파이브', 'to', true), 'dance', jsonb_build_object('name', '함께 춤추기', 'to', true),
      'hello', jsonb_build_object('name', '인사', 'to', false), 'wave', jsonb_build_object('name', '손 흔들기', 'to', false), 'clap', jsonb_build_object('name', '박수', 'to', false),
      'bow', jsonb_build_object('name', '절', 'to', false), 'cheers', jsonb_build_object('name', '건배', 'to', false), 'yawn', jsonb_build_object('name', '하품', 'to', false),
      'stretch', jsonb_build_object('name', '기지개', 'to', false), 'sing', jsonb_build_object('name', '노래', 'to', false), 'solo', jsonb_build_object('name', '춤', 'to', false),
      'nod', jsonb_build_object('name', '고개 끄덕', 'to', false),
      'thanks', jsonb_build_object('name', '고마워하기', 'to', true), 'sorry', jsonb_build_object('name', '사과하기', 'to', true), 'cheer', jsonb_build_object('name', '응원하기', 'to', true),
      'bye', jsonb_build_object('name', '작별 인사', 'to', false), 'surprise', jsonb_build_object('name', '놀라기', 'to', false), 'laugh', jsonb_build_object('name', '웃기', 'to', false),
      'shy', jsonb_build_object('name', '부끄러워하기', 'to', false), 'think', jsonb_build_object('name', '생각하기', 'to', false)),
    'emote_order', jsonb_build_array('hello', 'bye', 'wave', 'bow', 'nod', 'clap', 'cheers', 'laugh', 'surprise', 'shy', 'think', 'sing', 'solo', 'yawn', 'stretch', 'thanks', 'sorry', 'cheer', 'praise', 'comfort', 'hug', 'hand', 'pat', 'five', 'tease', 'dance'),
    'feed', jsonb_build_object('items', (select coalesce(jsonb_agg(item_id order by item_id), '[]'::jsonb) from public.world_item_catalog where item_id like 'fd\_%' and base_item_id is null)),
    'stages', jsonb_build_array(0, 150, 500, 1200, 2500),
    'deco', jsonb_build_array('등불 줄', '천막', '풍경 종', '작은 정원', '짐승 등 위 깃발'),
    'stall', jsonb_build_object('tax', 0.03, 'here_tax', 0.01, 'hours', 6, 'per_person', 1, 'list', 30),
    'ride', jsonb_build_object('per_day', 1),
    'kinder', jsonb_build_object('item', 'pet_token', 'cost', 1, 'hours', 4, 'per_day', 2, 'affinity', 5, 'show', 30,
      'share', jsonb_build_object('common', 55, 'uncommon', 30, 'rare', 11, 'epic', 4),
      'favor_w', 2, 'favor', jsonb_build_object('water', 'fish', 'shell', 'fish', 'bird', 'food', 'giant', 'food', 'swarm', 'food', 'wood', 'gather', 'ghost', 'gather', 'shadow', 'gather',
        'breaker', 'loot', 'venom', 'loot', 'sky', 'loot', 'ward', 'etc', 'mirror', 'etc'))));
end $f$;

create table if not exists public.world_beast (
  id smallint primary key default 1 check (id = 1),
  region_id text not null, since timestamptz not null default now(), prev_region text, round int not null default 1);
create table if not exists public.world_beast_seats (
  owner_id uuid primary key, round int not null, seat text not null, at timestamptz not null default now(),
  last_at timestamptz, last_key text, last_to uuid, min_at timestamptz, min_n int not null default 0, emotes int not null default 0, quiet boolean not null default false, inside boolean not null default false, place text);
alter table public.world_beast_seats add column if not exists inside boolean not null default false;
alter table public.world_beast_seats add column if not exists place text;
alter table public.world_beast_seats add column if not exists seat_at timestamptz;
create index if not exists idx_world_beast_seats_round on public.world_beast_seats (round, at desc);
create table if not exists public.world_beast_feeds (owner_id uuid not null, day date not null, primary key (owner_id, day));
create table if not exists public.world_beast_kinder (
  owner_id uuid primary key, pet_id text, at timestamptz, until timestamptz, day date, n int not null default 0, was jsonb);
create index if not exists idx_world_beast_kinder_until on public.world_beast_kinder (until desc);
create table if not exists public.world_beast_rides (owner_id uuid not null, day date not null, primary key (owner_id, day));
alter table public.world_trade_offers add column if not exists stall_until timestamptz;
create index if not exists idx_world_trade_offers_stall on public.world_trade_offers (stall_until) where stall_until is not null;
do $d$ declare t text; begin
  foreach t in array array['world_beast', 'world_beast_seats', 'world_beast_feeds', 'world_beast_kinder', 'world_beast_rides'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
  end loop;
end $d$;

create or replace function public.world_beast_regions()
 returns setof text language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare rz text := public.world_beast_rules() ->> 'realm'; dr jsonb := public.world_domain_rules();
begin
  return query select r.region_id from public.world_map_regions r
   where r.active and not coalesce(r.is_safe_zone, false)
     and public.world_region_realm(r.region_id) = rz
     and coalesce(dr -> r.territory_id ->> 'pin', 'false') <> 'true';
end
$f$;

create or replace function public.world_beast_next(p_region text, p_from timestamptz, p_n int)
 returns jsonb language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select coalesce(jsonb_agg(x.region_id order by x.w desc, x.region_id), '[]'::jsonb) from (
    select n.region_id, coalesce((select sum(l.raw) from public.world_influence_ledger l where l.region_id = n.region_id and l.hr >= p_from and not coalesce(l.rite, false)), 0) w
      from (select public.world_region_neighbors(p_region) region_id) n
     where n.region_id in (select public.world_beast_regions()) order by 2 desc, 1 limit p_n) x
$f$;

create or replace function public.world_beast_move(p_at timestamptz)
 returns text language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare b public.world_beast%rowtype; ru jsonb := public.world_beast_rules(); nx text;
begin
  if ru ->> 'open_quest' is not null and not exists (select 1 from public.world_quest_progress q where q.quest_id = ru ->> 'open_quest' and q.done_at is not null) then return null; end if;
  select * into b from public.world_beast where id = 1 for update;
  if b.id is null then
    select x into nx from public.world_beast_regions() x order by md5(x || p_at::date::text) limit 1;
    if nx is null then return null; end if;
    insert into public.world_beast(id, region_id, since, round) values (1, nx, p_at, 1);
    return nx;
  end if;
  if b.since + make_interval(hours => (ru ->> 'stay_h')::int) > p_at then return null; end if;
  nx := public.world_beast_next(b.region_id, b.since, 1) ->> 0;
  if nx is null then select x into nx from public.world_beast_regions() x where x <> b.region_id order by md5(x || p_at::text) limit 1; end if;
  if nx is null then return null; end if;
  update public.world_beast set prev_region = region_id, region_id = nx, since = p_at, round = round + 1 where id = 1;
  return nx;
end $f$;

create or replace function public.world_beast_fx(p_key text)
 returns numeric language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare b public.world_beast%rowtype; here text; tw text; res jsonb := public.world_neol_rules() -> 'result' -> 'win';
begin
  select * into b from public.world_beast where id = 1;
  if b.id is null then return 0; end if;
  select r.region_id into here from public.world_characters c join public.world_map_regions r on r.region_name = c.location
   where c.owner_id = public.fn_owner_auth_uid() and not coalesce(r.is_safe_zone, false) limit 1;
  if here is null then return 0; end if;
  if here = b.region_id then return coalesce((res -> 'here' ->> p_key)::numeric, 0); end if;
  if here in (select n from public.world_region_neighbors(b.region_id) n join public.world_map_regions a on a.region_id = n join public.world_map_regions z on z.region_id = b.region_id where a.territory_id = z.territory_id) then
    return coalesce((res -> 'near' ->> p_key)::numeric, 0); end if;
  tw := public.world_beast_mirror(b.region_id);
  if here = tw then return round(coalesce((res -> 'here' ->> p_key)::numeric, 0) * 0.5, 2); end if;
  return 0;
end $f$;

create or replace function public.world_beast_mirror(p_region text)
 returns text language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select public.world_domain_rules() -> r.territory_id -> 'twins' ->> r.region_id from public.world_map_regions r where r.region_id = p_region
$f$;

create or replace function public.world_beast_here(p_uid uuid)
 returns boolean language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select exists (select 1 from public.world_characters c join public.world_map_regions r on r.region_name = c.location join public.world_beast b on r.region_id in (b.region_id, public.world_beast_mirror(b.region_id))
   where c.owner_id = p_uid and c.downed_at is null and (c.travel_arrives_at is null or c.travel_arrives_at <= now())
     and public.world_region_open(p_uid, r.region_id))
$f$;

create or replace function public.world_beast_inside(p_uid uuid)
 returns boolean language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select exists (select 1 from public.world_beast_seats s join public.world_beast b on b.id = 1 and b.round = s.round join public.world_characters c on c.owner_id = s.owner_id
   where s.owner_id = p_uid and s.inside and s.place = c.location) and public.world_beast_here(p_uid)
$f$;

create or replace function public.world_beast_touch(p_uid uuid)
 returns void language sql security definer set search_path to 'pg_catalog', 'public' as $f$
  update public.world_beast_seats set at = now() where owner_id = p_uid
$f$;

create or replace function public.world_beast_out_trg()
 returns trigger language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  update public.world_beast_seats set inside = false where owner_id = new.owner_id and inside;
  return null;
end $f$;
drop trigger if exists trg_world_beast_out on public.world_characters;
create trigger trg_world_beast_out after update of location on public.world_characters
  for each row when (old.location is distinct from new.location) execute function public.world_beast_out_trg();

create or replace function public.world_beast_in_round()
 returns int language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select case when public.world_beast_inside(public.fn_owner_auth_uid()) then (select b.round from public.world_beast b where b.id = 1) end
$f$;

create or replace function public.world_beast_view()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); b public.world_beast%rowtype; ru jsonb := public.world_beast_rules(); rows jsonb; seats jsonb; tot int; today date := (now() at time zone 'Asia/Seoul')::date; k public.world_beast_kinder%rowtype; st jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into b from public.world_beast where id = 1;
  if b.id is null then return jsonb_build_object('open', false, 'rules', ru); end if;
  select coalesce(jsonb_agg(jsonb_build_object('id', s.owner_id, 'role', 'watch', 'n', s.emotes) order by s.at desc), '[]'::jsonb),
         coalesce(jsonb_object_agg(s.owner_id, s.seat), '{}'::jsonb)
    into rows, seats
    from (select * from public.world_beast_seats s where s.round = b.round and s.inside and s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int) order by s.at desc limit (ru ->> 'show')::int) s;
  select count(*) into tot from public.world_beast_feeds;
  select * into k from public.world_beast_kinder where owner_id = uid;
  select jsonb_build_object('offer_id', o.offer_id, 'item', o.item_id, 'qty', o.quantity, 'price', o.unit_price, 'until', o.stall_until) into st
    from public.world_trade_offers o where o.seller_id = uid and o.status = 'open' and o.stall_until > now() limit 1;
  return jsonb_build_object('open', true, 'round', b.round, 'region', b.region_id,
    'mirror', public.world_beast_mirror(b.region_id), 'mirror_name', (select region_name from public.world_map_regions where region_id = public.world_beast_mirror(b.region_id)),
    'region_name', (select region_name from public.world_map_regions where region_id = b.region_id),
    'land', (select territory_id from public.world_map_regions where region_id = b.region_id),
    'leave_at', b.since + make_interval(hours => (ru ->> 'stay_h')::int), 'next', public.world_beast_next(b.region_id, b.since, (ru ->> 'next_n')::int),
    'here', public.world_beast_here(uid), 'folks', public.world_scene_folks(rows), 'seats', seats,
    'more', greatest(0, (select count(*) from public.world_beast_seats s where s.round = b.round and s.inside and s.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int)) - (ru ->> 'show')::int),
    'me', jsonb_build_object('inside', public.world_beast_inside(uid), 'seat', (select s.seat from public.world_beast_seats s where s.owner_id = uid and s.round = b.round and public.world_beast_inside(uid)), 'quiet', coalesce((select s.quiet from public.world_beast_seats s where s.owner_id = uid), false),
      'fed', exists (select 1 from public.world_beast_feeds f where f.owner_id = uid and f.day = today),
      'kinder', case when k.pet_id is not null then jsonb_build_object('pet', k.pet_id, 'until', k.until, 'ready', k.until <= now(), 'nick', (select nullif(p.nickname, '') from public.world_pets p where p.owner_id = uid and p.pet_id = k.pet_id)) end,
      'kinder_left', (ru -> 'kinder' ->> 'per_day')::int - case when k.day = today then k.n else 0 end, 'stall', st),
    'care', jsonb_build_object('total', tot, 'stage', (select count(*) - 1 from jsonb_array_elements_text(ru -> 'stages') x where x::int <= tot)),
    'kinder', (select coalesce(jsonb_agg(jsonb_build_object('pet', y.pet_id, 'skin', p.skin, 'adult', public.world_pet_look_adult(p.affinity, p.baby_look)) order by y.at desc), '[]'::jsonb)
       from (select * from public.world_beast_kinder where until > now() and pet_id is not null order by at desc limit (ru -> 'kinder' ->> 'show')::int) y join public.world_pets p on p.owner_id = y.owner_id and p.pet_id = y.pet_id),
    'stalls', (select count(*) from public.world_trade_offers o where o.status = 'open' and o.stall_until > now()),
    'stall_list', (select coalesce(jsonb_agg(jsonb_build_object('offer', o.offer_id, 'item', o.item_id, 'qty', o.quantity, 'price', o.unit_price, 'until', o.stall_until,
        'seller', (select w.character_name from public.world_characters w where w.owner_id = o.seller_id), 'mine', o.seller_id = uid) order by o.created_at desc), '[]'::jsonb)
       from (select * from public.world_trade_offers o where o.status = 'open' and o.stall_until > now()
              and not exists (select 1 from public.world_blocks bl where (bl.owner_id = uid and bl.blocked_id = o.seller_id) or (bl.owner_id = o.seller_id and bl.blocked_id = uid))
             order by o.created_at desc limit coalesce((ru -> 'stall' ->> 'list')::int, 30)) o),
    'ride', case when b.prev_region is not null then jsonb_build_object('from', b.prev_region,
        'from_name', (select region_name from public.world_map_regions where region_id = b.prev_region),
        'used', exists (select 1 from public.world_beast_rides x where x.owner_id = uid and x.day = today),
        'mirror_name', (select region_name from public.world_map_regions where region_id = public.world_beast_mirror(b.prev_region)),
        'at', (select case when r.region_id = b.region_id or r.region_id = public.world_beast_mirror(b.region_id) then 'here' when r.region_id = b.prev_region or r.region_id = public.world_beast_mirror(b.prev_region) then 'prev' end
                 from public.world_characters c join public.world_map_regions r on r.region_name = c.location where c.owner_id = uid),
        'side', (select case when r.region_id in (public.world_beast_mirror(b.region_id), public.world_beast_mirror(b.prev_region)) then 'main' else 'hanul' end
                 from public.world_characters c join public.world_map_regions r on r.region_name = c.location where c.owner_id = uid)) end,
    'rules', ru);
end $f$;

create or replace function public.world_beast_kinder_roll(p_uid uuid, p_pet text)
 returns text language plpgsql volatile security definer set search_path to 'pg_catalog', 'public' as $f$
declare lv int; tr int; kr jsonb := public.world_beast_rules() -> 'kinder'; sh jsonb := kr -> 'share'; r numeric := random() * 100; acc numeric := 0; g text; k text; out text;
  fav text := kr -> 'favor' ->> (select s.kind from public.world_pet_species s where s.pet_id = p_pet); grp jsonb := public.world_item_mat_groups(); fw numeric := coalesce((kr ->> 'favor_w')::numeric, 1);
begin
  select level into lv from public.world_characters where owner_id = p_uid;
  tr := greatest(1, least(9, ceil(coalesce(lv, 1) / 6.2)::int));
  for g, k in select key, value from jsonb_each_text(sh) loop acc := acc + k::numeric; if r < acc then exit; end if; end loop;
  select i.item_id into out from public.world_item_catalog i
   where i.category in ('material', 'consumable') and i.tradeable and i.base_item_id is null and i.rarity = g
     and i.tier <= tr and coalesce(i.reference_price, 0) > 0 and coalesce(grp ->> i.item_id, '') <> 'quest'
     and i.item_id not like 'mz\_%' and i.item_id not like 'pet\_%' and i.item_id not like 'bj\_map%' and i.item_id not in ('gwiryeong_cho', 'reset_identity', 'reset_stats')
     and not exists (select 1 from public.world_fish_species f where f.fish_id = i.item_id and f.named)
   order by -ln(1 - random()) / case when fav is not null and coalesce(grp ->> i.item_id, 'etc') = fav then fw else 1 end limit 1;
  if out is null then select i.item_id into out from public.world_item_catalog i where i.category = 'material' and i.tradeable and i.base_item_id is null and i.rarity = 'common' and i.tier <= tr order by random() limit 1; end if;
  return out;
end $f$;

create or replace function public.world_beast_act(p_act text, p_arg jsonb default '{}'::jsonb)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); b public.world_beast%rowtype; ru jsonb := public.world_beast_rules(); c public.world_characters%rowtype; s public.world_beast_seats%rowtype;
  today date := (now() at time zone 'Asia/Seoul')::date; inv jsonb; it text; to_id uuid; k public.world_beast_kinder%rowtype; got text; res jsonb; oid uuid; was jsonb;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  select * into b from public.world_beast where id = 1;
  if b.id is null then raise exception '큰 짐승이 아직 보이지 않습니다.'; end if;
  if p_act not in ('kinder_take', 'ride') and not public.world_beast_here(uid) then raise exception '큰 짐승이 머무는 곳에 서 있어야 합니다.' using hint = 'beast_far'; end if;
  if p_act in ('seat', 'emote', 'quiet') then
    select * into s from public.world_beast_seats where owner_id = uid for update;
    if p_act = 'emote' and s.last_at > now() - make_interval(secs => (ru ->> 'gap_s')::int) then raise exception '조금 뒤에 다시 하세요.' using hint = 'rate'; end if;
    if s.min_at > now() - interval '1 minute' and s.min_n >= (ru ->> 'per_min')::int then raise exception '조금 쉬었다가 다시 하세요.' using hint = 'rate'; end if;
  end if;
  if p_act = 'enter' then
    insert into public.world_beast_seats as x (owner_id, round, seat, at, last_at, min_at, min_n, inside, place) values (uid, b.round, 'walk', now(), null, now(), 0, true, (select location from public.world_characters where owner_id = uid))
    on conflict (owner_id) do update set round = b.round, seat = case when x.round = b.round and x.inside and x.place = excluded.place then x.seat else 'walk' end, at = now(), inside = true, place = excluded.place,
      seat_at = case when x.round = b.round and x.inside and x.place = excluded.place then x.seat_at else now() end;
    perform realtime.send(jsonb_build_object('k', 'seat', 'who', uid, 'seat', (select seat from public.world_beast_seats where owner_id = uid), 'quiet', false), 'act', 'beast:' || b.round, true);
    return public.world_beast_view() || jsonb_build_object('ok', true, 'inside', true);
  elsif p_act = 'leave' then
    update public.world_beast_seats set inside = false where owner_id = uid;
    perform realtime.send(jsonb_build_object('k', 'leave', 'who', uid), 'act', 'beast:' || b.round, true);
    return jsonb_build_object('ok', true, 'inside', false);
  elsif p_act = 'seat' then
    it := p_arg ->> 'seat';
    if not (ru -> 'seats') ? coalesce(it, '') then raise exception '고를 수 없는 자리입니다.'; end if;
    insert into public.world_beast_seats as x (owner_id, round, seat, at, last_at, min_at, min_n, inside, place) values (uid, b.round, it, now(), null, now(), 1, true, (select location from public.world_characters where owner_id = uid))
    on conflict (owner_id) do update set round = b.round, seat = it, at = now(), inside = true, place = excluded.place,
      seat_at = case when x.round = b.round and x.inside and x.seat = it then coalesce(x.seat_at, now()) else now() end,
      min_at = case when x.min_at > now() - interval '1 minute' then x.min_at else now() end, min_n = case when x.min_at > now() - interval '1 minute' then x.min_n + 1 else 1 end;
    perform realtime.send(jsonb_build_object('k', 'seat', 'who', uid, 'seat', it, 'quiet', coalesce(s.quiet, false)), 'act', 'beast:' || b.round, true);
    perform public.world_title_award_check(uid, 'beast');
    return jsonb_build_object('ok', true, 'seat', it);
  elsif p_act = 'emote' then
    it := p_arg ->> 'key';
    if not (ru -> 'emotes') ? coalesce(it, '') then raise exception '고를 수 없는 감정 표현입니다.'; end if;
    if not public.world_beast_inside(uid) then raise exception '먼저 쉼터에 들어가세요.'; end if;
    if (ru -> 'emotes' -> it ->> 'to')::boolean or nullif(p_arg ->> 'to', '') is not null then
      to_id := nullif(p_arg ->> 'to', '')::uuid;
      if to_id is null or to_id = uid or not exists (select 1 from public.world_beast_seats y where y.owner_id = to_id and y.round = b.round and y.inside and y.at > now() - make_interval(mins => (ru ->> 'fresh_min')::int)) then raise exception '쉼터에 있는 조사원을 골라 주세요.'; end if;
      if exists (select 1 from public.world_blocks bl where (bl.owner_id = uid and bl.blocked_id = to_id) or (bl.owner_id = to_id and bl.blocked_id = uid)) then raise exception '그 조사원에게는 할 수 없습니다.'; end if;
    end if;
    update public.world_beast_seats set last_at = now(), last_key = it, last_to = to_id, emotes = emotes + 1, at = greatest(at, now() - interval '1 second'),
      min_at = case when min_at > now() - interval '1 minute' then min_at else now() end, min_n = case when min_at > now() - interval '1 minute' then min_n + 1 else 1 end where owner_id = uid;
    if not (s.last_key is not distinct from it and s.last_to is not distinct from to_id and s.last_at > now() - make_interval(secs => (ru ->> 'same_s')::int)) then
      perform realtime.send(jsonb_build_object('k', 'emote', 'who', uid, 'key', it, 'to', to_id, 'quiet', s.quiet, 'en', ru -> 'emotes' -> it ->> 'name', 'at', now(), 'name', (select wc.character_name from public.world_characters wc where wc.owner_id = uid), 'to_name', (select wc.character_name from public.world_characters wc where wc.owner_id = to_id)), 'act', 'beast:' || b.round, true);
    end if;
    if (s.emotes + 1) % 10 = 0 then perform public.world_title_award_check(uid, 'beast'); end if;
    return jsonb_build_object('ok', true, 'emotes', s.emotes + 1);
  elsif p_act = 'quiet' then
    update public.world_beast_seats set quiet = coalesce((p_arg ->> 'on')::boolean, not quiet) where owner_id = uid returning to_jsonb(quiet) into res;
    return jsonb_build_object('quiet', res);
  elsif p_act = 'feed' then
    it := p_arg ->> 'item';
    if not (ru -> 'feed' -> 'items') ? coalesce(it, '') then raise exception '짐승은 식재료(고기 말고)만 받아 먹습니다.'; end if;
    perform public.world_travel_guard('짐승 먹이 주기');
    select * into c from public.world_characters where owner_id = uid for update;
    inv := coalesce(c.inventory, '{}'::jsonb);
    if coalesce((inv ->> it)::int, 0) < 1 then raise exception '가방에 그 식재료가 없습니다.'; end if;
    perform public.world_item_give_guard(uid, it, (inv ->> it)::int, 1);
    insert into public.world_beast_feeds(owner_id, day) values (uid, today) on conflict do nothing;
    if not found then raise exception '오늘은 이미 먹이를 주었습니다.'; end if;
    inv := case when (inv ->> it)::int <= 1 then inv - it else jsonb_set(inv, array[it], to_jsonb((inv ->> it)::int - 1)) end;
    update public.world_characters set inventory = inv where owner_id = uid;
    perform public.world_title_award_check(uid, 'beast');
    return jsonb_build_object('ok', true, 'inventory', inv, 'total', public.world_beast_care_gift());
  elsif p_act = 'kinder_put' then
    it := p_arg ->> 'pet';
    perform public.world_travel_guard('동무 맡기기');
    select * into c from public.world_characters where owner_id = uid for update;
    if not exists (select 1 from public.world_pets p where p.owner_id = uid and p.pet_id = it) then raise exception '내 동무만 맡길 수 있습니다.'; end if;
    select * into k from public.world_beast_kinder where owner_id = uid for update;
    if k.pet_id is not null then raise exception '이미 맡긴 동무가 있습니다. 먼저 찾아가세요.'; end if;
    if k.day = today and k.n >= (ru -> 'kinder' ->> 'per_day')::int then raise exception '오늘은 더 맡길 수 없습니다.'; end if;
    inv := coalesce(c.inventory, '{}'::jsonb);
    if coalesce((inv ->> (ru -> 'kinder' ->> 'item'))::int, 0) < (ru -> 'kinder' ->> 'cost')::int then raise exception '동무 정표가 필요합니다.'; end if;
    perform public.world_item_give_guard(uid, ru -> 'kinder' ->> 'item', (inv ->> (ru -> 'kinder' ->> 'item'))::int, (ru -> 'kinder' ->> 'cost')::int);
    inv := jsonb_set(inv, array[ru -> 'kinder' ->> 'item'], to_jsonb((inv ->> (ru -> 'kinder' ->> 'item'))::int - (ru -> 'kinder' ->> 'cost')::int));
    if (inv ->> (ru -> 'kinder' ->> 'item'))::int <= 0 then inv := inv - (ru -> 'kinder' ->> 'item'); end if;
    update public.world_characters set inventory = inv where owner_id = uid;
    was := jsonb_build_object('profile', exists (select 1 from public.world_pet_profile f where f.owner_id = uid and f.pet_id = it),
      'room', (select h.room from public.world_housing_pets h where h.keeper_id = uid and h.pet_id = it));
    delete from public.world_pet_profile where owner_id = uid and pet_id = it;
    delete from public.world_housing_pets where keeper_id = uid and pet_id = it;
    insert into public.world_beast_kinder as x (owner_id, pet_id, at, until, day, n, was)
    values (uid, it, now(), now() + make_interval(hours => (ru -> 'kinder' ->> 'hours')::int), today, 1, was)
    on conflict (owner_id) do update set pet_id = it, at = now(), until = now() + make_interval(hours => (ru -> 'kinder' ->> 'hours')::int), was = excluded.was,
      n = case when x.day = today then x.n + 1 else 1 end, day = today;
    return jsonb_build_object('ok', true, 'inventory', inv, 'until', now() + make_interval(hours => (ru -> 'kinder' ->> 'hours')::int));
  elsif p_act = 'kinder_take' then
    select * into k from public.world_beast_kinder where owner_id = uid for update;
    if k.pet_id is null then raise exception '맡긴 동무가 없습니다.'; end if;
    if k.until > now() then raise exception '아직 노는 중입니다.' using hint = 'kinder_wait'; end if;
    perform public.world_travel_guard('동무 찾기');
    select * into c from public.world_characters where owner_id = uid for update;
    got := public.world_beast_kinder_roll(uid, k.pet_id);
    inv := coalesce(c.inventory, '{}'::jsonb);
    if got is not null then
      if public.world_bag_room(inv, got, public.world_bag_limit(uid), uid) < 1 then raise exception '가방에 자리가 없습니다. 한 칸 비운 뒤 다시 찾아가세요.' using hint = 'bag'; end if;
      inv := jsonb_set(inv, array[got], to_jsonb(coalesce((inv ->> got)::int, 0) + 1));
      update public.world_characters set inventory = inv where owner_id = uid;
    end if;
    update public.world_pets set affinity = least(300, affinity + (ru -> 'kinder' ->> 'affinity')::int) where owner_id = uid and pet_id = k.pet_id;
    if (k.was ->> 'profile')::boolean and not exists (select 1 from public.world_pet_profile f where f.owner_id = uid) then insert into public.world_pet_profile(owner_id, pet_id, set_at) values (uid, k.pet_id, now()); end if;
    if k.was ->> 'room' is not null and (select (public.world_pet_slot_info(uid) ->> 'used')::int < (public.world_pet_slot_info(uid) ->> 'cap')::int) then
      insert into public.world_housing_pets(keeper_id, pet_id, room, set_at) values (uid, k.pet_id, (k.was ->> 'room')::int, now()) on conflict do nothing; end if;
    update public.world_beast_kinder set pet_id = null, at = null, until = null, was = null where owner_id = uid;
    return jsonb_build_object('ok', true, 'pet', k.pet_id, 'item', got, 'item_name', (select item_name from public.world_item_catalog where item_id = got), 'inventory', inv);
  elsif p_act = 'stall_put' then
    if exists (select 1 from public.world_trade_offers o where o.seller_id = uid and o.status = 'open' and o.stall_until > now()) then raise exception '가판은 한 사람에 하나입니다.'; end if;
    it := p_arg ->> 'item';
    if coalesce((select (c2.inventory ->> it)::int from public.world_characters c2 where c2.owner_id = uid), 0) < (p_arg ->> 'qty')::int then
      perform public.world_storage_take(it, (p_arg ->> 'qty')::int - coalesce((select (c2.inventory ->> it)::int from public.world_characters c2 where c2.owner_id = uid), 0));
    end if;
    perform set_config('yh.beast_stall', '1', true);
    res := public.world_trade_offer_create(p_arg ->> 'item', (p_arg ->> 'qty')::int, (p_arg ->> 'price')::bigint);
    perform set_config('yh.beast_stall', '', true);
    oid := (res ->> 'offer_id')::uuid;
    update public.world_trade_offers set stall_until = now() + make_interval(hours => (ru -> 'stall' ->> 'hours')::int),
      expires_at = least(expires_at, now() + make_interval(hours => (ru -> 'stall' ->> 'hours')::int)) where offer_id = oid;
    return res || jsonb_build_object('stall', true);
  elsif p_act = 'stall_buy' then
    oid := nullif(p_arg ->> 'offer', '')::uuid;
    if not exists (select 1 from public.world_trade_offers o where o.offer_id = oid and o.status = 'open' and o.stall_until > now()) then raise exception '이미 거둔 가판입니다.'; end if;
    perform set_config('yh.beast_stall', '1', true);
    res := public.world_trade_offer_buy(oid, coalesce((p_arg ->> 'qty')::int, 1));
    perform set_config('yh.beast_stall', '', true);
    return res || jsonb_build_object('stall', true);
  elsif p_act = 'ride' then
    perform public.world_travel_guard('지름길 타기');
    select * into c from public.world_characters where owner_id = uid for update;
    if c.downed_at is not null or coalesce(c.is_dead, false) then raise exception '전투불능 상태에서는 탈 수 없습니다.'; end if;
    if b.prev_region is null then raise exception '짐승이 아직 한 곳에만 머물렀습니다.'; end if;
    it := (select r.region_id from public.world_map_regions r where r.region_name = c.location);
    got := case it when b.region_id then b.prev_region when b.prev_region then b.region_id
      when public.world_beast_mirror(b.region_id) then public.world_beast_mirror(b.prev_region)
      when public.world_beast_mirror(b.prev_region) then public.world_beast_mirror(b.region_id) end;
    if it is null or got is null then raise exception '짐승이 지금 머무는 곳이나 바로 전에 머문 곳(또는 그 본토 짝 지역)에 서 있어야 합니다.' using hint = 'beast_far'; end if;
    if not public.world_region_open(uid, got) then raise exception '아직 갈 수 없는 지역입니다.'; end if;
    if coalesce((select r.min_level from public.world_map_regions r where r.region_id = got), 1) > c.level then raise exception '레벨이 모자라 그쪽으로 건너갈 수 없습니다.'; end if;
    if public.world_my_fight(uid) is not null then raise exception '싸우는 중에는 탈 수 없습니다.'; end if;
    if exists (select 1 from public.world_active_encounters a where a.owner_id = uid and not a.defeated and not coalesce(a.fled, false)) then raise exception '요괴와 싸우는 중입니다.'; end if;
    if exists (select 1 from public.world_overflow_items o where o.owner_id = uid) then raise exception '짐 보따리를 먼저 정리하세요.'; end if;
    insert into public.world_beast_rides(owner_id, day) values (uid, today) on conflict do nothing;
    if not found then raise exception '지름길은 하루 한 번입니다.' using hint = 'ride_used'; end if;
    update public.world_characters set location = (select region_name from public.world_map_regions where region_id = got), current_exploration_node_id = null, updated_at = now() where owner_id = uid;
    perform public.world_title_award_check(uid, 'beast');
    return jsonb_build_object('ok', true, 'region', got, 'location', (select region_name from public.world_map_regions where region_id = got));
  elsif p_act = 'stall_take' then
    select o.offer_id into oid from public.world_trade_offers o where o.seller_id = uid and o.status = 'open' and o.stall_until > now() limit 1;
    if oid is null then raise exception '펼친 가판이 없습니다.'; end if;
    return public.world_trade_offer_cancel(oid);
  end if;
  raise exception '알 수 없는 행동입니다.';
end $f$;

create or replace function public.world_beast_travel()
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
begin
  return public.world_beast_act('ride');
end $f$;

do $g$ declare f text; begin
  foreach f in array array['world_beast_view()', 'world_beast_act(text,jsonb)', 'world_beast_travel()'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to authenticated, service_role', f);
  end loop;
  foreach f in array array['world_beast_rules()', 'world_beast_regions()', 'world_beast_next(text,timestamptz,integer)', 'world_beast_move(timestamptz)', 'world_beast_fx(text)', 'world_beast_here(uuid)', 'world_beast_inside(uuid)', 'world_beast_in_round()', 'world_beast_touch(uuid)', 'world_beast_out_trg()', 'world_beast_mirror(text)', 'world_beast_kinder_roll(uuid,text)'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
  end loop;
end $g$;
grant execute on function public.world_beast_rules() to authenticated;
grant execute on function public.world_beast_fx(text) to authenticated;
grant execute on function public.world_beast_in_round() to authenticated;
