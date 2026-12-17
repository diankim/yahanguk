do $m$
declare d text;
  a text := $q$  v := coalesce(p_look ->> 'acc', '');
  if v <> '' and not exists (select 1 from public.world_wardrobe w where w.owner_id = uid and w.look_key = 'acc:' || v) then
    raise exception '아직 가지지 않은 장식입니다.'; end if;
  look := look || jsonb_build_object('acc', v);
  if v <> '' and jsonb_typeof(p_look -> 'acc_xy') = 'array' then
    if jsonb_array_length(p_look -> 'acc_xy') <> 2 or exists (select 1 from jsonb_array_elements(p_look -> 'acc_xy') e
        where jsonb_typeof(e) <> 'number' or e::numeric <> trunc(e::numeric) or abs(e::numeric) > (public.world_avatar_acc_rules() ->> 'move')::int) then
      raise exception '장신구 위치가 올바르지 않습니다.'; end if;
    if (p_look -> 'acc_xy') <> '[0, 0]'::jsonb then look := look || jsonb_build_object('acc_xy', p_look -> 'acc_xy'); end if;
  end if;$q$;
  b text := $q$  foreach k in array array['acc', 'acc2', 'acc3'] loop
  v := coalesce(p_look ->> k, '');
  if v <> '' and not exists (select 1 from public.world_wardrobe w where w.owner_id = uid and w.look_key = 'acc:' || v) then
    raise exception '아직 가지지 않은 장식입니다.'; end if;
  if v <> '' and (coalesce(look ->> 'acc', '') = v or coalesce(look ->> 'acc2', '') = v) then v := ''; end if;
  if k = 'acc' or v <> '' then look := look || jsonb_build_object(k, v); end if;
  if v <> '' and jsonb_typeof(p_look -> (k || '_xy')) = 'array' then
    if jsonb_array_length(p_look -> (k || '_xy')) <> 2 or exists (select 1 from jsonb_array_elements(p_look -> (k || '_xy')) e
        where jsonb_typeof(e) <> 'number' or e::numeric <> trunc(e::numeric) or abs(e::numeric) > (public.world_avatar_acc_rules() ->> 'move')::int) then
      raise exception '장신구 위치가 올바르지 않습니다.'; end if;
    if (p_look -> (k || '_xy')) <> '[0, 0]'::jsonb then look := look || jsonb_build_object(k || '_xy', p_look -> (k || '_xy')); end if;
  end if;
  end loop;$q$;
begin
  d := pg_get_functiondef('public.world_avatar_set(jsonb, boolean)'::regprocedure);
  if position(a in d) = 0 then raise exception 'acc anchor'; end if;
  d := replace(d, a, b);
  execute d;
end $m$;
