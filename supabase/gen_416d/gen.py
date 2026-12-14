import pathlib, sys

H = pathlib.Path(__file__).parent


def fix(name, reps):
    s = (H / f'ref_{name}.sql').read_text().rstrip() + ';\n'
    for a, b in reps:
        if s.count(a) != 1:
            sys.exit(f'{name}: {s.count(a)} x {a[:80]!r}')
        s = s.replace(a, b)
    return s


head = r'''
alter table public.world_raid_members add column if not exists zone smallint;

create or replace function public.world_raid_map_rules() returns jsonb
language plpgsql immutable as $f$
begin return '{"zones": 4, "names": ["북", "동", "남", "서"], "swing": {"every": 7, "mul": 2, "warn": 2}, "brand": {"splash": 0.25}}'::jsonb; end $f$;

create or replace function public.world_raid_zone_of(p_raid uuid, p_uid uuid) returns int
language sql stable security definer set search_path to 'pg_catalog', 'public' as $f$
  select coalesce((select x.zone::int from public.world_raid_members x where x.raid_id = p_raid and x.owner_id = p_uid), 1 + abs(hashtext(p_uid::text)) % 4)
$f$;

create or replace function public.world_raid_swing_zone(p_raid uuid, p_bt int) returns int
language sql immutable as $f$ select 1 + abs(hashtext(p_raid::text || ':' || p_bt)) % 4 $f$;

create or replace function public.world_raid_move(p_raid uuid, p_zone int) returns jsonb
language plpgsql security definer set search_path to 'pg_catalog', 'public' as $f$
declare uid uuid := public.fn_owner_auth_uid(); rd public.world_raids%rowtype; mb public.world_raid_members%rowtype; c public.world_characters%rowtype; cur int; here text;
begin
  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  perform public.world_seal_guard();
  if p_zone is null or p_zone not between 1 and 4 then raise exception '알 수 없는 구역입니다.'; end if;
  perform public.world_rate_check('raid', uid, p_raid);
  select * into rd from public.world_raids where raid_id = p_raid;
  if not found or rd.status <> 'fight' or rd.kind <> 'world' then raise exception '지금은 옮겨 설 수 없습니다.'; end if;
  select * into mb from public.world_raid_members where raid_id = p_raid and owner_id = uid for update;
  if not found then raise exception '참가 신청한 조사원만 옮겨 설 수 있습니다.'; end if;
  if mb.left_at is not null then raise exception '토벌에서 나왔습니다.'; end if;
  if mb.last_action_at is not null and mb.last_action_at > now() - interval '1 second' then raise exception '숨을 고르는 중입니다. 잠시 후 다시 행동하세요.' using hint = 'rate'; end if;
  select * into c from public.world_characters where owner_id = uid;
  if c.downed_at is not null or c.health <= 0 then raise exception '전투불능 상태입니다.'; end if;
  select region_id into here from public.world_map_regions where region_name = c.location;
  if here is distinct from rd.region_id then raise exception '토벌이 벌어진 곳에 있어야 합니다.'; end if;
  cur := coalesce(mb.zone::int, 1 + abs(hashtext(uid::text)) % 4);
  if (p_zone - cur + 4) % 4 not in (1, 3) then raise exception '이웃한 구역으로만 옮겨 설 수 있습니다.' using hint = 'zone'; end if;
  update public.world_raid_members set zone = p_zone, last_action_at = now() where raid_id = p_raid and owner_id = uid;
  return public.world_raid_snapshot(p_raid);
end $f$;

create or replace function public.world_raid_map_view(p_raid uuid) returns jsonb
language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare rd public.world_raids%rowtype; r jsonb := public.world_raid_map_rules(); bt int; nb int; sw int; lft numeric; out jsonb; nt jsonb; nw jsonb;
begin
  select * into rd from public.world_raids where raid_id = p_raid;
  if not found or rd.kind <> 'world' or rd.status <> 'fight' then return null; end if;
  out := jsonb_build_object('names', r -> 'names', 'me', public.world_raid_zone_of(p_raid, auth.uid()),
    'zones', coalesce((select jsonb_object_agg(x.owner_id, public.world_raid_zone_of(p_raid, x.owner_id)) from public.world_raid_members x where x.raid_id = p_raid and x.left_at is null), '{}'::jsonb));
  bt := coalesce((rd.fx ->> 'beat')::int, 0);
  if rd.boss_key is distinct from 'neol' and not (rd.fx ?| array['charge', 'stagger']) then
    nb := ((bt / (r -> 'swing' ->> 'every')::int) + 1) * (r -> 'swing' ->> 'every')::int;
    if nb - bt <= (r -> 'swing' ->> 'warn')::int then
      lft := greatest(0, (nb - bt - 1) * 2 + coalesce((rd.fx ->> 'beat_at')::numeric, extract(epoch from now())) + 2 - extract(epoch from now()));
      out := out || jsonb_build_object('swing', jsonb_build_object('z', public.world_raid_swing_zone(p_raid, nb), 'secs', round(lft, 1), 'mul', r -> 'swing' -> 'mul'));
    end if;
  end if;
  if rd.fx ? 'brand' then
    out := out || coalesce((select jsonb_build_object('brand', jsonb_build_object('z', public.world_raid_zone_of(p_raid, x.owner_id), 'tgt', x.owner_id, 'secs', round(greatest(0, (rd.fx -> 'brand' ->> 'at')::numeric - extract(epoch from now())), 1)))
      from public.world_raid_members x where x.raid_id = p_raid and x.fx ? 'brand' limit 1), '{}'::jsonb);
  end if;
  if rd.boss_key = 'neol' then
    nt := rd.fx -> 'nt';
    if nt is not null and nt ? 'z' then out := out || jsonb_build_object('tide', jsonb_build_object('s', nt ->> 's', 'z', (nt ->> 'z')::int, 'secs', round(greatest(0, (nt ->> 'at')::numeric - extract(epoch from now())), 1))); end if;
    nw := rd.fx -> 'nw';
    if nw is not null then out := out || jsonb_build_object('weight', jsonb_build_object('z', public.world_raid_zone_of(p_raid, (nw ->> 'tgt')::uuid), 'tgt', nw ->> 'tgt')); end if;
  end if;
  return out;
end $f$;
'''

ra = fix('world_raid_action', [
    ("distinct from 'neol' then\n    perform public.world_raid_say(p_raid, 'boss', rd.boss_name || '이(가) 크게 휘둘러 모두를 덮칩니다.');\n    for m in select x.owner_id, x.level from public.world_raid_members x where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' loop\n      raw := public.world_raid_boss_base(p_raid, rd.kind, m.level) * ph_mul * 0.8 * case when rfx ? 'break' then (1 - (rfx ->> 'break')::numeric / 100.0) else 1 end;",
     "distinct from 'neol' then\n    perform public.world_raid_say(p_raid, 'boss', rd.boss_name || '이(가) 크게 휘둘러 모두를 덮칩니다.');\n    gx := case when rd.kind = 'world' then public.world_raid_swing_zone(p_raid, bt) end;\n    if gx is not null then perform public.world_raid_say(p_raid, 'boss', (public.world_raid_map_rules() -> 'names' ->> (gx - 1)) || '쪽 구역에 서 있던 이들은 정면으로 맞습니다.'); end if;\n    for m in select x.owner_id, x.level from public.world_raid_members x where x.raid_id = p_raid and x.out_until is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' loop\n      raw := public.world_raid_boss_base(p_raid, rd.kind, m.level) * ph_mul * 0.8 * case when rfx ? 'break' then (1 - (rfx ->> 'break')::numeric / 100.0) else 1 end\n        * case when gx is not null and public.world_raid_zone_of(p_raid, m.owner_id) = gx then (public.world_raid_map_rules() -> 'swing' ->> 'mul')::numeric else 1 end;"),
    ("        perform public.world_raid_hit(p_raid, pick, public.world_raid_boss_base(p_raid, rd.kind, lv) * ph_mul * (mk -> 'brand' ->> 'mul')::numeric * (1 + (mk -> 'brand' ->> 'streak')::numeric * gx), 'buster', case when mg then 0 else public.world_raid_pierce(p_raid) end);",
     "        raw := public.world_raid_boss_base(p_raid, rd.kind, lv) * ph_mul * (mk -> 'brand' ->> 'mul')::numeric * (1 + (mk -> 'brand' ->> 'streak')::numeric * gx);\n        perform public.world_raid_hit(p_raid, pick, raw, 'buster', case when mg then 0 else public.world_raid_pierce(p_raid) end);\n        for m in select x.owner_id from public.world_raid_members x join public.world_characters ch on ch.owner_id = x.owner_id\n          where x.raid_id = p_raid and x.owner_id <> pick and x.out_until is null and x.left_at is null and public.world_raid_here(x.owner_id, rd.region_id) and x.last_action_at > now() - interval '120 seconds' and ch.health > 1\n            and public.world_raid_zone_of(p_raid, x.owner_id) = public.world_raid_zone_of(p_raid, pick) loop\n          perform public.world_raid_hit(p_raid, m.owner_id, raw * (public.world_raid_map_rules() -> 'brand' ->> 'splash')::numeric, 'slam');\n        end loop;"),
    ("'초 뒤 그때 이목이 가장 높은 이에게 내리꽂힙니다. 방어하세요!'", "'초 뒤 그때 이목이 가장 높은 이에게 내리꽂힙니다. 방어하고, 받을 이는 빈 구역으로 비켜서세요!'"),
])

zsame = "public.world_raid_zone_of(p_raid, a.owner_id) = public.world_raid_zone_of(p_raid, pick)"
nb = fix('world_neol_beat', [
    ("        from public.world_neol_active(p_raid) a where a.owner_id = pick or coalesce((a.ng ->> 't')::numeric, 0) >= t0 - (w ->> 'window')::numeric;",
     f"        from public.world_neol_active(p_raid) a where a.owner_id = pick or {zsame};"),
    ("      for m in select a.owner_id, a.level, a.job_key, coalesce((a.ng ->> 't')::numeric, 0) >= t0 - (w ->> 'window')::numeric as gd\n                 from public.world_neol_active(p_raid) a where a.owner_id = pick or coalesce((a.ng ->> 't')::numeric, 0) >= t0 - (w ->> 'window')::numeric",
     f"      for m in select a.owner_id, a.level, a.job_key, (a.owner_id <> pick or coalesce((a.ng ->> 't')::numeric, 0) >= t0 - (w ->> 'window')::numeric) as gd\n                 from public.world_neol_active(p_raid) a where a.owner_id = pick or {zsame}"),
    ("'첫 물이 덮칩니다! 곧 되밀려 옵니다 — 이번엔 방어를 푸세요!'",
     "'첫 물이 ' || public.world_neol_pair((bf -> 'nt' ->> 'z')::int, 1) || ' 구역을 덮칩니다! 곧 ' || public.world_neol_pair((bf -> 'nt' ->> 'z')::int, 2) || ' 구역으로 되밀려 옵니다 — 물이 지나간 쪽으로 옮겨 서세요!'"),
    ("      for m in select a.owner_id, a.level, coalesce((a.ng ->> 'on')::boolean, false) as on_g from public.world_neol_active(p_raid) a order by a.owner_id loop\n        tall := tall || m.owner_id;\n        if not m.on_g then tms := tms || m.owner_id; end if;\n        perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (ti ->> 'first')::numeric, 'slam', case when m.on_g then 0 else pc end);\n      end loop;\n      bf := bf || jsonb_build_object('nt', jsonb_build_object('s', 'ebb', 'at', round(p_now + (ti ->> 'gap')::numeric, 2), 't1', round(p_now, 2), 'all', to_jsonb(tall), 'ms', to_jsonb(tms)));",
     "      for m in select a.owner_id, a.level, public.world_neol_in_pair(public.world_raid_zone_of(p_raid, a.owner_id), (bf -> 'nt' ->> 'z')::int, 1) as wet from public.world_neol_active(p_raid) a order by a.owner_id loop\n        tall := tall || m.owner_id;\n        if m.wet then tms := tms || m.owner_id;\n          perform public.world_raid_hit(p_raid, m.owner_id, public.world_raid_boss_base(p_raid, 'world', m.level) * p_ph * (ti ->> 'first')::numeric, 'slam', pc); end if;\n      end loop;\n      bf := bf || jsonb_build_object('nt', jsonb_build_object('s', 'ebb', 'z', (bf -> 'nt' ->> 'z')::int, 'at', round(p_now + (ti ->> 'gap')::numeric, 2), 't1', round(p_now, 2), 'all', to_jsonb(tall), 'ms', to_jsonb(tms)));"),
    ("      for m in select a.owner_id, a.level, coalesce((a.ng ->> 'on')::boolean, false) as on_g, a.acted from public.world_neol_active(p_raid) a order by a.owner_id loop\n        tall := tall || m.owner_id;\n        if m.on_g then\n          tms := tms || m.owner_id;\n          update public.world_raid_members set fx = fx - 'guard' where raid_id = p_raid and owner_id = m.owner_id;\n",
     "      for m in select a.owner_id, a.level, public.world_neol_in_pair(public.world_raid_zone_of(p_raid, a.owner_id), (bf -> 'nt' ->> 'z')::int, 2) as on_g, a.acted from public.world_neol_active(p_raid) a order by a.owner_id loop\n        tall := tall || m.owner_id;\n        if m.on_g then\n          tms := tms || m.owner_id;\n"),
    ("' — 방어하던 ' || cnt || '명이 휩쓸렸습니다.'", "' — 그 구역에 남아 있던 ' || cnt || '명이 휩쓸렸습니다.'"),
    ("        elsif extract(epoch from m.acted) >= (bf -> 'nt' ->> 't1')::numeric then\n", "        elsif not (m.owner_id = any (tms)) then\n"),
    ("            perform public.world_raid_say(p_raid, 'boss', nm || '의 머리 위로 물이 고여 무거워집니다. ' || (w ->> 'delay') || '초 뒤 떨어집니다 — 곁에서 방어해 함께 지세요!');",
     "            perform public.world_raid_say(p_raid, 'boss', nm || '의 머리 위로 물이 고여 무거워집니다. ' || (w ->> 'delay') || '초 뒤 떨어집니다 — ' || nm || '이(가) 선 구역으로 모여 함께 지세요!');"),
    ("          bf := bf || jsonb_build_object('nt', jsonb_build_object('s', 'tell', 'at', round(p_now + (ti ->> 'tell')::numeric, 2)));\n          perform public.world_raid_say(p_raid, 'boss', '물이 빠져 나갑니다. ' || (ti ->> 'tell') || '초 뒤 해일 — 첫 물은 방어, 되밀려 오는 물은 방어를 푸세요!');",
     "          gx := 1 + floor(random() * 4)::int;\n          bf := bf || jsonb_build_object('nt', jsonb_build_object('s', 'tell', 'z', gx, 'at', round(p_now + (ti ->> 'tell')::numeric, 2)));\n          perform public.world_raid_say(p_raid, 'boss', '물이 빠져 나갑니다. ' || (ti ->> 'tell') || '초 뒤 해일 — 첫 물은 ' || public.world_neol_pair(gx, 1) || ', 되밀려 오는 물은 ' || public.world_neol_pair(gx, 2) || ' 구역을 덮칩니다!');"),
    ("declare mk jsonb := public.world_neol_rules() -> 'mk2';", "declare gx int; mk jsonb := public.world_neol_rules() -> 'mk2';"),
])

pair = r'''
create or replace function public.world_neol_in_pair(p_zone int, p_z int, p_wave int) returns boolean
language sql immutable as $f$ select case when p_wave = 1 then p_zone in (p_z, p_z % 4 + 1) else p_zone not in (p_z, p_z % 4 + 1) end $f$;
create or replace function public.world_neol_pair(p_z int, p_wave int) returns text
language sql immutable as $f$
  select string_agg(n, '·' order by z) from (select z, (public.world_raid_map_rules() -> 'names' ->> (z - 1)) as n from generate_series(1, 4) z where public.world_neol_in_pair(z, p_z, p_wave)) t
$f$;
'''

snap = fix('world_raid_snapshot', [
    ("  if rid is null or (s #>> '{raid,status}') not in ('signup', 'fight') then return s; end if;",
     "  if rid is not null and (s #>> '{raid,status}') = 'fight' then s := s || jsonb_build_object('map', public.world_raid_map_view(rid)); end if;\n  if rid is null or (s #>> '{raid,status}') not in ('signup', 'fight') then return s; end if;"),
])

tail = r'''
revoke all on function public.world_raid_map_rules(), public.world_raid_zone_of(uuid, uuid), public.world_raid_swing_zone(uuid, int), public.world_raid_map_view(uuid), public.world_neol_in_pair(int, int, int), public.world_neol_pair(int, int) from public, anon, authenticated;
revoke all on function public.world_raid_move(uuid, int) from public, anon;
grant execute on function public.world_raid_move(uuid, int) to authenticated;
grant execute on function public.world_raid_map_rules(), public.world_raid_zone_of(uuid, uuid), public.world_raid_swing_zone(uuid, int) to fn_owner_field;
'''

out = '\n'.join([head, pair, ra, nb, snap, tail])
(H / 'raid_map.sql').write_text(out)
print(len(out))
