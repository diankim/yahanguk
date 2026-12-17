do $$
declare d text;
begin
  select pg_get_functiondef('public.world_beast_act(text, jsonb)'::regprocedure) into d;
  if position($q$perform realtime.send(jsonb_build_object('k', 'emote', 'who', uid, 'key', it, 'to', to_id, 'quiet', s.quiet), 'act', 'beast:' || b.round, true);$q$ in d) = 0 then raise exception 'beast_emote: 찾을 줄 없음'; end if;
  execute replace(d, $q$perform realtime.send(jsonb_build_object('k', 'emote', 'who', uid, 'key', it, 'to', to_id, 'quiet', s.quiet), 'act', 'beast:' || b.round, true);$q$, $q$perform realtime.send(jsonb_build_object('k', 'emote', 'who', uid, 'key', it, 'to', to_id, 'quiet', s.quiet, 'en', ru -> 'emotes' -> it ->> 'name', 'at', now(), 'name', (select c.character_name from public.world_characters c where c.owner_id = uid), 'to_name', (select c.character_name from public.world_characters c where c.owner_id = to_id)), 'act', 'beast:' || b.round, true);$q$);
end $$;
do $$
declare d text;
begin
  select pg_get_functiondef('public.world_beast_view()'::regprocedure) into d;
  if position($q$'kinder', case when k.pet_id is not null then jsonb_build_object('pet', k.pet_id, 'until', k.until, 'ready', k.until <= now()) end,$q$ in d) = 0 then raise exception 'beast_nick: 찾을 줄 없음'; end if;
  execute replace(d, $q$'kinder', case when k.pet_id is not null then jsonb_build_object('pet', k.pet_id, 'until', k.until, 'ready', k.until <= now()) end,$q$, $q$'kinder', case when k.pet_id is not null then jsonb_build_object('pet', k.pet_id, 'until', k.until, 'ready', k.until <= now(), 'nick', (select nullif(p.nickname, '') from public.world_pets p where p.owner_id = uid and p.pet_id = k.pet_id)) end,$q$);
end $$;
