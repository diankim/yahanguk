do $$
declare r record; n int; tot int;
begin
  for r in select * from (values
    ('fish','hw_canal_loach','noon',array['삼경이면','한낮이면']),
    ('fish','hw_abyss_ember','noon',array['삼경에','한낮에']),
    ('fish','ink_catfish','noon',array['깊은 밤 바닥을','한낮에도 어두운 바닥을']),
    ('fish','swamp_eel','noon',array['밤이면','한낮이면']),
    ('fish','mirror_whitefish','noon',array['맑은 밤하늘을','맑은 한낮 하늘을','별빛을','햇빛을','맑은 밤에만','맑은 한낮에만']),
    ('fish','silver_scale','noon',array['깊은 밤','한낮']),
    ('fish','abyss_netray','noon',array['삼경이면','한낮이면']),
    ('fish','hw_lake_icecod','dawn',array['삼경에','해돋이 무렵']),
    ('fish','canal_eel','dawn',array['밤이면','해 뜰 무렵이면']),
    ('fish','ink_greenling','dawn',array[]::text[]),
    ('fish','marsh_reedcatfish','dawn',array['삼경이면','해돋이 무렵이면']),
    ('fish','inkline_eel','dawn',array['삼경에만','해돋이 무렵에만']),
    ('fish','bamboo_eel','noon',array['안개 낀 삼경','안개 낀 한낮']),
    ('fish','ashwhisker_catfish','noon',array['농무 낀 삼경','농무 낀 한낮']),
    ('fish','burrow_goldcarp','dawn',array['구름 낀 삼경','구름 낀 해돋이 무렵']),
    ('fish','blank_snakehead','dusk',array['구름 낀 삼경','구름 낀 땅거미 무렵']),
    ('meisho','mz_shrine_ceiling','noon',array['삼경에만','한낮에만']),
    ('meisho','mz_market_beam','noon',array['삼경에만','한낮에만']),
    ('meisho','mz_hw_ebony_roof','noon',array['삼경에만','한낮에만']),
    ('meisho','mz_meokbi_ebony','dawn',array['삼경에만','해돋이 무렵에만'])
  ) v(k, id, ph, rp) loop
    if r.k = 'fish' then
      update public.world_fish_species set phase = r.ph where fish_id = r.id and phase = 'night';
      get diagnostics n = row_count;
      if n <> 1 then raise exception 'fish % not night', r.id; end if;
      tot := 0;
      for i in 1 .. coalesce(array_length(r.rp, 1), 0) / 2 loop
        update public.world_fish_species set description = replace(description, r.rp[2*i-1], r.rp[2*i]) where fish_id = r.id and position(r.rp[2*i-1] in description) > 0;
        get diagnostics n = row_count; tot := tot + n;
        update public.world_item_catalog set description = replace(description, r.rp[2*i-1], r.rp[2*i]) where item_id in (r.id, r.id || '_hq') and position(r.rp[2*i-1] in description) > 0;
        get diagnostics n = row_count; tot := tot + n;
      end loop;
      if coalesce(array_length(r.rp, 1), 0) > 0 and tot = 0 then raise exception 'no text change %', r.id; end if;
    else
      update public.world_meisho set phase = r.ph, description = replace(description, r.rp[1], r.rp[2]) where meisho_id = r.id and phase = 'night' and position(r.rp[1] in description) > 0;
      get diagnostics n = row_count;
      if n <> 1 then raise exception 'meisho % not changed', r.id; end if;
    end if;
  end loop;
  if exists (select 1 from public.world_fish_species where active and description ~ '삼경|깊은 밤' and phase <> 'night') then raise exception 'night text left on non-night fish'; end if;
  if (select count(*) from public.world_meisho where active and phase = 'night') >= all (select count(*) from public.world_meisho where active and phase <> 'night' group by phase) then raise exception 'meisho night not smallest'; end if;
  if (select count(*) from public.world_fish_species where active and named and phase = 'night') >= all (select count(*) from public.world_fish_species where active and named and phase <> 'night' group by phase) then raise exception 'named night not smallest'; end if;
  if (select count(*) from public.world_fish_species where active and not named and phase = 'night') >= all (select count(*) from public.world_fish_species where active and not named and phase is not null and phase <> 'night' group by phase) then raise exception 'fish night not smallest'; end if;
end $$;

update public.world_patch_notes set body = body || $n$- [낚시·명소] 삼경(0~6시)에 몰려 있던 명소 넷·명어 넷·물고기 열둘을 해돋이·한낮·땅거미로 옮겼습니다.
$n$ where note_id = '4.0.0' and position('삼경(0~6시)에 몰려 있던' in body) = 0;

