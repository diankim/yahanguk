do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_well_hook(uuid,uuid,text,jsonb)'::regprocedure);
  a := E'collapse_every'')::int end)),\n        ''can_call'', true';
  b := E'collapse_every'')::int end))\n          || case when ''tide'' = any(mon) and shown and not coalesce((mw -> ''arm'' ->> ''stake'')::boolean, false) and p_uid = (select pm.owner_id from public.world_pfight_members pm, public.world_pfights x where x.fight_id = p_fight and pm.fight_id = p_fight and pm.out_reason is null and ((select count(*) from public.world_pfight_members q where q.fight_id = p_fight and q.out_reason is null) > 1 or x.round % 2 = 1) order by md5(rid::text || x.round || pm.owner_id::text) limit 1)\n            then jsonb_build_array(jsonb_build_object(''k'', ''tide'', ''text'', ''이번 라운드에 밀물에 밀린다 — 「공격」·「기술」·「물품」은 방어로 바뀐다.'')) else ''[]''::jsonb end,\n        ''can_call'', true';
  if position(a in src) = 0 then raise exception 'well_tide a'; end if;
  src := replace(src, a, b);
  execute src;
end $f$;
