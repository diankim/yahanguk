do $f$
declare src text; i int;
  pa text[] := array[
$a1$declare t text; d jsonb; g timestamptz; e int; b jsonb; k int; st jsonb; rg text;
$a1$,
$a2$  d := public.world_domain_rules() -> t -> 'fx';
  if d is null then return null; end if;
  if coalesce((d ->> 'white_night')::boolean, false) and (public.world_weak_safe(rg) or public.world_deungdo_night(p_uid, rg)) then return null; end if;
$a2$,
$a3$  b := d -> 'blur';
$a3$];
  pb text[] := array[
$b1$declare t text; d jsonb; g timestamptz; e int; b jsonb; k int; st jsonb; rg text; r jsonb; sx jsonb; sk int; sg int;
$b1$,
$b2$  r := public.world_domain_rules() -> t;
  d := r -> 'fx';
  if d is null then return null; end if;
  if (coalesce((d ->> 'white_night')::boolean, false) or coalesce((d ->> 'weak_safe_off')::boolean, false)) and public.world_weak_safe(rg) then return null; end if;
  if r ? 'night' and public.world_deungdo_night(p_uid, rg) then return null; end if;
  if d ? 'lift_quest' and public.world_quest_gate_reached(p_uid, d ->> 'lift_quest') then return null; end if;
  sx := d -> 'steps';
  if sx is not null then
    sk := 0;
    while sk < jsonb_array_length(sx) and public.world_quest_gate_reached(p_uid, sx -> sk ->> 'until') loop sk := sk + 1; end loop;
    if sk >= jsonb_array_length(sx) then return null; end if;
  end if;
$b2$,
$b3$  if sx is not null then
    sg := sk + case when g is not null then coalesce((d ->> 'guard_step')::int, 1) else 0 end;
    d := d || jsonb_build_object('stage', sk + 1, 'stage_name', sx -> sk ->> 'name',
      'effects', case when sg < jsonb_array_length(sx) then coalesce(sx -> sg -> 'effects', '{}'::jsonb) else '{}'::jsonb end,
      'guarded_off', g is not null and sg >= jsonb_array_length(sx));
  end if;
  b := d -> 'blur';
$b3$];
begin
  src := pg_get_functiondef('public.world_domain_fx(uuid)'::regprocedure);
  for i in 1 .. array_length(pa, 1) loop
    if (length(src) - length(replace(src, pa[i], ''))) / length(pa[i]) <> 1 then raise exception 'domain_fx %', i; end if;
    src := replace(src, pa[i], pb[i]);
  end loop;
  execute src;
end $f$;

do $$ begin
  if position('lift_quest' in pg_get_functiondef('public.world_domain_fx(uuid)'::regprocedure)) = 0 then raise exception 'domain_fx not patched'; end if;
  if exists (select 1 from jsonb_each(public.world_domain_rules()) e(k, v) where k <> 'deungdo' and v ? 'night') then raise exception 'night key outside deungdo'; end if;
end $$;
