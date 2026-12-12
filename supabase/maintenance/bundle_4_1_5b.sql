-- 배포 앞(운영 전용): 운영의 postgres는 슈퍼유저가 아니라 inherit 없는 함수 주인 역할(fn_owner_*)의 함수를 create or replace 할 수 없다.
-- 이 트랜잭션 동안만 inherit을 켜고, owner_inherit_end.sql이 같은 목록을 원래대로(inherit false) 되돌린다.
create temp table yh_inh on commit drop as
select distinct r.rolname::text as r from pg_proc p join pg_roles r on r.oid = p.proowner
 where p.pronamespace = 'public'::regnamespace and r.rolname like 'fn\_owner%' and not pg_has_role('postgres', r.oid, 'USAGE');
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit true', x); end loop; end $i$;

create or replace function public.world_enhance_list(p_uid uuid, p_inv jsonb)
 returns jsonb language plpgsql stable set search_path to 'pg_catalog', 'public'
as $$
declare eq text := (select e.item_id from public.world_character_equipment e where e.owner_id = p_uid and e.slot = 'weapon');
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', i.item_id, 'name', i.item_name, 'tier', i.tier,
      'level', public.world_enhance_level(p_uid, i.item_id), 'eq', i.item_id = eq)
      order by (i.item_id = eq) desc, i.tier desc, public.world_enhance_level(p_uid, i.item_id) desc, i.item_name)
    from public.world_item_catalog i
    where i.category = 'weapon' and (i.item_id = eq or coalesce((p_inv ->> i.item_id)::int, 0) > 0)), '[]'::jsonb);
end $$;

create or replace function public.world_enhance_pick(p_uid uuid, p_inv jsonb, p_item text, p_soft boolean default false)
 returns text language plpgsql stable set search_path to 'pg_catalog', 'public'
as $$
declare eq text := (select e.item_id from public.world_character_equipment e where e.owner_id = p_uid and e.slot = 'weapon');
begin
  if p_item is not null and p_item <> '' then
    if exists (select 1 from public.world_item_catalog i where i.item_id = p_item and i.category = 'weapon')
       and (p_item = eq or coalesce((p_inv ->> p_item)::int, 0) > 0) then
      return p_item;
    end if;
    if not p_soft then raise exception '가방에 있거나 장착한 무기만 강화할 수 있습니다.'; end if;
  end if;
  if eq is not null then return eq; end if;
  if p_soft then return (public.world_enhance_list(p_uid, p_inv) -> 0 ->> 'id'); end if;
  raise exception '강화할 무기를 고르세요. 장착한 무기나 가방에 든 무기를 강화할 수 있습니다.';
end $$;

revoke all on function public.world_enhance_list(uuid, jsonb) from public, anon, authenticated;
revoke all on function public.world_enhance_pick(uuid, jsonb, text, boolean) from public, anon, authenticated;
grant execute on function public.world_enhance_list(uuid, jsonb) to fn_owner_field, postgres, service_role;
grant execute on function public.world_enhance_pick(uuid, jsonb, text, boolean) to fn_owner_field, postgres, service_role;

do $m$
declare d text; o text;
begin
  d := pg_get_functiondef('public.world_weapon_enhance()'::regprocedure);
  o := $a$  select item_id into w from public.world_character_equipment where owner_id = uid and slot = 'weapon';
  if w is null then raise exception '장착 중인 무기가 없습니다.'; end if;$a$;
  if position(o in d) = 0 then raise exception 'world_weapon_enhance shape changed'; end if;
  d := replace(d, o, $a$  w := public.world_enhance_pick(uid, c.inventory, p_item);$a$);
  d := replace(d, 'public.world_weapon_enhance()', 'public.world_weapon_enhance(p_item text default null)');
  execute 'drop function public.world_weapon_enhance()';
  execute d;

  d := pg_get_functiondef('public.world_enhance_quote()'::regprocedure);
  o := $a$  select item_id into w from public.world_character_equipment where owner_id = uid and slot = 'weapon';
  if w is null then return jsonb_build_object('weapon', null); end if;$a$;
  if position(o in d) = 0 then raise exception 'world_enhance_quote shape changed'; end if;
  d := replace(d, o, $a$  w := public.world_enhance_pick(uid, c.inventory, p_item, true);
  if w is null then return jsonb_build_object('weapon', null, 'list', public.world_enhance_list(uid, c.inventory)); end if;$a$);
  d := replace(d, $a$return jsonb_build_object('weapon', w, 'name', it.item_name, 'tier', it.tier, 'level', lv, 'max', 10, 'power'$a$,
                  $a$return jsonb_build_object('list', public.world_enhance_list(uid, c.inventory), 'weapon', w, 'name', it.item_name, 'tier', it.tier, 'level', lv, 'max', 10, 'power'$a$);
  d := replace(d, $a$  return jsonb_build_object('weapon', w, 'name', it.item_name, 'tier', it.tier, 'level', lv, 'max', 10, 'chance', chance,$a$,
                  $a$  return jsonb_build_object('list', public.world_enhance_list(uid, c.inventory), 'weapon', w, 'name', it.item_name, 'tier', it.tier, 'level', lv, 'max', 10, 'chance', chance,$a$);
  if (length(d) - length(replace(d, 'world_enhance_list(uid', ''))) / length('world_enhance_list(uid') <> 3 then raise exception 'world_enhance_quote list not placed'; end if;
  d := replace(d, 'public.world_enhance_quote()', 'public.world_enhance_quote(p_item text default null)');
  execute 'drop function public.world_enhance_quote()';
  execute d;
end $m$;

revoke all on function public.world_weapon_enhance(text) from public, anon;
revoke all on function public.world_enhance_quote(text) from public, anon;
grant execute on function public.world_weapon_enhance(text) to authenticated, service_role;
grant execute on function public.world_enhance_quote(text) to authenticated, service_role;
grant create on schema public to fn_owner_field;
alter function public.world_weapon_enhance(text) owner to fn_owner_field;
alter function public.world_enhance_quote(text) owner to fn_owner_field;
revoke create on schema public from fn_owner_field;

update public.world_patch_notes set body = body || $n$- [강화] 대장간 무기 강화에서 장착하지 않은 무기도 골라 강화할 수 있습니다(가방에 든 무기).
$n$ where note_id = '4.0.0' and position('[강화] 대장간 무기 강화에서 장착하지 않은' in body) = 0;

create or replace function public.world_pet_clean_all()
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $$
declare uid uuid := public.fn_owner_auth_uid(); home uuid; p jsonb; n int := 0;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  home := public.world_housing_home(uid);
  if home is null or not exists (select 1 from public.world_housing h where h.owner_id = home) then raise exception '별채가 없습니다.'; end if;
  for p in select x from jsonb_array_elements(public.world_housing_pets_view(home, uid)) x loop
    if coalesce((p -> 'mess' ->> 'n')::int, 0) > 0 then
      perform public.world_pet_care((p ->> 'keeper')::uuid, 'clean', p ->> 'id');
      n := n + 1;
    end if;
  end loop;
  if n = 0 then raise exception '치울 자리가 없습니다. 동무들 자리가 모두 깨끗합니다.'; end if;
  return jsonb_build_object('ok', true, 'n', n, 'pets', public.world_housing_pets_view(home, uid),
    'content', '동무 ' || n || '마리가 어질러 둔 자리를 모두 치웠습니다.');
end $$;
revoke all on function public.world_pet_clean_all() from public, anon;
grant execute on function public.world_pet_clean_all() to authenticated, service_role;

update public.world_patch_notes set body = body || $n$- [별채] 동무 자리가 둘 이상 어질러져 있으면 「모두 치우기」로 한 번에 치울 수 있습니다(별채 주인·한 지붕 정인).
$n$ where note_id = '4.0.0' and position('[별채] 동무 자리가 둘 이상 어질러져' in body) = 0;

create or replace function public.world_housing_roll(p_owner uuid, p_source text, p_p numeric, p_note text)
 returns void language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $$
declare got text; nm text; room int;
begin
  if p_p <= 0 or random() >= p_p then return; end if;
  if not exists (select 1 from public.world_housing where owner_id = p_owner) then return; end if;
  select item_id into got from public.world_furniture_sources where source = p_source and chance > 0 order by -ln(greatest(random(), 1e-9)) / chance limit 1;
  if got is null then return; end if;
  select greatest(0, public.world_bag_room(c.inventory, got, public.world_bag_limit(p_owner), p_owner)) into room from public.world_characters c where c.owner_id = p_owner;
  if coalesce(room, 0) > 0 then
    select item_name into nm from public.world_item_catalog where item_id = got;
    update public.world_characters set inventory = public.world_inv_add(inventory, got, 1), updated_at = now() where owner_id = p_owner;
    perform public.world_title_award_check(p_owner, 'home');
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (p_owner, 'housing_item', '별채 가구 · ' || nm, coalesce(p_note || ' · ', '') || public.world_josa(nm, '을', '를') || ' 가방에 넣었습니다. 별채 곳간에 넣거나 필요 없으면 가방에서 버리세요.', jsonb_build_object('item', got, 'qty', 1, 'bag', true));
    return;
  end if;
  perform public.world_housing_grant(p_owner, got, 1, p_note, false);
end $$;

update public.world_patch_notes set body = body || $n$- [별채] 토벌·원정에서 나온 가구는 곳간 대신 가방에 먼저 들어옵니다(가방이 가득 차면 예전처럼 곳간으로).
$n$ where note_id = '4.0.0' and position('[별채] 토벌·원정에서 나온 가구는' in body) = 0;

do $m$
declare r record; n int;
begin
  for r in select * from (values
    ('hwq_12', 2, 2, '한울땅에서 온 물품', '건넛누리에서 온 물품'),
    ('hwq_12', 3, 1, '한울땅에서 가져온 기록', '건넛누리에서 가져온 기록'),
    ('hwq_12', 3, 28, '한울땅에서 가져온 기록', '건넛누리에서 가져온 기록'),
    ('hwq_12', 4, 2, '한울땅의 날짜', '건넛누리의 날짜'),
    ('hwq_12', 4, 30, '한울땅의 지맥', '건넛누리의 지맥'),
    ('hwq_12', 5, 31, '한울땅으로 돌아갈', '건넛누리로 돌아갈'),
    ('hwq_12', 7, 13, '한울땅에 모자란', '건넛누리에 모자란'),
    ('hwq_14', 4, 24, '야행국이랑 한울땅', '야행국이랑 건넛누리'),
    ('hwq_14', 7, 8, '한울땅 쪽 엉긴', '건넛누리 쪽 엉긴'),
    ('hws_bs_mortar', 1, 3, '본토 손님', '바깥누리 손님'),
    ('hws_coast_sunmark', 3, 3, '본토 사람 표식', '바깥누리 사람 표식'),
    ('hws_ho_dawnlamp', 3, 2, '본토에도', '바깥누리에도'),
    ('hws_outer_lotussong', 2, 2, '본토 사람은', '바깥누리 사람은'),
    ('hws_pd_tidecard', 1, 3, '본토에서 왔다는', '바깥누리에서 왔다는'),
    ('hws_pd_tidecard', 2, 3, '본토 사람치고', '바깥누리 사람치고'),
    ('hws_rift_neol', 1, 5, '본토에서는', '바깥누리에서는'),
    ('hws_snow_lastrun', 1, 3, '본토 사람이로군', '바깥누리 사람이로군')) v(q, st, o, a, b) loop
    update public.world_quest_steps s set lines = jsonb_set(s.lines, array[(r.o - 1)::text, 't'], to_jsonb(replace(s.lines -> (r.o - 1) ->> 't', r.a, r.b)))
     where s.quest_id = r.q and s.step = r.st and position(r.a in s.lines -> (r.o - 1) ->> 't') > 0;
    get diagnostics n = row_count;
    if n <> 1 then raise exception 'line not found %:%:% (%)', r.q, r.st, r.o, r.a; end if;
  end loop;
  update public.world_quests set summary = replace(summary, '야행국과 한울땅 사이', '야행국과 건넛누리 사이') where quest_id = 'hwq_14' and position('야행국과 한울땅 사이' in summary) > 0;
  get diagnostics n = row_count; if n <> 1 then raise exception 'hwq_14 summary not found'; end if;
  update public.world_title_catalog set title_name = '건넛누리 한식구' where title_key = 'rb_all_kin' and title_name = '한울땅 한식구';
  get diagnostics n = row_count; if n <> 1 then raise exception 'rb_all_kin not found'; end if;
end $m$;

update public.world_patch_notes set body = body || $n$- [이야기] 도해록 일부 장면의 대사를 다듬었습니다.
$n$ where note_id = '4.0.0' and position('[이야기] 도해록 일부 장면의 대사를 다듬었습니다.' in body) = 0;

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



-- 배포 끝: 앞에서 켠 inherit을 원래대로
do $i$ declare x text; begin for x in select r from yh_inh loop execute format('grant %I to postgres with inherit false', x); end loop; end $i$;
drop table yh_inh;
