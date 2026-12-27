do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_furn_layout(jsonb,jsonb,text,text,integer,integer,text,integer,integer)'::regprocedure);
  a := E'    if gx < 0 or gy < 0 or gx + w > p_sz or gy + dd > p_sz then raise exception ''방 밖으로 나간 가구가 있습니다.''; end if;\n';
  b := E'    if ft is null then\n'
    || E'      if gx < 0 or gy < 0 or gx + w > p_sz or gy + dd > p_sz then raise exception ''방 밖으로 나간 가구가 있습니다.''; end if;\n'
    || E'    elsif exists (select 1 from unnest(ft) c where gx + split_part(c, '':'', 1)::int not between 0 and p_sz - 1 or gy + split_part(c, '':'', 2)::int not between 0 and p_sz - 1) then\n'
    || E'      raise exception ''방 밖으로 나간 가구가 있습니다.'';\n'
    || E'    end if;\n';
  if position(a in src) = 0 then raise exception 'foot_edge a'; end if;
  src := replace(src, a, b);
  execute src;
end $f$;
