create or replace function public.world_contrib_rules() returns jsonb
language sql immutable
as $f$ select '{"deal": 0.6, "heal": 0.05, "hold": 0.2, "boost": 0.1, "press": 1, "result": 0.3, "eff_cap": 2, "job_mul": {"medic": 0.98, "scout": 1.0, "tamer": 0.95, "analyst": 1.25, "exorcist": 1.15, "spearman": 1.0, "artificer": 0.98, "formation": 1.0, "sealmaster": 1.0, "bloodknight": 1.1}, "guard_mul": {"formation": 0.6}, "hit1_mul": 5, "heal_need": 0.25, "boost_need": 0.1, "act": 0.2}'::jsonb $f$;

do $m$
declare d text := pg_get_functiondef('public.world_contrib_shares(jsonb)'::regprocedure);
  o text := $o$coalesce((x -> 'cr' ->> 'guard')::numeric, 0) + coalesce((x -> 'cr' ->> 'hit1')::numeric, 0) hold,$o$;
  n text := $o$coalesce((x -> 'cr' ->> 'guard')::numeric, 0) + coalesce((x -> 'cr' ->> 'hit1')::numeric, 0) * coalesce((r ->> 'hit1_mul')::numeric, 1) hold,$o$;
begin
  if position(n in d) > 0 then return; end if;
  if (length(d) - length(replace(d, o, ''))) / length(o) <> 1 then raise exception 'contrib_shares fragment not unique'; end if;
  execute replace(d, o, n);
end $m$;

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 11일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 11일' || E' 업데이트\n' else '' end
  || $n$- [기여도] 합동 토벌·우두머리 싸움의 기여도에서, 나를 노린 공격을 직접 받아 낸 피해를 버팀 갈래에 더 무겁게 셉니다. 진법가가 보호막·결계로 미리 막아 준 피해는 버팀 갈래에서 조금 덜 셉니다. 앞을 막아 서서 실제로 맞아 준 방패 직업의 몫이 오르고, 진법가 몫이 다른 직업과 비슷한 선으로 맞춰집니다.
$n$ where note_id = '4.0.0' and position('나를 노린 공격을 직접 받아 낸 피해를 버팀 갈래에 더 무겁게' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261212000000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
