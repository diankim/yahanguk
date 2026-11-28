create or replace function public.world_main_stat(p_job text, p_stat text) returns boolean language sql immutable set search_path to 'pg_catalog', 'public' as $f$
  select coalesce(public.world_job_change_rules() -> 'alloc' -> p_job, '[]'::jsonb) ? p_stat
$f$;
select pg_temp.yh_share('public.world_main_stat(text, text)');

create or replace function public.world_stat_cap_of(p_job text, p_stat text, p_level integer) returns integer language sql immutable set search_path to 'pg_catalog', 'public' as $f$
  select coalesce((public.world_job_base(p_job) ->> p_stat)::int, 5)
    + case when public.world_main_stat(p_job, p_stat) then floor(greatest(1, coalesce(p_level, 1)) * 1.5)::int else 0 end
$f$;

select pg_temp.yh_fix('world_allocate_stats', array[
$a$    continue when n = 0;$a$,
$a$    continue when n = 0;
    if not public.world_main_stat(c.job_key, k) then
      raise exception '%은(는) 지금 직업의 주 능력치가 아닙니다. 주 능력치(%)만 올릴 수 있습니다.', public.world_stat_name(k),
        (select string_agg(public.world_stat_name(x), '·') from jsonb_array_elements_text(public.world_job_change_rules() -> 'alloc' -> c.job_key) x) using hint = 'main_stat';
    end if;$a$
]);

create temp table yh_refund as
select c.owner_id, s.k, (to_jsonb(c) ->> s.k)::int - coalesce((public.world_job_base(c.job_key) ->> s.k)::int, 5) as n
  from public.world_characters c
 cross join unnest(array['strength', 'agility', 'vitality', 'perception', 'willpower', 'spirit_affinity']) s(k)
 where not public.world_main_stat(c.job_key, s.k)
   and (to_jsonb(c) ->> s.k)::int > coalesce((public.world_job_base(c.job_key) ->> s.k)::int, 5);

update public.world_characters c set
  strength = c.strength - coalesce((select n from yh_refund r where r.owner_id = c.owner_id and r.k = 'strength'), 0),
  agility = c.agility - coalesce((select n from yh_refund r where r.owner_id = c.owner_id and r.k = 'agility'), 0),
  vitality = c.vitality - coalesce((select n from yh_refund r where r.owner_id = c.owner_id and r.k = 'vitality'), 0),
  perception = c.perception - coalesce((select n from yh_refund r where r.owner_id = c.owner_id and r.k = 'perception'), 0),
  willpower = c.willpower - coalesce((select n from yh_refund r where r.owner_id = c.owner_id and r.k = 'willpower'), 0),
  spirit_affinity = c.spirit_affinity - coalesce((select n from yh_refund r where r.owner_id = c.owner_id and r.k = 'spirit_affinity'), 0),
  stat_points = coalesce(c.stat_points, 0) + (select sum(n) from yh_refund r where r.owner_id = c.owner_id),
  updated_at = now()
 where exists (select 1 from yh_refund r where r.owner_id = c.owner_id);

insert into public.world_notifications(user_id, kind, title, content, payload)
select r.owner_id, 'guide', '능력치 포인트를 돌려드렸습니다',
  '이제 능력치는 직업마다 주 능력치 셋(' || (select string_agg(public.world_stat_name(x), '·') from jsonb_array_elements_text(public.world_job_change_rules() -> 'alloc' -> c.job_key) x)
    || ')만 올릴 수 있습니다. 주 능력치가 아닌 곳에 넣어 두었던 ' || sum(r.n) || '점을 능력치 포인트로 돌려드렸습니다. 캐릭터 › 성장에서 주 능력치에 다시 나눠 주세요.',
  jsonb_build_object('tip', 'main_stat', 'n', sum(r.n))
  from yh_refund r join public.world_characters c on c.owner_id = r.owner_id
 group by r.owner_id, c.job_key;
