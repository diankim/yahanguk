#!/bin/bash
REPO=${REPO:-$(cd "$(dirname "$0")/../.." && pwd)}
G=$REPO/supabase/gen_60; O=$G/out
cat $O/jobs60/0_head.sql $G/engine/a_lines.sql $G/engine/b_domain_lift.sql $O/a_land60.sql $O/gather_fix/a_gather_fix.sql $O/lv60/a_lv60.sql $O/b_project_ahop.sql \
    $O/jobs60/all_jobs60.sql $O/pets60/a_pets60.sql $O/realm_bond60/a_realm_bond60.sql $O/epi60/b_epi60.sql \
    $O/jobs60/0_head.sql $O/boss3/a_rules.sql $O/boss3/b_common.sql $O/boss3/c_pasu.sql $O/boss3/d_rewards.sql \
    $O/island/a_rules.sql $O/island/b_engine.sql $O/island/c_patch.sql $O/island/d_data.sql $O/island/e_land.sql $O/island/f_quests.sql $O/island/g_recipes.sql
