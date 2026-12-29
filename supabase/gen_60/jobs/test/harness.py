import sys
sys.path.insert(0,'/home/user/wt60_jobs/supabase/gen_60/jobs')
import devices60 as DV
P = dict((f, p) for f, p in DV.patches(DV.rules()))
def added(old, new):
    if new.startswith(old): return new[len(old):]
    if new.endswith(old): return new[:-len(old)]
    return None
DECL = {
 DV.BA: """  uid uuid; c public.world_characters%rowtype; a public.world_active_encounters%rowtype; m record; st jsonb; act text; style text; v_fx jsonb; v_pfx jsonb; lines jsonb; dmg int; mdmg int; mul numeric; hit numeric;
  v_intent text; pf_on boolean; sp int; hp int; turn int; sk text[]; skill_name text; ex_total int; statuses text[]; dv jsonb; dvx jsonb; dv_n int; k text; extra int;""",
 DV.RA: """  uid uuid; c public.world_characters%rowtype; mb public.world_raid_members%rowtype; f jsonb; rfx jsonb; act text; sp int; mul numeric; dmg int; st jsonb; k text; v jsonb; rd record; h0 int; amt int; p_raid uuid; dv jsonb; dvx jsonb; tgt uuid;""",
 DV.GR: """  m record; vfx jsonb; vbfx jsonb; r int; boss_dmg numeric; p_fight uuid; a jsonb; av text; d numeric; e jsonb; tgt uuid; dv jsonb; dvx jsonb;""",
 DV.DR: """  galen int[] := '{}'; galek int[] := '{}'; gr jsonb := public.world_job_device_rules() -> 'monk'; i int; job text[]; hp numeric[]; tgt int; dmg numeric; hits int[]; lg jsonb; x int; side int[]; nm text[]; it text; items jsonb[]; is_crit boolean; crits int[];""",
 DV.ES: """  c public.world_characters%rowtype; my_taken int; er int; jobn int; seq int; jr jsonb; base_t timestamptz; me text; e record; win_p float8; mn int; spirit_mech boolean; g_ml numeric;""",
}
WRAP = {(DV.BA,4): 'elsif', (DV.BA,5): 'elsif', (DV.GR,2): 'case'}
out = []
for fn, decl in DECL.items():
    pairs = P[fn]
    body = []
    for i in range(0, len(pairs), 2):
        idx = i // 2 + 1
        ad = added(pairs[i], pairs[i+1])
        if ad is None:
            body.append(f"-- expr {idx}")
            continue
        if idx == 1 and fn in (DV.BA, DV.RA, DV.GR, DV.DR):
            continue
        w = WRAP.get((fn, idx))
        if w == 'elsif': body.append("IF false THEN NULL;" + ad + "\nEND IF;")
        elif w == 'case': body.append("case 'q' when 'zz' then null;\n" + ad + "\nelse null; end case;")
        else: body.append("IF false THEN\n" + ad + "\nEND IF;")
    nm = fn.split('(')[0]
    out.append(f"create or replace function pg_temp.h_{nm}() returns void language plpgsql as $h$\ndeclare\n{decl}\nbegin\n" + "\n".join(x for x in body if not x.startswith('--')) + "\nend $h$;")
open('harness.sql','w').write('\n'.join(out) + '\n')
