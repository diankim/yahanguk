do $$ declare d text := pg_get_functiondef('public.world_kin_ctx'::regproc); a text; b text;
begin
  if position('''heavies''' in d) = 0 then
    a := $a$  heavy := case when exists (select 1 from public.world_character_statuses s where s.owner_id = p_uid and s.status_key = 'yohwa') then 'me_yohwa'
                when er >= 80 then 'me_erosion_80'
                when c.downed_at is null and exists (select 1 from public.world_events e where e.actor_id = p_uid and e.event_type = 'downed'
                       and (e.created_at at time zone 'Asia/Seoul')::date = today) then 'me_rescued'
                when coalesce(c.health, 100) < 35 then 'me_hp_low' end;$a$;
    b := $b$  heavies := array_remove(array[
    case when c.downed_at is null and exists (select 1 from public.world_events e where e.actor_id = p_uid and e.event_type = 'downed'
           and (e.created_at at time zone 'Asia/Seoul')::date = today) then 'me_rescued' end,
    case when exists (select 1 from public.world_character_statuses s where s.owner_id = p_uid and s.status_key = 'yohwa') then 'me_yohwa' end,
    case when er >= 80 then 'me_erosion_80' end,
    case when coalesce(c.health, 100) < 35 then 'me_hp_low' end], null);
  heavy := heavies[1];$b$;
    if (length(d) - length(replace(d, a, ''))) / length(a) <> 1 then raise exception 'world_kin_ctx 모양이 예상과 다릅니다(heavy)'; end if;
    d := replace(d, a, b);
    a := 'terr text; heavy text;';
    if position(a in d) = 0 then raise exception 'world_kin_ctx 모양이 예상과 다릅니다(declare)'; end if;
    d := replace(d, a, 'terr text; heavy text; heavies text[];');
    a := $a$'heavy', heavy, 'light', light,$a$;
    if position(a in d) = 0 then raise exception 'world_kin_ctx 모양이 예상과 다릅니다(return)'; end if;
    d := replace(d, a, $b$'heavy', heavy, 'heavies', to_jsonb(heavies), 'light', light,$b$);
    execute d;
  end if;
  d := pg_get_functiondef('public.world_kin_talk'::regproc);
  if position('''sk''' in d) = 0 then
    a := $a$  if key is null and x ->> 'heavy' is not null and coalesce((d ->> 'st')::int, 0) < (r -> 'cap' ->> 'state')::int
     and (coalesce((d ->> 'st')::int, 0) = 0 or random() * 100 < (r ->> 'state_pct')::numeric) then
    key := x ->> 'heavy'; d := d || jsonb_build_object('st', coalesce((d ->> 'st')::int, 0) + 1);
  end if;$a$;
    b := $b$  if key is null and coalesce((d ->> 'st')::int, 0) < (r -> 'cap' ->> 'state')::int then
    key := (select zz.hk from jsonb_array_elements_text(coalesce(x -> 'heavies', jsonb_build_array(x ->> 'heavy'))) with ordinality zz(hk, ho)
             where zz.hk is not null and not coalesce(d -> 'sk', '[]'::jsonb) ? zz.hk order by zz.ho limit 1);
    if key is not null then d := d || jsonb_build_object('st', coalesce((d ->> 'st')::int, 0) + 1, 'sk', coalesce(d -> 'sk', '[]'::jsonb) || to_jsonb(key)); end if;
  end if;$b$;
    if (length(d) - length(replace(d, a, ''))) / length(a) <> 1 then raise exception 'world_kin_talk 모양이 예상과 다릅니다'; end if;
    execute replace(d, a, b);
  end if;
  if position('"state": 1' in pg_get_functiondef('public.world_kin_rules()'::regprocedure)) > 0 then
    execute replace(pg_get_functiondef('public.world_kin_rules()'::regprocedure), '"state": 1', '"state": 2');
  end if;
end $$;
