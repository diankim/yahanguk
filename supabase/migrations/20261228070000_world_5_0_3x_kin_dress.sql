alter table public.world_kin add column if not exists dress jsonb;

create or replace function public.world_kin_dress(p_dress jsonb)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); k public.world_kin%rowtype; d jsonb := '{}'::jsonb; key text; v text; pre text; did bigint; ds public.world_outfit_designs%rowtype;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  select * into k from public.world_kin where owner_id = uid for update;
  if not found or k.npc is null or k.ended_at is not null then raise exception '맺은 백년지기가 없습니다.' using hint = 'kin_none'; end if;
  if p_dress is null or p_dress = '{}'::jsonb then
    update public.world_kin set dress = null, updated_at = now() where owner_id = uid;
    return jsonb_build_object('ok', true, 'dress', null, 'content', '원래 옷으로 되돌렸습니다.');
  end if;
  if jsonb_typeof(p_dress) <> 'object' then raise exception '옷 정보가 올바르지 않습니다.'; end if;
  for key, v in select e.key, e.value #>> '{}' from jsonb_each(p_dress) e loop
    if v is null or v = '' then
      if key in ('acc', 'acc2', 'acc3') then d := d || jsonb_build_object(key, ''); end if;
      continue;
    end if;
    if key in ('top', 'bottom', 'acc', 'acc2', 'acc3') then
      pre := case when key like 'acc%' then 'acc' else key end;
      if not exists (select 1 from public.world_wardrobe w where w.owner_id = uid and w.look_key = pre || ':' || v) then
        raise exception '내 옷장에 있는 옷만 입힐 수 있습니다.' using hint = 'kin_dress_own'; end if;
      d := d || jsonb_build_object(key, v);
    elsif key in ('top_d', 'bottom_d') then
      if v !~ '^\d+$' then raise exception '도안 정보가 올바르지 않습니다.'; end if;
      did := v::bigint;
      select * into ds from public.world_outfit_designs where id = did and owner_id = uid;
      if not found or ds.slot <> replace(key, '_d', '') or ds.woven_at is null or ds.deleted_at is not null or ds.removed_at is not null
         or not exists (select 1 from public.world_wardrobe w where w.owner_id = uid and w.look_key = ds.slot || ':@' || did) then
        raise exception '지어 둔 내 도안 옷만 입힐 수 있습니다.' using hint = 'kin_dress_design'; end if;
      d := d || jsonb_build_object(key, did, replace(key, '_d', ''), ds.base);
    else
      raise exception '옷과 장신구만 바꿀 수 있습니다.';
    end if;
  end loop;
  update public.world_kin set dress = nullif(d, '{}'::jsonb), updated_at = now() where owner_id = uid;
  return jsonb_build_object('ok', true, 'dress', nullif(d, '{}'::jsonb), 'content', '백년지기에게 옷을 입혔습니다.');
end $function$;
revoke all on function public.world_kin_dress(jsonb) from public, anon;
grant execute on function public.world_kin_dress(jsonb) to authenticated;

create or replace function public.world_kin_dress_view(p_dress jsonb, p_viewer uuid)
returns jsonb
language sql
stable security definer
set search_path to 'public'
as $$
  select case when p_dress is null then null else jsonb_build_object('look', p_dress,
    'designs', public.world_outfit_design_map(p_viewer, array_remove(array[(p_dress ->> 'top_d')::bigint, (p_dress ->> 'bottom_d')::bigint], null))) end
$$;
revoke all on function public.world_kin_dress_view(jsonb, uuid) from public, anon, authenticated;
grant execute on function public.world_kin_dress_view(jsonb, uuid) to fn_owner_field;

do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_kin_home(uuid,uuid)'::regprocedure);
  a := $a$      'made_at', k.made_at) order by$a$;
  if position(a in src) = 0 then raise exception 'kin_home'; end if;
  execute replace(src, a, $b$      'made_at', k.made_at, 'dress', public.world_kin_dress_view(k.dress, p_viewer)) order by$b$);

  src := pg_get_functiondef('public.world_kin_break()'::regprocedure);
  a := $a$update public.world_kin set ended_at = now(), npc = null, wear = false, fx_until = null,$a$;
  if position(a in src) = 0 then raise exception 'kin_break'; end if;
  execute replace(src, a, $b$update public.world_kin set ended_at = now(), npc = null, wear = false, fx_until = null, dress = null,$b$);
end $f$;

update public.world_patch_notes set body = body || $N$
- [백년지기] 별채에서 내 백년지기에게 옷을 입힐 수 있습니다. 내 옷장의 옷·장신구와 지어 둔 내 도안 옷을 고를 수 있고, 머리와 얼굴은 그대로이며 별채에 오는 사람에게도 같은 모습으로 보입니다. 백년지기를 끊으면 원래 옷으로 돌아갑니다.
- [접속] 서버가 잠깐 준비하는 순간에 누른 행동이 실패로 뜨던 것을, 조금 기다렸다 한 번 더 보내도록 고쳤습니다.$N$
 where note_id = '5.0.0' and position('백년지기에게 옷을 입힐' in body) = 0;
do $$ begin if not exists (select 1 from public.world_patch_notes where note_id = '5.0.0' and position('백년지기에게 옷을 입힐' in body) > 0) then raise exception 'note'; end if; end $$;
update public.world_app_meta set value = '20261228070000' where key = 'db_version';
