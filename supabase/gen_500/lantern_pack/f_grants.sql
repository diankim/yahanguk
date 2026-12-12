do $g$
declare f text; x text;
begin
  foreach f in array array['public.world_mentor_gift_give(bigint)', 'public.world_mentor_gift_buy(text)', 'public.world_mentor_gift_tick()', 'public.world_mentor_gift_view(uuid)', 'public.world_mentor_rules()'] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    for x in select rolname from pg_roles where rolname like 'fn\_owner%' or rolname = 'service_role' loop
      execute format('grant execute on function %s to %I', f, x);
    end loop;
  end loop;
  grant execute on function public.world_mentor_gift_buy(text) to authenticated;
end $g$;
