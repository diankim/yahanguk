CREATE OR REPLACE FUNCTION public.world_ui_prefs_set(p_prefs jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare uid uuid := public.fn_owner_auth_uid(); p jsonb; t timestamptz := now();
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_prefs is null or jsonb_typeof(p_prefs) <> 'object' then raise exception '설정 형식이 맞지 않습니다.'; end if;
  select coalesce(jsonb_object_agg(k, v), '{}'::jsonb) into p from jsonb_each(p_prefs) e(k, v) where k in ('theme', 'custom', 'fz', 'sound', 'party', 'hotbar', 'keys', 'fight');
  if octet_length(p::text) > 8000 then raise exception '설정이 너무 큽니다.'; end if;
  insert into public.world_ui_prefs (owner_id, prefs, updated_at) values (uid, p, t)
  on conflict (owner_id) do update set prefs = excluded.prefs, updated_at = t;
  return jsonb_build_object('ok', true, 'at', t);
end $function$;

update public.world_patch_notes set body = body || E'\n- [싸움 화면] PC(폭 1100px 이상) 싸움 화면의 칸을 원하는 자리로 옮길 수 있게 했습니다. 설정 › 테마 「싸움 화면 배치」에서 예시 화면을 열어 체력·단축바·파티·피해 기록·보스 체력·수법 예고·효과·채팅 칸과 맵을 끌어 놓고, 칸마다 크기·바탕을 고를 수 있습니다. 싸움 중에도 머리줄 「배치」로 고칠 수 있고, 배치는 계정에 저장됩니다.'
where note_id = '5.0.0';
