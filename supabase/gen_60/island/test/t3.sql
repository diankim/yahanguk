\set ON_ERROR_STOP 1
delete from hits; delete from says; delete from world_raid_members; delete from world_raids;
create or replace function sim(p_key text, p_mode text, p_beats int) returns table(kind text, n bigint, raw numeric) language plpgsql as $$
#variable_conflict use_column
declare rid uuid; bfx jsonb := '{}'; b int; t numeric := extract(epoch from now()); m record; hh int; ph int := 1;
begin
  insert into world_raids(kind, boss_key, boss_name, region_id, status, hp, max_hp) values ('world', p_key, p_key, 'isle_peak', 'fight', 20000, 20000) returning raid_id into rid;
  insert into world_raid_members(raid_id, owner_id, name, job_key) select rid, owner_id, character_name, 'artificer' from world_characters;
  for b in 1..p_beats loop
    t := t + 2;
    for m in select owner_id from world_raid_members where raid_id = rid loop
      update world_raid_members set fx = fx || jsonb_build_object('pa', jsonb_build_object('a', case when p_mode = 'guard' then 'guard' when p_mode = 'attack' then 'attack' else case when random() < 0.5 then 'guard' else 'attack' end end, 't', t))
        || case when p_mode = 'high' and random() < 0.5 then jsonb_build_object('sp', jsonb_build_object('a','high','t',t)) else '{}'::jsonb end
       where raid_id = rid and owner_id = m.owner_id;
    end loop;
    hh := greatest(1, 20000 - b * 80);
    ph := case when hh > 14000 then 1 when hh > 8000 then 2 else 3 end;
    update world_raids set hp = hh + coalesce((bfx ->> '_hp')::int, 0), phase = ph where raid_id = rid;
    bfx := world_isle_beat(rid, bfx - '_hp', true, b, t, 1, ph);
    update world_raids set fx = bfx where raid_id = rid;
  end loop;
  return query select h.kind, count(*), round(sum(h.raw)) from hits h where h.raid = rid group by 1 order by 1;
end $$;
\echo == 섬지기 150박자 · 반반 방어
select * from sim('isle_final', 'mix', 230);
select left(t, 60) t, count(*) from says group by 1 order by 2 desc limit 12;
\echo == 섬지기 · 모두 방어
delete from says; select * from sim('isle_final', 'high', 230);
\echo == 작은 소동 셋째 고리(손아귀·낙인) · 반반
select * from sim('isle_fisher', 'mix', 120);
select boss_key, hp, fx ->> 'regrown' regrown, fx -> 'sp2' split from world_raids;
