lock table public.world_fish_species, public.world_item_catalog, public.world_crafting_recipes in share row exclusive mode;

create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

create or replace function pg_temp.yh_share(p_fn text) returns void language plpgsql as $f$
declare x text;
begin
  execute format('revoke all on function %s from public, anon, authenticated', p_fn);
  for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
    execute format('grant execute on function %s to %I', p_fn, x);
  end loop;
end $f$;



alter table public.world_fish_species add column if not exists realm text not null default 'main';
update public.world_fish_species set realm = 'hanul' where fish_id like 'hw\_%' and realm <> 'hanul';
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'world_fish_species_realm_check') then
    alter table public.world_fish_species add constraint world_fish_species_realm_check check (realm in ('main', 'hanul'));
  end if;
end $$;

create or replace function public.world_fish_pool(p_region text, p_habitat text)
 returns setof text
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
#variable_conflict use_column
declare b jsonb := public.world_fish_rules() -> 'band'; up int := coalesce((b ->> 'up')::int, 5); dn int := coalesce((b ->> 'down')::int, 15); lv int; rl text; top int;
begin
  select r.min_level into lv from public.world_map_regions r where r.region_id = p_region;
  if lv is null then return; end if;
  rl := coalesce(public.world_region_realm(p_region), 'main');
  select max(s.min_level) into top from public.world_fish_species s
   where s.habitat = p_habitat and s.active and not coalesce(s.named, false) and s.realm = rl
     and (s.grounds is null or cardinality(s.grounds) = 0 or p_region = any (s.grounds)) and s.min_level <= lv + up;
  if top is null then
    select min(s.min_level) + dn into top from public.world_fish_species s
     where s.habitat = p_habitat and s.active and not coalesce(s.named, false) and s.realm = rl
       and (s.grounds is null or cardinality(s.grounds) = 0 or p_region = any (s.grounds));
  end if;
  return query
  with e as (select s.fish_id, s.rarity, s.min_level from public.world_fish_species s
              where s.habitat = p_habitat and s.active and not coalesce(s.named, false) and s.realm = rl
                and (s.grounds is null or cardinality(s.grounds) = 0 or p_region = any (s.grounds))),
       a as (select e.fish_id, e.rarity from e where e.min_level between top - dn and top),
       m as (select distinct on (e.rarity) e.fish_id from e where not exists (select 1 from a where a.rarity = e.rarity)
              order by e.rarity, abs(e.min_level - lv), e.min_level, e.fish_id)
  select a.fish_id from a union select m.fish_id from m
  union select s.fish_id from public.world_fish_species s
   where s.habitat = p_habitat and s.active and coalesce(s.named, false) and p_region = any (s.grounds);
end $function$;
select pg_temp.yh_share('public.world_fish_pool(text, text)');

create or replace function public.world_fish_rules()
 returns jsonb
 language sql
 immutable
as $function$ select $r${"share": {"common": 55, "uncommon": 30, "rare": 11, "epic": 3.5, "legendary": 0.5}, "total": 300, "band": {"up": 0, "down": 10}, "boosted": ["rare", "epic", "legendary"], "match": 3, "miss": 0.3, "miss_skill": 0.6, "named": {"weight": 0.3, "boost": 0.5, "bait": 1, "floor": 0.1}}$r$::jsonb $function$;

select pg_temp.yh_fix('world_fish', array[
  $q$pid text; nfl numeric;$q$,
  $q$pid text; nfl numeric; fr jsonb := public.world_fish_rules();$q$,
  $q$  with p as (select s.fish_id, s.named, (
       (case when s.named then ((public.world_fish_rules() -> 'named' ->> 'weight')::numeric + nwt) * (1 + boost * (public.world_fish_rules() -> 'named' ->> 'boost')::numeric / 100.0)
        else coalesce((public.world_fish_rules() -> 'weight' ->> s.rarity)::numeric, (public.world_fish_rules() -> 'weight' ->> 'legendary')::numeric) * case when (public.world_fish_rules() -> 'boosted') ? s.rarity then 1 + boost / 100.0 else 1 end end)
     * (case when s.rarity in ('epic', 'legendary') and 'fishing_c43a' = any (sk) then 1.5 else 1 end)
     * (case when s.phase is null or s.named then 1 when s.phase = ph then (public.world_fish_rules() ->> 'match')::numeric when 'fishing_x30' = any (sk) then (public.world_fish_rules() ->> 'miss_skill')::numeric else (public.world_fish_rules() ->> 'miss')::numeric end)
     * (case when s.weather is null or s.named then 1 when s.weather = wk then (public.world_fish_rules() ->> 'match')::numeric when 'fishing_x30' = any (sk) then (public.world_fish_rules() ->> 'miss_skill')::numeric else (public.world_fish_rules() ->> 'miss')::numeric end)) as wt from public.world_fish_species s
   where s.habitat = g.habitat and s.active and s.min_level <= c.level + 2 and (s.grounds is null or r.region_id = any(s.grounds))
     and (not s.named or (bait is not null and s.fish_id = any (bsp.bait_for) and s.phase = ph and s.weather = wk))
$q$,
  $q$  with s0 as (select s.* from public.world_fish_species s
     where s.habitat = g.habitat and s.active and s.min_level <= c.level + 2
       and s.fish_id in (select public.world_fish_pool(r.region_id, g.habitat))
       and (not s.named or (bait is not null and s.fish_id = any (bsp.bait_for) and s.phase = ph and s.weather = wk))),
  f as (select s0.fish_id, s0.named, s0.rarity,
      (case when s0.phase is null or s0.named then 1 when s0.phase = ph then (fr ->> 'match')::numeric when 'fishing_x30' = any (sk) then (fr ->> 'miss_skill')::numeric else (fr ->> 'miss')::numeric end)
    * (case when s0.weather is null or s0.named then 1 when s0.weather = wk then (fr ->> 'match')::numeric when 'fishing_x30' = any (sk) then (fr ->> 'miss_skill')::numeric else (fr ->> 'miss')::numeric end) as cf from s0),
  tr as (select f.rarity, max(least(1, f.cf)) as tf, sum(f.cf) as cs from f where not f.named group by f.rarity),
  sh as (select tr.rarity, tr.cs, coalesce((fr -> 'share' ->> tr.rarity)::numeric, 0) * tr.tf
       * case when (fr -> 'boosted') ? tr.rarity then 1 + boost / 100.0 else 1 end
       * case when tr.rarity in ('epic', 'legendary') and 'fishing_c43a' = any (sk) then 1.5 else 1 end as v from tr),
  sv as (select sh.rarity, sh.cs, case when sh.rarity = 'common' then greatest(0, 100 - coalesce((select sum(x.v) from sh x where x.rarity <> 'common'), 0)) else sh.v end as v from sh),
  p as (select f.fish_id, f.named,
      case when f.named then ((fr -> 'named' ->> 'weight')::numeric + nwt) * (1 + boost * (fr -> 'named' ->> 'boost')::numeric / 100.0)
      else coalesce(sv.v * f.cf / nullif(sv.cs, 0), 0) * (fr ->> 'total')::numeric / 100.0 end as wt
     from f left join sv on sv.rarity = f.rarity
$q$,
  $q$  select p.fish_id into pid from p cross join t
   order by$q$,
  $q$  select p.fish_id into pid from p cross join t where p.wt > 0
   order by$q$
]);

select pg_temp.yh_fix('world_fish_spot', array[
  $q$s.habitat = g.habitat and s.active and (s.grounds is null or r.region_id = any(s.grounds))$q$,
  $q$s.active and s.fish_id in (select public.world_fish_pool(r.region_id, g.habitat))$q$,
  $q$s.habitat = g.habitat and (s.grounds is null or r.region_id = any(s.grounds))$q$,
  $q$s.fish_id in (select public.world_fish_pool(r.region_id, g.habitat))$q$
]);

select pg_temp.yh_fix('world_fish_ground_list', array[
  $q$s.habitat = g.habitat and s.active and (s.grounds is null or p_region = any (s.grounds))$q$,
  $q$s.active and s.fish_id in (select public.world_fish_pool(p_region, g.habitat))$q$,
  $q$s.habitat = g.habitat and (s.grounds is null or p_region = any (s.grounds))),$q$,
  $q$s.fish_id in (select public.world_fish_pool(p_region, g.habitat))),$q$
]);

select pg_temp.yh_fix('world_region_finds', array[
  $q$where s.active and s.habitat = g.habitat and (s.grounds is null or cardinality(s.grounds) = 0 or g.region_id = any(s.grounds))$q$,
  $q$where s.active and s.fish_id in (select public.world_fish_pool(g.region_id, g.habitat))$q$
]);

select pg_temp.yh_fix('world_item_sources_all', array[
  $q$where sp.fish_id = p_item and sp.active and (sp.grounds is null or fg.region_id = any(sp.grounds))$q$,
  $q$where sp.fish_id = p_item and sp.active and sp.fish_id in (select public.world_fish_pool(fg.region_id, fg.habitat))$q$
]);

select pg_temp.yh_fix('world_fish_codex', array[
  $q$declare uid uuid := public.fn_owner_auth_uid();$q$,
  $q$declare uid uuid := public.fn_owner_auth_uid(); wh jsonb;$q$,
  $q$  if uid is null then raise exception '로그인이 필요합니다.'; end if;$q$,
  $q$  if uid is null then raise exception '로그인이 필요합니다.'; end if;
  select jsonb_object_agg(q.fid, q.names) into wh from (select x.fid, jsonb_agg(r.region_name order by r.min_level, r.region_name) as names
     from public.world_fish_grounds g join public.world_map_regions r on r.region_id = g.region_id
     cross join lateral public.world_fish_pool(g.region_id, g.habitat) as x(fid) group by x.fid) q;$q$,
  $q$(select jsonb_agg(r2.region_name order by r2.min_level) from public.world_map_regions r2 where r2.region_id = any(s.grounds))$q$,
  $q$(wh -> s.fish_id)$q$
]);

select pg_temp.yh_fix('world_fish_codex', array[
  $q$'habitat', s.habitat, 'rarity', s.rarity,$q$,
  $q$'habitat', s.habitat, 'realm', s.realm, 'rarity', s.rarity,$q$,
  $q$'habitat', g.habitat, 'safe',$q$,
  $q$'habitat', g.habitat, 'realm', coalesce(public.world_region_realm(g.region_id), 'main'), 'safe',$q$
]);


update public.world_fish_species set phase = 'dawn', weather = null, description = '쪽빛 몸에 검은 줄이 난 돔이다. 해돋이에 물가로 몰려온다.' where fish_id = 'hw_sea_bream';

update public.world_item_catalog set description = '쪽빛 몸에 검은 줄이 난 돔이다. 해돋이에 물가로 몰려온다.' where item_id = 'hw_sea_bream';

update public.world_fish_species set phase = null, weather = 'rain', description = '먹빛 강 여울에 사는 쏘가리다. 비 오는 날 여울목으로 나온다.' where fish_id = 'hw_river_perch';

update public.world_item_catalog set description = '먹빛 강 여울에 사는 쏘가리다. 비 오는 날 여울목으로 나온다.' where item_id = 'hw_river_perch';

update public.world_fish_species set phase = 'dusk', weather = null, description = '무너진 탑 그늘 물에 사는 뱀장어다. 땅거미에 둑 가까이 온다.' where fish_id = 'hw_marsh_eel';

update public.world_item_catalog set description = '무너진 탑 그늘 물에 사는 뱀장어다. 땅거미에 둑 가까이 온다.' where item_id = 'hw_marsh_eel';

update public.world_fish_species set phase = 'night', weather = null, description = '비늘이 얼음 조각처럼 투명한 대구다. 삼경에 얼음 밑으로 올라온다.' where fish_id = 'hw_lake_icecod';

update public.world_item_catalog set description = '비늘이 얼음 조각처럼 투명한 대구다. 삼경에 얼음 밑으로 올라온다.' where item_id = 'hw_lake_icecod';

update public.world_fish_species set phase = 'dusk', weather = null, description = '서고 우물과 가라앉은 배 밑을 오가는 큰 능성어다. 땅거미에 미끼를 문다.' where fish_id = 'hw_deep_grouper';

update public.world_item_catalog set description = '서고 우물과 가라앉은 배 밑을 오가는 큰 능성어다. 땅거미에 미끼를 문다.' where item_id = 'hw_deep_grouper';

update public.world_fish_species set phase = 'dusk', weather = null, description = '재를 뒤집어쓴 듯한 넓적한 가오리다. 땅거미에 소 가장자리로 올라온다.' where fish_id = 'hw_abyss_ashray';

update public.world_item_catalog set description = '재를 뒤집어쓴 듯한 넓적한 가오리다. 땅거미에 소 가장자리로 올라온다.' where item_id = 'hw_abyss_ashray';

insert into public.world_item_catalog(item_id, item_name, category, tier, description, stackable, rarity, minimum_level, tradeable, reference_price, stack_size) values
  ('abyss_pipefish', '흑조 실고기', 'material', 1, '검은 조수 틈에서 실처럼 가늘게 떠다니는 물고기입니다. 줄에 감겨 올라오면 바늘보다 가볍습니다.', true, 'common', 1, true, 9, 50),
  ('well_minnow', '우물 각시고기', 'material', 1, '깊은 우물 벽에 붙어 사는 작은 물고기입니다. 지느러미가 각시 저고리 고름처럼 나풀거립니다.', true, 'common', 1, true, 6, 50),
  ('sluice_mandarin', '옛 수문 황쏘가리', 'material', 4, '닫힌 수문 아래 웅덩이에 산다는 누런 쏘가리입니다. 장우에 물이 불어나면 수문 틈으로 나옵니다.', true, 'epic', 1, true, 200, 50),
  ('nine_dragon_koi', '구룡 금비단잉어', 'material', 5, '구룡 폐수로가 아직 도성 물길이던 때 풀어 둔 비단잉어의 후손이라 합니다. 땅거미가 지면 비늘이 금빛으로 일렁입니다.', true, 'legendary', 1, true, 800, 50),
  ('paper_redfin', '백지교 황어', 'material', 4, '배에 붉은 줄이 서는 황어입니다. 해돋이에 백지교 여울을 거슬러 오릅니다.', true, 'epic', 1, true, 200, 50),
  ('ferry_sturgeon', '구름나루 철갑상어', 'material', 5, '등에 철갑 같은 비늘판이 줄지어 난 큰 물고기입니다. 하늘이 흐린 날 나루 바닥에서 천천히 올라옵니다.', true, 'legendary', 1, true, 800, 50),
  ('lotus_brocade', '연화늪 오색 비단붕어', 'material', 5, '비늘이 다섯 빛으로 갈라져 비치는 붕어입니다. 세우가 내리면 연잎 그늘에서 나와 물 위로 등을 보입니다.', true, 'legendary', 1, true, 800, 50),
  ('sky_lenok', '천경 하늘 열목어', 'material', 5, '눈이 붉게 달아오른 열목어입니다. 설한에 얼음 밑이 하늘빛으로 밝아지면 올라옵니다.', true, 'legendary', 1, true, 800, 50),
  ('hw_canal_silverfin', '계단 우물 은비늘치', 'material', 3, '계단 우물 물길에 사는 은빛 작은 물고기다. 땅거미에 계단 그늘로 몰려든다.', true, 'rare', 1, true, 100, 50),
  ('hw_canal_goldcarp', '널다리 금줄 잉어', 'material', 4, '옆구리에 금줄이 한 가닥 난 잉어다. 한낮 볕이 널다리 사이로 들 때 마루 밑에서 나온다.', true, 'epic', 1, true, 260, 50),
  ('hw_canal_dragoncarp', '달맞이 수로 용잉어', 'material', 5, '수염이 용처럼 길게 뻗은 큰 잉어다. 흐린 날 성 밖 수로로 천천히 흘러 나간다.', true, 'legendary', 1, true, 1000, 50),
  ('hw_sea_marlin', '물너울 청새치', 'material', 4, '주둥이가 창처럼 뻗은 청새치다. 바람 부는 날 너울을 타고 물가 가까이 달려든다.', true, 'epic', 1, true, 260, 50),
  ('hw_sea_whaleshark', '너울 고래상어', 'material', 5, '등에 흰 점이 별처럼 박힌 큰 상어다. 흐린 날 물너울 아래를 느릿느릿 지나간다.', true, 'legendary', 1, true, 1000, 50),
  ('hw_river_nuchi', '억새 나루 누치', 'material', 4, '억새 뿌리 밑 모래를 뒤지는 누치다. 흐린 날 나루 가까이 떼로 올라온다.', true, 'epic', 1, true, 260, 50),
  ('hw_river_sturgeon', '먹빛 강 철갑상어', 'material', 5, '먹빛 강 깊은 소에 사는 철갑상어다. 농무가 강을 덮으면 짐배 그늘까지 올라온다.', true, 'legendary', 1, true, 1000, 50),
  ('hw_marsh_goldfish', '연밥 둑 금붕어', 'material', 4, '연밥 둑 못에 사는 꼬리 긴 금붕어다. 해돋이에 연꽃 밑에서 금빛 꼬리를 흔든다.', true, 'epic', 1, true, 260, 50),
  ('hw_marsh_bigsnakehead', '연잎 그늘 큰 가물치', 'material', 5, '연잎 그늘 깊은 곳에 사는 늙은 가물치다. 장우가 쏟아지면 둑 가까이 나와 입을 벌린다.', true, 'legendary', 1, true, 1000, 50),
  ('hw_lake_silversalmon', '숨구멍 은연어', 'material', 4, '얼음 숨구멍을 오가는 은빛 연어다. 땅거미에 얼음 밑이 어두워지면 구멍 가까이 온다.', true, 'epic', 1, true, 260, 50),
  ('hw_lake_icecatfish', '설원 얼음 메기', 'material', 5, '수염 끝에 얼음이 맺힌 메기다. 설한에 눈이 쌓일수록 얼음 밑으로 올라온다.', true, 'legendary', 1, true, 1000, 50),
  ('hw_deep_inkangler', '서고 우물 먹빛 아귀', 'material', 4, '이마 등불이 먹빛으로 흐린 아귀다. 삼경에 서고 우물 바닥에서 떠오른다.', true, 'epic', 1, true, 260, 50),
  ('hw_deep_parrotfish', '가라앉은 배 산호 용치', 'material', 5, '부리 같은 이빨로 산호를 갉는 용치다. 농무가 끼면 가라앉은 배 갑판 위로 올라온다.', true, 'legendary', 1, true, 1000, 50),
  ('hw_abyss_lionfish', '불과 물 쏠배감펭', 'material', 4, '지느러미가 불꽃처럼 펼쳐진 쏠배감펭이다. 한낮에 볕이 골 바닥까지 들면 나온다.', true, 'epic', 1, true, 260, 50),
  ('hw_abyss_fireeel', '재 골 불뱀장어', 'material', 5, '몸에 불씨 같은 무늬가 이어진 뱀장어다. 바람이 골을 휩쓸면 뜨거운 물에서 몸을 드러낸다.', true, 'legendary', 1, true, 1000, 50),
  ('abyss_needlefish', '흑조 바늘치', 'material', 1, '바늘처럼 가늘고 곧은 물고기입니다. 검은 물결 아래에서 떼 지어 한 방향으로 흐릅니다.', true, 'common', 1, true, 9, 50),
  ('abyss_netray', '귀허 그물무늬 가오리', 'material', 4, '등에 그물 같은 흰 무늬가 얽힌 가오리입니다. 삼경이면 귀허 바닥에서 소리 없이 떠오릅니다.', true, 'epic', 1, true, 240, 50),
  ('deep_sandgoby', '옛 나루 모래무지', 'material', 1, '깊은 나루 바닥 모래에 몸을 묻고 사는 물고기입니다. 낚싯줄에 모래를 한 줌씩 묻혀 올라옵니다.', true, 'common', 1, true, 8, 50),
  ('deep_lampsculpin', '서고 등불 둑중개', 'material', 4, '머리가 크고 눈가에 등불 같은 노란 점이 있는 둑중개입니다. 농무가 끼면 물 밑 돌 틈에서 나옵니다.', true, 'epic', 1, true, 240, 50),
  ('deep_whitekoi', '아홉 칸 백룡 잉어', 'material', 5, '비늘이 눈처럼 흰 큰 잉어입니다. 해돋이에 아홉 칸 뜰 깊은 물에서 수염을 드리우고 올라옵니다.', true, 'legendary', 1, true, 800, 50),
  ('lake_inksmelt', '먹비 각시빙어', 'material', 1, '먹비가 스민 호수에서 사는 작은 빙어입니다. 몸 한가운데로 먹줄 같은 검은 띠가 지나갑니다.', true, 'common', 1, true, 8, 50),
  ('lake_humptrout', '먹비 숲 곱사송어', 'material', 3, '등이 곱사처럼 솟은 송어입니다. 장우가 내리면 숲속 호수 가장자리로 몰려듭니다.', true, 'rare', 1, true, 95, 50),
  ('lake_silvertrout', '거울못 은빛 홍송어', 'material', 4, '옆구리가 은빛이고 지느러미 끝이 붉은 송어입니다. 땅거미에 물빛이 거울처럼 가라앉으면 나옵니다.', true, 'epic', 1, true, 240, 50),
  ('lake_brocadesalmon', '먹비 호수 비단 연어', 'material', 5, '비늘에 비단 무늬가 번진 연어입니다. 세우가 내리는 날 먹비 숲 호수 한가운데서 뛰어오릅니다.', true, 'legendary', 1, true, 800, 50),
  ('marsh_reedcatfish', '빈칸 갈대 메기', 'material', 3, '갈대 뿌리 사이에 숨어 사는 메기입니다. 삼경이면 긴 수염으로 늪 바닥을 훑으며 나옵니다.', true, 'rare', 1, true, 95, 50),
  ('marsh_inksnakehead', '빈칸 먹물 가물치', 'material', 4, '먹물을 뒤집어쓴 듯 새까만 가물치입니다. 농무가 내린 늪에서 물풀을 헤치고 올라옵니다.', true, 'epic', 1, true, 240, 50),
  ('marsh_jadeeel', '늪안개 비취 뱀장어', 'material', 5, '몸빛이 비취처럼 푸른 뱀장어입니다. 땅거미에 늪 안개가 피어오를 때 물 위로 미끄러져 나옵니다.', true, 'legendary', 1, true, 800, 50),
  ('river_rapidsfish', '묵창 여울 꺽지', 'material', 3, '여울 돌 밑에 사는 꺽지입니다. 해돋이에 물살이 빛을 받으면 돌 틈에서 튀어나옵니다.', true, 'rare', 1, true, 95, 50),
  ('sea_rockcod', '묵창 검은 바위 쏨치', 'material', 3, '바위 빛을 닮아 검붉은 쏨치입니다. 삭풍에 파도가 바위를 치면 그 틈에서 나옵니다.', true, 'rare', 1, true, 95, 50),
  ('sea_inkmackerel', '나루 먹줄 삼치', 'material', 4, '등에 먹줄을 그은 듯한 무늬가 있는 삼치입니다. 한낮에 나루 앞바다를 빠르게 가로지릅니다.', true, 'epic', 1, true, 240, 50),
  ('sea_moonsunfish', '묵창 밤바다 개복치', 'material', 5, '둥근 몸이 달처럼 희게 빛나는 개복치입니다. 삼경의 밤바다에 누운 채 떠올라 있습니다.', true, 'legendary', 1, true, 800, 50);

insert into public.world_fish_species(fish_id, fish_name, habitat, rarity, min_level, phase, weather, size_min, size_max, description, sort, active, realm) values
  ('abyss_pipefish', '흑조 실고기', 'abyss', 'common', 20, null, null, 15, 35, '검은 조수 틈에서 실처럼 가늘게 떠다니는 물고기입니다. 줄에 감겨 올라오면 바늘보다 가볍습니다.', 8, true, 'main'),
  ('well_minnow', '우물 각시고기', 'deep', 'common', 1, null, null, 6, 14, '깊은 우물 벽에 붙어 사는 작은 물고기입니다. 지느러미가 각시 저고리 고름처럼 나풀거립니다.', 8, true, 'main'),
  ('sluice_mandarin', '옛 수문 황쏘가리', 'canal', 'epic', 40, null, 'rain', 30, 60, '닫힌 수문 아래 웅덩이에 산다는 누런 쏘가리입니다. 장우에 물이 불어나면 수문 틈으로 나옵니다.', 150, true, 'main'),
  ('nine_dragon_koi', '구룡 금비단잉어', 'canal', 'legendary', 44, 'dusk', null, 50, 110, '구룡 폐수로가 아직 도성 물길이던 때 풀어 둔 비단잉어의 후손이라 합니다. 땅거미가 지면 비늘이 금빛으로 일렁입니다.', 200, true, 'main'),
  ('paper_redfin', '백지교 황어', 'river', 'epic', 38, 'dawn', null, 25, 50, '배에 붉은 줄이 서는 황어입니다. 해돋이에 백지교 여울을 거슬러 오릅니다.', 150, true, 'main'),
  ('ferry_sturgeon', '구름나루 철갑상어', 'river', 'legendary', 40, null, 'cloudy', 90, 200, '등에 철갑 같은 비늘판이 줄지어 난 큰 물고기입니다. 하늘이 흐린 날 나루 바닥에서 천천히 올라옵니다.', 200, true, 'main'),
  ('lotus_brocade', '연화늪 오색 비단붕어', 'marsh', 'legendary', 20, null, 'drizzle', 15, 35, '비늘이 다섯 빛으로 갈라져 비치는 붕어입니다. 세우가 내리면 연잎 그늘에서 나와 물 위로 등을 보입니다.', 200, true, 'main'),
  ('sky_lenok', '천경 하늘 열목어', 'lake', 'legendary', 24, null, 'snow', 40, 90, '눈이 붉게 달아오른 열목어입니다. 설한에 얼음 밑이 하늘빛으로 밝아지면 올라옵니다.', 200, true, 'main'),
  ('hw_canal_silverfin', '계단 우물 은비늘치', 'canal', 'rare', 52, 'dusk', null, 10, 25, '계단 우물 물길에 사는 은빛 작은 물고기다. 땅거미에 계단 그늘로 몰려든다.', 100, true, 'hanul'),
  ('hw_canal_goldcarp', '널다리 금줄 잉어', 'canal', 'epic', 53, 'noon', null, 35, 70, '옆구리에 금줄이 한 가닥 난 잉어다. 한낮 볕이 널다리 사이로 들 때 마루 밑에서 나온다.', 150, true, 'hanul'),
  ('hw_canal_dragoncarp', '달맞이 수로 용잉어', 'canal', 'legendary', 55, null, 'cloudy', 70, 150, '수염이 용처럼 길게 뻗은 큰 잉어다. 흐린 날 성 밖 수로로 천천히 흘러 나간다.', 200, true, 'hanul'),
  ('hw_sea_marlin', '물너울 청새치', 'sea', 'epic', 53, null, 'wind', 150, 300, '주둥이가 창처럼 뻗은 청새치다. 바람 부는 날 너울을 타고 물가 가까이 달려든다.', 150, true, 'hanul'),
  ('hw_sea_whaleshark', '너울 고래상어', 'sea', 'legendary', 55, null, 'cloudy', 400, 900, '등에 흰 점이 별처럼 박힌 큰 상어다. 흐린 날 물너울 아래를 느릿느릿 지나간다.', 200, true, 'hanul'),
  ('hw_river_nuchi', '억새 나루 누치', 'river', 'epic', 53, null, 'cloudy', 30, 60, '억새 뿌리 밑 모래를 뒤지는 누치다. 흐린 날 나루 가까이 떼로 올라온다.', 150, true, 'hanul'),
  ('hw_river_sturgeon', '먹빛 강 철갑상어', 'river', 'legendary', 55, null, 'fog', 100, 220, '먹빛 강 깊은 소에 사는 철갑상어다. 농무가 강을 덮으면 짐배 그늘까지 올라온다.', 200, true, 'hanul'),
  ('hw_marsh_goldfish', '연밥 둑 금붕어', 'marsh', 'epic', 54, 'dawn', null, 8, 20, '연밥 둑 못에 사는 꼬리 긴 금붕어다. 해돋이에 연꽃 밑에서 금빛 꼬리를 흔든다.', 150, true, 'hanul'),
  ('hw_marsh_bigsnakehead', '연잎 그늘 큰 가물치', 'marsh', 'legendary', 55, null, 'rain', 60, 130, '연잎 그늘 깊은 곳에 사는 늙은 가물치다. 장우가 쏟아지면 둑 가까이 나와 입을 벌린다.', 200, true, 'hanul'),
  ('hw_lake_silversalmon', '숨구멍 은연어', 'lake', 'epic', 53, 'dusk', null, 50, 90, '얼음 숨구멍을 오가는 은빛 연어다. 땅거미에 얼음 밑이 어두워지면 구멍 가까이 온다.', 150, true, 'hanul'),
  ('hw_lake_icecatfish', '설원 얼음 메기', 'lake', 'legendary', 55, null, 'snow', 60, 140, '수염 끝에 얼음이 맺힌 메기다. 설한에 눈이 쌓일수록 얼음 밑으로 올라온다.', 200, true, 'hanul'),
  ('hw_deep_inkangler', '서고 우물 먹빛 아귀', 'deep', 'epic', 53, 'night', null, 40, 90, '이마 등불이 먹빛으로 흐린 아귀다. 삼경에 서고 우물 바닥에서 떠오른다.', 150, true, 'hanul'),
  ('hw_deep_parrotfish', '가라앉은 배 산호 용치', 'deep', 'legendary', 55, null, 'fog', 50, 110, '부리 같은 이빨로 산호를 갉는 용치다. 농무가 끼면 가라앉은 배 갑판 위로 올라온다.', 200, true, 'hanul'),
  ('hw_abyss_lionfish', '불과 물 쏠배감펭', 'abyss', 'epic', 53, 'noon', null, 20, 40, '지느러미가 불꽃처럼 펼쳐진 쏠배감펭이다. 한낮에 볕이 골 바닥까지 들면 나온다.', 150, true, 'hanul'),
  ('hw_abyss_fireeel', '재 골 불뱀장어', 'abyss', 'legendary', 55, null, 'wind', 80, 180, '몸에 불씨 같은 무늬가 이어진 뱀장어다. 바람이 골을 휩쓸면 뜨거운 물에서 몸을 드러낸다.', 200, true, 'hanul'),
  ('abyss_needlefish', '흑조 바늘치', 'abyss', 'common', 34, null, null, 10, 25, '바늘처럼 가늘고 곧은 물고기입니다. 검은 물결 아래에서 떼 지어 한 방향으로 흐릅니다.', 8, true, 'main'),
  ('abyss_netray', '귀허 그물무늬 가오리', 'abyss', 'epic', 36, 'night', null, 60, 130, '등에 그물 같은 흰 무늬가 얽힌 가오리입니다. 삼경이면 귀허 바닥에서 소리 없이 떠오릅니다.', 150, true, 'main'),
  ('deep_sandgoby', '옛 나루 모래무지', 'deep', 'common', 41, null, null, 10, 22, '깊은 나루 바닥 모래에 몸을 묻고 사는 물고기입니다. 낚싯줄에 모래를 한 줌씩 묻혀 올라옵니다.', 8, true, 'main'),
  ('deep_lampsculpin', '서고 등불 둑중개', 'deep', 'epic', 44, null, 'fog', 20, 40, '머리가 크고 눈가에 등불 같은 노란 점이 있는 둑중개입니다. 농무가 끼면 물 밑 돌 틈에서 나옵니다.', 150, true, 'main'),
  ('deep_whitekoi', '아홉 칸 백룡 잉어', 'deep', 'legendary', 45, 'dawn', null, 60, 130, '비늘이 눈처럼 흰 큰 잉어입니다. 해돋이에 아홉 칸 뜰 깊은 물에서 수염을 드리우고 올라옵니다.', 200, true, 'main'),
  ('lake_inksmelt', '먹비 각시빙어', 'lake', 'common', 34, null, null, 8, 16, '먹비가 스민 호수에서 사는 작은 빙어입니다. 몸 한가운데로 먹줄 같은 검은 띠가 지나갑니다.', 8, true, 'main'),
  ('lake_humptrout', '먹비 숲 곱사송어', 'lake', 'rare', 38, null, 'rain', 30, 60, '등이 곱사처럼 솟은 송어입니다. 장우가 내리면 숲속 호수 가장자리로 몰려듭니다.', 100, true, 'main'),
  ('lake_silvertrout', '거울못 은빛 홍송어', 'lake', 'epic', 40, 'dusk', null, 40, 80, '옆구리가 은빛이고 지느러미 끝이 붉은 송어입니다. 땅거미에 물빛이 거울처럼 가라앉으면 나옵니다.', 150, true, 'main'),
  ('lake_brocadesalmon', '먹비 호수 비단 연어', 'lake', 'legendary', 42, null, 'drizzle', 60, 110, '비늘에 비단 무늬가 번진 연어입니다. 세우가 내리는 날 먹비 숲 호수 한가운데서 뛰어오릅니다.', 200, true, 'main'),
  ('marsh_reedcatfish', '빈칸 갈대 메기', 'marsh', 'rare', 36, 'night', null, 30, 70, '갈대 뿌리 사이에 숨어 사는 메기입니다. 삼경이면 긴 수염으로 늪 바닥을 훑으며 나옵니다.', 100, true, 'main'),
  ('marsh_inksnakehead', '빈칸 먹물 가물치', 'marsh', 'epic', 38, null, 'fog', 50, 100, '먹물을 뒤집어쓴 듯 새까만 가물치입니다. 농무가 내린 늪에서 물풀을 헤치고 올라옵니다.', 150, true, 'main'),
  ('marsh_jadeeel', '늪안개 비취 뱀장어', 'marsh', 'legendary', 40, 'dusk', null, 70, 140, '몸빛이 비취처럼 푸른 뱀장어입니다. 땅거미에 늪 안개가 피어오를 때 물 위로 미끄러져 나옵니다.', 200, true, 'main'),
  ('river_rapidsfish', '묵창 여울 꺽지', 'river', 'rare', 36, 'dawn', null, 15, 30, '여울 돌 밑에 사는 꺽지입니다. 해돋이에 물살이 빛을 받으면 돌 틈에서 튀어나옵니다.', 100, true, 'main'),
  ('sea_rockcod', '묵창 검은 바위 쏨치', 'sea', 'rare', 36, null, 'wind', 25, 50, '바위 빛을 닮아 검붉은 쏨치입니다. 삭풍에 파도가 바위를 치면 그 틈에서 나옵니다.', 100, true, 'main'),
  ('sea_inkmackerel', '나루 먹줄 삼치', 'sea', 'epic', 38, 'noon', null, 50, 100, '등에 먹줄을 그은 듯한 무늬가 있는 삼치입니다. 한낮에 나루 앞바다를 빠르게 가로지릅니다.', 150, true, 'main'),
  ('sea_moonsunfish', '묵창 밤바다 개복치', 'sea', 'legendary', 40, 'night', null, 100, 250, '둥근 몸이 달처럼 희게 빛나는 개복치입니다. 삼경의 밤바다에 누운 채 떠올라 있습니다.', 200, true, 'main');

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'oil_hagfish__abyss_pipefish', '등잔 기름 짜기(흑조 실고기)', r.output_item, r.output_qty, '{"abyss_pipefish": 2}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 20), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'oil_hagfish';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_treat_filefish__well_minnow', '동무 별미 말리기(우물 각시고기)', r.output_item, r.output_qty, '{"well_minnow": 2}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 1), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_treat_filefish';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_carp_glue__sluice_mandarin', '잉어 비늘 아교 만들기(옛 수문 황쏘가리)', r.output_item, r.output_qty, '{"charcoal": 1, "sluice_mandarin": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 40), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_carp_glue';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_bronze_scale_plate__nine_dragon_koi', '청동 비늘 판 만들기(구룡 금비단잉어)', r.output_item, r.output_qty, '{"iron_ingot": 2, "nine_dragon_koi": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 44), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_bronze_scale_plate';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hf_aquarium__paper_redfin', '돌확 어항 만들기(백지교 황어)', r.output_item, r.output_qty, '{"ore": 2, "paper_redfin": 1, "spirit_glass": 1, "reinforced_lumber": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 38), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hf_aquarium';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_lt_rod_5__ferry_sturgeon', '강 낚싯대(철갑 비늘)', r.output_item, r.output_qty, '{"sky_feather": 1, "ferry_sturgeon": 1, "reinforced_lumber": 2}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 40), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_lt_rod_5';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'strip_silver_scale__lotus_brocade', '비단 비늘 벗기기(오색 비단붕어)', r.output_item, r.output_qty, '{"lotus_brocade": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 20), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'strip_silver_scale';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_dark_eye_drops__sky_lenok', '어둠 눈 약 만들기(하늘 열목어)', r.output_item, r.output_qty, '{"herbal_extract": 1, "sky_lenok": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 24), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_dark_eye_drops';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_rice_noodle__hw_canal_silverfin', '쌀국수 생선 국 만들기(은비늘치)', r.output_item, r.output_qty, '{"fd_hw_rice": 2, "fd_hw_citrus": 1, "hw_canal_silverfin": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 52), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_rice_noodle';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_goby_crisp__hw_canal_goldcarp', '바삭 튀김 만들기(금줄 잉어)', r.output_item, r.output_qty, '{"fd_hw_coconut": 1, "hw_canal_goldcarp": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 53), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_goby_crisp';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_perch_curry__hw_canal_dragoncarp', '강황 국물 만들기(용잉어)', r.output_item, r.output_qty, '{"turmeric_root": 1, "chili_seed_oil": 1, "hw_canal_dragoncarp": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 55), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_perch_curry';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_lt_rod_9__hw_sea_marlin', '야자 섬유 낚싯대(청새치 주둥이)', r.output_item, r.output_qty, '{"flow_essence": 1, "coconut_fiber": 2, "hw_sea_marlin": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 53), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_lt_rod_9';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hf_hw_tank_large__hw_sea_whaleshark', '큰 유리 수조 만들기(고래상어)', r.output_item, r.output_qty, '{"lotus_seed": 1, "inkrain_bark": 1, "volcanic_glass": 3, "hw_sea_whaleshark": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 55), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hf_hw_tank_large';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_chili_fried_rice__hw_river_nuchi', '고추 양념 볶음밥 만들기(누치)', r.output_item, r.output_qty, '{"fd_hw_rice": 2, "fd_hw_chili": 1, "chili_seed_oil": 1, "hw_river_nuchi": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 53), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_chili_fried_rice';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hf_hw_tank_small__hw_river_sturgeon', '작은 유리 수조 만들기(철갑 비늘)', r.output_item, r.output_qty, '{"blue_salt": 2, "river_reed": 1, "hw_river_sturgeon": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 55), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hf_hw_tank_small';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_snakehead_grill__hw_marsh_goldfish', '파초잎 구이 만들기(금붕어)', r.output_item, r.output_qty, '{"turmeric_root": 1, "fd_hw_plantain": 1, "hw_marsh_goldfish": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 54), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_snakehead_grill';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_eel_braise__hw_marsh_bigsnakehead', '야자 설탕 조림 만들기(큰 가물치)', r.output_item, r.output_qty, '{"blue_salt": 1, "palm_sugar": 1, "hw_marsh_bigsnakehead": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 55), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_eel_braise';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_char_soup__hw_lake_silversalmon', '맑은 국 만들기(은연어)', r.output_item, r.output_qty, '{"highland_barley": 1, "hw_lake_silversalmon": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 53), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_char_soup';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_icecod_salt__hw_lake_icecatfish', '소금 절임 만들기(얼음 메기)', r.output_item, r.output_qty, '{"ice_salt": 1, "hw_lake_icecatfish": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 55), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_icecod_salt';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_lantern_skewer__hw_deep_inkangler', '꼬치 만들기(먹빛 아귀)', r.output_item, r.output_qty, '{"fd_hw_citrus": 1, "hw_deep_inkangler": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 53), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_lantern_skewer';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_grouper_steam__hw_deep_parrotfish', '찜 만들기(산호 용치)', r.output_item, r.output_qty, '{"blue_salt": 1, "hw_deep_parrotfish": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 55), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_grouper_steam';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_spice_table__hw_abyss_lionfish', '향신료 반찬 한 상 만들기(쏠배감펭)', r.output_item, r.output_qty, '{"red_spice_pod": 2, "fd_hw_chickpea": 2, "hw_abyss_lionfish": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 53), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_spice_table';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_hw_ray_ember__hw_abyss_fireeel', '불씨 구이 만들기(불뱀장어)', r.output_item, r.output_qty, '{"chili_seed_oil": 1, "hw_abyss_fireeel": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 55), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_hw_ray_ember';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_sp_river_alliance_2__abyss_needlefish', '연잎 생선찜 찌기(흑조 바늘치)', r.output_item, r.output_qty, '{"fd_ginger": 1, "fd_minari": 1, "abyss_needlefish": 2, "fd_lotus_root": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 34), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_sp_river_alliance_2';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_lt_rod_6__abyss_netray', '귀허 진주 낚싯대 깎기(귀허 그물무늬 가오리)', r.output_item, r.output_qty, '{"reed_silk": 3, "gwiheo_pearl": 1, "abyss_netray": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 36), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_lt_rod_6';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_smelt_clear_soup__deep_sandgoby', '빙어 맑은국 끓이기(옛 나루 모래무지)', r.output_item, r.output_qty, '{"fd_minari": 1, "deep_sandgoby": 2}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 41), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_smelt_clear_soup';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_minnow_fritter__deep_lampsculpin', '송사리 튀김 튀기기(서고 등불 둑중개)', r.output_item, r.output_qty, '{"deep_lampsculpin": 1, "fd_buckwheat": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 44), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_minnow_fritter';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_burrow_scale__deep_whitekoi', '물굴 비늘 다듬기(아홉 칸 백룡 잉어)', r.output_item, r.output_qty, '{"charcoal": 1, "deep_whitekoi": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 45), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_burrow_scale';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_sp_river_alliance_2__lake_inksmelt', '연잎 생선찜 찌기(먹비 각시빙어)', r.output_item, r.output_qty, '{"fd_ginger": 1, "fd_minari": 1, "lake_inksmelt": 2, "fd_lotus_root": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 34), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_sp_river_alliance_2';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_lt_lantern_7__lake_humptrout', '먹귀 등 만들기(먹비 숲 곱사송어)', r.output_item, r.output_qty, '{"lake_humptrout": 2, "meokgwi_lump": 3, "spirit_glass": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 38), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_lt_lantern_7';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_lt_rod_7__lake_silvertrout', '묵창 낚싯대 깎기(거울못 은빛 홍송어)', r.output_item, r.output_qty, '{"lake_silvertrout": 1, "meokbi_ebony": 3, "mukchang_ink": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 40), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_lt_rod_7';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_s7_swift__lake_brocadesalmon', '먹비 비단신 짓기(먹비 호수 비단 연어)', r.output_item, r.output_qty, '{"lake_brocadesalmon": 1, "meokbi_moss": 3, "meokgwi_lump": 3, "drifting_name_thread": 2}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 42), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_s7_swift';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_meokbi_umbrella__marsh_reedcatfish', '먹비 우산 만들기(빈칸 갈대 메기)', r.output_item, r.output_qty, '{"marsh_reedcatfish": 1, "blank_hanji": 2, "meokbi_ebony": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 36), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_meokbi_umbrella';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_lt_still_7__marsh_inksnakehead', '먹비 증류기 만들기(빈칸 먹물 가물치)', r.output_item, r.output_qty, '{"marsh_inksnakehead": 1, "meokbi_moss": 3, "spirit_glass": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 38), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_lt_still_7';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_lt_needle_7__marsh_jadeeel', '이름 실 바늘 만들기(늪안개 비취 뱀장어)', r.output_item, r.output_qty, '{"marsh_jadeeel": 1, "blank_hanji": 1, "drifting_name_thread": 2}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 40), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_lt_needle_7';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_meokgwi_incense__river_rapidsfish', '먹귀 쫓는 향 만들기(묵창 여울 꺽지)', r.output_item, r.output_qty, '{"river_rapidsfish": 2, "ghost_ash": 1, "meokbi_moss": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 36), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_meokgwi_incense';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_lt_rod_6_sea__sea_rockcod', '귀허 진주 낚싯대 깎기(묵창 검은 바위 쏨치)', r.output_item, r.output_qty, '{"reed_silk": 3, "sea_rockcod": 1, "gwiheo_pearl": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 36), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_lt_rod_6_sea';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_a7_light__sea_inkmackerel', '이름 실 경갑 짓기(나루 먹줄 삼치)', r.output_item, r.output_qty, '{"sea_inkmackerel": 2, "meokgwi_lump": 4, "reinforced_leather": 3, "drifting_name_thread": 5}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 38), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_a7_light';

insert into public.world_crafting_recipes(recipe_id, recipe_name, output_item, output_qty, ingredients, required_tool, required_tool_tier, required_location, description, minimum_level, required_job, recipe_difficulty, quality_bonus, required_skill, required_skill_rank, craft_field)
select 'r_lt_rod_7__sea_moonsunfish', '묵창 낚싯대 깎기(묵창 밤바다 개복치)', r.output_item, r.output_qty, '{"sea_moonsunfish": 1, "meokbi_ebony": 3, "mukchang_ink": 1}'::jsonb, r.required_tool, r.required_tool_tier, r.required_location, r.description, greatest(r.minimum_level, 40), r.required_job, r.recipe_difficulty, r.quality_bonus, r.required_skill, r.required_skill_rank, r.craft_field
  from public.world_crafting_recipes r where r.recipe_id = 'r_lt_rod_7';

update public.world_fish_species set min_level = 42 where fish_id = 'snow_minnow' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 42) where r.ingredients ? 'snow_minnow' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 43 where fish_id = 'lantern_smelt' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 43) where r.ingredients ? 'lantern_smelt' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 38 where fish_id = 'inkline_eel' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 38) where r.ingredients ? 'inkline_eel' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 14 where fish_id = 'silver_scale' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 14) where r.ingredients ? 'silver_scale' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 40 where fish_id = 'well_blindfish' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 40) where r.ingredients ? 'well_blindfish' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 38 where fish_id = 'bronze_catfish' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 38) where r.ingredients ? 'bronze_catfish' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 44 where fish_id = 'cheong_carp' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 44) where r.ingredients ? 'cheong_carp' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 45 where fish_id = 'burrow_hagfish' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 45) where r.ingredients ? 'burrow_hagfish' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 36 where fish_id = 'lenok' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 36) where r.ingredients ? 'lenok' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 30 where fish_id = 'reed_crucian' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 30) where r.ingredients ? 'reed_crucian' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 30 where fish_id = 'inkdot_bitterling' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 30) where r.ingredients ? 'inkdot_bitterling' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 32 where fish_id = 'dace' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 32) where r.ingredients ? 'dace' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 34 where fish_id = 'bullhead' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 34) where r.ingredients ? 'bullhead' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 32 where fish_id = 'jack_mackerel' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 32) where r.ingredients ? 'jack_mackerel' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 34 where fish_id = 'sea_eel' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 34) where r.ingredients ? 'sea_eel' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 32 where fish_id = 'ash_lanternfish' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 32) where r.ingredients ? 'ash_lanternfish' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 36 where fish_id = 'stone_goby' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 36) where r.ingredients ? 'stone_goby' and r.output_item <> 'fish_fillet';

update public.world_fish_species set min_level = 38 where fish_id = 'sluice_carp' and not named;

update public.world_crafting_recipes r set minimum_level = greatest(r.minimum_level, 38) where r.ingredients ? 'sluice_carp' and r.output_item <> 'fish_fillet';

do $$ declare x record; n int; begin
  for x in select s.realm, s.habitat, count(distinct s.rarity) filter (where not coalesce(s.named, false)) as k from public.world_fish_species s where s.active group by 1, 2 loop
    if x.k < 5 then raise exception '등급이 모자란 물: % %', x.realm, x.habitat; end if;
  end loop;
  select count(*) into n from public.world_fish_species s where s.active and not exists (select 1 from public.world_crafting_recipes r where r.ingredients ? s.fish_id);
  if n > 0 then raise exception '제작법에 안 쓰이는 어종 %', n; end if;
  select count(*) into n from public.world_fish_grounds g where not exists (select 1 from public.world_fish_pool(g.region_id, g.habitat));
  if n > 0 then raise exception '비는 낚시터 %', n; end if;
  for x in select g.region_id, g.habitat, r.min_level lv from public.world_fish_grounds g join public.world_map_regions r on r.region_id = g.region_id
            where r.min_level >= 36 and coalesce(public.world_region_realm(g.region_id), 'main') = 'main' loop
    select count(distinct s.rarity) into n from public.world_fish_pool(x.region_id, x.habitat) p(fid) join public.world_fish_species s on s.fish_id = p.fid
     where not s.named and s.min_level between x.lv - 10 and x.lv;
    if n < 5 then raise exception '높은 낚시터 등급 모자람: % % (%)', x.region_id, x.habitat, n; end if;
  end loop;
end $$;

update public.world_patch_notes set body = body || $pn$
- [낚시] 본토 낚시터에서는 본토 물고기만, 건넛누리 낚시터에서는 건넛누리 물고기만 낚입니다.
- [낚시] 낚시터마다 그 낚시터 레벨에 맞는 물고기가 나옵니다(낚시터 레벨부터 10 아래까지). 레벨이 높아도 낮은 낚시터에서 낮은 물고기를 노릴 수 있고, 어느 낚시터에서나 범품부터 신품까지 모든 등급이 나옵니다.
- [낚시] 본토 물고기 레벨을 낚시터에 맞게 다시 매겼습니다. Lv30~48 본토 낚시터(귀허도·묵적 봉쇄령·등도 옛터)에서도 그 레벨의 물고기가 낚입니다. 레벨이 오른 물고기로 만드는 제작법은 물고기 레벨에 맞춰 올렸습니다(같은 물건을 다른 재료로 만드는 제작법은 그대로).
- [낚시] 등급마다 낚이는 몫을 정해 두어, 그 물에 사는 물고기가 많아도 범품·양품이 묻히지 않습니다. 시간대·날씨가 맞는 물고기는 지금처럼 더 잘 뭅니다.
- [낚시] 새 물고기 39종이 들어왔습니다(본토 24 · 건넛누리 15). 이미 있는 요리·기름·약·비늘·어항·수조·낚싯대를 새 물고기로도 만드는 제작법이 함께 생겼습니다.
- [낚시] 건넛누리 진품 여섯은 이제 시간대나 날씨 가운데 하나만 맞으면 잘 뭅니다.
- [낚시] 도감에서 물고기마다 사는 낚시터가 보입니다.
- [권역 인연] 빨간 점이 뜨면 어느 권역의 어느 칸(이야기·의뢰판)인지, 어느 의뢰인지 함께 보입니다.
$pn$ where note_id = '4.0.0';


insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261204020000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
