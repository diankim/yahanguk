create or replace function public.world_weapon_job_ok(p_cat text, p_traits jsonb, p_job text)
 returns boolean language sql immutable as $f$
  select p_job is null
      or (p_cat is distinct from 'weapon' and p_cat is distinct from 'armor')
      or (p_cat = 'armor' and not coalesce(p_traits, '{}'::jsonb) ? 'jobs')
      or coalesce(p_traits -> 'jobs', public.world_weapon_jobs_of(p_traits ->> 'weapon_type')) ? p_job
$f$;

select pg_temp.yh_fix('world_equip_item(text)', array[
$a$   raise exception '직업 제한: 이 무기는 % 직업만 쓸 수 있습니다.',$a$,
$a$   raise exception '직업 제한: 이 %는 % 직업만 쓸 수 있습니다.', case when it.category = 'armor' then '방어구' else '무기' end,$a$,
$a$ if it.category = 'weapon' and coalesce($a$,
$a$ if it.category in ('weapon', 'armor') and coalesce($a$,
$a$ for stat_key,required in select key,value::text::int from jsonb_each(case when it.category = 'weapon' then '{}'::jsonb else coalesce(it.required_stats,'{}'::jsonb) end) loop$a$,
$a$ for stat_key,required in select key,value::text::int from jsonb_each(case when it.category in ('weapon', 'armor', 'hat', 'shoes', 'norigae', 'amulet', 'mask') then '{}'::jsonb else coalesce(it.required_stats,'{}'::jsonb) end) loop$a$
]);

select pg_temp.yh_fix('world_gear_roll', array[
$a$case when v_job is not null and i.category = 'weapon' and i.equipment_traits -> 'jobs' ? v_job
              and jsonb_array_length(i.equipment_traits -> 'jobs') = 1 then$a$,
$a$case when v_job is not null and i.category in ('weapon', 'armor') and i.equipment_traits -> 'jobs' ? v_job
              and jsonb_array_length(i.equipment_traits -> 'jobs') <= 2 then$a$
]);

select pg_temp.yh_fix('world_create_character_v2', array[
$a$"weapon":"spirit_bell","armor":"a1_robe"$a$, $a$"weapon":"spirit_bell","armor":"ward_robe"$a$,
$a$"weapon":"w_magic1_heavy","armor":"padded_coat"$a$, $a$"weapon":"w_magic1_heavy","armor":"ward_robe"$a$,
$a$"weapon":"w_spear1_b","armor":"padded_coat"$a$, $a$"weapon":"w_spear1_b","armor":"a1_shade"$a$,
$a$"weapon":"w_melee1_keen","armor":"padded_coat"$a$, $a$"weapon":"w_melee1_keen","armor":"a1_shade"$a$
]);

select pg_temp.yh_fix('world_reset_identity(text, text, text)', array[
$a$  if p_job = 'tamer' and p_pet is not null then$a$,
$a$  if not exists (select 1 from public.world_character_equipment e where e.owner_id = uid and e.slot = 'armor') then
    wpn := null;
    for wp in select i.item_id from public.world_characters x, jsonb_each_text(x.inventory) iv join public.world_item_catalog i on i.item_id = iv.key
               where x.owner_id = uid and iv.value::int > 0 and i.category = 'armor' and public.world_weapon_job_ok(i.category, i.equipment_traits, p_job)
                 and coalesce(i.minimum_level, 1) <= x.level
               order by i.tier desc, (i.equipment_traits ->> 'armor_form' = 'mz') desc, (i.base_item_id is not null) desc, i.item_id loop
      begin
        perform public.world_equip_item(wp.item_id);
        wpn := wp.item_id; exit;
      exception when others then null;
      end;
    end loop;
    if wpn is not null then
      out := out || jsonb_build_object('armor', wpn, 'content', (out ->> 'content') || ' ' || public.world_josa((select item_name from public.world_item_catalog where item_id = wpn), '을', '를') || ' 입었습니다.');
    elsif exists (select 1 from public.world_characters x, jsonb_each_text(x.inventory) iv join public.world_item_catalog i on i.item_id = iv.key
                   where x.owner_id = uid and iv.value::int > 0 and i.equipment_traits ? 'armor_box') then
      out := out || jsonb_build_object('content', (out ->> 'content') || ' 가방의 방어구 상자를 열면 새 직업이 입는 방어구를 고를 수 있습니다.');
    end if;
  end if;
  if p_job = 'tamer' and p_pet is not null then$a$
]);

create or replace function public.world_armor_box_open(p_item text, p_pick text default null)
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; b public.world_item_catalog%rowtype;
  t int; mz boolean; hq boolean; opts text[]; base text; got text; n int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  perform public.world_travel_guard('상자 열기');
  select * into c from public.world_characters where owner_id = uid for update;
  if not found then raise exception '캐릭터를 먼저 생성하세요.'; end if;
  select * into b from public.world_item_catalog where item_id = p_item;
  if not found or not coalesce(b.equipment_traits, '{}'::jsonb) ? 'armor_box' then raise exception '방어구 상자가 아닙니다.'; end if;
  n := coalesce((c.inventory ->> p_item)::int, 0);
  if n < 1 then raise exception '가방에 그 상자가 없습니다.'; end if;
  hq := b.base_item_id is not null;
  t := (b.equipment_traits ->> 'armor_box')::int;
  mz := coalesce((b.equipment_traits ->> 'mz')::boolean, false);
  select array_agg(i.item_id order by i.equipment_traits ->> 'armor_form') into opts from public.world_item_catalog i
   where i.category = 'armor' and i.base_item_id is null and i.tier = t and i.equipment_traits -> 'jobs' ? c.job_key
     and ((i.equipment_traits ->> 'armor_form') = 'mz') = mz;
  if opts is null then raise exception '지금 직업이 입는 방어구가 이 상자에 없습니다.'; end if;
  base := case when p_pick = any(opts) then p_pick when p_pick is null and array_length(opts, 1) = 1 then opts[1] end;
  if base is null then raise exception '받을 방어구를 고르세요.' using hint = 'pick'; end if;
  got := base || case when hq then '_hq' else '' end;
  update public.world_characters set inventory = case when n > 1 then jsonb_set(inventory, array[p_item], to_jsonb(n - 1)) else inventory - p_item end
      || jsonb_build_object(got, coalesce((inventory ->> got)::int, 0) + 1)
   where owner_id = uid;
  return jsonb_build_object('item', got, 'content', public.world_josa(b.item_name, '을', '를') || ' 열어 ' || public.world_josa((select item_name from public.world_item_catalog where item_id = got), '을', '를') || ' 받았습니다.');
end $f$;
select pg_temp.yh_own('public.world_armor_box_open(text, text)', 'fn_owner_field');
set role fn_owner_field;
revoke all on function public.world_armor_box_open(text, text) from public, anon;
grant execute on function public.world_armor_box_open(text, text) to authenticated, service_role;
reset role;
