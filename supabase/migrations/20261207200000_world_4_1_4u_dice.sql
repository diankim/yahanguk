create or replace function public.world_dice_rules() returns jsonb
language sql immutable
as $$
  select jsonb_build_object('min', 2, 'max', 100, 'def', 100, 'gap_s', 5, 'channels', jsonb_build_array('global', 'region', 'faction', 'party', 'circle'))
$$;
revoke all on function public.world_dice_rules() from public, anon;
grant execute on function public.world_dice_rules() to authenticated;

create or replace function public.world_chat_mark(p_uid uuid)
 returns text
 language sql
 stable security definer
 set search_path to ''
as $function$
  select nullif(concat_ws(' ',
    case when p_uid is not null and public.world_yohwa_public(p_uid) = 'frenzy' then 'frenzy' end,
    case when p_uid is not null and public.world_name_lost(p_uid) then 'nameless' end,
    case when coalesce(current_setting('yh.chat_dice', true), '') = '1' then 'dice' end), '')
$function$;

create or replace function public.world_chat_dice(p_channel text, p_sides integer default null, p_circle uuid default null)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'pg_catalog', 'public'
as $function$
declare
  uid uuid := public.fn_owner_auth_uid();
  ru jsonb := public.world_dice_rules();
  n int := coalesce(p_sides, (ru ->> 'def')::int);
  gap interval := make_interval(secs => (ru ->> 'gap_s')::int);
  roll int;
  line text;
begin
  perform public.world_sanction_guard();
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if not exists (select 1 from public.world_characters where owner_id = uid) then raise exception '먼저 캐릭터를 생성해 주세요.'; end if;
  if not (ru -> 'channels') ? coalesce(p_channel, '') then
    raise exception '주사위는 전체·지역·세력·파티·모임 채팅에서만 굴릴 수 있습니다.' using hint = 'dice_channel';
  end if;
  if n < (ru ->> 'min')::int or n > (ru ->> 'max')::int then
    raise exception '주사위 면 수는 %~% 사이로 정해 주세요.', ru ->> 'min', ru ->> 'max' using hint = 'dice_sides';
  end if;
  if exists (select 1 from public.world_chat_messages where sender_id = uid and created_at > now() - gap and sender_mark like '%dice%')
     or exists (select 1 from public.world_party_messages where sender_id = uid and created_at > now() - gap and sender_mark like '%dice%')
     or exists (select 1 from public.world_circle_messages where sender_id = uid and created_at > now() - gap and sender_mark like '%dice%') then
    raise exception '주사위는 %초에 한 번 굴릴 수 있습니다.', ru ->> 'gap_s' using hint = 'rate';
  end if;
  roll := 1 + floor(random() * n)::int;
  line := format('주사위 1~%s 중 %s', n, roll);
  perform set_config('yh.chat_dice', '1', true);
  if p_channel = 'party' then
    perform public.world_party_chat_send(line);
  elsif p_channel = 'circle' then
    perform public.world_circle_send(p_circle, line);
  else
    perform public.world_chat_send(p_channel, line, null);
  end if;
  perform set_config('yh.chat_dice', '', true);
  return jsonb_build_object('ok', true, 'sides', n, 'roll', roll, 'content', line);
end $function$;
revoke all on function public.world_chat_dice(text, integer, uuid) from public, anon;
grant execute on function public.world_chat_dice(text, integer, uuid) to authenticated;

update public.world_patch_notes set body = body || $pn$
- [채팅] 채팅에 「/주사위」를 입력하면 주사위를 굴립니다. 「/주사위 20」처럼 면 수를 2~100에서 정할 수 있고, 숫자를 쓰지 않으면 1~100입니다. 서버가 굴려 그 채널의 모두에게 같은 결과가 보입니다. 전체·지역·세력·파티·모임 채팅에서 쓸 수 있고, 한 사람 5초에 한 번 굴릴 수 있습니다.
$pn$ where note_id = '4.0.0';

with p as (
  select split_part(body, E'\n\n## 4.1 · 함께 서는 이들\n', 1) as head,
         split_part(body, E'\n\n## 4.1 · 함께 서는 이들\n', 2) as tail
  from public.world_patch_notes where note_id = '4.0.0'
),
t1 as (select head, regexp_replace(replace(tail, E'## 4.1.1\n', ''), E'\n{2,}', E'\n', 'g') as tail from p),
t2 as (
  select head,
    replace(replace(replace(replace(replace(tail,
      E'\n- [이동] 본토와 건넛누리를 한 번에', E'\n\n## 12월 3일 업데이트\n- [이동] 본토와 건넛누리를 한 번에'),
      E'\n- [낚시] 본토 낚시터에서는 본토 물고기만', E'\n\n## 12월 4일 업데이트\n- [낚시] 본토 낚시터에서는 본토 물고기만'),
      E'\n- [제작] 권역 특선 음식과 명장 창', E'\n\n## 12월 5일 업데이트\n- [제작] 권역 특선 음식과 명장 창'),
      E'\n- [환골탈태 서첩] 값을 레벨과', E'\n\n## 12월 6일 업데이트\n- [환골탈태 서첩] 값을 레벨과'),
      E'\n- [명장 장비] 명소 효과를 명장 장신구로', E'\n\n## 12월 7일 업데이트\n- [명장 장비] 명소 효과를 명장 장신구로') as tail
  from t1
)
update public.world_patch_notes n set body = E'## 12월 2일 업데이트 · 4.0 도해록\n' || replace(t2.head, E'\n## ', E'\n### ') || E'\n\n## 12월 2일 업데이트 · 4.1 함께 서는 이들\n' || t2.tail
from t2
where n.note_id = '4.0.0' and position(E'\n\n## 4.1 · 함께 서는 이들\n' in n.body) > 0;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261207200000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
