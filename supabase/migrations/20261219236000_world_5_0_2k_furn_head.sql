do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.world_furn_attr(text, jsonb)'::regprocedure);
  n := replace(d, $a$us text := nullif(p_attr ->> 'use', '');$a$, $a$us text := nullif(p_attr ->> 'use', ''); hd text := nullif(p_attr ->> 'head', '');$a$);
  n := replace(n, $a$  return jsonb_strip_nulls(jsonb_build_object('layer', ly, 'top', tp, 'pet', pt, 'pk', pk, 'use', us));$a$,
    $a$  if hd is not null and hd not in ('l', 'r') then raise exception '머리 방향이 올바르지 않습니다.'; end if;
  if us is distinct from 'lie' then hd := null; end if;
  return jsonb_strip_nulls(jsonb_build_object('layer', ly, 'top', tp, 'pet', pt, 'pk', pk, 'use', us, 'head', hd));$a$);
  if n = d or position('hd text' in n) = 0 or position($a$'head', hd$a$ in n) = 0 then raise exception 'world_furn_attr head patch failed'; end if;
  execute n;
  d := pg_get_functiondef('public.world_furn_item(bigint)'::regprocedure);
  n := replace(d, $a$'use', a ->> 'use', 'cat'$a$, $a$'use', a ->> 'use', 'head', a ->> 'head', 'cat'$a$);
  if n = d then raise exception 'world_furn_item head patch failed'; end if;
  execute n;
  select pg_get_functiondef(p.oid) into d from pg_proc p where p.proname = 'world_furn_room' and p.pronamespace = 'public'::regnamespace;
  n := replace(d, $a$'use', i.equipment_traits ->> 'use')$a$, $a$'use', i.equipment_traits ->> 'use', 'head', i.equipment_traits ->> 'head')$a$);
  if n = d then raise exception 'world_furn_room head patch failed'; end if;
  execute n;
  d := pg_get_functiondef('public.world_furn_design_attr(bigint, jsonb)'::regprocedure);
  n := replace(d, $a$array['kind', 'top', 'pet', 'petKind', 'use']$a$, $a$array['kind', 'top', 'pet', 'petKind', 'use', 'head']$a$);
  n := replace(n, $a$'use', a ->> 'use'))$a$, $a$'use', a ->> 'use', 'head', a ->> 'head'))$a$);
  if n = d or position($a$'head', a ->> 'head'$a$ in n) = 0 then raise exception 'world_furn_design_attr head patch failed'; end if;
  execute n;
end $$;
update public.world_app_meta set value = '20261219236000' where key = 'db_version';
