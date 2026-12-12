create or replace function pg_temp.yh_pick_mb(fid uuid, pol text) returns void language plpgsql as $$
declare x public.world_gw_members; plan jsonb; p jsonb;
begin
  if pol = 'ignore' then
    for x in select * from public.world_gw_members where fight_id = fid and out_rounds = 0 and pos is not null order by joined_at loop perform pg_temp.yh_set(fid, x, 'attack', null, null); end loop;
    return;
  end if;
  plan := public.world_bot_mb_plan(fid, true);
  for x in select * from public.world_gw_members where fight_id = fid and out_rounds = 0 and pos is not null order by joined_at loop
    p := plan -> x.owner_id::text;
    continue when p is null;
    perform pg_temp.yh_set(fid, x, coalesce(p ->> 'a', 'attack'), coalesce((p ->> 'm')::int, x.pos),
      case when p ? 't' then jsonb_build_object('t', p ->> 't') else '{}'::jsonb end || case when coalesce((p ->> 'base')::boolean, false) then '{}'::jsonb else jsonb_build_object('_nosup', true) end);
  end loop;
  if pol in ('slip', 'real', 'half') then
    update public.world_gw_members set act = jsonb_build_object('a', 'attack') where fight_id = fid and out_rounds = 0 and pos is not null
      and random() < case pol when 'half' then 0.5 else 0.15 end;
  end if;
end $$;
