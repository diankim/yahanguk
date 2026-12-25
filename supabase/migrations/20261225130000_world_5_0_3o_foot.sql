create or replace function public.world_furn_foot(p_t jsonb, p_r int) returns text[]
language plpgsql immutable set search_path = public as $$
declare e jsonb; x int; y int; x2 int; wd int; k int; out text[] := '{}';
begin
  if jsonb_typeof(p_t -> 'foot') is distinct from 'array' then return null; end if;
  for e in select value from jsonb_array_elements(p_t -> 'foot') loop
    x := (e ->> 0)::int; y := (e ->> 1)::int; wd := (p_t ->> 'w')::int;
    for k in 0 .. coalesce(p_r, 0) - 1 loop
      x2 := y; y := wd - x - 1; x := x2;
      wd := case when k % 2 = 1 then (p_t ->> 'w')::int else (p_t ->> 'd')::int end;
    end loop;
    out := out || (x || ':' || y);
  end loop;
  return out;
end $$;
revoke all on function public.world_furn_foot(jsonb, int) from public, anon, authenticated;

do $f$
declare src text; a text; b text;
begin
  src := pg_get_functiondef('public.world_furn_layout(jsonb,jsonb,text,text,integer,integer,text,integer,integer)'::regprocedure);
  a := 'occ text[] := ''{}'';';
  b := 'occ text[] := ''{}''; ft text[];';
  if position(a in src) = 0 then raise exception 'layout a'; end if;
  src := replace(src, a, b);
  a := E'    if r % 2 = 1 then i := w; w := dd; dd := i; end if;\n';
  b := E'    if r % 2 = 1 then i := w; w := dd; dd := i; end if;\n    ft := public.world_furn_foot(t, r);\n';
  if position(a in src) = 0 then raise exception 'layout b'; end if;
  src := replace(src, a, b);
  a := E'      cell := (t ->> ''kind'') || '':'' || i || '':'' || j;\n';
  b := E'      continue when ft is not null and not ((i - gx) || '':'' || (j - gy)) = any (ft);\n      cell := (t ->> ''kind'') || '':'' || i || '':'' || j;\n';
  if position(a in src) = 0 then raise exception 'layout c'; end if;
  src := replace(src, a, b);
  a := E'    if gx < 0 or gy < 0 or gx + w > p_sz or gy + dd > p_sz then raise exception ''방 밖으로 나간 가구가 있습니다.''; end if;\n';
  b := a || E'    if x ? ''e'' then\n'
    || E'      if (x ->> ''e'') is distinct from ''1'' then raise exception ''자리가 올바르지 않습니다.''; end if;\n'
    || E'      if t ->> ''cat'' is distinct from ''칸막이'' then raise exception ''칸 경계에는 칸막이만 세울 수 있습니다.''; end if;\n'
    || E'      if (r % 2 = 1 and gx < 1) or (r % 2 = 0 and gy < 1) then raise exception ''벽에 붙은 선에는 칸막이를 세울 수 없습니다.''; end if;\n'
    || E'      for i in 0 .. (t ->> ''w'')::int - 1 loop\n'
    || E'        cell := case when r % 2 = 1 then ''v:'' || gx || '':'' || (gy + i) else ''h:'' || (gx + i) || '':'' || gy end;\n'
    || E'        if cell = any (occ) then raise exception ''칸막이끼리 겹칩니다.''; end if;\n'
    || E'        occ := occ || cell;\n'
    || E'      end loop;\n'
    || E'      n_items := n_items || jsonb_build_array(jsonb_build_object(''k'', k, ''x'', gx, ''y'', gy, ''r'', r, ''e'', 1) || mk);\n'
    || E'      continue;\n'
    || E'    end if;\n';
  if position(a in src) = 0 then raise exception 'layout d'; end if;
  src := replace(src, a, b);
  execute src;
end $f$;

update public.world_item_catalog set equipment_traits = equipment_traits || '{"foot": [[1, 1]]}'::jsonb
 where item_id in ('hf_y_plum', 'hf_y_pine', 'hf_y_persimmon', 'hf_y_cherry', 'hf_y_palm');
update public.world_item_catalog set equipment_traits = equipment_traits || '{"foot": [[0, 0], [2, 0], [0, 1], [2, 1]]}'::jsonb
 where item_id = 'hf_y_wisteria';
do $c$ begin
  if (select count(*) from public.world_item_catalog where equipment_traits ? 'foot') <> 6 then raise exception '밑동 칸 물품 수'; end if;
end $c$;
update public.world_app_meta set value = '20261225130000' where key = 'db_version';
