create or replace function public.yh_bot_role(j text) returns text language sql immutable as $f$
  select case when j in ('artificer', 'bloodknight') then 'tank' when j in ('medic', 'formation') then 'heal' else 'dps' end
$f$;

create or replace function public.yh_bot_score(j text, s jsonb) returns numeric language sql immutable as $f$
  select case public.yh_bot_role(j)
    when 'tank' then coalesce((s->>'reduction_pct')::numeric, 0) * 4 + coalesce((s->>'presence')::numeric, 0) * 0.5 + coalesce((s->>'defense')::numeric, 0) * 0.3 + coalesce((s->>'attack')::numeric, 0) * 0.2
    when 'heal' then coalesce((s->>'attack')::numeric, 0) + coalesce((s->>'crit_pct')::numeric, 0) * 2 + coalesce((s->>'reduction_pct')::numeric, 0) * 3 + coalesce((s->>'evasion_pct')::numeric, 0) * 2 - coalesce((s->>'presence')::numeric, 0)
    else coalesce((s->>'attack')::numeric, 0) + coalesce((s->>'crit_pct')::numeric, 0) * 2 + coalesce((s->>'evasion_pct')::numeric, 0) + coalesce((s->>'reduction_pct')::numeric, 0) - coalesce((s->>'presence')::numeric, 0) end
$f$;

create or replace function public.yh_bot_equip(u uuid, it text) returns boolean language plpgsql as $f$
begin
  perform set_config('request.jwt.claim.sub', u::text, true);
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  delete from public.world_active_encounters where owner_id = u;
  update public.world_characters set inventory = jsonb_set(coalesce(inventory, '{}'), array[it], to_jsonb(greatest(1, coalesce((inventory ->> it)::int, 0)))) where owner_id = u;
  perform public.world_equip_item(it);
  return true;
exception when others then raise notice 'equip % %: %', u, it, sqlerrm; return false;
end $f$;

