create table if not exists public.world_raid_regrows (
  raid_id uuid primary key references public.world_raids(raid_id) on delete cascade,
  pct numeric not null default 0
);
alter table public.world_raid_regrows enable row level security;
revoke all on public.world_raid_regrows from public, anon, authenticated;

create or replace function public.world_raid_regrow_take(p_raid uuid, p_pct numeric)
 returns integer language plpgsql security definer set search_path to 'pg_catalog', 'public'
as $f$
declare mx int; cap numeric := (public.world_raid_boss_rules(p_raid) -> 'mk2' -> 'miss' ->> 'cap')::numeric; used numeric; take numeric;
begin
  select max_hp into mx from public.world_raids where raid_id = p_raid;
  if mx is null or coalesce(p_pct, 0) <= 0 then return 0; end if;
  if cap is null then return ceil(mx * p_pct / 100.0)::int; end if;
  insert into public.world_raid_regrows(raid_id) values (p_raid) on conflict do nothing;
  select pct into used from public.world_raid_regrows where raid_id = p_raid for update;
  take := least(p_pct, greatest(cap - used, 0));
  if take <= 0 then return 0; end if;
  update public.world_raid_regrows set pct = pct + take where raid_id = p_raid;
  return ceil(mx * take / 100.0)::int;
end $f$;
revoke all on function public.world_raid_regrow_take(uuid, numeric) from public, anon, authenticated;

do $m$
declare d text;
  a1 text := $a$n := ceil(rd.max_hp * pct / 100.0)::int;$a$;
  a2 text := $a$'(체력 +' || pct::text || '%'$a$;
  c1 text := $a$hpadd := hpadd + ceil(maxhp * (co ->> 'regrow')::numeric / 100.0)::int;$a$;
begin
  d := pg_get_functiondef('public.world_raid_regrow_say(uuid, boolean)'::regprocedure);
  if position(a1 in d) = 0 or position(a2 in d) = 0 then raise exception 'world_raid_regrow_say shape changed'; end if;
  d := replace(d, a1, $a$n := public.world_raid_regrow_take(p_raid, pct);$a$);
  d := replace(d, a2, $a$'(체력 +' || round(n * 100.0 / rd.max_hp, 1)::text || '%'$a$);
  execute d;

  d := pg_get_functiondef('public.world_neol_beat(uuid, jsonb, boolean, integer, numeric, numeric, integer)'::regprocedure);
  if position(c1 in d) = 0 then raise exception 'world_neol_beat shape changed'; end if;
  execute replace(d, c1, $a$hpadd := hpadd + public.world_raid_regrow_take(p_raid, (co ->> 'regrow')::numeric);$a$);

  d := pg_get_functiondef('public.world_neol_rules()'::regprocedure);
  if position('"miss": {"pierce": 0.25, "regrow": 1, "regrow_none": 2}' in d) = 0 or position('"regrow": 3, "relock"' in d) = 0 then raise exception 'world_neol_rules shape changed'; end if;
  d := replace(d, '"miss": {"pierce": 0.25, "regrow": 1, "regrow_none": 2}', '"miss": {"pierce": 0.25, "regrow": 0.2, "regrow_none": 0.5, "cap": 30}');
  execute replace(d, '"regrow": 3, "relock"', '"regrow": 1, "relock"');
end $m$;

do $c$ begin
  if (public.world_raid_boss_key_rules('neol') -> 'mk2' -> 'miss' ->> 'cap') is distinct from '30'
     or (public.world_raid_boss_key_rules('neol') -> 'mk2' -> 'core' ->> 'regrow') is distinct from '1'
     or (public.world_raid_boss_key_rules('shadow') -> 'mk2' -> 'miss' ->> 'regrow') is distinct from '1' then
    raise exception 'neol regrow rules not applied';
  end if;
end $c$;

update public.world_patch_notes set body = body || $pn$
- [엉긴 너울] 수법을 놓쳐 너울이 되살아나는 몫을 줄였습니다 — 놓침 0.2%, 아무도 받아 내지 못함 0.5%, 고임 심을 못 틈 1%. 한 판에 되살아나는 몫은 모두 합쳐 최대 체력의 30%까지입니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261205180000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
