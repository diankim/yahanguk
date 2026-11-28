with k as (select 3.0 peer_x, 3.0 rate_x, 5000 rate_min_gain, 5 peer_min_n, interval '7 day' win),
inc as (
  select l.owner_id, l.created_at, l.action src, coalesce(l.details ->> 'npc', l.details ->> 'key', l.details ->> 'project', '') sub, l.currency_delta g
    from public.world_economy_ledger l, k where l.currency_delta > 0 and l.created_at > now() - k.win and l.action not like 'admin%'
  union all
  select e.actor_id, e.created_at, e.event_type, coalesce(e.payload ->> 'kind', ''), (e.payload ->> 'gil')::int
    from public.world_events e, k where e.created_at > now() - k.win and e.event_type in ('commission', 'explore')
     and jsonb_typeof(e.payload -> 'gil') = 'number' and (e.payload ->> 'gil')::int > 0
),
subs as (select src, sub, count(*) n, avg(g) av, max(g) mx from inc group by 1, 2),
med as (select src, percentile_cont(0.5) within group (order by av) md, count(*) nsub from subs group by 1),
peer as (
  select '길마다 한 번에 주는 전' what, s.src || case when s.sub <> '' then ' · ' || s.sub else '' end who,
         format('한 번 평균 %s전(같은 갈래 중간값 %s전의 %s배) · 최대 %s전 · %s번', round(s.av), round(m.md), round((s.av / nullif(m.md, 0))::numeric, 1), s.mx, s.n) detail
    from subs s join med m using (src), k where m.nsub >= 2 and s.n >= k.peer_min_n and s.av > k.peer_x * m.md
),
d as (select max(day) d1 from public.world_gil_daily),
snap as (
  select a.owner_id, b.at t0, a.at t1, a.gil - b.gil gain
    from public.world_gil_daily a join public.world_gil_daily b on b.owner_id = a.owner_id and b.day = a.day - 1, d where a.day = d.d1
),
act as (
  select s.owner_id, s.gain, (select count(distinct date_trunc('hour', e.created_at) + floor(extract(minute from e.created_at) / 10) * interval '10 min')
                              from public.world_events e where e.actor_id = s.owner_id and e.created_at >= s.t0 and e.created_at < s.t1) / 6.0 hrs
    from snap s
),
rate as (select owner_id, gain, hrs, gain / hrs r from act where hrs >= 1 and gain > 0),
rmed as (select percentile_cont(0.5) within group (order by r) md from rate),
hot as (
  select '시간당 번 전' what, c.character_name who,
         format('하루 +%s전 · 움직인 %s시간 · 시간당 %s전(중간값 %s전의 %s배) · 많이 번 길: %s', r.gain, round(r.hrs, 1), round(r.r), round(m.md), round((r.r / nullif(m.md, 0))::numeric, 1),
           coalesce((select string_agg(x.src || case when x.sub <> '' then '·' || x.sub else '' end || ' ' || x.g || '전', ', ' order by x.g desc)
                       from (select i.src, i.sub, sum(i.g) g from inc i, snap s where i.owner_id = r.owner_id and s.owner_id = r.owner_id and i.created_at >= s.t0 and i.created_at < s.t1
                             group by 1, 2 order by 3 desc limit 3) x), '기록된 길 없음(퀘스트·원정·보스 등)')) detail
    from rate r join public.world_characters c using (owner_id), rmed m, k where r.r > k.rate_x * m.md and r.gain >= k.rate_min_gain
),
alls as (select * from peer union all select * from hot)
select * from alls
union all
select '전 흐름 점검', '이상 없음', format('기준: 같은 갈래 %s배 · 시간당 중간값 %s배(하루 +%s전 이상)', k.peer_x, k.rate_x, k.rate_min_gain) from k where not exists (select 1 from alls);
