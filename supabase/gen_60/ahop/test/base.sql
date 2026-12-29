create table public.world_map_regions(region_id text primary key, territory_id text);
create table public.world_characters(owner_id uuid primary key, location jsonb, erosion int);
create table public.world_character_statuses(owner_id uuid, status_key text, expires_at timestamptz);
create table public.world_quest_progress(owner_id uuid, quest_id text, step int, done_at timestamptz);
create table public.yh_done(owner_id uuid, quest_id text);
create function public.world_region_at(p jsonb) returns public.world_map_regions language sql stable as $$ select r from public.world_map_regions r where r.region_id = p->>'r' $$;
create function public.world_quest_done(p_uid uuid, q text) returns boolean language sql stable as $$ select exists(select 1 from public.yh_done d where d.owner_id=p_uid and d.quest_id=q) $$;
create function public.world_weak_safe_rules() returns jsonb language sql immutable as $$ select '["banyo_village","deungdo_landing","lamp_rest","mukchang_ferry","nk_isle","ah_mill"]'::jsonb $$;
CREATE OR REPLACE FUNCTION public.world_weak_safe(p_region text) RETURNS boolean LANGUAGE sql IMMUTABLE AS $function$ select coalesce(public.world_weak_safe_rules() ? p_region, false) $function$;
CREATE OR REPLACE FUNCTION public.world_name_blur_k(p_er integer, p_blur jsonb, p_guard boolean) RETURNS integer LANGUAGE sql IMMUTABLE AS $function$
  select greatest(0, (select count(*)::int from jsonb_array_elements(p_blur -> 'stages') x where coalesce(p_er, 0) >= (x ->> 'er')::int)
    - case when p_guard then coalesce((p_blur ->> 'guard_step')::int, 1) else 0 end)
$function$;
CREATE OR REPLACE FUNCTION public.world_deungdo_night(p_uid uuid, p_region text) RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO 'pg_catalog', 'public' AS $function$
declare q text;
begin
  q := (select public.world_domain_rules() -> r.territory_id -> 'night' ->> p_region from public.world_map_regions r where r.region_id = p_region);
  if q is null then return false; end if;
  return public.world_quest_done(p_uid, q);
end $function$;
CREATE OR REPLACE FUNCTION public.world_quest_gate_reached(p_uid uuid, p_q text) RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO 'pg_catalog', 'public' AS $function$
declare q text := p_q; n int;
begin
  if p_q is null then return true; end if;
  if p_uid is null then return false; end if;
  if left(p_q, 1) = '+' then
    q := substr(p_q, 2);
    return exists (select 1 from public.world_quest_progress p where p.owner_id = p_uid and p.quest_id = q) or public.world_quest_done(p_uid, q);
  end if;
  if position(':' in p_q) > 0 then
    q := split_part(p_q, ':', 1);
    n := split_part(p_q, ':', 2)::int;
    return exists (select 1 from public.world_quest_progress p where p.owner_id = p_uid and p.quest_id = q and (p.step >= n or p.done_at is not null)) or public.world_quest_done(p_uid, q);
  end if;
  return public.world_quest_done(p_uid, q);
end $function$;
CREATE OR REPLACE FUNCTION public.world_domain_fx(p_uid uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
#variable_conflict use_column
declare t text; d jsonb; g timestamptz; e int; b jsonb; k int; st jsonb; rg text;
begin
  select (public.world_region_at(c.location)).territory_id, (public.world_region_at(c.location)).region_id, coalesce(c.erosion, 0) into t, rg, e from public.world_characters c where c.owner_id = p_uid;
  d := public.world_domain_rules() -> t -> 'fx';
  if d is null then return null; end if;
  if coalesce((d ->> 'white_night')::boolean, false) and (public.world_weak_safe(rg) or public.world_deungdo_night(p_uid, rg)) then return null; end if;
  select max(s.expires_at) into g from public.world_character_statuses s
   where s.owner_id = p_uid and s.expires_at > now() and s.status_key in (select jsonb_array_elements_text(coalesce(d -> 'guard', '[]'::jsonb)));
  if coalesce((d ->> 'white_night')::boolean, false) and g is not null then d := d || jsonb_build_object('effects', '{}'::jsonb); end if;
  b := d -> 'blur';
  if b is not null then
    if g is not null and public.world_name_blur_k(e, b, false) = 0 then d := d || jsonb_build_object('effects', '{}'::jsonb); end if;
    k := public.world_name_blur_k(e, b, g is not null);
    if k > 0 then
      st := b -> 'stages' -> (k - 1);
      d := d || jsonb_build_object('effects', st -> 'effects', 'stage_name', st ->> 'name');
    end if;
    d := d || jsonb_build_object('stage', k, 'strokes_left', greatest(0, (b ->> 'strokes')::int - k * (b ->> 'strokes')::int / greatest(1, jsonb_array_length(b -> 'stages'))));
  end if;
  return d || jsonb_build_object('territory', t, 'guard_until', g);
end $function$;
