import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from rules import BOT_RULES

PARTS = ['a_core.sql', 'b_pick.sql', 'c_tourney.sql', 'd_rules.sql', 'f_finds.sql', 'h_aid.sql', 'i_reports.sql', 'j_c.sql', 'k_market.sql', 'l_title_counts.sql', 'm_events_keep.sql']


def q(s, tag):
    assert f'${tag}$' not in s
    return f'${tag}${s}${tag}$'


def stats_sql():
    p = os.path.join(HERE, 'bot_stats.tsv')
    rows = []
    for line in open(p, encoding='utf-8'):
        job, lv, st = line.rstrip('\n').split('\t')
        json.loads(st)
        rows.append(f"({q(job, 'j')}, {int(lv)}, {q(st, 's')}::jsonb)")
    return ('insert into public.world_bot_stats(job, level, stats) values\n' + ',\n'.join(rows)
            + '\non conflict (job, level) do update set stats = excluded.stats;\n')


def main():
    out = []
    import glob
    mech = sorted(os.path.basename(x) for x in glob.glob(os.path.join(HERE, 'e_mech_*.sql')))
    if os.environ.get('YH_MECH'):
        mech = [m for m in mech if m[7:-4] in os.environ['YH_MECH'].split(',')]
    for f in PARTS[:2] + mech + PARTS[2:]:
        s = open(os.path.join(HERE, f), encoding='utf-8').read()
        s = s.replace("'@RULES@'::jsonb", q(json.dumps(BOT_RULES, ensure_ascii=False), 'br') + '::jsonb')
        out.append(s)
        if f == 'a_core.sql':
            out.append(stats_sql())
    for extra in sys.argv[1:]:
        out.append(open(extra, encoding='utf-8').read())
    sys.stdout.write('\n'.join(out))


main()
