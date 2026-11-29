create table if not exists yh_botsim(id serial, hb boolean, boss text, tdmg int, tguard int, hjob text, bots text[], seed numeric, won boolean, secs int, rounds int, hp_pct int, falls int, bad int, at timestamptz default now());

create or replace procedure pg_temp.yh_botsim(p_boss text, p_n int, p_bots int, p_lv int, p_tier int, p_seed0 numeric, p_dmg int default null, p_guard int default null, p_hb boolean default true) language plpgsql as $$
declare u uuid; i int; hj text; bj text[]; fid uuid; st text; r int; br jsonb; reg text; rname text; mech jsonb; a jsonb; hp int; iu int; t int; lim int; rk text;
  jobs text[] := array['artificer','scout','exorcist','medic','sealmaster','analyst','tamer','bloodknight','spearman','formation'];
  hjobs text[] := array['spearman','exorcist','artificer','medic','analyst','sealmaster'];
begin
  select owner_id into u from public.world_characters order by level desc, owner_id limit 1;
  br := public.world_boss_rules() -> p_boss;
  reg := br ->> 'region';
  select region_name into rname from public.world_map_regions where region_id = reg;
  for i in 1 .. p_n loop
    perform setseed(((p_seed0 + i) % 1000) / 1000.0);
    hj := hjobs[1 + (i - 1) % cardinality(hjobs)];
    hj := jobs[1 + floor(random() * 10)::int];
    bj := '{}';
    for rk in select k from jsonb_object_keys(public.world_bot_rules() -> 'comp') k loop
      bj := bj || array(select j from jsonb_array_elements_text(public.world_bot_rules() -> 'roles' -> rk) j where j <> hj order by random()
        limit (public.world_bot_rules() -> 'comp' ->> rk)::int - case when public.world_bot_rules() -> 'roles' -> rk ? hj then 1 else 0 end);
    end loop;
    update public.world_gw_fights f set status = 'failed', ended_at = now() where f.status in ('wait', 'fight') and exists (select 1 from public.world_gw_members m where m.fight_id = f.fight_id and m.owner_id = u);
    update public.world_characters set inventory = '{}'::jsonb where owner_id = u;
    perform pg_temp.yh_spec(u, hj, p_lv, p_tier, 5, rname, '{"rejuv_pill": 5}'::jsonb);
    delete from public.world_party_members where owner_id = u;
    insert into public.world_quest_progress(owner_id, quest_id, step, done_at)
      select distinct u, q, 99, now() from unnest(array[br ->> 'quest', br ->> 'hard_quest', 'gq_1', 'gq_2', 'gq_3', 'gq_4', 'gq_5', 'mq_nine_gates']) q where q is not null
      on conflict (owner_id, quest_id) do update set done_at = now();
    perform set_config('request.jwt.claim.sub', u::text, false);
    perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, false);
    perform public.world_gw_open_bots(p_boss, bj);
    select fight_id into fid from public.world_gw_fights where leader_id = u order by start_at desc limit 1;
    if p_hb then update public.world_gw_members set bot = hj where fight_id = fid and owner_id = u; end if;
    if p_dmg is not null then update public.world_gw_members set stats = stats || jsonb_build_object('solo_dmg', p_dmg, 'solo_guard', p_guard) where fight_id = fid and bot is not null and owner_id <> u; end if;
    r := 0; t := 0; lim := coalesce((br ->> 'min')::int, 15) * 60;
    loop
      select status into st from public.world_gw_fights where fight_id = fid;
      exit when st <> 'fight' or r > 600 or t > lim;
      t := t + (select case when round_ends_at - updated_at > interval '7 seconds' then 10 else 5 end from public.world_gw_fights where fight_id = fid);
      if not p_hb and exists (select 1 from public.world_gw_members where fight_id = fid and owner_id = u and out_rounds = 0 and act is null)
         and coalesce((select x.mech ->> 'k' from public.world_gw_fights x where x.fight_id = fid), '') <> 'rest' then
        mech := public.world_bot_mech(fid, u);
        select x.hp, x.items_used into hp, iu from public.world_gw_members x where fight_id = fid and owner_id = u;
        if mech ? 'act' and coalesce((mech ->> 'need')::boolean, true) and mech -> 'act' ? 'a' then a := mech -> 'act';
        elsif hp < 30 and iu < 2 then a := jsonb_build_object('a', 'item', 'i', 'rejuv_pill', 't', u);
        else a := jsonb_build_object('a', case when coalesce((mech ->> 'noatk')::boolean, false) then 'guard' else 'attack' end) || coalesce(case when mech -> 'act' ? 'a' then null else mech -> 'act' end, '{}'::jsonb);
        end if;
        update public.world_gw_members set act = a, rest = false where fight_id = fid and owner_id = u;
      end if;
      update public.world_characters set spiritual_power = 100, mental = 100, inventory = jsonb_set(inventory, '{rejuv_pill}', '5') where owner_id = u;
      update public.world_gw_fights set round_ends_at = now() - interval '1 second', ends_at = greatest(ends_at, now() + interval '1 hour') where fight_id = fid and status = 'fight';
      perform public.world_gw_resolve(fid);
      r := r + 1;
    end loop;
    insert into yh_botsim(hb, boss, tdmg, tguard, hjob, bots, seed, won, secs, rounds, hp_pct, falls, bad)
    select p_hb, p_boss, p_dmg, p_guard, hj, bj, p_seed0 + i, f.status = 'won' and t <= lim, t, f.round, round(f.hp * 100.0 / greatest(1, f.max_hp)),
      (select sum(falls) from public.world_gw_members where fight_id = fid),
      (select count(*) from public.world_gw_log where fight_id = fid and kind = 'bad')
    from public.world_gw_fights f where f.fight_id = fid;
    update public.world_gw_fights set status = 'failed', ended_at = now() where fight_id = fid and status = 'fight';
    commit;
  end loop;
end $$;
