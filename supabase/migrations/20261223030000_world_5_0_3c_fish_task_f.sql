do $$
declare d text := pg_get_functiondef('public.world_task_row'::regproc);
begin
  if position('''f'', p_task -> ''f'',' in d) = 0 then
    execute replace(d, '''items'', p_task -> ''items'',', '''items'', p_task -> ''items'', ''f'', p_task -> ''f'',');
  end if;
end $$;
