create table if not exists public.world_ready_checks (
  id bigserial primary key,
  party_id uuid not null,
  started_by uuid not null,
  started_at timestamptz not null default now(),
  until timestamptz not null,
  members uuid[] not null,
  answers jsonb not null default '{}'::jsonb,
  done_at timestamptz
);
create index if not exists world_ready_checks_party on public.world_ready_checks (party_id, started_at desc);
alter table public.world_ready_checks enable row level security;
revoke all on public.world_ready_checks from public, anon, authenticated;

create or replace function public.world_ready_rules()
returns jsonb language sql immutable set search_path to 'pg_catalog' as $$ select '{"wait_s": 60, "gap_s": 5}'::jsonb $$;

create or replace function public.world_ready_view(p_id bigint)
returns jsonb
language plpgsql
stable security definer
set search_path to 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); r public.world_ready_checks%rowtype;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select * into r from public.world_ready_checks where id = p_id;
  if not found or not (uid = any (r.members) or exists (select 1 from public.world_party_members m where m.owner_id = uid and m.party_id = r.party_id)) then return null; end if;
  return jsonb_build_object('id', r.id, 'until', r.until, 'done', r.done_at is not null or r.until <= now(), 'by', r.started_by,
    'by_name', (select character_name from public.world_characters where owner_id = r.started_by),
    'members', (select coalesce(jsonb_agg(jsonb_build_object('id', u, 'name', c.character_name, 'ans', r.answers ->> u::text) order by o), '[]'::jsonb)
      from unnest(r.members) with ordinality x(u, o) left join public.world_characters c on c.owner_id = u));
end $function$;

create or replace function public.world_ready_start()
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); ru jsonb := public.world_ready_rules(); pid uuid; mem uuid[]; rid bigint; last timestamptz; nm text;
begin
  perform public.world_sanction_guard();
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select party_id into pid from public.world_party_members where owner_id = uid;
  if pid is null then raise exception '파티에 든 뒤 준비 확인을 할 수 있습니다.' using hint = 'ready_noparty'; end if;
  perform pg_advisory_xact_lock(hashtext('yh_ready:' || pid::text));
  if exists (select 1 from public.world_ready_checks where party_id = pid and done_at is null and until > now()) then
    raise exception '이미 진행 중인 준비 확인이 있습니다.' using hint = 'ready_live'; end if;
  select greatest(max(coalesce(done_at, until)), max(started_at)) into last from public.world_ready_checks where party_id = pid and started_at > now() - interval '1 hour';
  if last is not null and least(last, now()) > now() - make_interval(secs => (ru ->> 'gap_s')::int) then
    raise exception '준비 확인은 조금 뒤에 다시 할 수 있습니다.' using hint = 'rate'; end if;
  select array_agg(owner_id order by joined_at) into mem from public.world_party_members where party_id = pid;
  if coalesce(array_length(mem, 1), 0) < 2 then raise exception '파티원이 둘 이상일 때 준비 확인을 할 수 있습니다.' using hint = 'ready_alone'; end if;
  insert into public.world_ready_checks(party_id, started_by, until, members, answers)
  values (pid, uid, now() + make_interval(secs => (ru ->> 'wait_s')::int), mem, jsonb_build_object(uid::text, 'y')) returning id into rid;
  insert into public.world_party_messages(party_id, sender_id, content, sender_mark)
  values (pid, uid, '준비 확인', trim(coalesce(public.world_chat_mark(uid), '') || ' ready:' || rid));
  nm := (select character_name from public.world_characters where owner_id = uid);
  insert into public.world_notifications(user_id, kind, title, content, payload)
  select u, 'ready_check', '준비 확인', nm || '님이 준비 확인을 시작했습니다. ' || (ru ->> 'wait_s') || '초 안에 답해 주세요.', jsonb_build_object('id', rid, 'until', now() + make_interval(secs => (ru ->> 'wait_s')::int))
    from unnest(mem) u where u <> uid;
  return jsonb_build_object('ok', true, 'id', rid);
end $function$;

create or replace function public.world_ready_answer(p_ok boolean)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare uid uuid := public.fn_owner_auth_uid(); pid uuid; r public.world_ready_checks%rowtype;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select party_id into pid from public.world_party_members where owner_id = uid;
  if pid is null then raise exception '파티에 든 뒤 답할 수 있습니다.' using hint = 'ready_noparty'; end if;
  select * into r from public.world_ready_checks where party_id = pid and done_at is null and until > now() and uid = any (members) order by started_at desc limit 1 for update;
  if not found then raise exception '진행 중인 준비 확인이 없습니다.' using hint = 'ready_none'; end if;
  r.answers := r.answers || jsonb_build_object(uid::text, case when p_ok then 'y' else 'n' end);
  update public.world_ready_checks set answers = r.answers,
    done_at = case when (select count(*) from unnest(r.members) u where r.answers ? u::text) = array_length(r.members, 1) then now() end
   where id = r.id;
  update public.world_notifications set read_at = now() where user_id = uid and kind = 'ready_check' and read_at is null and (payload ->> 'id')::bigint = r.id;
  perform realtime.send(jsonb_build_object('id', r.id), 'ready', 'party:' || pid::text, true);
  return jsonb_build_object('ok', true, 'id', r.id, 'ans', case when p_ok then 'y' else 'n' end);
end $function$;

revoke all on function public.world_ready_rules() from public, anon;
revoke all on function public.world_ready_view(bigint) from public, anon;
revoke all on function public.world_ready_start() from public, anon;
revoke all on function public.world_ready_answer(boolean) from public, anon;
grant execute on function public.world_ready_rules() to authenticated;
grant execute on function public.world_ready_view(bigint) to authenticated;
grant execute on function public.world_ready_start() to authenticated;
grant execute on function public.world_ready_answer(boolean) to authenticated;

do $f$
declare src text; a text := $a$'party_exp_departed', 'party_exp_result',$a$;
begin
  src := pg_get_functiondef('public.world_notify_group(text)'::regprocedure);
  if position(a in src) = 0 then raise exception 'notify_group'; end if;
  execute replace(src, a, $b$'party_exp_departed', 'party_exp_result', 'ready_check',$b$);
end $f$;
update public.world_patch_notes set body = body || $N$
- [채팅] 「/준비확인」으로 파티원 모두에게 준비 확인을 올릴 수 있습니다. 60초 안에 「/확인」·「/ㅇㅇ」이나 「/대기」·「/ㄴㄴ」로 답하거나, 파티 채팅 칸·팝업의 단추를 누르면 됩니다.$N$
 where note_id = '5.0.0' and position('「/준비확인」으로 파티원' in body) = 0;
do $$ begin if not exists (select 1 from public.world_patch_notes where note_id = '5.0.0' and position('「/준비확인」으로 파티원' in body) > 0) then raise exception 'note'; end if; end $$;
update public.world_app_meta set value = '20261228060000' where key = 'db_version';
