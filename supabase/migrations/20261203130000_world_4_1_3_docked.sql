create or replace function pg_temp.yh_fixn(p_name text, p_pairs text[], p_counts int[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> coalesce(p_counts[i], 1) then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;

create index if not exists idx_world_ships_docked on public.world_ships (port_id) where status = 'docked';

select pg_temp.yh_fixn('world_trade_view', array[
  '''seen'', seen_all, ''mates'', mates);',
  '''seen'', seen_all, ''mates'', mates,
    ''docked'', case when here is not null then (select coalesce(jsonb_agg(jsonb_build_object(''owner'', d.owner_id, ''captain'', d.captain, ''name'', d.name, ''tier'', d.tier, ''view'', d.vw)
        order by d.vw desc, d.tier desc, d.updated_at desc), ''[]''::jsonb)
      from (select s.owner_id, ch.character_name as captain, s.name, s.tier, s.updated_at, public.world_cabin_can_view(uid, s.owner_id) and public.world_cabin_size(s.owner_id) > 0 as vw
              from public.world_ships s join public.world_characters ch on ch.owner_id = s.owner_id
             where s.port_id = here and s.status = ''docked'' and s.owner_id <> uid and not public.world_staff_hidden(s.owner_id)
             order by s.tier desc, s.updated_at desc limit 30) d) end);'
], array[1]);

update public.world_patch_notes set body = body || $pn$
- [교역선] 항구 화면에 「이 항구에 대 있는 배」가 생겼습니다. 같은 항구에 대 있는 다른 조사원의 배와 선장을 보고, 같은 파티원의 배는 바로 객실을 구경할 수 있습니다.
$pn$ where note_id = '4.0.0';

insert into public.world_app_meta(key, value, changed_at) values ('db_version', '20261203130000', now())
on conflict (key) do update set value = excluded.value, changed_at = excluded.changed_at;
