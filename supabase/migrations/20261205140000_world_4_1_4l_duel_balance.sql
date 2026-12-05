do $$
declare
  r jsonb := public.world_tourney_rules();
begin
  if r ? 'spread' then raise exception 'tourney rules already patched'; end if;
  r := r || jsonb_build_object('crit_cap', 35, 'eva_cap', 20, 'spread', 0.1, 'pierce_keep', 0.5,
    'job', '{"medic":{"dealt":1.29,"taken":1.0},"scout":{"dealt":0.94,"taken":1.0},"tamer":{"dealt":0.86,"taken":1.0},"analyst":{"dealt":1.04,"taken":1.0},"exorcist":{"dealt":1.15,"taken":1.0},"spearman":{"dealt":1.06,"taken":1.0},"artificer":{"dealt":0.96,"taken":1.03},"formation":{"dealt":1.32,"taken":1.0},"sealmaster":{"dealt":0.94,"taken":1.03},"bloodknight":{"dealt":1.05,"taken":0.92}}'::jsonb);
  execute format('create or replace function public.world_tourney_rules() returns jsonb language plpgsql immutable set search_path to %L as $f$ begin return (%L)::jsonb; end $f$', 'pg_catalog, public', r::text);
end $$;

do $$
declare r jsonb := public.world_job_skill_rules();
begin
  if (r #>> '{artificer,duel,mul}')::numeric <> 1.7 then raise exception 'job skill rules shape changed'; end if;
  r := jsonb_set(r, '{artificer,duel,mul}', '1.4'::jsonb);
  execute format('create or replace function public.world_job_skill_rules() returns jsonb language plpgsql immutable set search_path to %L as $f$ begin return (%L)::jsonb; end $f$', 'pg_catalog, public', r::text);
end $$;

do $$
declare
  p oid := 'public.world_duel_run(uuid[],int[],jsonb[])'::regprocedure;
  def text := pg_get_functiondef(p);
  rp text[][] := array[
    array[$o$  rcap numeric := coalesce((tr ->> 'red_cap')::numeric, 60);$o$,
          $o$  rcap numeric := coalesce((tr ->> 'red_cap')::numeric, 60); sp numeric := coalesce((tr ->> 'spread')::numeric, 0.5);$o$],
    array[$o$begin
  for k in 1..cardinality(p_ids) loop$o$,
          $o$begin
  perform set_config('yh.duel_nobuff', '1', true);
  for k in 1..cardinality(p_ids) loop$o$],
    array[$o$  perform set_config('request.jwt.claims', coalesce(oc, ''), true);$o$,
          $o$  perform set_config('yh.duel_nobuff', '', true);
  perform set_config('request.jwt.claims', coalesce(oc, ''), true);$o$],
    array[$o$least(60, coalesce((st ->> 'crit_pct')$o$, $o$least(coalesce((tr ->> 'crit_cap')::numeric, 60), coalesce((st ->> 'crit_pct')$o$],
    array[$o$least(40, coalesce((st ->> 'evasion_pct')$o$, $o$least(coalesce((tr ->> 'eva_cap')::numeric, 40), coalesce((st ->> 'evasion_pct')$o$],
    array[$o$atk[i] := m_atk + (atk[i] - m_atk) * 0.5; crit[i] := m_crit + (crit[i] - m_crit) * 0.5; eva[i] := m_eva + (eva[i] - m_eva) * 0.5; red[i] := m_red + (red[i] - m_red) * 0.5;$o$,
          $o$atk[i] := m_atk + (atk[i] - m_atk) * sp; crit[i] := m_crit + (crit[i] - m_crit) * sp; eva[i] := m_eva + (eva[i] - m_eva) * sp; red[i] := m_red + (red[i] - m_red) * sp;$o$],
    array[$o$(1 - case when pierce then 0 else red[tgt] end / 100.0)$o$,
          $o$(1 - case when pierce then red[tgt] * coalesce((tr ->> 'pierce_keep')::numeric, 0) else red[tgt] end / 100.0)$o$]];
  i int;
begin
  for i in 1..array_length(rp, 1) loop
    if (length(def) - length(replace(def, rp[i][1], ''))) / length(rp[i][1]) <> 1 then raise exception 'duel_run shape changed at %', i; end if;
    def := replace(def, rp[i][1], rp[i][2]);
  end loop;
  execute def;
end $$;

do $$
declare
  p oid := 'public.world_status_effect_total(text)'::regprocedure;
  def text := pg_get_functiondef(p);
  o1 text := $o$declare yh_v numeric;$o$;
  n1 text := $o$declare yh_v numeric; yh_nf boolean := coalesce(current_setting('yh.duel_nobuff', true), '') = '1';$o$;
  o2 text := $o$ where cs.owner_id=public.fn_owner_auth_uid() and cs.expires_at>now()$o$;
  n2 text := $o$ where cs.owner_id=public.fn_owner_auth_uid() and cs.expires_at>now() and (not yh_nf or coalesce(cat.polarity, '') <> 'positive')$o$;
begin
  if position(o1 in def) = 0 or position(o2 in def) = 0 then raise exception 'status_effect_total shape changed'; end if;
  execute replace(replace(def, o1, n1), o2, n2);
end $$;

do $$
declare
  p oid := 'public.world_status_self(uuid,text)'::regprocedure;
  def text := pg_get_functiondef(p);
  o1 text := $o$   where cs.owner_id = p_owner and cs.expires_at > now()$o$;
  n1 text := $o$   where cs.owner_id = p_owner and cs.expires_at > now()
     and (coalesce(current_setting('yh.duel_nobuff', true), '') <> '1' or coalesce(cat.polarity, '') <> 'positive')$o$;
begin
  if position(o1 in def) = 0 then raise exception 'status_self shape changed'; end if;
  execute replace(def, o1, n1);
end $$;

update public.world_patch_notes set body = body || $pn$
- [비무] 비무·비무회 계산을 다시 맞췄습니다. 장비·능력치 차이는 더 적게 반영하고, 치명타·회피 상한을 낮췄습니다. 직업 보정에서 공격·치유 직업이 받는 피해를 덜 받던 몫을 없애고 직업마다 주는 피해를 다시 맞췄으며, 상대 방어를 무시하는 기술(파갑참·관통 찌르기)은 피해 감소를 절반만 무시하고 파갑참 배수를 낮췄습니다. 음식·비약·행사 등으로 얻은 이로운 상태는 비무에 들어가지 않습니다.
- [비무] 비무회 화면에서 상대를 쓰러뜨리는 순간 이김 연출이 뜨고, 다음 라운드가 새로고침 없이 바로 넘어옵니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205140000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
