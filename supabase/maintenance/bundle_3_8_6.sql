-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

lock table public.world_characters, public.world_map_regions, public.world_region_contest, public.world_influence_ledger, public.world_faction_relations, public.world_faction_progress, public.world_faction_log, public.world_patch_notes, public.world_app_meta in access exclusive mode;

create or replace function public.world_care_rules() returns jsonb language sql immutable as $f$
  select jsonb_build_object(
    'window_h', 72, 'keep_days', 8, 'full', 150, 'map_min', 30,
    'fx', jsonb_build_object('gather_qty_pct', 5, 'rare_loot_pct', 2, 'healing_pct', 3),
    'rel', jsonb_build_object('per', 30, 'person_day', 3, 'pair_day', 10),
    'merit', jsonb_build_object('per', 10, 'week_cap', 30),
    'land', jsonb_build_object(
      'own', jsonb_build_object('gather_qty_pct', 8, 'rare_loot_pct', 3, 'healing_pct', 5),
      'ally', jsonb_build_object('gather_qty_pct', 4, 'healing_pct', 3),
      'foe', jsonb_build_object('encounter_pct', 8, 'mental_loss_pct', 5)))
$f$;
grant execute on function public.world_care_rules() to public;

create table if not exists public.world_region_care (
  region_id text primary key,
  care numeric not null default 0,
  pts numeric not null default 0,
  people int not null default 0,
  mix jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now());
alter table public.world_region_care enable row level security;
revoke all on public.world_region_care from anon, authenticated;

create table if not exists public.world_care_rel (
  day date not null, faction_a text not null, faction_b text not null, given numeric not null default 0, rite numeric not null default 0,
  primary key (day, faction_a, faction_b));
alter table public.world_care_rel add column if not exists rite numeric not null default 0;

create or replace function public.world_faction_rel_note(p_a text, p_b text, p_old numeric, p_new numeric) returns void
 language plpgsql set search_path to 'pg_catalog', 'public'
as $function$
declare o text := public.world_faction_stance(p_old); n text := public.world_faction_stance(p_new);
begin
  if p_new is null or o = n then return; end if;
  insert into public.world_faction_log(kind, faction_id, other_id, content)
  values ('relation', p_a, p_b, public.world_josa(public.world_mf_name(p_a), '과', '와') || ' ' || public.world_mf_name(p_b) || '의 관계가 ' || o || '에서 ' || public.world_josa(n, '으로', '로') || ' 바뀌었습니다.');
end $function$;
revoke all on function public.world_faction_rel_note(text, text, numeric, numeric) from public, anon, authenticated;

create or replace function public.world_care_rel_add(p_day date, p_a text, p_b text, p_target numeric, p_rite numeric) returns numeric
 language plpgsql set search_path to 'pg_catalog', 'public'
as $function$
declare fa text := least(p_a, p_b); fb text := greatest(p_a, p_b); cap numeric := (public.world_care_rules() -> 'rel' ->> 'pair_day')::numeric;
  g record; inc numeric; sc numeric;
begin
  perform pg_advisory_xact_lock(hashtext('yh_care_rel:' || fa || ':' || fb));
  select coalesce(x.given, 0) given, coalesce(x.rite, 0) rite into g from (select 1) d left join public.world_care_rel x on x.day = p_day and x.faction_a = fa and x.faction_b = fb;
  inc := greatest(0, least(cap - g.given, case when coalesce(p_rite, 0) > 0 then p_rite else coalesce(p_target, 0) - (g.given - g.rite) end));
  if inc <= 0 then return 0; end if;
  update public.world_faction_relations fr set score = least(100, round(fr.score + inc, 4)), updated_at = now()
   where fr.faction_a = fa and fr.faction_b = fb returning fr.score into sc;
  if sc is null then return 0; end if;
  insert into public.world_care_rel(day, faction_a, faction_b, given, rite) values (p_day, fa, fb, inc, case when coalesce(p_rite, 0) > 0 then inc else 0 end)
  on conflict (day, faction_a, faction_b) do update set given = public.world_care_rel.given + excluded.given, rite = public.world_care_rel.rite + excluded.rite;
  perform public.world_faction_rel_note(fa, fb, sc - inc, sc);
  return inc;
end $function$;
revoke all on function public.world_care_rel_add(date, text, text, numeric, numeric) from public, anon, authenticated;
alter table public.world_care_rel enable row level security;
revoke all on public.world_care_rel from anon, authenticated;
grant select on public.world_region_care, public.world_influence_ledger to fn_owner_field;

create or replace function public.world_influence_accrue(p_from timestamp with time zone, p_to timestamp with time zone)
 returns integer language plpgsql set search_path to 'pg_catalog', 'public'
as $function$
declare rr jsonb := public.world_faction_spread_rules(); dy date := (p_to at time zone 'Asia/Seoul')::date; n int;
begin
  with ev as (
    select e.actor_id, coalesce(e.payload ->> 'region_id', nd.region_id) region_id, public.world_influence_pts(e.event_type, e.payload) pts
    from public.world_events e left join public.world_exploration_nodes nd on e.event_type = 'gather' and nd.node_id::text = e.payload ->> 'node_id'
    where e.created_at > p_from and e.created_at <= p_to and e.event_type in ('combat', 'explore', 'gather')
    union all
    select x.owner_id, x.region_id, least(24, least(x.minutes, extract(epoch from x.finished_at - x.started_at) / 60) / 20.0) from public.world_expeditions x
    where x.finished_at > p_from and x.finished_at <= p_to and x.status = 'done'),
  per as (select coalesce(c.major_faction_id, '-') f, ev.region_id, ev.actor_id, least((rr ->> 'region_cap')::numeric, sum(ev.pts)) pts
          from ev join public.world_characters c on c.owner_id = ev.actor_id
          join public.world_map_regions mr on mr.region_id = ev.region_id
          where mr.active and not mr.is_safe_zone
          group by 1, 2, 3 having sum(ev.pts) > 0),
  per2 as (select f, region_id, actor_id, pts * least(1, (rr ->> 'person_cap')::numeric / sum(pts) over (partition by actor_id)) pts from per),
  used as (select l.owner_id, l.region_id, sum(l.raw) r from public.world_influence_ledger l
            where l.hr > p_to - interval '2 days' and (l.hr at time zone 'Asia/Seoul')::date = dy and not l.rite group by 1, 2),
  d1 as (select p.f, p.region_id, p.actor_id, greatest(0, least(p.pts, (rr ->> 'day_region_cap')::numeric - coalesce(u.r, 0))) pts
           from per2 p left join used u on u.owner_id = p.actor_id and u.region_id = p.region_id),
  ut as (select owner_id, sum(r) r from used group by 1),
  d2 as (select d1.f, d1.region_id, d1.actor_id,
                d1.pts * least(1, greatest(0, (rr ->> 'day_cap')::numeric - coalesce(ut.r, 0)) / sum(d1.pts) over (partition by d1.actor_id)) pts
           from d1 left join ut on ut.owner_id = d1.actor_id where d1.pts > 0)
  insert into public.world_influence_ledger(hr, owner_id, faction_id, region_id, raw, val)
  select p_to, d2.actor_id, d2.f, d2.region_id, round(d2.pts, 2), round(d2.pts, 2)
    from d2 where d2.pts > 0
  on conflict (owner_id, region_id, hr) do update set raw = public.world_influence_ledger.raw + excluded.raw, val = public.world_influence_ledger.val + excluded.val;
  get diagnostics n = row_count;
  return n;
end $function$;

create or replace function public.world_care_score(p_at timestamp with time zone, p_region text default null) returns void
 language plpgsql set search_path to 'pg_catalog', 'public'
as $function$
declare cr jsonb := public.world_care_rules(); w interval := make_interval(hours => (cr ->> 'window_h')::int); fl numeric := (cr ->> 'full')::numeric;
begin
  with sc as (select l.region_id, sum(l.raw) v, count(distinct l.owner_id) n
                from public.world_influence_ledger l where l.hr > p_at - w and l.hr <= p_at and (p_region is null or l.region_id = p_region) group by 1),
  fm as (select x.region_id, jsonb_agg(jsonb_build_object('f', x.faction_id, 'p', round(x.v, 1)) order by x.v desc) mix
           from (select l.region_id, l.faction_id, sum(l.raw) v from public.world_influence_ledger l
                  where l.hr > p_at - w and l.hr <= p_at and (p_region is null or l.region_id = p_region) group by 1, 2) x group by 1)
  insert into public.world_region_care as c (region_id, care, pts, people, mix, updated_at)
  select sc.region_id, round(least(100, sc.v * 100 / fl), 1), round(sc.v, 1), sc.n, coalesce(fm.mix, '[]'::jsonb), p_at
    from sc left join fm on fm.region_id = sc.region_id
  on conflict (region_id) do update set care = excluded.care, pts = excluded.pts, people = excluded.people, mix = excluded.mix, updated_at = excluded.updated_at
   where (c.care, c.pts, c.people, c.mix) is distinct from (excluded.care, excluded.pts, excluded.people, excluded.mix);
  update public.world_region_care c set care = 0, pts = 0, people = 0, mix = '[]'::jsonb, updated_at = p_at
   where c.pts <> 0 and (p_region is null or c.region_id = p_region)
     and not exists (select 1 from public.world_influence_ledger l where l.region_id = c.region_id and l.hr > p_at - w and l.hr <= p_at);
end $function$;

create or replace function public.world_care_rel_tick(p_at timestamp with time zone) returns int
 language plpgsql set search_path to 'pg_catalog', 'public'
as $function$
declare h jsonb := public.world_care_rules() -> 'rel'; per numeric := (h ->> 'per')::numeric; pd numeric := (h ->> 'person_day')::numeric;
  cap numeric := (h ->> 'pair_day')::numeric; today date := (p_at at time zone 'Asia/Seoul')::date; x record; n int := 0;
begin
  for x in
    with d as (select l.owner_id, l.faction_id mine, mr.home_faction_id theirs, sum(l.raw) r
                 from public.world_influence_ledger l join public.world_map_regions mr on mr.region_id = l.region_id
                where l.hr > p_at - interval '2 days' and (l.hr at time zone 'Asia/Seoul')::date = today
                  and l.faction_id <> '-' and not l.rite and mr.home_faction_id is not null and mr.home_faction_id <> l.faction_id
                group by 1, 2, 3)
    select least(d.mine, d.theirs) fa, greatest(d.mine, d.theirs) fb, least(cap, sum(least(pd, floor(d.r / per)))) tgt from d group by 1, 2
  loop
    if public.world_care_rel_add(today, x.fa, x.fb, x.tgt, 0) > 0 then n := n + 1; end if;
  end loop;
  delete from public.world_care_rel where day < today - 7;
  return n;
end $function$;

create or replace function public.world_influence_tick() returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $function$
declare t0 timestamptz; t1 timestamptz := now(); r record; sc numeric; rel int;
begin
  select value::timestamptz into t0 from public.world_app_meta where key = 'influence_at';
  t0 := greatest(coalesce(t0, t1 - interval '1 hour'), t1 - interval '3 hours');
  perform public.world_influence_accrue(t0, t1);
  delete from public.world_influence_ledger where hr < t1 - make_interval(days => (public.world_care_rules() ->> 'keep_days')::int);
  perform public.world_care_score(t1);

  for r in select fr.faction_a, fr.faction_b, fr.score from public.world_faction_relations fr loop
    update public.world_faction_relations fr set score = greatest(-100, least(100, round(fr.score + (fr.base - fr.score) * 0.01
      + least(1, 0.5 * (select count(distinct pm.party_id) from public.world_party_members pm
            join public.world_characters ca on ca.owner_id = pm.owner_id and ca.major_faction_id = r.faction_a
            join public.world_party_members pm2 on pm2.party_id = pm.party_id join public.world_characters cb on cb.owner_id = pm2.owner_id and cb.major_faction_id = r.faction_b
            where exists (select 1 from public.world_events e where e.actor_id = ca.owner_id and e.created_at > t0)
              and exists (select 1 from public.world_events e where e.actor_id = cb.owner_id and e.created_at > t0))), 2))), updated_at = t1
      where fr.faction_a = r.faction_a and fr.faction_b = r.faction_b returning score into sc;
    perform public.world_faction_rel_note(r.faction_a, r.faction_b, r.score, sc);
  end loop;
  rel := public.world_care_rel_tick(t1);

  insert into public.world_app_meta(key, value, changed_at) values ('influence_at', t1::text, now())
  on conflict (key) do update set value = excluded.value, changed_at = now();
  return jsonb_build_object('from', t0, 'to', t1, 'rel', rel);
end $function$;

create or replace function public.world_faction_weekly() returns jsonb
 language plpgsql set search_path to ''
as $function$
declare m jsonb := public.world_care_rules() -> 'merit'; per numeric := (m ->> 'per')::numeric; cap int := (m ->> 'week_cap')::int;
  who uuid; paid int := 0; total int := 0; w_end timestamptz;
begin
  select owner_id into who from public.world_staff order by owner_id limit 1;
  w_end := ((public.world_merit_week(now())::timestamp + make_interval(hours => (public.world_merit_rules() ->> 'reset_h')::int)) at time zone 'Asia/Seoul') + interval '2 minutes';
  with w as (select l.owner_id, l.faction_id, sum(l.raw) r from public.world_influence_ledger l
              where l.hr > w_end - interval '7 days' and l.hr <= w_end and l.faction_id <> '-' and not l.rite group by 1, 2 having sum(l.raw) > 0),
  pool as (select w.faction_id, sum(w.r) r from w group by 1),
  heads as (select w.owner_id, w.faction_id from w join public.world_characters c on c.owner_id = w.owner_id and c.major_faction_id = w.faction_id
              join public.world_faction_progress fp on fp.owner_id = w.owner_id and fp.faction_id = w.faction_id and fp.join_done_at is not null),
  share as (select h.owner_id, h.faction_id, least(cap, floor(pl.r / per / count(*) over (partition by h.faction_id)))::int amt, count(*) over (partition by h.faction_id) n
              from heads h join pool pl on pl.faction_id = h.faction_id),
  got as (
    update public.world_faction_progress p set merit = coalesce(p.merit, 0) + s.amt, updated_at = now()
      from share s where p.owner_id = s.owner_id and p.faction_id = s.faction_id and s.amt >= 1
    returning p.owner_id, p.faction_id, s.amt, s.n)
  insert into public.world_notifications(user_id, kind, title, content, payload)
  select g.owner_id, 'faction_week', '주간 세력 정산', '이번 주 ' || public.world_mf_name(g.faction_id) || ' 조사원 ' || g.n || '명이 함께 돌본 몫을 나눠 공훈 ' || g.amt || '을(를) 받았습니다.',
         jsonb_build_object('merit', g.amt, 'people', g.n)
    from got g;
  get diagnostics paid = row_count;
  select count(*) into total from public.world_region_care where pts > 0;
  if paid > 0 and who is not null then
    insert into public.world_chat_messages(channel_type, sender_id, sender_name, content)
    values ('global', who, '세력 소식', '주간 세력 정산 — 이번 주 조사원들이 함께 ' || total || '곳을 돌봤습니다. 세력마다 함께 돌본 몫을 돌본 조사원 ' || paid || '명이 똑같이 나눠 공훈을 받았습니다.');
  end if;
  return jsonb_build_object('paid', paid, 'regions', total);
end $function$;

create or replace function public.world_social_effect(p_key text) returns numeric
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); me record; reg record; v numeric := 0; mates int := 0; ally boolean := false; foe boolean := false; rel numeric; cv numeric;
begin
  if p_key not in ('gather_qty_pct', 'rare_loot_pct', 'healing_pct', 'encounter_pct', 'mental_loss_pct', 'incoming_damage_pct', 'clue_bonus_pct') then return 0; end if;
  select c.location, c.major_faction_id into me from public.world_characters c where c.owner_id = uid;
  if not found then return 0; end if;
  select r.region_id, r.control_faction_id, r.is_safe_zone into reg from public.world_map_regions r where r.region_id = (public.world_region_at(me.location)).region_id;
  if found then
    if not reg.is_safe_zone then
      select c.care into cv from public.world_region_care c where c.region_id = reg.region_id;
      if coalesce(cv, 0) > 0 then v := v + round(coalesce((public.world_care_rules() -> 'fx' ->> p_key)::numeric, 0) * cv / 100, 1); end if;
    end if;
    if me.major_faction_id is not null and reg.control_faction_id is not null then
      rel := public.world_faction_rel(me.major_faction_id, reg.control_faction_id);
      if rel >= 100 then v := v + coalesce((public.world_care_rules() -> 'land' -> 'own' ->> p_key)::numeric, 0);
      elsif rel >= 40 then v := v + coalesce((public.world_care_rules() -> 'land' -> 'ally' ->> p_key)::numeric, 0);
      elsif rel <= -40 and not reg.is_safe_zone then v := v + coalesce((public.world_care_rules() -> 'land' -> 'foe' ->> p_key)::numeric, 0);
      end if;
    end if;
  end if;
  select count(*), bool_or(public.world_faction_rel(me.major_faction_id, o.major_faction_id) >= 40 and me.major_faction_id is not null and o.major_faction_id is not null),
         bool_or(public.world_faction_rel(me.major_faction_id, o.major_faction_id) <= -40)
    into mates, ally, foe
  from public.world_party_members pm join public.world_party_members om on om.party_id = pm.party_id and om.owner_id <> pm.owner_id
  join public.world_characters o on o.owner_id = om.owner_id
  where pm.owner_id = uid and o.location = me.location and o.downed_at is null and not coalesce(o.is_dead, false);
  mates := least(coalesce(mates, 0), 3);
  if mates > 0 then
    v := v + case p_key when 'incoming_damage_pct' then -3 * mates when 'healing_pct' then 4 else 0 end;
    if ally then v := v + case p_key when 'clue_bonus_pct' then 5 when 'rare_loot_pct' then 2 else 0 end; end if;
    if foe then v := v + case p_key when 'mental_loss_pct' then 5 else 0 end; end if;
  end if;
  return v + public.world_project_area_fx(uid, p_key);
end $function$;

create or replace function public.world_influence_mine(p_uid uuid, p_region text, p_faction text) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare t0 timestamptz; rr jsonb := public.world_faction_spread_rules(); cap numeric := (rr ->> 'region_cap')::numeric; pcap numeric := (rr ->> 'person_cap')::numeric;
  here numeric; total numeric; dh numeric; dt numeric; dy date := (now() at time zone 'Asia/Seoul')::date; cv record;
begin
  if p_uid is null or not exists (select 1 from public.world_map_regions mr where mr.region_id = p_region and mr.active and not mr.is_safe_zone) then
    return null;
  end if;
  select value::timestamptz into t0 from public.world_app_meta where key = 'influence_at';
  t0 := greatest(coalesce(t0, now() - interval '1 hour'), now() - interval '3 hours');
  with ev as (
    select coalesce(e.payload ->> 'region_id', n.region_id) region_id, public.world_influence_pts(e.event_type, e.payload) pts
    from public.world_events e left join public.world_exploration_nodes n on e.event_type = 'gather' and n.node_id::text = e.payload ->> 'node_id'
    where e.actor_id = p_uid and e.event_type in ('combat', 'explore', 'gather') and e.created_at > t0
    union all
    select x.region_id, least(24, least(x.minutes, extract(epoch from x.finished_at - x.started_at) / 60) / 20.0) from public.world_expeditions x
    where x.owner_id = p_uid and x.status = 'done' and x.finished_at > t0),
  per as (select ev.region_id, sum(ev.pts) pts from ev join public.world_map_regions mr on mr.region_id = ev.region_id
          where mr.active and not mr.is_safe_zone group by 1)
  select coalesce(max(least(cap, pts)) filter (where region_id = p_region), 0), coalesce(sum(least(cap, pts)), 0) into here, total from per;
  select coalesce(sum(l.raw) filter (where l.region_id = p_region), 0), coalesce(sum(l.raw), 0) into dh, dt
    from public.world_influence_ledger l where l.owner_id = p_uid and l.hr > now() - interval '2 days' and (l.hr at time zone 'Asia/Seoul')::date = dy and not l.rite;
  select care, people into cv from public.world_region_care where region_id = p_region;
  return jsonb_build_object('n', round(here, 1), 'cap', cap, 'all', round(total, 1), 'all_cap', pcap,
    'day', round(least((rr ->> 'day_region_cap')::numeric, dh + here), 1), 'day_cap', (rr ->> 'day_region_cap')::numeric,
    'day_all', round(least((rr ->> 'day_cap')::numeric, dt + least(pcap, total)), 1), 'day_all_cap', (rr ->> 'day_cap')::numeric,
    'care', coalesce(cv.care, 0), 'people', coalesce(cv.people, 0),
    'next_at', date_trunc('hour', now() - interval '7 minutes') + interval '1 hour 7 minutes');
end $function$;

create or replace function public.world_faction_board() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); mine text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select major_faction_id into mine from public.world_characters where owner_id = uid;
  return jsonb_build_object('mine', mine,
    'factions', (select coalesce(jsonb_agg(jsonb_build_object('id', f.faction_id, 'name', f.faction_name,
        'members', (select count(*) from public.world_characters c where c.major_faction_id = f.faction_id and not coalesce(c.is_dead, false)),
        'regions', (select count(*) from public.world_map_regions r where r.active and r.home_faction_id = f.faction_id),
        'care', (select coalesce(round(sum(l.raw)), 0) from public.world_influence_ledger l where l.faction_id = f.faction_id and l.hr > now() - interval '7 days'))
        order by f.faction_name), '[]') from public.world_major_factions f where f.active),
    'relations', (select coalesce(jsonb_agg(jsonb_build_object('a', faction_a, 'b', faction_b, 'score', round(score), 'stance', public.world_faction_stance(score))), '[]') from public.world_faction_relations),
    'regions', (select coalesce(jsonb_agg(jsonb_build_object('id', r.region_id, 'name', r.region_name, 'home', r.home_faction_id, 'care', c.care, 'people', c.people,
        'mix', (select coalesce(jsonb_agg(m.v) filter (where m.ord <= 3), '[]') from jsonb_array_elements(c.mix) with ordinality m(v, ord)))
        order by c.care desc, r.min_level), '[]')
      from public.world_map_regions r join public.world_region_care c on c.region_id = r.region_id
     where r.active and not r.is_safe_zone and c.care > 0),
    'log', (select coalesce(jsonb_agg(jsonb_build_object('at', created_at, 'text', content) order by created_at desc), '[]') from (select * from public.world_faction_log where kind <> 'contest' order by id desc limit 12) l));
end $function$;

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

create or replace function public.world_care_map(p_region text) returns jsonb language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select jsonb_build_object('c', round(rc.care), 'f', case when rc.care >= (public.world_care_rules() ->> 'map_min')::numeric then coalesce((select jsonb_agg(m.v ->> 'f' order by m.ord) from jsonb_array_elements(rc.mix) with ordinality m(v, ord)
            where m.ord <= 4 and (m.v ->> 'p')::numeric >= rc.pts * 0.15), '[]'::jsonb) else '[]'::jsonb end)
    from public.world_region_care rc where rc.region_id = p_region and rc.care >= 1
$f$;
revoke all on function public.world_care_map(text) from public, anon;
grant execute on function public.world_care_map(text) to authenticated;

select pg_temp.yh_fix('world_map_snapshot', array[
  $a$'reachable',r.region_id=any(reach),$a$,
  $a$'reachable',r.region_id=any(reach),'care',public.world_care_map(r.region_id),$a$]);

create or replace function public.world_merit_rules() returns jsonb language sql immutable as $f$
  select jsonb_build_object(
    'reset_h', 0,
    'rare', jsonb_build_object('n', 2, 'pool', jsonb_build_array(
      jsonb_build_object('id', 'mz_herb_j', 'price', 500), jsonb_build_object('id', 'mz_wood_j', 'price', 500), jsonb_build_object('id', 'mz_stone_j', 'price', 500),
      jsonb_build_object('id', 'bj_map_1', 'price', 450), jsonb_build_object('id', 'bj_map_2', 'price', 550), jsonb_build_object('id', 'bj_map_3', 'price', 600),
      jsonb_build_object('id', 'pet_egg_3', 'price', 500))),
    'rite', jsonb_build_object('cost', 100, 'pts', 30, 'person_day', 1, 'region_day', 3, 'rel', 1),
    'project', jsonb_build_object('per', 50, 'day', 100))
$f$;
grant execute on function public.world_merit_rules() to public;

alter table public.world_influence_ledger add column if not exists rite boolean not null default false;

create table if not exists public.world_merit_rare_buys (
  owner_id uuid not null, day date not null, item_id text not null, price int not null, bought_at timestamptz not null default now(),
  primary key (owner_id, day, item_id));
create table if not exists public.world_merit_rites (
  id bigserial primary key, owner_id uuid not null, day date not null, region_id text not null, faction_id text not null, at timestamptz not null default now());
create index if not exists idx_world_merit_rites_day on public.world_merit_rites(day, region_id);
create index if not exists idx_world_merit_rites_owner on public.world_merit_rites(owner_id, day);
create table if not exists public.world_merit_project (
  owner_id uuid not null, day date not null, merit int not null default 0, primary key (owner_id, day));
alter table public.world_merit_rare_buys enable row level security;
alter table public.world_merit_rites enable row level security;
alter table public.world_merit_project enable row level security;
revoke all on public.world_merit_rare_buys, public.world_merit_rites, public.world_merit_project from anon, authenticated;

create or replace function public.world_merit_week(p_at timestamptz default now()) returns date language sql stable as $f$
  select date_trunc('week', (p_at at time zone 'Asia/Seoul') - make_interval(hours => (public.world_merit_rules() ->> 'reset_h')::int))::date
$f$;
grant execute on function public.world_merit_week(timestamptz) to public;

create or replace function public.world_merit_rare_list(p_week date) returns jsonb language sql stable as $f$
  select coalesce(jsonb_agg(x.v order by x.k), '[]'::jsonb) from (
    select v, md5(p_week::text || ':' || (v ->> 'id')) k from jsonb_array_elements(public.world_merit_rules() -> 'rare' -> 'pool') v
    order by md5(p_week::text || ':' || (v ->> 'id')) limit (public.world_merit_rules() -> 'rare' ->> 'n')::int) x
$f$;
grant execute on function public.world_merit_rare_list(date) to public;

create or replace function public.world_merit_rare_now(p_uid uuid) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare wk date := public.world_merit_week(); nxt timestamptz; dy date := (now() at time zone 'Asia/Seoul')::date;
begin
  nxt := ((wk + 7)::timestamp + make_interval(hours => (public.world_merit_rules() ->> 'reset_h')::int)) at time zone 'Asia/Seoul';
  return jsonb_build_object('until', nxt, 'items', (select coalesce(jsonb_agg(jsonb_build_object('item_id', r.v ->> 'id', 'price', (r.v ->> 'price')::int,
      'name', (select item_name from public.world_item_catalog where item_id = r.v ->> 'id'),
      'bought', exists (select 1 from public.world_merit_rare_buys b where b.owner_id = p_uid and b.day = dy and b.item_id = r.v ->> 'id'))), '[]'::jsonb)
    from jsonb_array_elements(public.world_merit_rare_list(wk)) r(v)));
end $function$;
revoke all on function public.world_merit_rare_now(uuid) from public, anon, authenticated;
grant execute on function public.world_merit_rare_now(uuid) to fn_owner_field;

create or replace function public.world_faction_vault_rare(p_item text) returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; p public.world_faction_progress%rowtype; wk date := public.world_merit_week(); dy date := (now() at time zone 'Asia/Seoul')::date;
  it jsonb; cost int; nm text; tier int;
begin perform public.world_travel_guard('비고 교환');
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  select * into c from public.world_characters where owner_id = uid for update;
  if c.major_faction_id is null then raise exception '대세력에 들어야 합니다.'; end if;
  p := public.world_faction_sync(uid);
  if p.join_done_at is null then raise exception '가입 퀘스트를 마치면 비고가 열립니다.'; end if;
  if c.location not in (select m.region_name from public.world_map_regions m where m.region_id = any (public.world_faction_home(c.major_faction_id))) then raise exception '세력 안전지대에서만 비고를 열 수 있습니다.'; end if;
  if c.health <= 0 or c.downed_at is not null then raise exception '전투불능 상태에서는 살 수 없습니다.'; end if;
  select r.v into it from jsonb_array_elements(public.world_merit_rare_list(wk)) r(v) where r.v ->> 'id' = p_item;
  if it is null then raise exception '이번 주 귀한 진열에 없는 물품입니다.'; end if;
  nm := coalesce((select item_name from public.world_item_catalog where item_id = p_item), p_item);
  if exists (select 1 from public.world_merit_rare_buys b where b.owner_id = uid and b.day = dy and b.item_id = p_item) then
    raise exception '「%」은(는) 오늘 이미 샀습니다. 세력을 옮겨도 하루에 하나입니다.', nm; end if;
  select (m ->> 'tier')::int into tier from jsonb_array_elements(public.world_bijang_rules() -> 'maps') m where m ->> 'id' = p_item;
  if tier is not null and public.world_bijang_held(uid, tier) >= coalesce((public.world_bijang_rules() ->> 'hold')::int, 1) then
    raise exception '같은 등급의 비장도를 이미 지니고 있습니다.' using hint = 'bj_hold'; end if;
  cost := (it ->> 'price')::int;
  if p.merit < cost then raise exception '공훈이 모자랍니다(% 필요, 지금 %).', cost, p.merit; end if;
  if public.world_bag_room(coalesce(c.inventory, '{}'::jsonb), p_item, public.world_bag_limit(uid)) < 1 then raise exception '가방 자리가 모자랍니다.'; end if;
  update public.world_faction_progress set merit = merit - cost, updated_at = now() where owner_id = uid and faction_id = c.major_faction_id and merit >= cost;
  if not found then raise exception '공훈이 모자랍니다.'; end if;
  insert into public.world_merit_rare_buys(owner_id, day, item_id, price) values (uid, dy, p_item, cost);
  update public.world_characters set inventory = public.world_inv_add(coalesce(inventory, '{}'::jsonb), p_item, 1), updated_at = now() where owner_id = uid;
  return jsonb_build_object('content', nm || '을(를) 받았습니다(공훈 ' || cost || ').', 'merit', p.merit - cost);
end $function$;
revoke all on function public.world_faction_vault_rare(text) from public, anon;
grant execute on function public.world_faction_vault_rare(text) to authenticated;

create or replace function public.world_faction_rite_list() returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); r jsonb := public.world_merit_rules() -> 'rite'; dy date := (now() at time zone 'Asia/Seoul')::date; c record; done int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select major_faction_id, location into c from public.world_characters where owner_id = uid;
  select count(*) into done from public.world_merit_rites where owner_id = uid and day = dy;
  return jsonb_build_object('cost', (r ->> 'cost')::int, 'pts', (r ->> 'pts')::int, 'person_day', (r ->> 'person_day')::int, 'region_day', (r ->> 'region_day')::int,
    'left', greatest(0, (r ->> 'person_day')::int - done), 'full', (public.world_care_rules() ->> 'full')::numeric,
    'regions', (select coalesce(jsonb_agg(jsonb_build_object('id', m.region_id, 'name', m.region_name, 'lv', m.min_level, 'home', m.home_faction_id,
        'care', coalesce(rc.care, 0), 'used', (select count(*) from public.world_merit_rites w where w.day = dy and w.region_id = m.region_id))
        order by m.min_level, m.region_name), '[]'::jsonb)
      from public.world_map_regions m left join public.world_region_care rc on rc.region_id = m.region_id
      where m.active and not m.is_safe_zone and not coalesce((public.world_domain_rules() -> m.territory_id ->> 'pin')::boolean, false)
        and public.world_region_open(uid, m.region_id)));
end $function$;
revoke all on function public.world_faction_rite_list() from public, anon;
grant execute on function public.world_faction_rite_list() to authenticated;

create or replace function public.world_faction_rite(p_region text) returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; p public.world_faction_progress%rowtype; r jsonb := public.world_merit_rules() -> 'rite';
  dy date := (now() at time zone 'Asia/Seoul')::date; m record; cost int := (r ->> 'cost')::int; pts numeric := (r ->> 'pts')::numeric;
  inc numeric := 0; cv numeric;
begin perform public.world_travel_guard('돌봄 의식');
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  select * into c from public.world_characters where owner_id = uid for update;
  if c.major_faction_id is null then raise exception '대세력에 들어야 합니다.'; end if;
  p := public.world_faction_sync(uid);
  if p.join_done_at is null then raise exception '가입 퀘스트를 마치면 올릴 수 있습니다.'; end if;
  if c.location not in (select x.region_name from public.world_map_regions x where x.region_id = any (public.world_faction_home(c.major_faction_id))) then raise exception '세력 안전지대에서만 의식을 올릴 수 있습니다.'; end if;
  if c.health <= 0 or c.downed_at is not null then raise exception '전투불능 상태에서는 올릴 수 없습니다.'; end if;
  select * into m from public.world_map_regions x where x.region_id = p_region and x.active and not x.is_safe_zone
     and not coalesce((public.world_domain_rules() -> x.territory_id ->> 'pin')::boolean, false);
  if not found or not public.world_region_open(uid, p_region) then raise exception '의식을 올릴 수 없는 지역입니다.'; end if;
  perform pg_advisory_xact_lock(hashtext('yh_rite:' || p_region));
  if (select count(*) from public.world_merit_rites where owner_id = uid and day = dy) >= (r ->> 'person_day')::int then
    raise exception '오늘은 이미 의식을 올렸습니다(하루 %번).', (r ->> 'person_day')::int; end if;
  if (select count(*) from public.world_merit_rites where region_id = p_region and day = dy) >= (r ->> 'region_day')::int then
    raise exception '「%」에는 오늘 의식이 %번 올라 더 올릴 수 없습니다.', m.region_name, (r ->> 'region_day')::int; end if;
  if p.merit < cost then raise exception '공훈이 모자랍니다(% 필요, 지금 %).', cost, p.merit; end if;
  update public.world_faction_progress set merit = merit - cost, updated_at = now() where owner_id = uid and faction_id = c.major_faction_id and merit >= cost;
  if not found then raise exception '공훈이 모자랍니다.'; end if;
  insert into public.world_merit_rites(owner_id, day, region_id, faction_id) values (uid, dy, p_region, c.major_faction_id);
  insert into public.world_influence_ledger(hr, owner_id, faction_id, region_id, raw, val, rite) values (now(), uid, c.major_faction_id, p_region, pts, pts, true)
  on conflict (owner_id, region_id, hr) do update set raw = public.world_influence_ledger.raw + excluded.raw, val = public.world_influence_ledger.val + excluded.val;
  if m.home_faction_id is not null and m.home_faction_id <> c.major_faction_id then
    inc := public.world_care_rel_add(dy, c.major_faction_id, m.home_faction_id, 0, (r ->> 'rel')::numeric);
  end if;
  perform public.world_care_score(now(), p_region);
  select care into cv from public.world_region_care where region_id = p_region;
  return jsonb_build_object('region', m.region_name, 'care', coalesce(cv, 0), 'merit', p.merit - cost, 'rel', inc,
    'content', public.world_josa(m.region_name, '에', '에') || ' 돌봄 의식을 올렸습니다(공훈 ' || cost || ') · 돌봄 ' || round(coalesce(cv, 0)) || '%' ||
      case when inc > 0 then ' · ' || public.world_josa(public.world_mf_name(m.home_faction_id), '과', '와') || '의 관계 +' || rtrim(rtrim(inc::text, '0'), '.') else '' end);
end $function$;
revoke all on function public.world_faction_rite(text) from public, anon;
grant execute on function public.world_faction_rite(text) to authenticated;

create or replace function public.world_merit_give_info(p_uid uuid, p_key text) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_merit_rules() -> 'project'; c record; used int; mer int;
begin
  if p_uid is null or p_key not like 'f:%' or public.world_project_role(p_uid, p_key) is distinct from 'member' then return null; end if;
  select major_faction_id into c from public.world_characters where owner_id = p_uid;
  select merit into mer from public.world_faction_progress where owner_id = p_uid and faction_id = c.major_faction_id;
  select merit into used from public.world_merit_project where owner_id = p_uid and day = (now() at time zone 'Asia/Seoul')::date;
  return jsonb_build_object('merit', coalesce(mer, 0), 'per', (r ->> 'per')::int, 'day', (r ->> 'day')::int, 'used', coalesce(used, 0));
end $function$;
revoke all on function public.world_merit_give_info(uuid, text) from public, anon, authenticated;
grant execute on function public.world_merit_give_info(uuid, text) to fn_owner_field;

create or replace function public.world_project_give_merit(p_merit int) returns jsonb
 language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; k text; p jsonb; mr jsonb := public.world_merit_rules() -> 'project'; per int := (mr ->> 'per')::int;
  today date := (now() at time zone 'Asia/Seoul')::date; cap int := (public.world_project_rules() -> 'pay' ->> 'day_cap')::int; before_pts int; used int; mer int; spend int; pts bigint;
  ct public.world_project_contrib%rowtype; row_before int; before_total bigint; ups jsonb := '[]'::jsonb; up jsonb; rid text; th bigint;
begin perform public.world_travel_guard('사업 납품');
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if p_merit is null or p_merit < 1 or p_merit > 10000 then raise exception '공훈 수가 올바르지 않습니다.'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if c.major_faction_id is null then raise exception '대세력에 들어야 합니다.'; end if;
  k := 'f:' || c.major_faction_id; p := public.world_project_rule(k);
  if p is null then raise exception '없는 사업입니다.'; end if;
  perform 1 from public.world_projects where project_key = k for update;
  select * into c from public.world_characters where owner_id = uid for update;
  if coalesce(c.is_dead, false) or c.health <= 0 or c.downed_at is not null then raise exception '전투불능 상태에서는 보탤 수 없습니다.'; end if;
  if public.world_project_role(uid, k) is distinct from 'member' then raise exception '가입 퀘스트를 마친 세력 조사원만 공훈을 보탤 수 있습니다.'; end if;
  rid := (public.world_region_at(c.location)).region_id;
  if not (p -> 'hubs' ? coalesce(rid, '')) then
    raise exception '%에서 보탭니다.', (select string_agg(m.region_name, '·') from public.world_map_regions m where m.region_id in (select jsonb_array_elements_text(p -> 'hubs')));
  end if;
  select merit into mer from public.world_faction_progress where owner_id = uid and faction_id = c.major_faction_id for update;
  insert into public.world_merit_project(owner_id, day) values (uid, today) on conflict do nothing;
  select merit into used from public.world_merit_project where owner_id = uid and day = today for update;
  before_pts := public.world_project_day_pts(uid, today);
  spend := least(p_merit, (mr ->> 'day')::int - used, coalesce(mer, 0), greatest(0, ceil((cap - before_pts)::numeric / per))::int);
  if spend <= 0 then
    raise exception '%', case when used >= (mr ->> 'day')::int then '오늘은 공훈을 더 보탤 수 없습니다(하루 ' || (mr ->> 'day') || ' 공훈까지).'
      when before_pts >= cap then '오늘은 사업 몫이 가득 찼습니다(모든 사업을 합쳐 하루 ' || to_char(cap, 'FM999,999,990') || '몫까지).' else '공훈이 모자랍니다.' end;
  end if;
  pts := least(spend::bigint * per, (cap - before_pts)::bigint);
  update public.world_faction_progress set merit = merit - spend, updated_at = now() where owner_id = uid and faction_id = c.major_faction_id;
  update public.world_merit_project set merit = merit + spend where owner_id = uid and day = today;
  insert into public.world_project_contrib(project_key, owner_id, day) values (k, uid, today) on conflict do nothing;
  select * into ct from public.world_project_contrib where project_key = k and owner_id = uid for update;
  row_before := case when ct.day = today then ct.day_pts else 0 end;
  before_total := ct.total;
  update public.world_project_contrib set total = total + pts, cur = cur + pts, day = today, day_pts = row_before + pts::int, updated_at = now()
   where project_key = k and owner_id = uid;
  update public.world_projects set total = total + pts, points = points + pts, updated_at = now() where project_key = k;
  loop
    up := public.world_project_stage_up(k, uid);
    exit when up is null;
    ups := ups || up;
  end loop;
  for th in select distinct ((t.rule ->> 'n')::bigint) from public.world_title_catalog t where t.rule ? 'project' and (t.rule ->> 'project' like '%:%' or t.rule ->> 'project' in ('faction', 'common')) loop
    if before_total < th and before_total + pts >= th then perform public.world_title_award_check(uid, 'project'); exit; end if;
  end loop;
  return jsonb_build_object('pts', pts, 'spent', spend, 'stage_up', ups,
    'content', '공훈 ' || spend || '을(를) 보태 ' || to_char(pts, 'FM999,999,990') || '몫이 되었습니다 · 오늘 ' || to_char(before_pts + pts, 'FM999,999,990') || '/' || to_char(cap, 'FM999,999,990') ||
      case when jsonb_array_length(ups) > 0 and ups -> -1 ? 'lap' then ' · 사업이 한 바퀴를 더 채웠습니다!' when jsonb_array_length(ups) > 0 then ' · 사업이 ' || (ups -> -1 ->> 'stage') || '단계를 마쳤습니다!' else '' end,
    'view', public.world_project_view(k));
end $function$;
revoke all on function public.world_project_give_merit(int) from public, anon;
grant execute on function public.world_project_give_merit(int) to authenticated;

select pg_temp.yh_fix('world_faction_snapshot()', array[
  $a$'vault', (select coalesce($a$,
  $a$'rare', public.world_merit_rare_now(uid), 'vault', (select coalesce($a$]);
select pg_temp.yh_fix('world_project_view(text)', array[
  $a$'after', pr.stage >= 5, 'laps', pr.laps);$a$,
  $a$'after', pr.stage >= 5, 'laps', pr.laps, 'merit_give', public.world_merit_give_info(uid, k));$a$]);
select pg_temp.yh_fix('world_character_purge(uuid)', array[
  $a$delete from public.world_quest_abandons where owner_id = p_uid;$a$,
  $a$delete from public.world_quest_abandons where owner_id = p_uid;
  delete from public.world_merit_rare_buys where owner_id = p_uid;
  delete from public.world_merit_rites where owner_id = p_uid;
  delete from public.world_merit_project where owner_id = p_uid;$a$]);

select cron.unschedule('yh-faction-week') where exists (select 1 from cron.job where jobname = 'yh-faction-week');
select cron.schedule('yh-faction-week', '5 15 * * 0', 'select public.world_faction_weekly()');

update public.world_map_regions set control_faction_id = home_faction_id, faction_control = public.world_mf_name(home_faction_id),
       control_changed_at = now(), contested = false
 where home_faction_id is not null and (control_faction_id is distinct from home_faction_id or contested);
update public.world_map_regions set contested = false where contested;
delete from public.world_region_contest;

select public.world_care_score(now());

update public.world_patch_notes set body = body || E'\n## 3.8.6\n'
  || E'땅을 빼앗고 지키는 겨루기는 세력마다 활발한 사람이 고르게 있을 때 어울리는 방식입니다. 지금은 세력마다 활동량이 크게 달라질 때가 잦아, 어느 쪽에도 공평한 선을 잡기 어렵습니다. 그래서 다음과 같은 방식으로 변경합니다.\n'
  || E'- [세력] 모든 지역은 본래 주인 세력의 땅으로 정해지고, 분쟁·지배 변경도 더 일어나지 않습니다. 지금 다른 세력 손에 있던 땅은 본래 주인에게 돌아갔습니다.\n'
  || E'- [세력] 영향력은 「돌봄」으로 바뀝니다. 누구든(대세력이 없어도) 안전지대 밖에서 활동하면 그 지역의 돌봄도가 함께 차고, 돌봄도가 찬 지역에서는 그곳에 있는 모두가 채집·희귀품·회복 덤을 받습니다. 아무도 찾지 않으면 사흘에 걸쳐 내려갑니다. 돌봄도가 찬 지역은 지도에 돌본 세력의 색 빗금으로 보입니다.\n'
  || E'- [세력] 다른 세력의 본래 땅을 돌보면 그 세력과의 관계가 오릅니다(하루 상한 있음). 같은 지역에서 함께 활동한다고 관계가 떨어지지 않습니다.\n'
  || E'- [세력] 주간 정산은 이제 세력마다 그 주에 함께 돌본 몫을 모아, 그 주에 돌봄을 쌓은 세력 조사원이 똑같이 나눠 공훈을 받습니다.\n'
  || E'- [세력] 돌봄 의식: 세력 거점 비고에서 공훈을 내고 열린 바깥 지역 한 곳에 의식을 올리면 그 지역의 돌봄이 오릅니다(한 사람 하루 한 번, 한 지역에 하루 몇 번까지). 다른 세력 땅에 올리면 그 세력과의 관계도 오릅니다.\n'
  || E'- [세력] 귀한 진열: 일곱 세력 비고에 같은 물품 두 가지가 한 주 동안 열려 있고, 매주 월요일 00:00(주간 정산과 같은 때)에 다른 두 가지로 바뀝니다(명소 재료 「…의 정」·비장도·빛나는 알 가운데). 한 사람이 품목마다 하루에 하나씩만 살 수 있고, 세력을 옮겨도 그날은 다시 살 수 없습니다.
'
  || E'- [사업] 내 세력 거점 사업에 물품 대신 공훈을 보탤 수 있습니다(하루 상한 있음, 사업 하루 몫 상한에 함께 셈).\n'
where note_id = '3.8.0' and position('## 3.8.6' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261130200000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;

-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
