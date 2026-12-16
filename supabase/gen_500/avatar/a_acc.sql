create or replace function public.world_avatar_acc_rules()
 returns jsonb language plpgsql immutable set search_path to 'pg_catalog', 'public' as $f$
begin return jsonb_build_object('move', 3, 'trade', jsonb_build_object('from', 'hair_pattern', 'n', 5, 'to', 'furn_pattern')); end $f$;
revoke all on function public.world_avatar_acc_rules() from public, anon, authenticated;

CREATE OR REPLACE FUNCTION public.world_avatar_set(p_look jsonb, p_home_on boolean DEFAULT NULL::boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare uid uuid := public.fn_owner_auth_uid(); jk text; r jsonb := public.world_avatar_parts(); k text; t text; v text; look jsonb := '{}'::jsonb; dv text; dd public.world_outfit_designs%rowtype;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select c.job_key into jk from public.world_characters c where c.owner_id = uid;
  if not found then raise exception '캐릭터를 먼저 만드세요.'; end if;
  if jsonb_typeof(p_look) is distinct from 'object' then raise exception '모습을 고르세요.'; end if;
  for k, t in select * from (values ('skin', 'skins'), ('hair', 'hair'), ('hair_color', 'hairColors'), ('eyes', 'eyes'), ('eye_color', 'eyeColors'), ('mouth', 'mouth')) x(k, t) loop
    v := p_look ->> k;
    if v is null or not (r -> 'free' -> t ? v) then raise exception '고를 수 없는 모습이 있습니다.'; end if;
    look := look || jsonb_build_object(k, v);
  end loop;
  foreach k in array array['top', 'bottom'] loop
    dv := p_look ->> (k || '_d');
    if dv is not null and dv <> '' then
      if dv !~ '^[0-9]{1,18}$' then raise exception '도안 번호가 올바르지 않습니다.'; end if;
      select * into dd from public.world_outfit_designs x where x.id = dv::bigint and x.owner_id = uid and x.slot = k and x.woven_at is not null and x.removed_at is null;
      if dd.id is null or not exists (select 1 from public.world_wardrobe w where w.owner_id = uid and w.look_key = k || ':@' || dd.id) then
        raise exception '지어서 옷장에 넣은 도안만 입을 수 있습니다.'; end if;
      look := look || jsonb_build_object(k, dd.base, k || '_d', dd.id);
      dd := null;
      continue;
    end if;
    v := p_look ->> k;
    if v is null or not (r -> 'outfits' ? (k || ':' || v)) then raise exception '고를 수 없는 옷이 있습니다.'; end if;
    if v is distinct from (r -> 'job' -> jk ->> k) and not exists (select 1 from public.world_wardrobe w where w.owner_id = uid and w.look_key = k || ':' || v) then
      raise exception '아직 가지지 않은 옷입니다.'; end if;
    look := look || jsonb_build_object(k, v);
  end loop;
  foreach k in array array['face', 'hair'] loop
    dv := p_look ->> (k || '_d');
    if dv is null or dv = '' then continue; end if;
    if dv !~ '^[0-9]{1,18}$' then raise exception '도안 번호가 올바르지 않습니다.'; end if;
    if not exists (select 1 from public.world_outfit_designs x where x.id = dv::bigint and x.owner_id = uid and x.slot = k and x.deleted_at is null and x.removed_at is null) then
      raise exception '도안첩에 있는 % 도안만 쓸 수 있습니다.', case k when 'face' then '얼굴' else '머리' end; end if;
    look := look || jsonb_build_object(k || '_d', dv::bigint);
  end loop;
  foreach k in array array['skin_c', 'hair_c', 'eye_c'] loop
    v := lower(replace(coalesce(p_look ->> k, ''), '#', ''));
    if v = '' then continue; end if;
    if v !~ '^[0-9a-f]{6}$' then raise exception '고른 색이 올바르지 않습니다.'; end if;
    look := look || jsonb_build_object(k, v);
  end loop;
  v := coalesce(p_look ->> 'acc', '');
  if v <> '' and not exists (select 1 from public.world_wardrobe w where w.owner_id = uid and w.look_key = 'acc:' || v) then
    raise exception '아직 가지지 않은 장식입니다.'; end if;
  look := look || jsonb_build_object('acc', v);
  if v <> '' and jsonb_typeof(p_look -> 'acc_xy') = 'array' then
    if jsonb_array_length(p_look -> 'acc_xy') <> 2 or exists (select 1 from jsonb_array_elements(p_look -> 'acc_xy') e
        where jsonb_typeof(e) <> 'number' or e::numeric <> trunc(e::numeric) or abs(e::numeric) > (public.world_avatar_acc_rules() ->> 'move')::int) then
      raise exception '장신구 위치가 올바르지 않습니다.'; end if;
    if (p_look -> 'acc_xy') <> '[0, 0]'::jsonb then look := look || jsonb_build_object('acc_xy', p_look -> 'acc_xy'); end if;
  end if;
  insert into public.world_avatars(owner_id, look, home_on) values (uid, look, coalesce(p_home_on, true))
  on conflict (owner_id) do update set look = excluded.look, home_on = coalesce(p_home_on, public.world_avatars.home_on), updated_at = now();
  return jsonb_build_object('ok', true, 'look', look, 'home_on', (select home_on from public.world_avatars where owner_id = uid));
end $function$;

create or replace function public.world_pattern_trade()
 returns jsonb language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); t jsonb := public.world_avatar_acc_rules() -> 'trade'; n int := (t ->> 'n')::int; have int;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  perform public.world_travel_guard('도안 바꾸기');
  select coalesce((inventory ->> (t ->> 'from'))::int, 0) into have from public.world_characters where owner_id = uid for update;
  if have < n then raise exception '머리 그리기 도안이 %장 있습니다. %장이 있어야 가구 그리기 도안으로 바꿀 수 있습니다.', have, n using hint = 'pattern_few'; end if;
  perform public.world_item_give_guard(uid, t ->> 'from', have, n);
  update public.world_characters set inventory = public.world_inv_add(public.world_inv_add(inventory, t ->> 'from', -n), t ->> 'to', 1), updated_at = now() where owner_id = uid;
  return jsonb_build_object('ok', true, 'content', format('머리 그리기 도안 %s장을 엮어 「가구 그리기 도안」 한 장으로 바꿨습니다.', n), 'left', have - n);
end $f$;
revoke all on function public.world_pattern_trade() from public, anon, authenticated;
grant execute on function public.world_pattern_trade() to authenticated;
