import os
H = os.path.dirname(os.path.abspath(__file__))
g = open(os.path.join(H, '..', '..', 'gen_400', 'sim', 'gw_sim.sql')).read()
old = "      elsif f.boss_id = 'ttangul' then perform pg_temp.yh_pick_du(fid, p_pol);"
assert old in g
g = g.replace(old, old + "\n      elsif public.world_mb_on(f.boss_id) then perform pg_temp.yh_pick_mb(fid, p_pol);")
old2 = "      if p_mode = 'ultimate' then perform pg_temp.yh_pick_ug(fid, p_pol);"
assert old2 in g
g = g.replace(old2, "      if public.world_mb_on(f.boss_id) then perform pg_temp.yh_pick_mb(fid, p_pol);\n      elsif p_mode = 'ultimate' then perform pg_temp.yh_pick_ug(fid, p_pol);")
old3 = "  perform public.yh_bot_gear(u, j, p_tier, enh);\nend $$;"
assert old3 in g
g = g.replace(old3, "  perform public.yh_bot_gear(u, j, p_tier, enh);\n  perform pg_temp.yh_spec_real(u, j);\nend $$;", 1)
open(os.path.join(H, 'mb_sim.sql'), 'w').write(open(os.path.join(H, 'mb_bot.sql')).read() + "\n" + open(os.path.join(H, 'spec_plus.sql')).read() + "\n" + g)
