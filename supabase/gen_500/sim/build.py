import os
H = os.path.dirname(os.path.abspath(__file__))
g = open(os.path.join(H, '..', '..', 'gen_400', 'sim', 'gw_sim.sql')).read()
old = "      elsif f.boss_id = 'ttangul' then perform pg_temp.yh_pick_du(fid, p_pol);"
assert old in g
g = g.replace(old, old + "\n      elsif public.world_mb_on(f.boss_id) then perform pg_temp.yh_pick_mb(fid, p_pol);")
open(os.path.join(H, 'mb_sim.sql'), 'w').write(open(os.path.join(H, 'mb_bot.sql')).read() + "\n" + g)
