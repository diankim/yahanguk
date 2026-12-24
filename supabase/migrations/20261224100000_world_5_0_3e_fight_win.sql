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
