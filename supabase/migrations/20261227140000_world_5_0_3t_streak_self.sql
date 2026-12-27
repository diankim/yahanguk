do $$ declare d text := pg_get_functiondef('public.world_tourney_duel'::regproc); a text; b text;
begin
  a := 'jsonb_object_agg(u, (select max(public.world_tourney_streak(m, t.mode, t.starts_at)) from public.world_tourney_entries e, unnest(e.members) m where e.t_id = p_t and u = any (e.members)))';
  b := 'jsonb_object_agg(u, public.world_tourney_streak(u, t.mode, t.starts_at))';
  if position(a in d) = 0 then raise exception 'tourney_duel streak pattern'; end if;
  execute replace(d, a, b);
end $$;
update public.world_patch_notes set body = replace(body, '- [비무] 팀전에서는 두 사람 가운데 무게가 높은 쪽을 짝도 함께 집니다.', '- [비무] 무게는 우승한 사람에게 붙어, 팀전에서 누구와 짝을 지어도 그 사람만 무게를 집니다.')
 where note_id = '5.0.0' and position('- [비무] 팀전에서는 두 사람 가운데 무게가 높은 쪽을 짝도 함께 집니다.' in body) > 0;
do $$ begin if not exists (select 1 from public.world_patch_notes where note_id = '5.0.0' and position('그 사람만 무게를 집니다.' in body) > 0) then raise exception 'note'; end if; end $$;
update public.world_app_meta set value = '20261227140000' where key = 'db_version';
