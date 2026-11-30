-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

lock table public.world_characters, public.world_map_regions, public.world_region_contest, public.world_influence_ledger, public.world_faction_relations, public.world_faction_progress, public.world_patch_notes, public.world_app_meta in access exclusive mode;

create or replace function public.world_care_rules() returns jsonb language sql immutable as $f$
  select jsonb_build_object(
    'window_h', 72, 'keep_days', 8, 'full', 150, 'map_min', 30,
    'fx', jsonb_build_object('gather_qty_pct', 5, 'rare_loot_pct', 2, 'healing_pct', 3),
    'rel', jsonb_build_object('per', 30, 'person_day', 3, 'pair_day', 10),
    'merit', jsonb_build_object('per', 10, 'week_cap', 30))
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
  day date not null, faction_a text not null, faction_b text not null, given numeric not null default 0,
  primary key (day, faction_a, faction_b));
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
            where l.hr > p_to - interval '2 days' and (l.hr at time zone 'Asia/Seoul')::date = dy group by 1, 2),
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

create or replace function public.world_care_score(p_at timestamp with time zone) returns void
 language plpgsql set search_path to 'pg_catalog', 'public'
as $function$
declare cr jsonb := public.world_care_rules(); w interval := make_interval(hours => (cr ->> 'window_h')::int); fl numeric := (cr ->> 'full')::numeric;
begin
  with sc as (select l.region_id, sum(l.raw) v, count(distinct l.owner_id) n, max(l.hr) last_hr
                from public.world_influence_ledger l where l.hr > p_at - w and l.hr <= p_at group by 1),
  fm as (select x.region_id, jsonb_agg(jsonb_build_object('f', x.faction_id, 'p', round(x.v, 1)) order by x.v desc) mix
           from (select l.region_id, l.faction_id, sum(l.raw) v from public.world_influence_ledger l where l.hr > p_at - w and l.hr <= p_at group by 1, 2) x group by 1)
  insert into public.world_region_care(region_id, care, pts, people, mix, updated_at)
  select sc.region_id, round(least(100, sc.v * 100 / fl), 1), round(sc.v, 1), sc.n, coalesce(fm.mix, '[]'::jsonb), p_at
    from sc left join fm on fm.region_id = sc.region_id
  on conflict (region_id) do update set care = excluded.care, pts = excluded.pts, people = excluded.people, mix = excluded.mix, updated_at = excluded.updated_at;
  update public.world_region_care c set care = 0, pts = 0, people = 0, mix = '[]'::jsonb, updated_at = p_at
   where c.pts <> 0 and not exists (select 1 from public.world_influence_ledger l where l.region_id = c.region_id and l.hr > p_at - w and l.hr <= p_at);
end $function$;

create or replace function public.world_care_rel_tick(p_at timestamp with time zone) returns int
 language plpgsql set search_path to 'pg_catalog', 'public'
as $function$
declare h jsonb := public.world_care_rules() -> 'rel'; per numeric := (h ->> 'per')::numeric; pd numeric := (h ->> 'person_day')::numeric;
  cap numeric := (h ->> 'pair_day')::numeric; today date := (p_at at time zone 'Asia/Seoul')::date; x record; sc numeric; inc numeric; n int := 0;
  old_stance text; new_stance text;
begin
  for x in
    with d as (select l.owner_id, l.faction_id mine, mr.home_faction_id theirs, sum(l.raw) r
                 from public.world_influence_ledger l join public.world_map_regions mr on mr.region_id = l.region_id
                where l.hr > p_at - interval '2 days' and (l.hr at time zone 'Asia/Seoul')::date = today
                  and l.faction_id <> '-' and mr.home_faction_id is not null and mr.home_faction_id <> l.faction_id
                group by 1, 2, 3),
    t as (select least(d.mine, d.theirs) fa, greatest(d.mine, d.theirs) fb, least(cap, sum(least(pd, floor(d.r / per)))) tgt from d group by 1, 2)
    select t.fa, t.fb, t.tgt - coalesce(g.given, 0) inc from t left join public.world_care_rel g on g.day = today and g.faction_a = t.fa and g.faction_b = t.fb
     where t.tgt > coalesce(g.given, 0)
  loop
    inc := x.inc;
    update public.world_faction_relations fr set score = least(100, round(fr.score + inc, 4)), updated_at = p_at
     where fr.faction_a = x.fa and fr.faction_b = x.fb returning fr.score into sc;
    insert into public.world_care_rel(day, faction_a, faction_b, given) values (today, x.fa, x.fb, inc)
    on conflict (day, faction_a, faction_b) do update set given = public.world_care_rel.given + excluded.given;
    if sc is not null then
      n := n + 1;
      old_stance := public.world_faction_stance(sc - inc); new_stance := public.world_faction_stance(sc);
      if new_stance <> old_stance then
        insert into public.world_faction_log(kind, faction_id, other_id, content)
        values ('relation', x.fa, x.fb, public.world_josa(public.world_mf_name(x.fa), '과', '와') || ' ' || public.world_mf_name(x.fb) || '의 관계가 ' || old_stance || '에서 ' || public.world_josa(new_stance, '으로', '로') || ' 바뀌었습니다.');
      end if;
    end if;
  end loop;
  delete from public.world_care_rel where day < today - 7;
  return n;
end $function$;

create or replace function public.world_influence_tick() returns jsonb
 language plpgsql set search_path to 'pg_catalog', 'public'
as $function$
declare t0 timestamptz; t1 timestamptz := now(); r record; old_stance text; new_stance text; sc numeric; rel int;
begin
  select value::timestamptz into t0 from public.world_app_meta where key = 'influence_at';
  t0 := greatest(coalesce(t0, t1 - interval '1 hour'), t1 - interval '3 hours');
  perform public.world_influence_accrue(t0, t1);
  delete from public.world_influence_ledger where hr < t1 - make_interval(days => (public.world_care_rules() ->> 'keep_days')::int);
  perform public.world_care_score(t1);

  for r in select fr.faction_a, fr.faction_b, fr.score from public.world_faction_relations fr loop
    old_stance := public.world_faction_stance(r.score);
    update public.world_faction_relations fr set score = greatest(-100, least(100, round(fr.score + (fr.base - fr.score) * 0.01
      + least(1, 0.5 * (select count(distinct pm.party_id) from public.world_party_members pm
            join public.world_characters ca on ca.owner_id = pm.owner_id and ca.major_faction_id = r.faction_a
            join public.world_party_members pm2 on pm2.party_id = pm.party_id join public.world_characters cb on cb.owner_id = pm2.owner_id and cb.major_faction_id = r.faction_b
            where exists (select 1 from public.world_events e where e.actor_id = ca.owner_id and e.created_at > t0)
              and exists (select 1 from public.world_events e where e.actor_id = cb.owner_id and e.created_at > t0))), 2))), updated_at = t1
      where fr.faction_a = r.faction_a and fr.faction_b = r.faction_b returning score into sc;
    new_stance := public.world_faction_stance(sc);
    if new_stance <> old_stance then
      insert into public.world_faction_log(kind, faction_id, other_id, content)
      values ('relation', r.faction_a, r.faction_b, public.world_josa(public.world_mf_name(r.faction_a), '과', '와') || ' ' || public.world_mf_name(r.faction_b) || '의 관계가 ' || old_stance || '에서 ' || public.world_josa(new_stance, '으로', '로') || ' 바뀌었습니다.');
    end if;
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
  who uuid; paid int := 0; total int := 0;
begin
  select owner_id into who from public.world_staff order by owner_id limit 1;
  with w as (select l.owner_id, sum(l.raw) r, count(distinct l.region_id) n from public.world_influence_ledger l
              where l.hr > now() - interval '7 days' group by 1),
  got as (
    update public.world_faction_progress p set merit = coalesce(p.merit, 0) + least(cap, floor(w.r / per))::int, updated_at = now()
      from w join public.world_characters c on c.owner_id = w.owner_id
     where p.owner_id = w.owner_id and p.faction_id = c.major_faction_id and p.join_done_at is not null and floor(w.r / per) >= 1
    returning p.owner_id, least(cap, floor(w.r / per))::int amt, w.n)
  insert into public.world_notifications(user_id, kind, title, content, payload)
  select g.owner_id, 'faction_week', '주간 세력 정산', '이번 주 ' || g.n || '곳을 돌봐 공훈 ' || g.amt || '을(를) 받았습니다.', jsonb_build_object('merit', g.amt, 'regions', g.n)
    from got g;
  get diagnostics paid = row_count;
  select count(*) into total from public.world_region_care where pts > 0;
  if paid > 0 and who is not null then
    insert into public.world_chat_messages(channel_type, sender_id, sender_name, content)
    values ('global', who, '세력 소식', '주간 세력 정산 — 이번 주 조사원들이 함께 ' || total || '곳을 돌봤습니다. 세력 조사원 ' || paid || '명이 돌본 만큼 공훈을 받았습니다.');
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
      if rel >= 100 then v := v + case p_key when 'gather_qty_pct' then 8 when 'rare_loot_pct' then 3 when 'healing_pct' then 5 else 0 end;
      elsif rel >= 40 then v := v + case p_key when 'gather_qty_pct' then 4 when 'healing_pct' then 3 else 0 end;
      elsif rel <= -40 and not reg.is_safe_zone then v := v + case p_key when 'encounter_pct' then 8 when 'mental_loss_pct' then 5 else 0 end;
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
    from public.world_influence_ledger l where l.owner_id = p_uid and l.hr > now() - interval '2 days' and (l.hr at time zone 'Asia/Seoul')::date = dy;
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
  select jsonb_build_object('c', round(rc.care), 'f', coalesce((select jsonb_agg(m.v ->> 'f' order by m.ord) from jsonb_array_elements(rc.mix) with ordinality m(v, ord)
            where m.ord <= 4 and (m.v ->> 'p')::numeric >= rc.pts * 0.15), '[]'::jsonb))
    from public.world_region_care rc where rc.region_id = p_region and rc.care >= (public.world_care_rules() ->> 'map_min')::numeric
$f$;
revoke all on function public.world_care_map(text) from public, anon;
grant execute on function public.world_care_map(text) to authenticated;

select pg_temp.yh_fix('world_map_snapshot', array[
  $a$'reachable',r.region_id=any(reach),$a$,
  $a$'reachable',r.region_id=any(reach),'care',public.world_care_map(r.region_id),$a$]);

update public.world_map_regions set control_faction_id = home_faction_id, faction_control = public.world_mf_name(home_faction_id),
       control_changed_at = now(), contested = false
 where home_faction_id is not null and (control_faction_id is distinct from home_faction_id or contested);
update public.world_map_regions set contested = false where contested;
delete from public.world_region_contest;

select public.world_care_score(now());

update public.world_patch_notes set body = body || E'\n## 3.8.6\n'
  || E'- [세력] 세력끼리 땅을 빼앗는 겨루기를 없앴습니다. 모든 지역은 본래 주인 세력의 땅으로 정해지고, 분쟁·지배 변경도 더 일어나지 않습니다. 지금 다른 세력 손에 있던 땅은 본래 주인에게 돌아갔습니다.\n'
  || E'- [세력] 영향력은 「돌봄」으로 바뀝니다. 누구든(대세력이 없어도) 안전지대 밖에서 활동하면 그 지역의 돌봄도가 함께 차고, 돌봄도가 찬 지역에서는 그곳에 있는 모두가 채집·희귀품·회복 덤을 받습니다. 아무도 찾지 않으면 사흘에 걸쳐 내려갑니다.\n'
  || E'- [세력] 다른 세력의 본래 땅을 돌보면 그 세력과의 관계가 오릅니다(하루 상한 있음). 같은 지역에서 함께 활동한다고 관계가 떨어지지 않습니다.\n'
  || E'- [세력] 주간 정산은 이제 한 주 동안 돌본 만큼 조사원마다 공훈을 줍니다.\n'
where note_id = '3.8.0' and position('## 3.8.6' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261130200000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;


-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
