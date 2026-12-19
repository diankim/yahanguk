do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_furn_attr(text, jsonb)'::regprocedure);
  n := replace(d, $a$pk text := nullif(p_attr ->> 'pk', '');$a$, $a$pk text := nullif(p_attr ->> 'pk', ''); us text := nullif(p_attr ->> 'use', '');$a$);
  n := replace(n, $a$  return jsonb_strip_nulls(jsonb_build_object('layer', ly, 'top', tp, 'pet', pt, 'pk', pk));$a$,
    $a$  if us is not null and us not in ('sit', 'lie') then raise exception '사람 쓰임이 올바르지 않습니다.'; end if;
  if us is not null and ly = 'rug' then raise exception '깔개에는 앉거나 누울 수 없습니다.'; end if;
  if us = 'lie' and coalesce((r -> 'sizes' -> p_size ->> 'w')::int, 1) < 2 then raise exception '눕는 가구는 2×1 이상 크기만 고를 수 있습니다.'; end if;
  return jsonb_strip_nulls(jsonb_build_object('layer', ly, 'top', tp, 'pet', pt, 'pk', pk, 'use', us));$a$);
  if n = d or position('us text' in n) = 0 then raise exception 'world_furn_attr patch failed'; end if;
  execute n;
  d := pg_get_functiondef('public.world_furn_item(bigint)'::regprocedure);
  n := replace(d, $a$'petKind', a ->> 'pk', 'cat'$a$, $a$'petKind', a ->> 'pk', 'use', a ->> 'use', 'cat'$a$);
  if n = d then raise exception 'world_furn_item patch failed'; end if;
  execute n;
  select pg_get_functiondef(p.oid) into d from pg_proc p where p.proname = 'world_furn_room' and p.pronamespace = 'public'::regnamespace;
  n := replace(d, $a$'pk', i.equipment_traits ->> 'petKind')$a$, $a$'pk', i.equipment_traits ->> 'petKind', 'use', i.equipment_traits ->> 'use')$a$);
  if n = d then raise exception 'world_furn_room patch failed'; end if;
  execute n;
end $$;
update public.world_app_meta set value = '20261219227000' where key = 'db_version';
