create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

select pg_temp.yh_fix('world_party_invite', array[
  $q$ if exists(select 1 from public.world_party_members where owner_id=p_invitee_id) then raise exception '대상이 이미 파티에 소속되어 있습니다.'; end if;$q$,
  $q$ if exists(select 1 from public.world_party_members where owner_id=p_invitee_id and party_id=pid) then raise exception '이미 같은 파티의 동료입니다.'; end if;$q$]);

select pg_temp.yh_fix('world_notify_group', array[
  $q$'party_leave',$q$, $q$'party_leave', 'party_join', 'party_kick', 'party_leader', 'party_disband',$q$]);

create or replace function public.world_party_accept(p_invite_id uuid, p_switch boolean default false) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); i public.world_party_invites%rowtype; nm text; mine uuid;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into i from public.world_party_invites where invite_id = p_invite_id;
  if i.invite_id is null or i.invitee_id <> uid or i.status <> 'pending' then raise exception '유효한 파티 초대가 없습니다.'; end if;
  if not exists (select 1 from public.world_parties where party_id = i.party_id) then raise exception '초대한 파티가 이미 해산했습니다.'; end if;
  select party_id into mine from public.world_party_members where owner_id = uid;
  if mine = i.party_id then raise exception '이미 이 파티의 동료입니다.'; end if;
  if mine is not null then
    if not p_switch then raise exception '지금 있는 파티를 떠나야 이 초대를 받을 수 있습니다.' using hint = 'in_party'; end if;
    perform public.world_party_leave();
  end if;
  perform public.world_party_respond(p_invite_id, true);
  select character_name into nm from public.world_characters where owner_id = uid;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  select pm.owner_id, 'party_join', '동료 합류', coalesce(nm, '조사원') || '님이 파티에 합류했습니다.', jsonb_build_object('party_id', i.party_id)
    from public.world_party_members pm where pm.party_id = i.party_id and pm.owner_id <> uid;
  return jsonb_build_object('ok', true, 'switched', mine is not null, 'content', case when mine is not null then '전 파티를 떠나 새 파티에 합류했습니다.' else '파티에 합류했습니다.' end);
end $f$;

create or replace function public.world_party_kick(p_target uuid) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); pid uuid; nm text; me text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select party_id into pid from public.world_party_members where owner_id = uid and role = 'leader';
  if pid is null then raise exception '파티장만 동료를 내보낼 수 있습니다.'; end if;
  perform 1 from public.world_parties where party_id = pid for update;
  if p_target = uid then raise exception '자신은 내보낼 수 없습니다. 「파티 나가기」나 「파티 해산」을 쓰세요.'; end if;
  if not exists (select 1 from public.world_party_members where party_id = pid and owner_id = p_target) then raise exception '우리 파티의 동료가 아닙니다.'; end if;
  select character_name into nm from public.world_characters where owner_id = p_target;
  select character_name into me from public.world_characters where owner_id = uid;
  delete from public.world_party_members where party_id = pid and owner_id = p_target;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (p_target, 'party_kick', '파티에서 나옴', coalesce(me, '파티장') || '님이 당신을 파티에서 내보냈습니다.', jsonb_build_object('party_id', pid));
  insert into public.world_notifications(user_id, kind, title, content, payload)
  select pm.owner_id, 'party_leave', '동료 떠남', coalesce(nm, '조사원') || '님이 파티에서 나갔습니다.', jsonb_build_object('party_id', pid)
    from public.world_party_members pm where pm.party_id = pid and pm.owner_id <> uid;
  return jsonb_build_object('ok', true, 'content', coalesce(nm, '조사원') || '님을 파티에서 내보냈습니다.');
end $f$;

create or replace function public.world_party_promote(p_target uuid) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); pid uuid; nm text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select party_id into pid from public.world_party_members where owner_id = uid and role = 'leader';
  if pid is null then raise exception '파티장만 파티장을 넘길 수 있습니다.'; end if;
  perform 1 from public.world_parties where party_id = pid for update;
  if p_target = uid then raise exception '이미 파티장입니다.'; end if;
  if not exists (select 1 from public.world_party_members where party_id = pid and owner_id = p_target) then raise exception '우리 파티의 동료가 아닙니다.'; end if;
  select character_name into nm from public.world_characters where owner_id = p_target;
  update public.world_party_members set role = 'member' where party_id = pid and owner_id = uid;
  update public.world_party_members set role = 'leader' where party_id = pid and owner_id = p_target;
  update public.world_parties set leader_id = p_target where party_id = pid;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  select pm.owner_id, 'party_leader', '파티장 바뀜',
         case when pm.owner_id = p_target then '이제 당신이 파티장입니다. 초대·내보내기·전리품 분배를 맡습니다.' else coalesce(nm, '조사원') || '님이 새 파티장이 되었습니다.' end,
         jsonb_build_object('party_id', pid)
    from public.world_party_members pm where pm.party_id = pid and pm.owner_id <> uid;
  return jsonb_build_object('ok', true, 'content', coalesce(nm, '조사원') || '님에게 파티장을 넘겼습니다.');
end $f$;

create or replace function public.world_party_disband() returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); pid uuid; me text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select party_id into pid from public.world_party_members where owner_id = uid and role = 'leader';
  if pid is null then raise exception '파티장만 파티를 해산할 수 있습니다.'; end if;
  perform 1 from public.world_parties where party_id = pid for update;
  if exists (select 1 from public.world_party_loot_pool where party_id = pid and status = 'available') then
    raise exception '분배하지 않은 공동 전리품이 있습니다. 먼저 분배한 뒤 해산하세요.';
  end if;
  select character_name into me from public.world_characters where owner_id = uid;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  select pm.owner_id, 'party_disband', '파티 해산', coalesce(me, '파티장') || '님이 파티를 해산했습니다.', jsonb_build_object('party_id', pid)
    from public.world_party_members pm where pm.party_id = pid and pm.owner_id <> uid;
  update public.world_party_invites set status = 'cancelled', responded_at = now() where party_id = pid and status = 'pending';
  delete from public.world_parties where party_id = pid;
  return jsonb_build_object('ok', true, 'disbanded', true, 'content', '파티를 해산했습니다.');
end $f$;

create or replace function public.world_party_invite_cancel(p_invite_id uuid) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); i public.world_party_invites%rowtype;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into i from public.world_party_invites where invite_id = p_invite_id for update;
  if i.invite_id is null or i.status <> 'pending' then raise exception '기다리는 초대가 없습니다.'; end if;
  if i.inviter_id <> uid and not exists (select 1 from public.world_party_members where party_id = i.party_id and owner_id = uid and role = 'leader') then
    raise exception '보낸 사람이나 파티장만 초대를 거둘 수 있습니다.';
  end if;
  update public.world_party_invites set status = 'cancelled', responded_at = now() where invite_id = i.invite_id;
  update public.world_notifications set read_at = coalesce(read_at, now()) where user_id = i.invitee_id and kind = 'party_invite' and payload ->> 'invite_id' = i.invite_id::text;
  return jsonb_build_object('ok', true, 'content', '초대를 거두었습니다.');
end $f$;

grant create on schema public to fn_owner_field;
revoke all on function public.world_party_accept(uuid, boolean), public.world_party_kick(uuid), public.world_party_promote(uuid), public.world_party_disband(), public.world_party_invite_cancel(uuid) from public, anon;
grant execute on function public.world_party_accept(uuid, boolean), public.world_party_kick(uuid), public.world_party_promote(uuid), public.world_party_disband(), public.world_party_invite_cancel(uuid) to authenticated, service_role;
grant execute on function public.world_party_respond(uuid, boolean) to fn_owner_field;
alter function public.world_party_accept(uuid, boolean) owner to fn_owner_field;
alter function public.world_party_kick(uuid) owner to fn_owner_field;
alter function public.world_party_promote(uuid) owner to fn_owner_field;
alter function public.world_party_disband() owner to fn_owner_field;
alter function public.world_party_invite_cancel(uuid) owner to fn_owner_field;

create table if not exists public.world_sanctions (
  sanction_id bigint generated always as identity primary key,
  owner_id uuid not null,
  kind text not null check (kind in ('warn', 'mute', 'suspend', 'ban')),
  reason text not null,
  until timestamptz,
  by_id uuid,
  created_at timestamptz not null default now(),
  lifted_at timestamptz,
  lifted_by uuid
);
create index if not exists idx_world_sanctions_owner on public.world_sanctions(owner_id, kind) where lifted_at is null;
alter table public.world_sanctions enable row level security;
revoke all on public.world_sanctions from public, anon, authenticated;
grant select, insert, update on public.world_sanctions to fn_owner_field;
grant usage on sequence public.world_sanctions_sanction_id_seq to fn_owner_field;

create or replace function public.world_sanction_rules() returns jsonb language sql immutable set search_path to '' as $f$
  select '{"order": ["warn", "mute", "suspend", "ban"], "names": {"warn": "경고", "mute": "채팅 금지", "suspend": "기간 정지", "ban": "영구 정지"}, "hours": [1, 24, 72, 168, 720], "reason_max": 200}'::jsonb
$f$;

create or replace function public.world_sanction_mute_until(p_uid uuid) returns timestamptz
language sql stable security definer set search_path to '' as $f$
  select max(s.until) from public.world_sanctions s where s.owner_id = p_uid and s.kind = 'mute' and s.lifted_at is null and s.until > now()
$f$;

create or replace function public.world_sanction_guard() returns void
language plpgsql stable security definer set search_path to '' as $f$
declare u timestamptz := public.world_sanction_mute_until(public.fn_owner_auth_uid());
begin
  if u is not null then
    raise exception '채팅이 금지된 상태입니다(%까지). 채팅·귓속말·서신·방명록을 쓸 수 없습니다.', to_char(u at time zone 'Asia/Seoul', 'MM"월" DD"일" HH24:MI') using hint = 'muted';
  end if;
end $f$;

create or replace function pg_temp.yh_guard_first(p_fn text) returns void language plpgsql as $f$
declare d text;
begin
  select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_fn;
  if position('world_sanction_guard()' in d) > 0 then return; end if;
  if d !~* E'\\n[ \\t]*begin[ \\t]*\\n' then raise exception '% 에서 begin 줄을 못 찾음', p_fn; end if;
  execute regexp_replace(d, E'\\n([ \\t]*begin)[ \\t]*\\n', E'\n\\1\n  perform public.world_sanction_guard();\n', 'i');
end $f$;
select pg_temp.yh_guard_first('world_chat_send');
select pg_temp.yh_guard_first('world_circle_send');
select pg_temp.yh_guard_first('world_party_chat_send');
select pg_temp.yh_guard_first('world_letter_send');
select pg_temp.yh_guard_first('world_housing_guest_write');

create or replace function public.world_sanction_apply(p_target uuid, p_kind text, p_hours int, p_reason text) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); r jsonb := public.world_sanction_rules(); u timestamptz; nm text; why text := left(btrim(coalesce(p_reason, '')), 200); sid bigint; msg text;
begin
  if uid is null or not exists (select 1 from public.world_staff where owner_id = uid) then raise exception '운영진만 제재할 수 있습니다.'; end if;
  if p_target is null or p_target = uid then raise exception '제재할 조사원을 확인하세요.'; end if;
  if exists (select 1 from public.world_staff where owner_id = p_target) then raise exception '운영진은 제재할 수 없습니다.'; end if;
  if not (r -> 'names' ? coalesce(p_kind, '')) then raise exception '제재 종류를 고르세요.'; end if;
  if why = '' then raise exception '까닭을 적어 주세요.'; end if;
  if p_kind in ('mute', 'suspend') then
    if not ((r -> 'hours') @> to_jsonb(p_hours)) then raise exception '기간을 고르세요.'; end if;
    u := now() + make_interval(hours => p_hours);
  end if;
  if not exists (select 1 from auth.users au where au.id = p_target) then raise exception '대상 계정을 찾을 수 없습니다.'; end if;
  select character_name into nm from public.world_characters where owner_id = p_target;
  insert into public.world_sanctions(owner_id, kind, reason, until, by_id) values (p_target, p_kind, why, u, uid) returning sanction_id into sid;
  if p_kind in ('suspend', 'ban') then
    update auth.users set banned_until = greatest(coalesce(banned_until, now()), coalesce(u, 'infinity'::timestamptz)) where auth.users.id = p_target;
    if to_regclass('auth.refresh_tokens') is not null then execute 'delete from auth.refresh_tokens where user_id = $1' using p_target::text; end if;
    if to_regclass('auth.sessions') is not null then execute 'delete from auth.sessions where user_id = $1' using p_target; end if;
    update public.world_active_sessions set session_id = gen_random_uuid() where owner_id = p_target;
  end if;
  msg := case p_kind
    when 'warn' then '운영정책 위반으로 경고를 받았습니다. 까닭: ' || why
    when 'mute' then to_char(u at time zone 'Asia/Seoul', 'MM"월" DD"일" HH24:MI') || '까지 채팅·귓속말·서신·방명록을 쓸 수 없습니다. 까닭: ' || why
    when 'suspend' then to_char(u at time zone 'Asia/Seoul', 'MM"월" DD"일" HH24:MI') || '까지 이용이 정지되었습니다. 까닭: ' || why
    else '영구 이용 정지되었습니다. 까닭: ' || why end;
  insert into public.world_notifications(user_id, kind, title, content, payload)
  values (p_target, 'sanction', '운영진 제재 · ' || (r -> 'names' ->> p_kind), msg || ' · 이의가 있으면 로그인 화면의 「로그인 문의」로 알려 주세요.', jsonb_build_object('sanction_id', sid, 'kind', p_kind));
  return jsonb_build_object('ok', true, 'sanction_id', sid, 'content', coalesce(nm, '조사원') || '님에게 「' || (r -> 'names' ->> p_kind) || '」을(를) 걸었습니다.');
end $f$;

create or replace function public.world_sanction_lift(p_id bigint) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid(); s public.world_sanctions%rowtype; nx timestamptz;
begin
  if uid is null or not exists (select 1 from public.world_staff where owner_id = uid) then raise exception '운영진만 제재를 풀 수 있습니다.'; end if;
  select * into s from public.world_sanctions where sanction_id = p_id for update;
  if not found or s.lifted_at is not null then raise exception '걸려 있는 제재가 아닙니다.'; end if;
  update public.world_sanctions set lifted_at = now(), lifted_by = uid where sanction_id = p_id;
  if s.kind in ('suspend', 'ban') then
    select max(coalesce(until, 'infinity'::timestamptz)) into nx from public.world_sanctions
     where owner_id = s.owner_id and kind in ('suspend', 'ban') and lifted_at is null and coalesce(until, 'infinity'::timestamptz) > now();
    update auth.users set banned_until = nx where auth.users.id = s.owner_id;
  end if;
  if s.kind <> 'warn' then
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (s.owner_id, 'sanction', '운영진 제재 풀림', '걸려 있던 제재가 풀렸습니다.', jsonb_build_object('sanction_id', p_id, 'lifted', true));
  end if;
  return jsonb_build_object('ok', true, 'content', '제재를 풀었습니다.');
end $f$;

create or replace function public.world_sanction_list(p_target uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare uid uuid := public.fn_owner_auth_uid();
begin
  if uid is null or not exists (select 1 from public.world_staff where owner_id = uid) then raise exception '운영진만 볼 수 있습니다.'; end if;
  return jsonb_build_object('rules', public.world_sanction_rules(), 'list', coalesce((select jsonb_agg(jsonb_build_object('id', s.sanction_id, 'kind', s.kind, 'reason', s.reason, 'until', s.until,
      'at', s.created_at, 'lifted_at', s.lifted_at, 'active', s.lifted_at is null and (s.kind in ('warn', 'ban') or s.until > now()),
      'by', (select character_name from public.world_characters where owner_id = s.by_id)) order by s.created_at desc) from public.world_sanctions s where s.owner_id = p_target), '[]'::jsonb));
end $f$;

revoke all on function public.world_sanction_mute_until(uuid), public.world_sanction_guard(), public.world_sanction_list(uuid), public.world_sanction_apply(uuid, text, int, text), public.world_sanction_lift(bigint) from public, anon, authenticated;
grant execute on function public.world_sanction_list(uuid), public.world_sanction_apply(uuid, text, int, text), public.world_sanction_lift(bigint) to authenticated;
grant execute on function public.world_sanction_rules() to authenticated, fn_owner_field;
grant execute on function public.world_sanction_mute_until(uuid), public.world_sanction_guard() to fn_owner_field;
grant execute on function public.world_sanction_guard() to fn_owner_19141, fn_owner_19419;
alter function public.world_sanction_mute_until(uuid) owner to fn_owner_field;
alter function public.world_sanction_guard() owner to fn_owner_field;
alter function public.world_sanction_list(uuid) owner to fn_owner_field;
revoke create on schema public from fn_owner_field;

select pg_temp.yh_fix('world_hook_before_user_created', array[
  $q$  if exists (select 1 from public.world_app_meta where key = 'invite_required') then$q$,
  $q$  if coalesce(event -> 'user' -> 'user_metadata' ->> 'agree', '') <> '1' then
    return jsonb_build_object('error', jsonb_build_object('http_code', 403, 'message', '만 14세 이상인지와 운영정책·개인정보 처리방침 동의를 확인해 주세요.'));
  end if;
  if exists (select 1 from public.world_app_meta where key = 'invite_required') then$q$]);


select pg_temp.yh_fix('world_battle_action', array[
  $q$RAISE EXCEPTION '파티 토벌 중입니다. 파티 토벌 화면에서 이번 라운드 행동을 고르세요.'; END IF;$q$,
  $q$RAISE EXCEPTION '이 싸움은 따로 열린 토벌 화면(비장고 파수꾼·파티 토벌)에서 합니다. 그 화면으로 옮겨 이번 라운드 행동을 고르세요.' USING HINT = 'pfight'; END IF;$q$]);

update public.world_patch_notes set body = body
  || E'- [파티] 파티장 이름 옆에 왕관 표시가 붙고, 파티원 화면에는 초대·내보내기·전리품 분배를 누가 하는지 안내가 보입니다. 조사원 카드에서도 파티장이 아니면 초대 단추에 그 까닭이 보입니다.\n'
  || E'- [파티] 파티장은 동료를 내보내거나 파티장을 넘기거나 파티를 해산할 수 있고, 보낸 초대를 거둘 수 있습니다.\n'
  || E'- [파티] 다른 파티에 있는 사람도 초대할 수 있습니다. 받은 사람이 수락하면 묻고 나서 지금 파티를 떠나 바로 합류합니다(먼저 나가거나 해산하지 않아도 됩니다).\n'
  || E'- [파티] 동료가 합류하거나, 내보내지거나, 파티장이 바뀌거나, 파티가 해산되면 알림이 옵니다.\n'
  || E'- [화면] 밝은 테마에서 바탕에 묻히던 글자·표시 색을 진하게 맞췄습니다.\n'
  || E'- [싸움 화면] 백야 판이 더 크게 보입니다.\n'
  || E'- [비무] 신청 마감을 「금요일 23시 59분」으로 표시합니다.\n'
  || E'- [화면] 로그인 화면과 도움말에 「출처·라이선스」를 더했습니다.\n'
  || E'- [운영] 로그인 화면과 점검 페이지 아래에 「로그인 문의」·「개인정보 처리방침」·「운영정책」을 두었습니다. 로그인이 안 되거나 초대권이 받아들여지지 않으면 「로그인 문의」의 메일로 알려 주세요.\n'
  || E'- [비장고] 혼자 비장고 파수꾼과 싸울 때 현장 화면에 남아 행동이 막히던 것을 고쳐, 바로 토벌 화면으로 옮겨 가게 했습니다.\n'
  || E'- [운영] 새로 가입할 때 만 14세 이상인지와 운영정책·개인정보 처리방침 동의를 확인합니다.\n'
where note_id = '3.8.0' and position('## 3.8.6' in body) > 0 and position('[파티] 파티장 이름 옆에 왕관' in body) = 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261201000000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
