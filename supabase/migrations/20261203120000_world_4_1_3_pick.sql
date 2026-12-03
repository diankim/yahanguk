create or replace function pg_temp.yh_fixn(p_name text, p_pairs text[], p_counts int[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> coalesce(p_counts[i], 1) then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

update public.world_skill_catalog set slot = 'a', description = '택일 기술(겨눔) · 싸움의 첫 공격은 허상·회피에 막히지 않는다' where skill_id = 'ranged_x13' and slot = 'extra';
update public.world_skill_catalog set slot = 'a', description = '택일 기술(겨눔) · 비금·천상 요괴에게 원거리 피해 +25%, 그 밖의 요괴에게 +8%' where skill_id = 'ranged_x30' and slot = 'extra';
update public.world_skill_catalog set description = '택일 기술(겨눔) · 적 체력이 70% 위면 원거리 피해 +30%(선제 저격)' where skill_id = 'ranged_c24a';
update public.world_skill_catalog set description = '택일 기술(연사) · 원거리 공격 때 20% 확률로 연사(두 번째 화살 피해 60%)' where skill_id = 'ranged_c24b';
update public.world_skill_catalog set description = '택일 기술(겨눔) · 원거리 공격이 결계·껍질을 무시하고 꿰뚫는다' where skill_id = 'ranged_c43a';
update public.world_skill_catalog set description = '택일 기술(연사) · 연사가 나가면 50% 확률로 세 번째 화살(피해 60%)' where skill_id = 'ranged_c43b';
update public.world_skill_catalog set slot = 'a', description = '택일 기술(사냥) · 싸움의 첫 공격 차례에 동무의 동작이 반드시 터진다' where skill_id = 'taming_x13' and slot = 'extra';
update public.world_skill_catalog set slot = 'a', description = '택일 기술(사냥) · 군충·은형 요괴에게 동무 피해 +25%, 그 밖의 요괴에게 +8%' where skill_id = 'taming_x30' and slot = 'extra';

insert into public.world_skill_catalog(skill_id, skill_name, category, description, passive_effect, unlock_rank, slot) values
  ('ranged_c13b', '잇는 시위', 'ranged', '택일 기술(연사) · 원거리 공격이 맞으면 25% 확률로 화살이 이어져 피해 40% 추가', '{}', 13, 'b'),
  ('ranged_c30b', '겹시위', 'ranged', '택일 기술(연사) · 원거리 공격 때 25% 확률로 한 번 더 쏜다(피해 70%)', '{}', 30, 'b'),
  ('taming_c13b', '곁 지키기', 'taming', '택일 기술(돌봄) · 싸움에서 처음 받는 공격을 동무가 막아서 피해 −30%', '{}', 13, 'b'),
  ('taming_c30b', '약초 물어 오기', 'taming', '택일 기술(돌봄) · 체력이 40 아래로 처음 떨어지면 동무가 약초를 물어 와 체력 +15(한 싸움 한 번)', '{}', 30, 'b')
on conflict (skill_id) do nothing;

insert into public.world_exp_skill_def(skill_id, atk, guard, heal, kind, txt) values
  ('ranged_c13b', 3, 0, 0, 'fight', '시위를 잇달아 당겨 화살을 잇습니다.'),
  ('ranged_c30b', 4, 0, 0, 'fight', '화살 두 대를 겹쳐 메겨 쏩니다.'),
  ('taming_c13b', 0, 3, 0, 'fight', '동무가 앞을 막아서 첫 공격을 받아 냅니다.'),
  ('taming_c30b', 0, 0, 1, 'camp', '동무가 약초를 물어 와 상처를 다스립니다.')
on conflict (skill_id) do nothing;

select pg_temp.yh_fixn('world_pet_partner_rules', array[
  '"x30_pct": 25,', '"x30_pct": 25, "x30_else": 8, "c13b_pct": 30, "c30b_hp": 40, "c30b_heal": 15,'
], array[1]);

select pg_temp.yh_fixn('world_battle_action', array[
  'IF style = ''ranged'' AND ''ranged_x30'' = ANY (sk) AND m.kind IN (''bird'', ''sky'') THEN mul := mul * 1.25; END IF;',
  'IF style = ''ranged'' AND ''ranged_x30'' = ANY (sk) THEN mul := mul * CASE WHEN m.kind IN (''bird'', ''sky'') THEN 1.25 ELSE 1.08 END; END IF;',
  '    -- 고유 효과: 치명타가 남기는 것',
  '    IF style = ''ranged'' AND dmg > 0 AND a.current_hp > 0 THEN
      IF ''ranged_c13b'' = ANY (sk) AND random() < 0.25 THEN extra := greatest(1, round(dmg * 0.4)); a.current_hp := greatest(0, a.current_hp - extra); ex_total := ex_total + extra; lines := lines || jsonb_build_array(''「잇는 시위」 화살이 이어져 '' || extra || '' 피해''); END IF;
      IF ''ranged_c30b'' = ANY (sk) AND random() < 0.25 AND a.current_hp > 0 THEN extra := greatest(1, round(dmg * 0.7)); a.current_hp := greatest(0, a.current_hp - extra); ex_total := ex_total + extra; lines := lines || jsonb_build_array(''「겹시위」 한 번 더 쏘았다: '' || extra || '' 피해''); END IF;
    END IF;
    -- 고유 효과: 치명타가 남기는 것',
  '        IF ''taming_x30'' = ANY (sk) THEN pet_x := pet_x * (1 + (pr ->> ''x30_pct'')::numeric / 100); END IF;
      END IF;',
  '      END IF;
      IF ''taming_x30'' = ANY (sk) THEN pet_x := pet_x * (1 + (CASE WHEN pr -> ''fav_kinds'' ? m.kind THEN pr ->> ''x30_pct'' ELSE pr ->> ''x30_else'' END)::numeric / 100); END IF;',
  'IF ''melee_c13b'' = ANY (sk) AND mdmg > 0',
  'IF pt IS NOT NULL AND ''taming_c13b'' = ANY (sk) AND mdmg > 0 AND NOT coalesce((v_pfx ->> ''pet_off'')::boolean, false) AND NOT coalesce((v_pfx ->> ''pguard'')::boolean, false) THEN mdmg := round(mdmg * (1 - (pr ->> ''c13b_pct'')::numeric / 100)); v_pfx := v_pfx || jsonb_build_object(''pguard'', true); lines := lines || jsonb_build_array(''「곁 지키기」 '' || (pt ->> ''name'') || ''이(가) 앞을 막아섰다.''); END IF;
        IF ''melee_c13b'' = ANY (sk) AND mdmg > 0',
  '|| '': '' || mdmg || '' 피해'' || CASE WHEN guarding THEN '' (막음)'' ELSE '''' END);',
  '|| '': '' || mdmg || '' 피해'' || CASE WHEN guarding THEN '' (막음)'' ELSE '''' END);
        IF pt IS NOT NULL AND ''taming_c30b'' = ANY (sk) AND hp > 0 AND hp < (pr ->> ''c30b_hp'')::int AND NOT coalesce((v_pfx ->> ''pet_off'')::boolean, false) AND NOT coalesce((v_pfx ->> ''pherb'')::boolean, false) THEN
          hp := least(100, hp + (pr ->> ''c30b_heal'')::int); v_pfx := v_pfx || jsonb_build_object(''pherb'', true); lines := lines || jsonb_build_array(''「약초 물어 오기」 '' || (pt ->> ''name'') || ''이(가) 약초를 물어 왔다. 체력 +'' || (pr ->> ''c30b_heal''));
        END IF;'
], array[1, 1, 1, 1, 1]);

update public.world_skill_picks pk set
  picks = pk.picks || (select coalesce(jsonb_object_agg(k, 'a'), '{}'::jsonb) from unnest(array['ranged:13', 'ranged:30', 'taming:13', 'taming:30']) k
    where coalesce((c.skill_progress -> split_part(k, ':', 1) ->> 'rank')::int, 1) >= split_part(k, ':', 2)::int and not pk.picks ? k),
  free_repick = array(select distinct x from unnest(pk.free_repick || array(select k from unnest(array['ranged:13', 'ranged:30', 'taming:13', 'taming:30']) k
    where coalesce((c.skill_progress -> split_part(k, ':', 1) ->> 'rank')::int, 1) >= split_part(k, ':', 2)::int)) x order by x),
  updated_at = now()
from public.world_characters c
where c.owner_id = pk.owner_id
  and (coalesce((c.skill_progress -> 'ranged' ->> 'rank')::int, 1) >= 13 or coalesce((c.skill_progress -> 'taming' ->> 'rank')::int, 1) >= 13);

insert into public.world_skill_picks(owner_id, picks, free_repick)
select c.owner_id,
  (select jsonb_object_agg(k, 'a') from unnest(array['ranged:13', 'ranged:30', 'taming:13', 'taming:30']) k
    where coalesce((c.skill_progress -> split_part(k, ':', 1) ->> 'rank')::int, 1) >= split_part(k, ':', 2)::int),
  array(select k from unnest(array['ranged:13', 'ranged:30', 'taming:13', 'taming:30']) k
    where coalesce((c.skill_progress -> split_part(k, ':', 1) ->> 'rank')::int, 1) >= split_part(k, ':', 2)::int order by k)
from public.world_characters c
where (coalesce((c.skill_progress -> 'ranged' ->> 'rank')::int, 1) >= 13 or coalesce((c.skill_progress -> 'taming' ->> 'rank')::int, 1) >= 13)
  and not exists (select 1 from public.world_skill_picks p where p.owner_id = c.owner_id);

update public.world_patch_notes set body = body || $pn$
- [기술] 월궁 사수(사격)와 조련사(조련)도 다른 직업처럼 13·24·30·43단계를 모두 택일로 고릅니다. 13·30단계에 원래 있던 기술은 ①(겨눔·사냥)로 남고, ②(연사·돌봄)가 새로 생깁니다 — 사격 「잇는 시위」·「겹시위」, 조련 「곁 지키기」·「약초 물어 오기」. 이미 그 단계에 닿은 조사원은 ①을 고른 것으로 두고, 한 번은 무료로 바꿀 수 있습니다.
- [기술] 「풍향 사격」은 비금·천상이 아닌 요괴에게도 원거리 피해 +8%, 「군충몰이」는 군충·은형이 아닌 요괴에게도 동무 피해 +8%를 더합니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203120000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
