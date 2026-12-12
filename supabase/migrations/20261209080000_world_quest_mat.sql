create or replace function public.world_item_mat_groups()
 returns jsonb
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  with f as (select fish_id id from public.world_fish_species union select 'fish_fillet'),
  g as (select distinct unnest(loot_items) id from public.world_gathering_spots),
  d as (select distinct jsonb_object_keys(drops) id from public.world_region_monsters where drops is not null union select unnest(array['seal_shard', 'neol_drop'])),
  q as (select r.output_item id from public.world_crafting_recipes r
         where not exists (select 1 from public.world_crafting_recipes x where x.ingredients ? r.output_item))
  select coalesce(jsonb_object_agg(i.item_id, case
    when i.item_id in (select id from f) then 'fish'
    when i.item_id like 'fd\_%' or i.item_id like 'mt\_%' then 'food'
    when i.item_id like 'mz\_%' or i.item_id in (select id from g) then 'gather'
    when i.item_id in (select id from d) then 'loot'
    when i.item_id in (select id from q) and coalesce(i.use_fx, '{}'::jsonb) = '{}'::jsonb then 'quest'
    else 'etc' end), '{}'::jsonb)
  from public.world_item_catalog i where i.category = 'material' and i.base_item_id is null
$function$;

update public.world_patch_notes set body = body
  || case when position('## ' || '12월 9일' || ' 업데이트' in body) = 0
       then E'\n## ' || '12월 9일' || E' 업데이트\n' else '' end
  || $n$- [제작] 퀘스트에 넘기려고만 만드는 물품은 「지금 가능」 목록에 나오지 않습니다. 제작 「거르기·정렬」의 「퀘스트 물품」, 가방·창고 재료의 「퀘스트」 칩에서 볼 수 있습니다.
$n$ where note_id = '4.0.0' and position('[제작] 퀘스트에 넘기려고만' in body) = 0;

update public.world_patch_notes set body = body
  || $n$- [싸움 화면] PC에서 맵 우두머리(먹그림자·값귀·백야·도해수·땅울이·무용담) 판이 화면 여유만큼 커집니다. 세로가 넉넉한 화면은 라운드 띠가 맵 아래로 넓게 깔리고, 세로가 낮은 화면은 싸우는 동안 왼쪽 상태판이 얇게 접힙니다(» 를 눌러 펼침). 맵 위 조사원 표시를 직업 색으로 칠했고, 낌새 글이 길 때 행동 단추가 화면 밖으로 밀리던 것을 고쳤습니다.
$n$ where note_id = '4.0.0' and position('[싸움 화면] PC에서 맵 우두머리' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261209080000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
