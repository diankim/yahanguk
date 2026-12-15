\set ON_ERROR_STOP 1
begin;
create temp table ut(k text, hz text, r int, u text, tgt boolean, act text);
do $$
declare rid uuid := '682c13df-5f23-4e76-86c5-0b1b3b33bf69'; fid uuid; ru jsonb := public.world_well_rules(); k text; sp int; mem uuid[]; t uuid; rr int; u uuid; ch jsonb; w0 jsonb; hz text; m0 jsonb;
  hzs text[] := array['none','c:toad','c:bound','c:blind','c:heavy','c:grudge','arm:morph','m:seal','m:mute','m:fog','m:blur','m:echo','m:tide','m:reverse','m:collapse','m:suffocate','m:poison','m:shadow','m:dark','m:stagnant','m:drought'];
begin
  select fight_id, well into fid, w0 from world_bijang_runs where run_id = rid;
  mem := array(select owner_id from world_pfight_members where fight_id = fid and out_reason is null order by joined_at);
  update world_characters set health = 100, spiritual_power = 100 where owner_id = any(mem);
  select jsonb_object_agg(owner_id, well) into m0 from world_bijang_members where run_id = rid;
  foreach hz in array hzs loop
  for k in select jsonb_object_keys(ru -> 'gm') loop
    sp := coalesce((ru -> 'gm' -> k ->> 'span')::int, 1);
    t := mem[2];
    update world_bijang_members b set well = ((m0 -> b.owner_id::text) - 'cur' - 'arm') || jsonb_build_object('cur', case when hz like 'c:%' and b.owner_id = t then jsonb_build_object(substr(hz,3), 3) else '{}'::jsonb end,
      'arm', case when hz like 'arm:%' and b.owner_id = t then jsonb_build_object(substr(hz,5), true) else '{}'::jsonb end) where run_id = rid;
    update world_bijang_runs set well = (w0 - 'mechs' - 'fx' - 'off' - 'called' - 'shown' - 'reveal') || jsonb_build_object('mechs', case when hz like 'm:%' then jsonb_build_array(substr(hz,3)) else '[]'::jsonb end,'fx','[]'::jsonb,'gm', jsonb_build_object('kind','elite','list',jsonb_build_array(k),'i',0,'at',1,'due',1+sp,'limit',20,'done',0,'acts','{}'::jsonb,'tgt',t::text)) where run_id = rid;
    for rr in 1 .. 1+sp loop
      update world_pfights set round = rr, intent = null where fight_id = fid;
      foreach u in array mem loop
        update world_pfights set turn_id = u where fight_id = fid;
        ch := public.yh_w_choose(rid, fid, u, 'best');
        insert into ut values (k, hz, rr, u::text, u = t, ch ->> 'a');
        update world_bijang_runs set well = jsonb_set(well, array['gm','acts',rr::text], coalesce(well->'gm'->'acts'->rr::text,'{}'::jsonb) || jsonb_build_object(u::text, ch->>'a')) where run_id = rid;
        if ch->>'a' = 'call' then update world_bijang_runs set well = jsonb_set(well, '{gm,called}', to_jsonb(rr)) || case when hz in ('m:blur','m:shadow') then '{"called":true}'::jsonb else '{}' end where run_id = rid; end if;
        if ch->>'a' = 'item' and u = t then update world_bijang_runs set well = jsonb_set(well, '{gm,washed}', to_jsonb(rr)) where run_id = rid; end if;
      end loop;
    end loop;
  end loop; end loop;
end $$;
\copy (select k, hz, r, string_agg(case when tgt then '*' else '' end || act, ' ' order by u) from ut group by k, hz, r order by hz, k, r) to '/tmp/fs4/ut2.txt'
rollback;
