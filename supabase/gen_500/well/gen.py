import os
HERE = os.path.dirname(os.path.abspath(__file__))
HEAD = """create or replace function pg_temp.yh_fix(p_name text, p_pairs text[]) returns void language plpgsql as $f$
declare d text; i int; n int;
begin
  if position('(' in p_name) > 0 then d := pg_get_functiondef(('public.' || p_name)::regprocedure);
  else select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name; end if;
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    n := (length(d) - length(replace(d, p_pairs[2 * i - 1], ''))) / length(p_pairs[2 * i - 1]);
    if n <> 1 then raise exception '함수 % 모양이 예상과 다릅니다(조각 %: % 곳)', p_name, i, n; end if;
    d := replace(d, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute d;
end $f$;
"""
PARTS = ['a_rules.sql', 'b_tables.sql', 'c_floor.sql', 'd_hook.sql', 'e_act.sql', 'f_act.sql', 'g_hooks.sql', 'h_titles.sql', 'i_grants.sql']
out = [HEAD] + [open(os.path.join(HERE, p)).read() for p in PARTS] + ["select public.world_title_counts_sync();\n"]
dst = os.path.join(HERE, '..', 'out', 'w_well.sql')
os.makedirs(os.path.dirname(dst), exist_ok=True)
open(dst, 'w').write('\n'.join(out))
print('썼음', dst, sum(len(x) for x in out), '바이트')
