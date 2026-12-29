CREATE OR REPLACE FUNCTION public.world_cb_buff(p_type text, p_eff jsonb, p_by uuid)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select case p_type
    when 'ward' then jsonb_build_object('ward', jsonb_build_object('pct', p_eff -> 'pct', 'n', p_eff -> 'n', 'by', p_by))
    when 'ward_all' then jsonb_build_object('ward', jsonb_build_object('pct', p_eff -> 'pct', 'n', p_eff -> 'n', 'by', p_by))
    when 'might' then jsonb_build_object('might', jsonb_build_object('pct', p_eff -> 'pct', 'n', p_eff -> 'n', 'by', p_by))
      || case when coalesce((p_eff ->> 'pet_x2')::boolean, false) then jsonb_build_object('pet_x2', p_eff -> 'n') else '{}'::jsonb end
    when 'might_all' then jsonb_build_object('might', jsonb_build_object('pct', p_eff -> 'pct', 'n', p_eff -> 'n', 'by', p_by))
    when 'rally' then jsonb_build_object('might', jsonb_build_object('pct', p_eff -> 'pct', 'n', coalesce(p_eff -> 'n', '1'::jsonb), 'by', p_by))
    when 'resonance' then jsonb_build_object('might', jsonb_build_object('pct', p_eff -> 'pct', 'n', p_eff -> 'n', 'by', p_by), 'ward', jsonb_build_object('pct', p_eff -> 'pct', 'n', p_eff -> 'n', 'by', p_by))
    when 'crit_all' then jsonb_build_object('crit', jsonb_build_object('pct', p_eff -> 'pct', 'n', p_eff -> 'n', 'by', p_by))
    when 'evade' then jsonb_build_object('evade', jsonb_build_object('pct', p_eff -> 'pct', 'n', p_eff -> 'n', 'by', p_by))
    when 'gward' then jsonb_build_object('gward', jsonb_build_object('pct', coalesce(p_eff -> 'pct', '50'::jsonb), 'by', p_by))
    when 'crit_next' then jsonb_build_object('crit_next', p_by)
    when 'pet_strike' then jsonb_build_object('pet_fetch', coalesce(p_eff -> 'x', '2'::jsonb))
    when 'taunt' then jsonb_build_object('taunt', jsonb_build_object('pres', p_eff -> 'pres', 'pct', p_eff -> 'pct', 'n', p_eff -> 'n'))
  end
$function$;
CREATE OR REPLACE FUNCTION public.world_rate_check(p_kind text, p_uid uuid, p_ref uuid DEFAULT NULL::uuid)
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  if p_uid is null then return; end if;
  if p_kind = 'battle' and exists (select 1 from public.world_active_encounters where owner_id = p_uid and last_action_at > now() - (public.world_rate_rules()->>'battle_ms')::int * interval '1 millisecond') then
    raise exception '전투 행동 간격이 너무 짧습니다. 잠시 후 다시 시도하세요.' using hint = 'rate';
  elsif p_kind = 'raid' and exists (select 1 from public.world_raid_members where raid_id = p_ref and owner_id = p_uid and last_action_at > now() - (public.world_rate_rules()->>'raid_ms')::int * interval '1 millisecond') then
    raise exception '숨을 고르는 중입니다. 잠시 후 다시 행동하세요.' using hint = 'rate';
  end if;
end $function$;
