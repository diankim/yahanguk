do $m$
declare d text;
begin
  d := pg_get_functiondef('public.world_neol_rules()'::regprocedure);
  if position('"hp_mul": 250, "gil_cap": 1800' in d) = 0 then raise exception 'world_neol_rules hp_mul shape changed'; end if;
  d := replace(d, '"hp_mul": 250, "gil_cap": 1800', '"hp_mul": 350, "gil_cap": 1800');
  execute d;
end $m$;

do $c$ begin
  if (public.world_raid_boss_key_rules('neol') ->> 'hp_mul') is distinct from '350'
     or (public.world_raid_boss_key_rules('shadow') ->> 'hp_mul') is distinct from '450' then
    raise exception 'neol hp_mul not applied';
  end if;
end $c$;

update public.world_patch_notes set body = replace(body, '- [엉긴 너울] 체력을 낮췄습니다(참가자 공격력 합 × 450 → × 250).', '- [엉긴 너울] 체력을 낮췄습니다(참가자 공격력 합 × 450 → × 350).')
 where note_id = '4.0.0' and position('- [엉긴 너울] 체력을 낮췄습니다(참가자 공격력 합 × 450 → × 250).' in body) > 0;
