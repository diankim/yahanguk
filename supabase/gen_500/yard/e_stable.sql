insert into public.world_mount_catalog(mount_id, mount_name, speed_multiplier, unlock_level, unlock_reputation, unlock_faction, unlock_region, unlock_item, price, description, tier,
  passenger_capacity, fare_tokens, fare_free, acquire_method)
select x.mount_id, x.mount_name, x.speed_multiplier, 55, 0, null, x.unlock_region, null, x.price, x.description, x.tier, x.passenger_capacity, x.fare_tokens, false, 'stable'
  from jsonb_to_recordset($J$[
  {"mount_id":"gr_cloud_horse","mount_name":"구름 갈기 산말","speed_multiplier":2.2,"unlock_region":"gr_city","price":12000,"tier":"희귀","passenger_capacity":2,"fare_tokens":1,
   "description":"구름성 망루 사이 벼랑길을 오르내리는 산말. 회색 털에 구름처럼 흰 갈기가 나부끼고, 붉은 술 달린 굴레를 쓴다."},
  {"mount_id":"rb_date_camel","mount_name":"대추야자 낙타","speed_multiplier":2.3,"unlock_region":"rb_spring","price":15000,"tier":"영물","passenger_capacity":4,"fare_tokens":2,
   "description":"대추샘 대상이 부리는 낙타. 쪽빛 안장 깔개에 금실을 두르고, 소금벌 모래 위를 넷을 싣고 느긋하게 걷는다."},
  {"mount_id":"bu_karez_cart","mount_name":"물길 당나귀 수레","speed_multiplier":2.2,"unlock_region":"bu_town","price":12000,"tier":"희귀","passenger_capacity":3,"fare_tokens":2,
   "description":"밤울림골 땅속 물길 둑을 따라 포도 짐을 나르던 당나귀 수레. 포도빛 방석에 셋이 앉는다."},
  {"mount_id":"nk_outrigger","mount_name":"산호 날개배","speed_multiplier":2.3,"unlock_region":"nk_isle","price":15000,"tier":"영물","passenger_capacity":3,"fare_tokens":2,
   "description":"양옆에 날개 같은 뜬나무를 단 너울끝섬의 쪽배. 산호빛 뱃전으로 석호와 얕은 물길을 셋을 싣고 미끄러진다."}
]$J$::jsonb) as x(mount_id text, mount_name text, speed_multiplier numeric, unlock_region text, price bigint, description text, tier text, passenger_capacity int, fare_tokens int)
on conflict (mount_id) do update set mount_name = excluded.mount_name, speed_multiplier = excluded.speed_multiplier, unlock_level = excluded.unlock_level, unlock_region = excluded.unlock_region,
  description = excluded.description, tier = excluded.tier, passenger_capacity = excluded.passenger_capacity, fare_tokens = excluded.fare_tokens, price = excluded.price, acquire_method = 'stable';
update public.world_map_regions set has_stable = true where region_id in ('gr_city', 'rb_spring', 'bu_town', 'nk_isle') and not has_stable;
do $$ declare fn regprocedure := 'public.world_mount_realm_rules()'::regprocedure; j jsonb := public.world_mount_realm_rules(); src text; body text; lang text;
begin
  j := jsonb_set(j, '{mounts}', (j -> 'mounts') || '{"gr_cloud_horse":"hanul","rb_date_camel":"hanul","bu_karez_cart":"hanul","nk_outrigger":"hanul"}'::jsonb);
  src := pg_get_functiondef(fn); select prosrc, l.lanname into body, lang from pg_proc p join pg_language l on l.oid = p.prolang where p.oid = fn;
  execute replace(src, body, case when lang = 'plpgsql' then ' begin return ' || quote_literal(j::text) || '::jsonb; end ' else ' select ' || quote_literal(j::text) || '::jsonb ' end);
  if exists (select mount_name from public.world_mount_catalog group by mount_name having count(*) > 1) then raise exception '탈것 이름 겹침'; end if;
end $$;
