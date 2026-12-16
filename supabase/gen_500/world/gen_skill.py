import json
J = lambda o: '$J$' + json.dumps(o, ensure_ascii=False, separators=(',', ':')) + '$J$::jsonb'
CAP = 55
S = [
    ('melee', '태산부동', {'damage_pct': 2, 'incoming_damage_pct': -3}, '받는 피해 −3% · 근접 피해 +2%.'),
    ('bloodcraft', '혈갑', {'damage_pct': 3, 'incoming_damage_pct': -2}, '받는 피해 −2% · 근접 피해 +3%.'),
    ('spear', '일창관천', {'damage_pct': 3, 'crit_pct': 2}, '근접 피해 +3% · 치명타 +2%.'),
    ('dagger', '무영', {'damage_pct': 3, 'crit_pct': 2}, '근접 피해 +3% · 치명타 +2%.'),
    ('ranged', '관일', {'damage_pct': 3, 'crit_pct': 2}, '원거리 피해 +3% · 치명타 +2%.'),
    ('taming', '일심동체', {'damage_pct': 2, 'pet_pct': 5}, '원거리 피해 +2% · 동무 피해 +5%.'),
    ('exorcism', '파사현정', {'damage_pct': 3, 'crit_pct': 2}, '술법 피해 +3% · 치명타 +2%.'),
    ('sealing', '봉천', {'damage_pct': 3, 'crit_pct': 2}, '술법 피해 +3% · 치명타 +2%.'),
    ('medicine', '인술', {'healing_pct': 4, 'damage_pct': 2}, '회복량 +4% · 술법 피해 +2%.'),
    ('formation', '팔문금쇄', {'shield_pct': 3, 'damage_pct': 2}, '보호막 세기 +3% · 술법 피해 +2%.'),
    ('analysis', '통견', {'crit_pct': 2, 'rare_loot_pct': 2}, '치명타 +2% · 희귀품 +2%.'),
    ('guarding', '반석', {'incoming_damage_pct': -3}, '받는 피해 −3%.'),
    ('first_aid', '구명', {'healing_pct': 5}, '회복량 +5%.'),
    ('foraging', '산천 명장', {'gather_qty_pct': 4}, '채집 채집량 +4%.'),
    ('mining', '광맥 명장', {'gather_qty_pct': 4}, '채광 채집량 +4%.'),
    ('fishing', '바다 명장', {'fish_bite_pct': 2, 'fish_size_pct': 2}, '입질 +2%p · 물고기 크기 +2%.'),
    ('tracking', '길눈 명장', {'clue_bonus_pct': 3, 'search_find_pct': 3}, '단서 발견 +3% · 길·채집터 찾기 +3%.'),
    ('smithing', '쇠의 마음', {'craft_quality': 3}, '단조 제작 품질 +3.'),
    ('carpentry', '나뭇결', {'craft_quality': 3}, '목공 제작 품질 +3.'),
    ('artifice', '신기', {'craft_quality': 3}, '법구 공예 제작 품질 +3.'),
    ('wardcraft', '부적 결', {'craft_quality': 3}, '봉인 공예 제작 품질 +3.'),
    ('weaving', '올 고르기', {'craft_quality': 3}, '직조 제작 품질 +3.'),
    ('leatherwork', '가죽결', {'craft_quality': 3}, '가죽 공예 제작 품질 +3.'),
    ('alchemy', '단약', {'craft_quality': 3}, '연금 제작 품질 +3.'),
    ('cooking', '간 맞춤', {'craft_quality': 3}, '요리 품질 +3.'),
]
rows = [dict(skill_id=f'{c}_t55', skill_name=n, category=c, description=d, passive_effect=e) for c, n, e, d in S]
SQL = [f"""insert into public.world_skill_catalog(skill_id, skill_name, category, description, passive_effect, unlock_rank, slot)
select x.skill_id, x.skill_name, x.category, x.description, x.passive_effect, {CAP}, 'base'
  from jsonb_to_recordset({J(rows)}) as x(skill_id text, skill_name text, category text, description text, passive_effect jsonb)
on conflict (skill_id) do update set skill_name = excluded.skill_name, description = excluded.description, passive_effect = excluded.passive_effect, unlock_rank = excluded.unlock_rank;
update public.world_skill_catalog t set description = '갈무리 · 앞서 익힌 기본 기술의 효과가 모두 10% 강해집니다.', passive_effect = coalesce(g.fx, '{{}}'::jsonb)
  from (select b.category, jsonb_object_agg(b.k, b.v) fx
          from (select s.category, e.key k, round(sum(e.value::numeric) * 0.1, 1) v
                  from public.world_skill_catalog s, jsonb_each_text(s.passive_effect) e
                 where s.slot = 'base' and s.unlock_rank < {CAP} and e.value ~ '^-?[0-9.]+$'
                 group by 1, 2) b where b.v <> 0 group by 1) g
 where t.skill_id = g.category || '_t{CAP}';
select pg_temp.yh_fix_all('public.world_craft_item(text)'::regprocedure, 'least(40, public.world_line_base(', 'least(44, public.world_line_base(', 1);
select pg_temp.yh_fix_all('public.world_skill_line_rank(integer)'::regprocedure, 'generate_series(30, 50)', 'generate_series(30, {CAP})', 1);
select pg_temp.yh_fix_all('public.world_skill_add(jsonb,text,integer,jsonb)'::regprocedure, 'least(50, ', 'least({CAP}, ', 1);
create or replace function public.world_explore_find_pct(p_uid uuid)
 returns numeric language plpgsql stable security definer set search_path to ''
as $function$
#variable_conflict use_column
begin
  return coalesce((select max((i.equipment_traits ->> 'search_find_pct')::numeric
      * case when public.world_item_max_durability(e.item_id) is null then 1
             when coalesce(dd.durability, public.world_item_max_durability(e.item_id)) * 4 < public.world_item_max_durability(e.item_id) then 0.8 else 1 end)
    from public.world_character_equipment e join public.world_item_catalog i on i.item_id = e.item_id
    left join public.world_item_durability dd on dd.owner_id = e.owner_id and dd.item_id = e.item_id
   where e.owner_id = p_uid and e.slot = 'explore' and coalesce(dd.durability, 1) > 0), 0)
    + coalesce((select sum((sk.passive_effect ->> 'search_find_pct')::numeric)
        from public.world_skill_catalog sk join public.world_characters c on c.owner_id = p_uid
        left join public.world_skill_picks pk on pk.owner_id = p_uid
       where sk.passive_effect ? 'search_find_pct'
         and public.world_skill_has(c.skill_progress, coalesce(pk.picks, '{{}}'::jsonb), sk.category, sk.unlock_rank, sk.slot, sk.requires)), 0);
end
$function$;
do $c$ begin
  if public.world_skill_line_rank(public.world_skill_line_xp({CAP})) <> {CAP} then raise exception '기술 {CAP} 셈이 어긋남'; end if;
  if public.world_skill_line_rank(999999) <> {CAP} then raise exception '기술 상한이 {CAP}이 아님'; end if;
end $c$;"""]
