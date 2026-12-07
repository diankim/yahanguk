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

create or replace function public.world_trade_mate_cargo(p_uid uuid, p_port text)
 returns text language plpgsql stable security definer set search_path to 'pg_catalog', 'public' as $f$
declare s public.world_ships%rowtype;
begin
  select * into s from public.world_ships where owner_id = p_uid;
  if not found then return '내 배가 없어 짐 없이 사람만 탑니다.'; end if;
  if s.status <> 'docked' then return '내 배가 물길에 나가 있어 짐은 따라가지 않습니다.'; end if;
  if s.port_id is distinct from p_port then
    return '내 배는 ' || coalesce(public.world_trade_port(s.port_id) ->> 'name', '다른 항구') || '에 대 있어 짐은 따라가지 않습니다.'; end if;
  if s.durability <= 0 then return '내 배가 부서져 짐은 따라가지 않습니다.'; end if;
  return null;
end $f$;
revoke all on function public.world_trade_mate_cargo(uuid, text) from public, anon, authenticated;

select pg_temp.yh_fix('world_trade_sail(text, text, text, boolean)', array[
  $a$|| coalesce(' 덤: ' || (r -> 'bonus' -> p_bonus ->> 'name') || '.', ''),
            jsonb_build_object('voyage_id', vid, 'to', p_to, 'bonus', p_bonus, 'ends', ends));$a$,
  $a$|| coalesce(' 덤: ' || (r -> 'bonus' -> p_bonus ->> 'name') || '.', '')
              || coalesce(' ' || public.world_trade_mate_cargo(u, here), ''),
            jsonb_build_object('voyage_id', vid, 'to', p_to, 'bonus', p_bonus, 'ends', ends, 'cargo', public.world_trade_mate_cargo(u, here)));$a$]);

select pg_temp.yh_fix('world_trade_brief(uuid)', array[
  $a$select coalesce(jsonb_agg(public.world_trade_voyage_view(b.voyage_id)), '[]'::jsonb) into inv$a$,
  $a$select coalesce(jsonb_agg(public.world_trade_voyage_view(b.voyage_id) || jsonb_build_object('cargo', public.world_trade_mate_cargo(p_uid, v.from_port))), '[]'::jsonb) into inv$a$]);

update public.world_item_catalog i set tradeable = false
 where i.tradeable and (i.item_id in (select x.item_id from public.world_item_catalog x where x.category in ('weapon', 'armor') and x.base_item_id is null and x.minimum_level >= 42
          and not exists (select 1 from public.world_crafting_recipes c where c.output_item = x.item_id) and not exists (select 1 from public.world_gear_drops d where d.item_id = x.item_id))
    or i.base_item_id in (select x.item_id from public.world_item_catalog x where x.category in ('weapon', 'armor') and x.base_item_id is null and x.minimum_level >= 42
          and not exists (select 1 from public.world_crafting_recipes c where c.output_item = x.item_id) and not exists (select 1 from public.world_gear_drops d where d.item_id = x.item_id)));

do $$ begin
execute replace(pg_get_functiondef('public.world_contrib_rules()'::regprocedure), '"tamer": 0.76', '"tamer": 0.95');
execute replace(pg_get_functiondef('public.world_tourney_rules()'::regprocedure), '"pierce_keep": 0.5', '"pierce_keep": 1');
execute replace(replace(pg_get_functiondef('public.world_job_skill_rules()'::regprocedure), '"duel": {"mul": 1.4, "kind": "pierce"}', '"duel": {"mul": 2.0, "kind": "pierce"}'), '"duel": {"n": 1, "mul": 1.4, "kind": "pierce"}', '"duel": {"n": 1, "mul": 2.0, "kind": "pierce"}');
end $$;

do $$ declare r jsonb := public.world_tourney_rules(); d text := pg_get_functiondef('public.world_duel_run'::regproc);
begin
  r := r || jsonb_build_object('init', jsonb_build_object('k', 0.0012, 'cap', 0.1), 'job', jsonb_build_object(
    'medic', jsonb_build_object('dealt', 1.10, 'taken', 1.0), 'scout', jsonb_build_object('dealt', 1.13, 'taken', 1.0),
    'tamer', jsonb_build_object('dealt', 0.91, 'taken', 1.0), 'analyst', jsonb_build_object('dealt', 1.03, 'taken', 1.0),
    'exorcist', jsonb_build_object('dealt', 1.08, 'taken', 1.0), 'spearman', jsonb_build_object('dealt', 1.06, 'taken', 1.0),
    'artificer', jsonb_build_object('dealt', 1.10, 'taken', 1.03), 'formation', jsonb_build_object('dealt', 1.18, 'taken', 1.0),
    'sealmaster', jsonb_build_object('dealt', 1.10, 'taken', 1.03), 'bloodknight', jsonb_build_object('dealt', 1.05, 'taken', 0.92)));
  execute format('create or replace function public.world_tourney_rules() returns jsonb language plpgsql immutable set search_path to ''pg_catalog, public'' as $f$ begin return (%L)::jsonb; end $f$', r::text);
  if position('{init,cap}' in d) = 0 then
    if (select count(*) from regexp_matches(d, '  <<duel>>\n  for x in 1\.\.maxx loop\n    lastx := x;\n', 'g')) <> 1 then raise exception 'world_duel_run pattern'; end if;
    execute replace(d, E'  <<duel>>\n  for x in 1..maxx loop\n    lastx := x;\n',
      E'  <<duel>>\n  for x in 1..maxx loop\n    lastx := x;\n    select array_agg(o order by random() + least(coalesce((tr #>> ''{init,cap}'')::numeric, 0.1), agi[o] * coalesce((tr #>> ''{init,k}'')::numeric, 0.0012)) desc) into ord from generate_series(1, n) o;\n');
  end if;
end $$;

with h as (select '## ' || to_char(now() at time zone 'Asia/Seoul', 'FMMM"월" FMDD"일" 업데이트') as t)
update public.world_patch_notes set body = rtrim(body, E'\n')
  || case when position(E'\n' || h.t || E'\n' in body) > 0 then '' else E'\n\n' || h.t end
  || E'\n- [교역선] 파티원이 함께 타자는 요청을 받을 때, 내 배가 그 항구에 대 있지 않거나 부서져 있으면 「내 배는 ○○에 대 있어 짐은 따라가지 않습니다」처럼 알려 줍니다. 함께 탄 동료의 짐은 그 동료의 배가 같은 항구에 대 있을 때만 끌배로 따라갑니다.'
  || E'\n- [명장 장신구] 명소 효과 정비로 효과가 바뀐 명초 관모·명초 미투리·등불 서린 명초 관·밤 명소 노리개·명목 가죽 부적낭은 제보·소감으로 신청하면, 같은 명소 효과의 장신구(명초 탈·등불 서린 명초 탈·명초 향낭 노리개)로 물품마다 한 번 맞바꿔 드립니다. 우수품은 우수품으로 바꿉니다.'
  || E'\n- [봉인된 보따리] 명소 효과 정비로 거둬들인 명장 무기·방어구가 봉인된 보따리에서 나오던 것을 고쳤습니다. 이미 받은 것은 같은 단계·같은 재료의 명장 장신구로 바꿔 드렸습니다.'
  || E'\n- [비무] 관통 찌르기·파갑참은 비무에서 상대 방어를 무시하지 않고, 대신 피해가 ×2.0입니다(퇴마관 몰아치기와 같은 세기).'
  || E'\n- [비무] 합마다 누가 먼저 칠지 새로 정합니다. 민첩이 높으면 먼저 칠 가능성이 조금 높지만, 늘 먼저 치지는 않습니다.'
  || E'\n- [비무] 직업 보정을 직업끼리 고르게 다시 맞췄습니다. 같은 수치라면 어느 직업끼리 붙어도 승률이 반반에 가깝고, 장비·능력치 차이로 조금씩 갈립니다.'
  || E'\n- [기여도] 조련사의 기여도 직업 보정을 0.76에서 0.95로 올렸습니다.\n'
from h where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261207210000', now())
  on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
