#!/bin/sh
set -e
D=${1:-yh_ahopfx}
H=$(cd "$(dirname "$0")" && pwd)
G=$(cd "$H/../.." && pwd)
P() { su postgres -c "psql -q -v ON_ERROR_STOP=1 -d $D $*"; }
su postgres -c "dropdb --if-exists $D; createdb $D"
python3 - "$H" "$G/world" > "/tmp/yh_ahop_rules.sql" <<'PY'
import json, sys
sys.path.insert(0, sys.argv[2])
import data_60 as L
r = json.load(open(sys.argv[1] + '/prod_rules.json'))
r['ahop'] = {'fx': L.DOMAIN_FX['ahop']}
s = json.dumps(r, ensure_ascii=False).replace("'", "''")
print(f"create or replace function public.world_domain_rules() returns jsonb language sql immutable as $$ select '{s}'::jsonb $$;")
PY
cat "$H/base.sql" /tmp/yh_ahop_rules.sql "$H/scen.sql" | P
cat "$G/engine/b_domain_lift.sql" "$G/ahop/a_domain_lifted.sql" | P -1
echo "select 'old_same', count(*), count(*) filter (where b.fx is distinct from (public.world_domain_fx(c.uid) - 'guard_until')) from yh_before b join yh_case c using (n) where c.note not like 'AHOP%';" | P -At
echo "select c.note, coalesce(public.world_domain_fx(c.uid) ->> 'stage_name', public.world_domain_fx(c.uid) ->> 'name'), public.world_domain_fx(c.uid) ->> 'lifted', public.world_domain_fx(c.uid) ->> 'guarded_off', (public.world_domain_fx(c.uid) -> 'effects')::text from yh_case c where c.note like 'AHOP%' order by n;" | P -At
