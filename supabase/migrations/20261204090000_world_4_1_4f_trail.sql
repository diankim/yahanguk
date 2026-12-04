create or replace function public.world_xp_lead_rules()
 returns jsonb
 language sql
 immutable
as $function$
  select jsonb_build_object('lead', 3, 'active_days', 2, 'active_min', 60, 'steps', '[]'::jsonb,
    'trail', jsonb_build_object('gap', 5, 'steps', '[[5,110],[10,120],[15,130],[20,150]]'::jsonb))
$function$;

do $$ declare d text; x text[];
begin
  d := pg_get_functiondef('public.world_pet_skin_rules()'::regprocedure);
  foreach x slice 1 in array array[['옥빛 아기 고래','먹빛 아기 범고래'],['젖빛 장모 고양이','꽃리본 장모 고양이'],['잔치 탈 정령','성난 탈 정령'],['금잔화 목걸이 강아지','금잔화 고깔 강아지'],['얼음못 점박이물범','얼음못 아기 바다코끼리']] loop
    d := replace(d, x[1], x[2]);
    if position(x[2] in d) = 0 then raise exception 'skin name % missing', x[2]; end if;
  end loop;
  execute d;
end $$;

update public.world_patch_notes set body = body || $pn$
- [성장] 서버 평균보다 레벨이 많이 낮을 때 더 받는 경험치 덤을 조금 줄였습니다.
- [낚시] 「지역 살펴보기」에 「이곳 물고기」를 두어, 이 지역 낚시터마다 낚아 본 물고기와 아직 못 낚은 어종 수를 보여 줍니다. 안전지대에서는 낚시터 칸 안 「이곳 물고기」를 펼쳐 봅니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204090000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
