create or replace function public.world_title_progress_all(p_owner uuid) returns jsonb
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
declare ks text[] := '{}'; vs jsonb[] := '{}'; g record; p jsonb;
begin
  for g in
    select case when tc.rule ? 'ev' or tc.rule ? 'distinct' or (tc.rule ?| array['spar','yohwa','lantern','trade','regular','realm_bond','project','mentor','home','tourney','raid','codex','skill'] and tc.rule ? 'n' and not tc.rule ?| array['all','max'])
                then tc.rule - 'n' else tc.rule || jsonb_build_object('_k', tc.title_key) end as base,
           max(coalesce((tc.rule ->> 'n')::numeric, 1)) as top, array_agg(tc.title_key) keys, array_agg(coalesce((tc.rule ->> 'n')::numeric, 1)) ns, bool_or(tc.rule ? 'ev' or tc.rule ? 'distinct') ev
      from public.world_title_catalog tc
     where tc.active and not tc.hidden and tc.rule is not null
       and not exists (select 1 from public.world_character_titles ct where ct.owner_id = p_owner and ct.title_key = tc.title_key)
     group by 1
  loop
    if cardinality(g.keys) = 1 and not g.ev then
      ks := ks || g.keys[1]; vs := vs || public.world_title_rule_progress(p_owner, (g.base - '_k') || jsonb_build_object('n', g.top));
      continue;
    end if;
    p := public.world_title_rule_progress(p_owner, g.base || jsonb_build_object('n', g.top));
    for i in 1 .. array_length(g.keys, 1) loop
      ks := ks || g.keys[i]; vs := vs || case when p is null then 'null'::jsonb else jsonb_build_object('cur', least(coalesce((p ->> 'cur')::numeric, 0), g.ns[i]), 'need', g.ns[i]) end;
    end loop;
  end loop;
  return coalesce((select jsonb_object_agg(k, v) from unnest(ks, vs) x(k, v)), '{}'::jsonb);
end $f$;

create or replace function public.world_raid_rule_count(p_owner uuid, p_rule jsonb) returns numeric
 language plpgsql stable security definer set search_path to 'pg_catalog', 'public'
as $f$
#variable_conflict use_column
declare rk text := p_rule ->> 'raid'; v numeric;
begin
  if rk = 'join' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'world' and r.boss_key = 'shadow' and m.acts > 0);
  elsif rk = 'win' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'world' and r.boss_key = 'shadow' and r.status = 'won' and m.acts > 0);
  elsif rk = 'top' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.status = 'won' and r.kind = 'world' and r.boss_key = 'shadow' and coalesce((m.reward ->> 'top')::boolean, false));
  elsif rk = 'neol_win' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol' and r.status = 'won' and m.acts > 0 and coalesce((m.reward ->> 'share')::numeric, 0) >= 1);
  elsif rk = 'neol_w' then v := (select sum(coalesce((m.reward -> 'nc' ->> 'w')::int, 0)) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol');
  elsif rk = 'neol_d' then v := (select sum(coalesce((m.reward -> 'nc' ->> 'd')::int, 0)) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol');
  elsif rk = 'neol_c' then v := (select sum(coalesce((m.reward -> 'nc' ->> 'c')::int, 0)) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol');
  elsif rk = 'neol_e' then v := (select sum(coalesce((m.reward -> 'nc' ->> 'e')::int, 0)) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol');
  elsif rk = 'both' then v := least(
      (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'world' and r.boss_key = 'shadow' and r.status = 'won' and m.acts > 0),
      (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.boss_key = 'neol' and r.status = 'won' and m.acts > 0));
  elsif rk = 'heal' then v := (select sum(m.heal) from public.world_raid_members m where m.owner_id = p_owner);
  elsif rk = 'coop' then v := (select sum(m.coop) from public.world_raid_members m where m.owner_id = p_owner);
  elsif rk = 'final' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'final' and r.status = 'won' and m.acts > 0);
  elsif rk = 'final_solo' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'final' and r.status = 'won'
                             and (select count(*) from public.world_raid_members y where y.raid_id = r.raid_id) = 1);
  elsif rk = 'final_full' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'final' and r.status = 'won'
                             and (select count(*) from public.world_raid_members y where y.raid_id = r.raid_id) >= 4);
  elsif rk = 'low' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.kind = 'world' and r.boss_key = 'shadow' and r.status = 'won' and m.level <= 15 and m.acts > 0);
  elsif rk = 'revenge' then v := (select count(*) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.status = 'won' and coalesce((m.reward ->> 'revenge')::boolean, false));
  elsif rk = 'fall' then v := (select sum(m.falls) from public.world_raid_members m join public.world_raids r on r.raid_id = m.raid_id where m.owner_id = p_owner and r.status = 'won');
  end if;
  return coalesce(v, 0);
end $f$;

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203250000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
