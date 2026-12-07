do $$ declare d text := pg_get_functiondef('public.world_map_static_rows(text[])'::regprocedure);
begin
  if position('monster_id collate "C"' in d) = 0 then
    if (length(d) - length(replace(d, 'order by m.min_level)', ''))) / length('order by m.min_level)') <> 1 then raise exception 'world_map_static_rows 모양이 예상과 다릅니다'; end if;
    execute replace(d, 'order by m.min_level)', 'order by m.min_level, m.monster_id collate "C")');
  end if;
end $$;
