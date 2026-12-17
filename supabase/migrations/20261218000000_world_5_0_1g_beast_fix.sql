do $$
declare d text;
begin
  select pg_get_functiondef('public.world_beast_act(text, jsonb)'::regprocedure) into d;
  if position($q$(select c.character_name from public.world_characters c where c.owner_id = uid)$q$ in d) = 0 or position($q$    return jsonb_build_object('ok', true, 'inside', true);
  elsif p_act = 'leave' then$q$ in d) = 0 then raise exception 'beast_fix: 찾을 줄 없음'; end if;
  d := replace(d, $q$(select c.character_name from public.world_characters c where c.owner_id = uid)$q$, $q$(select wc.character_name from public.world_characters wc where wc.owner_id = uid)$q$);
  d := replace(d, $q$(select c.character_name from public.world_characters c where c.owner_id = to_id)$q$, $q$(select wc.character_name from public.world_characters wc where wc.owner_id = to_id)$q$);
  d := replace(d, $q$    return jsonb_build_object('ok', true, 'inside', true);
  elsif p_act = 'leave' then$q$, $q$    return public.world_beast_view() || jsonb_build_object('ok', true, 'inside', true);
  elsif p_act = 'leave' then$q$);
  if position($q$    if (ru -> 'emotes' -> it ->> 'to')::boolean then$q$ in d) = 0 then raise exception 'beast_fix2: 찾을 줄 없음'; end if;
  d := replace(d, $q$    if (ru -> 'emotes' -> it ->> 'to')::boolean then$q$, $q$    if (ru -> 'emotes' -> it ->> 'to')::boolean or nullif(p_arg ->> 'to', '') is not null then$q$);
  execute d;
end $$;
