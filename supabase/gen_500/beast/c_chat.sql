alter table public.world_chat_messages drop constraint world_chat_messages_channel_type_check;
alter table public.world_chat_messages add constraint world_chat_messages_channel_type_check check (channel_type = any (array['global', 'region', 'whisper', 'faction', 'beast']));

select pg_temp.yh_fix('world_chat_send', array[
  $a$ if p_channel not in ('global','region','whisper','faction') then$a$,
  $a$ if p_channel not in ('global','region','whisper','faction','beast') then$a$,
  $a$ elsif p_channel='faction' then$a$,
  $a$ elsif p_channel='beast' then
  if not public.world_beast_here(uid) then raise exception '큰 짐승이 머무는 곳에 서 있어야 쉼터에서 말할 수 있습니다.' using hint = 'beast_far'; end if;
 elsif p_channel='faction' then$a$,
  $a$values(p_channel,uid,c.character_name,case when p_channel='region' then c.location else null end,$a$,
  $a$values(p_channel,uid,c.character_name,case when p_channel='region' then c.location when p_channel='beast' then 'beast:' || (public.world_beast_where() ->> 'round') else null end,$a$]);

select pg_temp.yh_fix('world_rt_out', array[
  $a$    elsif new.channel_type = 'faction' and new.faction_id is not null then perform realtime.send(j, 'msg', 'chat:faction:' || new.faction_id, true);$a$,
  $a$    elsif new.channel_type = 'faction' and new.faction_id is not null then perform realtime.send(j, 'msg', 'chat:faction:' || new.faction_id, true);
    elsif new.channel_type = 'beast' and new.region is not null then perform realtime.send(jsonb_build_object('k', 'chat', 'm', jsonb_build_object('id', new.id, 'who', new.sender_id, 'name', new.sender_name, 'color', new.sender_color, 'content', new.content, 'at', new.created_at)), 'act', new.region, true);$a$]);

create or replace function public.world_beast_chat()
 returns jsonb language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); rnd int := (select b.round from public.world_beast b where b.id = 1);
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  if rnd is null or not public.world_beast_here(uid) then return '[]'::jsonb; end if;
  return (select coalesce(jsonb_agg(x order by x ->> 'at'), '[]'::jsonb) from (
    select jsonb_build_object('id', m.id, 'who', m.sender_id, 'name', m.sender_name, 'color', m.sender_color, 'content', m.content, 'at', m.created_at) x
    from public.world_chat_messages m
    where m.channel_type = 'beast' and m.region = 'beast:' || rnd
      and not exists (select 1 from public.world_blocks bl where (bl.owner_id = uid and bl.blocked_id = m.sender_id) or (bl.owner_id = m.sender_id and bl.blocked_id = uid))
    order by m.created_at desc limit 50) q);
end $f$;
revoke all on function public.world_beast_chat() from public, anon, authenticated;
grant execute on function public.world_beast_chat() to authenticated;
