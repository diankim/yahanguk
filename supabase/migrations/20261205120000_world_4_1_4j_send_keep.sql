lock table public.world_trade_voyages in share row exclusive mode;
alter table public.world_trade_voyages add column if not exists keep boolean not null default false;

do $$
declare
  p oid := 'public.world_trade_sail(text,text,text,boolean)'::regprocedure;
  def text := pg_get_functiondef(p);
  o1 text := $o$  insert into public.world_trade_voyages(captain_id, mode, from_port, to_port, status, bonus, board_ends)
  values (uid, p_mode, here, p_to, 'board', p_bonus, ends) returning voyage_id into vid;$o$;
  n1 text := $o$  insert into public.world_trade_voyages(captain_id, mode, from_port, to_port, status, bonus, board_ends, keep)
  values (uid, p_mode, here, p_to, 'board', p_bonus, ends, p_mode = 'send' and coalesce(current_setting('yh.trade_keep', true), '') = '1') returning voyage_id into vid;$o$;
begin
  if position(o1 in def) = 0 then raise exception 'trade_sail shape changed'; end if;
  execute replace(def, o1, n1);
end $$;

do $$
declare
  p oid := 'public.world_trade_finish(uuid)'::regprocedure;
  def text := pg_get_functiondef(p);
  o1 text := $o$  else
    sold := public.world_trade_sell_core(v.captain_id,  v.to_port,$o$;
  n1 text := $o$  elsif v.keep then
    res := res || jsonb_build_object('kept', true);
    perform public.world_trade_note(v.captain_id, 'trade_arrive', '보낸 배가 닿음',
      (public.world_trade_port(v.to_port) ->> 'name') || '에 배가 닿았습니다. 짐은 팔지 않고 배에 실어 두었습니다. 그 항구에 가서 직접 팔 수 있습니다.'
        || case when res ? 'raid' then ' 뱃길에서 습격을 받아 짐 일부를 잃었습니다.' else '' end,
      jsonb_build_object('voyage_id', v.voyage_id, 'port', v.to_port));
    perform public.world_trade_rec(v.captain_id, jsonb_build_object('send', 1, 'send_raid', case when res ? 'raid' then 1 else 0 end));
  else
    sold := public.world_trade_sell_core(v.captain_id,  v.to_port,$o$;
begin
  if position(o1 in def) = 0 then raise exception 'trade_finish shape changed'; end if;
  execute replace(def, o1, n1);
end $$;

do $$
declare
  p oid := 'public.world_trade_voyage_view(uuid)'::regprocedure;
  def text := pg_get_functiondef(p);
  o1 text := $o$'bonus', v.bonus, 'mates', v.mates,$o$;
  n1 text := $o$'bonus', v.bonus, 'keep', v.keep, 'mates', v.mates,$o$;
begin
  if position(o1 in def) = 0 then raise exception 'trade_voyage_view shape changed'; end if;
  execute replace(def, o1, n1);
end $$;

create or replace function public.world_trade_sail(p_to text, p_mode text, p_bonus text, p_party boolean, p_keep boolean)
 returns jsonb language plpgsql set search_path to 'pg_catalog', 'public' as $f$
declare r jsonb;
begin
  perform set_config('yh.trade_keep', case when p_keep and p_mode = 'send' then '1' else '' end, true);
  r := public.world_trade_sail(p_to, p_mode, p_bonus, p_party);
  perform set_config('yh.trade_keep', '', true);
  return r;
end $f$;
revoke all on function public.world_trade_sail(text, text, text, boolean, boolean) from public, anon;
grant execute on function public.world_trade_sail(text, text, text, boolean, boolean) to authenticated;

update public.world_patch_notes set body = body || $pn$
- [교역선] 「보내 두기」로 배를 띄울 때 「닿으면 팔지 않기」를 고를 수 있습니다. 고르면 짐을 배에 실어 둔 채 그 항구에 대 두고, 그 항구에 가서 직접 팔면 제값을 받습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205120000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
