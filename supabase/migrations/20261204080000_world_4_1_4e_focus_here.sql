create or replace function public.world_fish_ground_list(p_uid uuid, p_region text)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  select coalesce(jsonb_agg(jsonb_build_object('habitat', g.habitat, 'ground_name', g.ground_name, 'description', g.description,
      'species_total', (select count(*) from public.world_fish_species s where s.active and s.fish_id in (select public.world_fish_pool(p_region, g.habitat))),
      'species_caught', (select count(*) from public.world_fish_log l join public.world_fish_species s using (fish_id) where l.owner_id = p_uid and s.fish_id in (select public.world_fish_pool(p_region, g.habitat))),
      'mine', (select coalesce(jsonb_agg(l.fish_id), '[]'::jsonb) from public.world_fish_log l where l.owner_id = p_uid and l.fish_id in (select public.world_fish_pool(p_region, g.habitat))),
      'named', (select coalesce(jsonb_agg(jsonb_build_object('fish_id', n.fish_id, 'caught', exists (select 1 from public.world_fish_log l where l.owner_id = p_uid and l.fish_id = n.fish_id),
          'name', case when exists (select 1 from public.world_fish_log l where l.owner_id = p_uid and l.fish_id = n.fish_id) then n.fish_name end,
          'hint', n.description) order by n.sort), '[]'::jsonb)
        from public.world_fish_species n where n.named and n.active and n.habitat = g.habitat and (n.grounds is null or p_region = any (n.grounds))),
      'baits', (select coalesce(jsonb_agg(jsonb_build_object('fish_id', b.fish_id, 'name', b.fish_name, 'n', (c.inventory ->> b.fish_id)::int) order by b.sort), '[]'::jsonb)
        from public.world_fish_species b, public.world_characters c
       where c.owner_id = p_uid and coalesce((c.inventory ->> b.fish_id)::int, 0) > 0
         and exists (select 1 from public.world_fish_species n where n.named and n.active and n.fish_id = any (b.bait_for) and n.habitat = g.habitat
                       and (n.grounds is null or p_region = any (n.grounds)))))
    order by g.habitat), '[]'::jsonb)
  from public.world_fish_grounds g where g.region_id = p_region
$function$;

update public.world_patch_notes set body = body || $pn$
- [눈도장] 안전지대 현장에도 「눈도장」 칸을 두어 그 자리에서 재료를 고를 수 있게 했습니다. 찍은 재료가 지금 있는 채집터·낚시터에서 나오지 않으면 눈도장 표시를 흐리게 하고 「여기서는 나오지 않음」으로 알립니다(그런 곳에서는 효과도 없고 남은 횟수도 줄지 않습니다).
- [도감] 요괴·채집·어종 도감에서 찾기를 하면 찾은 것만 맨 위에 모아 보이고, 찾은 수와 못 찾은 까닭을 눈에 띄게 알립니다. 어종 도감의 「사는 곳」 지역 이름을 누르면 지도에서 그곳을 짚습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204080000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
