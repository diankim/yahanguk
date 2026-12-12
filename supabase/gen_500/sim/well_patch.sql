do $$ declare d text; begin
  d := pg_get_functiondef('public.world_guard_repeat_farming()'::regprocedure);
  if position('yh.sim' in d) = 0 then
    d := replace(d, 'IF new.actor_id IS NULL THEN RETURN new; END IF;', 'IF new.actor_id IS NULL OR coalesce(current_setting(''yh.sim'', true), '''') = ''1'' THEN RETURN new; END IF;');
    execute d;
  end if;
end $$;
