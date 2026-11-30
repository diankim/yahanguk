
CREATE OR REPLACE FUNCTION public.world_tourney_signup(p_mode text, p_partner uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare uid uuid := public.fn_owner_auth_uid(); c public.world_characters%rowtype; t public.world_tourneys%rowtype; eid uuid;
begin perform public.world_travel_guard('비무회 신청');
  perform public.world_seal_guard();
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if p_mode not in ('solo', 'team') then raise exception '알 수 없는 대회입니다.'; end if;
  perform public.world_tourney_ensure();
  select * into t from public.world_tourneys where week = date_trunc('week', now() at time zone 'Asia/Seoul')::date and mode = p_mode for update;
  if t.status <> 'signup' or now() >= t.signup_ends then raise exception '이번 주 신청은 끝났습니다(월요일 0시부터 금요일 23시 59분까지).'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if not coalesce((public.world_field_region(c.location)).is_safe_zone, false) then raise exception '안전지대의 비무 방에서 신청할 수 있습니다.'; end if;
  if exists (select 1 from public.world_tourney_entrants where t_id = t.t_id and owner_id = uid) then raise exception '이미 신청했습니다.'; end if;
  insert into public.world_tourney_entries(t_id, members, names) values (t.t_id, array[uid], array[c.character_name]) returning entry_id into eid;
  insert into public.world_tourney_entrants(t_id, owner_id, entry_id) values (t.t_id, uid, eid);
  return jsonb_build_object('ok', true, 'content', case when p_mode = 'solo' then '이번 주 1:1 비무회(토요일 21시)에 신청했습니다.' else '이번 주 팀전(일요일 21시)에 신청했습니다. 경기 직전에 그날 나서는 사람끼리 무작위로 짝을 짓습니다.' end);
end $function$;

alter table public.world_tourneys add column if not exists bots jsonb not null default '{}'::jsonb;

create or replace function public.world_tourney_pair(p_t uuid) returns void
 language plpgsql set search_path to ''
as $f$
declare t public.world_tourneys%rowtype; ids uuid[]; es uuid[]; i int; a uuid; b uuid; ea uuid; eb uuid; na text; nb text; bu uuid; st jsonb; sts jsonb[] := '{}'; lv numeric; ag numeric;
  bj text; oc text := current_setting('request.jwt.claims', true); os text := current_setting('request.jwt.claim.sub', true); k text; v numeric; avg jsonb := '{}'; venue text;
begin
  select * into t from public.world_tourneys where t_id = p_t for update;
  if t.mode <> 'team' then return; end if;
  select array_agg(e.members[1] order by e.entry_id), array_agg(e.entry_id order by e.entry_id) into ids, es from public.world_tourney_entries e where e.t_id = p_t and e.status = 'in' and cardinality(e.members) = 1;
  if ids is null then return; end if;
  select array_agg(o order by random()) into es from unnest(es) o;
  ids := array(select x.members[1] from unnest(es) with ordinality u(eid, n) join public.world_tourney_entries x on x.entry_id = u.eid order by u.n);
  select region_name into venue from public.world_map_regions where region_id = t.venue_region;
  i := 1;
  while i + 1 <= cardinality(ids) loop
    a := ids[i]; b := ids[i + 1]; ea := es[i]; eb := es[i + 1];
    select names[1] into na from public.world_tourney_entries where entry_id = ea;
    select names[1] into nb from public.world_tourney_entries where entry_id = eb;
    update public.world_tourney_entrants set entry_id = ea where t_id = p_t and owner_id = b;
    delete from public.world_tourney_entries where entry_id = eb;
    update public.world_tourney_entries set members = array[a, b], names = array[na, nb] where entry_id = ea;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (a, 'tourney_partner', '비무회 팀전 짝', '이번 팀전은 ' || nb || '와(과) 한 팀으로 ' || venue || '에서 나섭니다.', jsonb_build_object('t_id', p_t)),
           (b, 'tourney_partner', '비무회 팀전 짝', '이번 팀전은 ' || na || '와(과) 한 팀으로 ' || venue || '에서 나섭니다.', jsonb_build_object('t_id', p_t));
    i := i + 2;
  end loop;
  if i = cardinality(ids) then
    a := ids[i]; ea := es[i];
    for b in select x.u from public.world_tourney_entries e, unnest(e.members) x(u) where e.t_id = p_t and e.status = 'in' and exists (select 1 from public.world_characters c where c.owner_id = x.u) loop
      perform set_config('request.jwt.claim.sub', b::text, true);
      perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
      sts := sts || public.world_combat_stats(b);
    end loop;
    perform set_config('request.jwt.claims', coalesce(oc, ''), true);
    perform set_config('request.jwt.claim.sub', coalesce(os, ''), true);
    select avg(c.level), avg(c.agility) into lv, ag from public.world_tourney_entries e, unnest(e.members) x(u) join public.world_characters c on c.owner_id = x.u where e.t_id = p_t and e.status = 'in';
    foreach k in array array['attack', 'crit_pct', 'crit_mult', 'evasion_pct', 'reduction_pct', 'presence'] loop
      select avg((s ->> k)::numeric) into v from unnest(sts) s where s ? k;
      if v is not null then avg := avg || jsonb_build_object(k, round(v, 1)); end if;
    end loop;
    select j into bj from jsonb_object_keys(public.world_bot_rules() -> 'names') j order by random() limit 1;
    bu := md5(p_t::text || ':tourney-bot')::uuid;
    select names[1] into na from public.world_tourney_entries where entry_id = ea;
    nb := public.world_bot_rules() -> 'names' ->> bj;
    update public.world_tourney_entries set members = array[a, bu], names = array[na, split_part(nb, ' ', -1) || ' (봇)'] where entry_id = ea;
    update public.world_tourneys set bots = jsonb_build_object(bu::text, jsonb_build_object('name', nb, 'job', bj, 'level', round(coalesce(lv, 1)), 'agility', round(coalesce(ag, 5)), 'stats', avg)) where t_id = p_t;
    insert into public.world_notifications(user_id, kind, title, content, payload)
    values (a, 'tourney_partner', '비무회 팀전 짝', '이번 팀전은 나서는 사람이 홀수라 동료 봇 ' || nb || '와(과) 한 팀으로 ' || venue || '에서 나섭니다(참가자 평균 능력).', jsonb_build_object('t_id', p_t));
  end if;
end $f$;
select pg_temp.yh_share('public.world_tourney_pair(uuid)');

select pg_temp.yh_fix('world_tourney_tick', array[
$q$        select count(*) into n from public.world_tourney_entries where t_id = t.t_id and status = 'in';$q$,
$q$        if t.mode = 'team' then perform public.world_tourney_pair(t.t_id); end if;
        select count(*) into n from public.world_tourney_entries where t_id = t.t_id and status = 'in';$q$]);

select pg_temp.yh_fix('world_tourney_duel', array[
$q$  return (select r - 'hp'$q$,
$q$  perform set_config('yh.duel_bots', coalesce((select x.bots::text from public.world_tourneys x where x.t_id = p_t), ''), true);
  return (select r - 'hp'$q$]);

select pg_temp.yh_fix('world_duel_run', array[
$q$    select * into ch from public.world_characters where owner_id = uid;
$q$,
$q$    select * into ch from public.world_characters where owner_id = uid;
    if ch.owner_id is null and nullif(current_setting('yh.duel_bots', true), '')::jsonb ? uid::text then
      ch.character_name := current_setting('yh.duel_bots', true)::jsonb -> uid::text ->> 'name';
      ch.level := (current_setting('yh.duel_bots', true)::jsonb -> uid::text ->> 'level')::int;
      ch.job_key := current_setting('yh.duel_bots', true)::jsonb -> uid::text ->> 'job';
      ch.agility := (current_setting('yh.duel_bots', true)::jsonb -> uid::text ->> 'agility')::int;
    end if;
$q$,
$q$    st := public.world_combat_stats(uid);$q$,
$q$    st := coalesce(nullif(current_setting('yh.duel_bots', true), '')::jsonb -> uid::text -> 'stats', public.world_combat_stats(uid));$q$]);

select pg_temp.yh_fix('world_tourney_finish', array[
$q$  for u in select unnest(members) from public.world_tourney_entries where entry_id = ch loop$q$,
$q$  for u in select x.u from public.world_tourney_entries e, unnest(e.members) x(u) where e.entry_id = ch and exists (select 1 from public.world_characters c where c.owner_id = x.u) loop$q$]);

select pg_temp.yh_fix('world_scene_folks', array[
  $q$    if nm is null then continue; end if;$q$,
  $q$    if nm is null and r ? 'bot' then
      total := total + 1;
      if jsonb_array_length(res) < cap then
        res := res || jsonb_build_array(r - 'bot' || jsonb_build_object('id', pid, 'name', split_part(r -> 'bot' ->> 'name', ' ', -1), 'job', r -> 'bot' ->> 'job', 'look', '{}'::jsonb, 'pet', null, 'me', false, 'bot', true));
      end if;
      continue;
    end if;
    if nm is null then continue; end if;$q$]);

select pg_temp.yh_fix('world_tourney_view', array[
  $q$jsonb_build_object('id', z.u, 'role', 'fighter', 'side', z.s)$q$,
  $q$jsonb_build_object('id', z.u, 'role', 'fighter', 'side', z.s) || case when coalesce(t.bots, '{}'::jsonb) ? z.u::text then jsonb_build_object('bot', t.bots -> z.u::text) else '{}'::jsonb end$q$,
  $q$      || coalesce((select jsonb_agg(jsonb_build_object('id', x.owner_id)) from public.world_tourney_entrants x where x.t_id = p_t), '[]'::jsonb)));$q$,
  $q$      || coalesce((select jsonb_agg(jsonb_build_object('id', x.owner_id)) from public.world_tourney_entrants x where x.t_id = p_t), '[]'::jsonb)
      || coalesce((select jsonb_agg(jsonb_build_object('id', b.k, 'bot', b.v)) from jsonb_each(coalesce(t.bots, '{}'::jsonb)) b(k, v)), '[]'::jsonb)));$q$]);
