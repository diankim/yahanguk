create or replace function public.world_contrib_rules()
 returns jsonb
 language sql
 immutable
as $function$ select '{"deal": 0.6, "heal": 0.05, "hold": 0.2, "boost": 0.1, "press": 1, "result": 0.3, "eff_cap": 2, "job_mul": {"medic": 0.98, "scout": 1.0, "tamer": 0.95, "analyst": 1.25, "exorcist": 1.15, "spearman": 1.0, "artificer": 0.98, "formation": 1.0, "sealmaster": 1.0, "bloodknight": 1.1}, "guard_mul": {"formation": 0.6}, "hit1_mul": 5, "leech_mul": {"bloodknight": 10}, "heal_need": 0.25, "boost_need": 0.1, "act": 0.2}'::jsonb $function$;

create or replace function public.world_contrib_shares(p_rows jsonb)
 returns jsonb
 language plpgsql
 immutable
 set search_path to 'pg_catalog', 'public'
as $function$
declare r jsonb := public.world_contrib_rules(); res jsonb;
begin
  with m0 as (
    select x, x ->> 'id' id, coalesce(x ->> 'job', (select c.job_key from public.world_characters c where c.owner_id::text = x ->> 'id')) job
      from jsonb_array_elements(coalesce(p_rows, '[]'::jsonb)) x),
  m as (
    select m0.id, m0.job, nullif((x ->> 'jm')::numeric, 0) jm,
        coalesce((x -> 'cr' ->> 'dmg')::numeric, 0) dmg,
        coalesce((x -> 'cr' ->> 'boost')::numeric, 0) boost,
        coalesce((x -> 'cr' ->> 'heal')::numeric, 0) heal,
        coalesce((x -> 'cr' ->> 'taken')::numeric, 0) taken,
        coalesce((x -> 'cr' ->> 'guard')::numeric, 0) guard,
        coalesce((x -> 'cr' ->> 'guard')::numeric, 0) + coalesce((x -> 'cr' ->> 'hit1')::numeric, 0) * coalesce((r ->> 'hit1_mul')::numeric, 1)
          + coalesce((x -> 'cr' ->> 'heal_self')::numeric, 0) * coalesce((r -> 'leech_mul' ->> m0.job)::numeric, 0) hold,
        nullif((x ->> 'atk')::numeric, 0) atk,
        coalesce(x -> 'cr', '{}'::jsonb) <> '{}'::jsonb active
      from m0),
  a as (select coalesce(avg(atk), 1) aa, greatest(1, count(*) filter (where active)) n from m),
  e as (select m.*, m.dmg / greatest(coalesce(m.atk, a.aa), a.aa / (r ->> 'eff_cap')::numeric, 1) eff from m, a),
  t as (select sum(dmg) d, sum(eff) ef, sum(hold) h, sum(heal) hl, sum(boost) b, sum(taken) tk, sum(taken + guard) pr from e),
  w as (select (r ->> 'deal')::numeric * (t.d > 0)::int wd,
        (r ->> 'hold')::numeric * (t.h > 0)::int * least(1, t.pr / (a.n * 100 * (r ->> 'press')::numeric)) wh,
        (r ->> 'heal')::numeric * (t.hl > 0)::int * least(1, t.pr / (a.n * 100 * (r ->> 'press')::numeric))
        * least(1, t.hl / greatest(1, (r ->> 'heal_need')::numeric * t.tk)) whl,
        (r ->> 'boost')::numeric * (t.b > 0)::int * least(1, t.b / greatest(1, (r ->> 'boost_need')::numeric * t.d)) wb
        from t, a),
  s as (select e.id,
        w.wd * case when t.d > 0 then (r ->> 'result')::numeric * e.dmg / t.d + (1 - (r ->> 'result')::numeric) * e.eff / t.ef else 0 end
        + w.wh * case when t.h > 0 then e.hold / t.h else 0 end
        + w.whl * case when t.hl > 0 then e.heal / t.hl else 0 end
        + w.wb * case when t.b > 0 then e.boost / t.b else 0 end v
        from e, t, w)
  select coalesce(jsonb_object_agg(s.id, case when z.tot > 0 then round(s.v / z.tot * 100, 1) else 0 end), '{}'::jsonb) into res
    from (select s.id, s.v * coalesce(e.jm, (r -> 'job_mul' ->> e.job)::numeric, 1) v from s join e using (id)) s,
         (select sum(s.v * coalesce(e.jm, (r -> 'job_mul' ->> e.job)::numeric, 1)) tot from s join e using (id)) z;
  if coalesce((r ->> 'act')::numeric, 0) > 0 and exists (select 1 from jsonb_array_elements(coalesce(p_rows, '[]'::jsonb)) x where x ? 'acts') then
    with q as (select x ->> 'id' id, greatest(0, coalesce((x ->> 'acts')::numeric, 0)) n from jsonb_array_elements(p_rows) x),
      qt as (select sum(n) tn from q)
    select coalesce(jsonb_object_agg(q.id, round(coalesce((res ->> q.id)::numeric, 0) * (1 - (r ->> 'act')::numeric)
        + case when qt.tn > 0 then q.n / qt.tn * 100 else 0 end * (r ->> 'act')::numeric, 1)), '{}'::jsonb) into res
      from q, qt;
  end if;
  return res;
end $function$;

update public.world_patch_notes set body = body || E'\n## 12월 14일 업데이트\n- [기여도] 혈기사가 피흡으로 채운 체력을 기여도의 버팀 갈래에 셉니다. 맞고 피흡으로 버티는 혈기사의 방패 몫이 제대로 잡힙니다.\n'
  where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261214000000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
