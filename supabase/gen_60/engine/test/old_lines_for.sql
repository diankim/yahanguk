CREATE OR REPLACE FUNCTION public.world_quest_lines_for(p_lines jsonb, p_job text, p_affil text, p_reader jsonb)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'pg_catalog'
AS $function$
  with t as (
    select x, o,
      (not x ? 'job' or x ->> 'job' = p_job) and (not x ? 'affil' or x ->> 'affil' = p_affil)
      and case when x ? 'fac' then p_reader ->> 'fac' = x ->> 'fac' and p_reader ? 'rank' and (p_reader ->> 'rank') is not null
                 and (not x ? 'rank' or (p_reader ->> 'rank')::int between (x -> 'rank' ->> 0)::int and (x -> 'rank' ->> 1)::int)
               when x ? 'fac_not' then p_reader ->> 'fac' is distinct from x ->> 'fac_not' or (p_reader ->> 'rank') is null
               else true end ok
      from jsonb_array_elements(coalesce(p_lines, '[]'::jsonb)) with ordinality z(x, o))
  select coalesce(jsonb_agg(case when x ->> 't' like '%{등급}%' then jsonb_set(x, '{t}', to_jsonb(replace(x ->> 't', '{등급}', coalesce(p_reader ->> 'rank_name', '조사원')))) else x end
           - 'grp' - 'spec' order by o), '[]'::jsonb)
    from t
   where ok and (not x ? 'grp' or (x ->> 'spec')::int = (select min((y.x ->> 'spec')::int) from t y where y.ok and y.x ->> 'grp' = t.x ->> 'grp'))
$function$
