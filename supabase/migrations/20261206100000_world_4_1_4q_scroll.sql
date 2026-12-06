create or replace function public.world_job_change_rules()
 returns jsonb
 language sql
 immutable
as $function$
  select jsonb_build_object('cd_min', 15, 'price_base', 500, 'price_lv', 0,
    'alloc', jsonb_build_object(
      'artificer', jsonb_build_array('strength', 'vitality', 'agility'),
      'bloodknight', jsonb_build_array('strength', 'vitality', 'willpower'),
      'analyst', jsonb_build_array('strength', 'agility', 'perception'),
      'spearman', jsonb_build_array('strength', 'agility', 'perception'),
      'scout', jsonb_build_array('agility', 'perception', 'vitality'),
      'tamer', jsonb_build_array('agility', 'perception', 'vitality'),
      'exorcist', jsonb_build_array('spirit_affinity', 'willpower', 'perception'),
      'sealmaster', jsonb_build_array('spirit_affinity', 'willpower', 'vitality'),
      'medic', jsonb_build_array('spirit_affinity', 'willpower', 'vitality'),
      'formation', jsonb_build_array('spirit_affinity', 'willpower', 'perception')))
$function$;

update public.world_item_catalog set description = '직업을 새로 고른다. 레벨로 받은 능력치는 새 직업의 주 능력치에 맞게 저절로 놓이고, 소속·레벨·기술 단계는 그대로다. 쓴 뒤 15분은 다시 쓸 수 없다.' where item_id = 'reset_identity';

update public.world_shop_stock set unit_price = 500 where item_id = 'reset_identity';

update public.world_patch_notes set body = body || $pn$
- [환골탈태 서첩] 값을 레벨과 상관없이 500전으로 바꿨습니다(옛 100전 + 레벨×20전). 쓴 뒤 다시 쓸 수 없는 시간도 1시간에서 15분으로 줄였습니다.
- [지도] 엉긴 너울을 물리치거나 놓친 지역(「흐름이 돌아옴」·「마름」)이 지도에 점선 고리로 보입니다. 범례는 「범례」 단추로 접고 펼 수 있습니다.
$pn$ where note_id = '4.0.0';

do $c$ begin
  if (public.world_job_change_rules() ->> 'cd_min')::int <> 15 or (public.world_job_change_rules() ->> 'price_base')::int <> 500 then raise exception 'rules not applied'; end if;
end $c$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261206100000', now())
 on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
