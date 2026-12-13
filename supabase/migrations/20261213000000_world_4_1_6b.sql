lock table public.world_characters in access exclusive mode;

CREATE OR REPLACE FUNCTION public.world_start_idle_activity(p_activity text, p_duration_minutes integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_char public.world_characters%rowtype; v_id uuid;
begin
 if public.fn_owner_auth_uid() is null then raise exception '로그인 후 이용할 수 있습니다.'; end if;
 if p_activity not in ('training','research','maintenance','rest') then raise exception '활동 종류가 올바르지 않습니다.'; end if;
 if p_duration_minutes is null or not (public.world_idle_rules() -> 'minutes') @> to_jsonb(p_duration_minutes) then raise exception '시간은 15분, 30분, 1시간, 4시간, 8시간 중에서 선택하세요.'; end if;
 select * into v_char from public.world_characters where owner_id=public.fn_owner_auth_uid() for update;
 if not found then raise exception '캐릭터를 먼저 등록하세요.'; end if;
 if v_char.health<=0 or v_char.downed_at is not null then raise exception '전투불능 상태에서는 자율 활동을 시작할 수 없습니다.'; end if;
 if exists (select 1 from public.world_character_statuses where owner_id = v_char.owner_id and status_key = 'yohwa_seal' and expires_at > now()) then raise exception '봉인 해독 중에는 자율 활동을 할 수 없습니다.'; end if;
 if v_char.travel_arrives_at is not null and v_char.travel_arrives_at>now() then raise exception '이동 중에는 자율 활동을 시작할 수 없습니다.'; end if;
 if exists(select 1 from public.world_active_encounters where owner_id=public.fn_owner_auth_uid() and not defeated and not coalesce(fled,false)) then raise exception '진행 중인 전투를 먼저 마무리하세요.'; end if;
 if exists(select 1 from public.world_idle_activities where owner_id=public.fn_owner_auth_uid() and status='active') then raise exception '이미 진행 중인 자율 활동이 있습니다. 완료 보상을 먼저 수령하세요.'; end if;
 perform public.world_travel_guard('자율 활동');
 insert into public.world_idle_activities(owner_id,activity_type,duration_minutes,skill_line) values(public.fn_owner_auth_uid(),p_activity,p_duration_minutes,nullif(current_setting('yh.idle_line', true), '')) returning id into v_id;
 perform set_config('yh.idle_line', '', true);
 return jsonb_build_object('success',true,'id',v_id,'activity_type',p_activity,'duration_minutes',p_duration_minutes,'started_at',now(),'ready_at',now()+make_interval(mins=>p_duration_minutes));
end $function$;

grant execute on function public.world_travel_guard(text) to fn_owner_19180;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261213000000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
