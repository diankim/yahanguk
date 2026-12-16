create or replace function public.world_flow_rules() returns jsonb language plpgsql immutable set search_path to 'pg_catalog', 'public' as $f$
begin return '{"item": "flow_essence", "p": {"normal": 0, "elite": 0.3, "guardian": 1}}'::jsonb; end $f$;
create or replace function public.world_flow_ok(p_item text, p_rank text) returns boolean language plpgsql volatile set search_path to 'pg_catalog', 'public' as $f$
declare r jsonb := public.world_flow_rules();
begin
  if p_item is distinct from r ->> 'item' then return true; end if;
  return random() < coalesce((r -> 'p' ->> coalesce(p_rank, 'normal'))::numeric, 0);
end $f$;
revoke all on function public.world_flow_rules() from public, anon, authenticated;
revoke all on function public.world_flow_ok(text, text) from public, anon, authenticated;
grant execute on function public.world_flow_rules() to fn_owner_field;
grant execute on function public.world_flow_ok(text, text) to fn_owner_field;
select pg_temp.yh_fix_all('public.world_battle_action(text,text)'::regprocedure,
  $o$AND NOT public.world_food_is_meat(k) THEN$o$,
  $n$AND NOT public.world_food_is_meat(k) AND public.world_flow_ok(k, a.rank) THEN$n$, 1);
select pg_temp.yh_fix_all('public.world_event_char_apply()'::regprocedure,
  $o$      else 'monster_core' end end;
  end if;$o$,
  $n$      else 'monster_core' end end;
    if not public.world_flow_ok(rare, p ->> 'rank') then rare := null; end if;
  end if;$n$, 1);
