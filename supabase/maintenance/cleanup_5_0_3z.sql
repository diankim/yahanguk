do $c$ declare r record; begin
  for r in select * from (values ('c55f9a34-0efb-4dbc-a317-3474878e7442'::uuid, '기화란'), ('4acd5164-f9aa-4396-a1c4-f3e724315b0c'::uuid, '경열')) v(uid, nm) loop
    perform set_config('request.jwt.claims', json_build_object('sub', r.uid, 'role', 'authenticated')::text, true);
    perform set_config('request.jwt.claim.sub', r.uid::text, true);
    perform public.world_character_delete(r.nm);
    delete from auth.users where id = r.uid;
  end loop;
  perform set_config('request.jwt.claims', '', true);
  perform set_config('request.jwt.claim.sub', '', true);
end $c$;
