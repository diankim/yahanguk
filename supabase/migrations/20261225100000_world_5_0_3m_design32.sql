do $$
declare d text; n text;
  pairs text[][] := array[
    array['world_furn_rules', '"colors": 16, "title_max": 12, "name": "직접 그린 가구"', '"colors": 32, "title_max": 12, "name": "직접 그린 가구"'],
    array['world_outfit_rules', '"item": "hair_pattern", "keep": 10, "colors": 16}', '"item": "hair_pattern", "keep": 10, "colors": 32}']
  ];
  i int;
begin
  for i in 1 .. array_length(pairs, 1) loop
    d := pg_get_functiondef(('public.' || pairs[i][1] || '()')::regprocedure);
    if (length(d) - length(replace(d, pairs[i][2], ''))) / length(pairs[i][2]) <> 1 then raise exception 'rules text not found: %', pairs[i][1]; end if;
    execute replace(d, pairs[i][2], pairs[i][3]);
  end loop;
  d := pg_get_functiondef('public.world_design_clean(text,text,text,text,text,text)'::regprocedure);
  n := d;
  n := replace(n, $q$if pal !~ '^([0-9a-f]{6}){1,16}$' or length(pal) / 6 > (r -> p_slot ->> 'colors')::int$q$, $q$if pal !~ '^([0-9a-f]{6}){1,32}$' or length(pal) / 6 > (r -> p_slot ->> 'colors')::int$q$);
  n := replace(n, $q$case p_slot when 'face' then '^[0-7.]+$' else '^[0-9a-f.]+$' end$q$, $q$case p_slot when 'face' then '^[0-7.]+$' else '^[0-9a-v.]+$' end$q$);
  n := replace(n, $q$if pal !~ '^([0-9a-f]{6}){1,16}$' or length(pal) / 6 > (public.world_furn_rules() ->> 'colors')::int$q$, $q$if pal !~ '^([0-9a-f]{6}){1,32}$' or length(pal) / 6 > (public.world_furn_rules() ->> 'colors')::int$q$);
  n := replace(n, $q$px !~ '^[0-9a-f.]+$' then raise exception '도안 칸이 올바르지 않습니다.'; end if;
    if px !~ '[0-9a-f]' then raise exception '한 칸 이상 칠해 주세요.'; end if;
    if exists (select 1 from regexp_matches(px, '[0-9a-f]', 'g') x where ('x' || lpad(x[1], 8, '0'))::bit(32)::int >= length(pal) / 6)$q$,
    $q$px !~ '^[0-9a-v.]+$' then raise exception '도안 칸이 올바르지 않습니다.'; end if;
    if px !~ '[0-9a-v]' then raise exception '한 칸 이상 칠해 주세요.'; end if;
    if exists (select 1 from regexp_matches(px, '[0-9a-v]', 'g') x where strpos('0123456789abcdefghijklmnopqrstuv', x[1]) - 1 >= length(pal) / 6)$q$);
  n := replace(n, $q$if px !~ '[0-9a-f]' then raise exception '한 칸 이상 칠해 주세요.'; end if;
    if exists (select 1 from regexp_matches(px, '[0-9a-f]', 'g') x where ('x' || lpad(x[1], 8, '0'))::bit(32)::int >= length(pal) / 6) then raise exception '고르지 않은 색으로 칠한 칸이 있습니다.'; end if;
    t := btrim(regexp_replace(coalesce(p_title, ''), '[[:cntrl:]]+', ' ', 'g'));
    if char_length(t) > (r ->> 'title_max')::int then raise exception '도안 이름은 %자까지 쓸 수 있습니다.', r ->> 'title_max'; end if;
  elsif p_slot in ('top', 'bottom') then$q$,
    $q$if px !~ '[0-9a-v]' then raise exception '한 칸 이상 칠해 주세요.'; end if;
    if exists (select 1 from regexp_matches(px, '[0-9a-v]', 'g') x where strpos('0123456789abcdefghijklmnopqrstuv', x[1]) - 1 >= length(pal) / 6) then raise exception '고르지 않은 색으로 칠한 칸이 있습니다.'; end if;
    t := btrim(regexp_replace(coalesce(p_title, ''), '[[:cntrl:]]+', ' ', 'g'));
    if char_length(t) > (r ->> 'title_max')::int then raise exception '도안 이름은 %자까지 쓸 수 있습니다.', r ->> 'title_max'; end if;
  elsif p_slot in ('top', 'bottom') then$q$);
  if n ~ '\{1,16\}' or n ~ '0-9a-f\.' or n ~ 'lpad\(x\[1\]' then raise exception 'design_clean not fully replaced'; end if;
  execute n;
end $$;

update public.world_app_meta set value = '20261225100000' where key = 'db_version';
