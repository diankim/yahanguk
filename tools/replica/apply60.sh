#!/bin/bash
REPO=${REPO:-$(cd "$(dirname "$0")/../.." && pwd)}
DB=${1:-yh60_test}
TPL=${2:-yh60}
LOG=${LOG:-/tmp/apply60.log}
G=$REPO/supabase/gen_60
O=$G/out
export PGOPTIONS="-c search_path=public,extensions"
P="psql -X -q -h ${PGHOST:-/var/lib/postgresql/pg60} -p ${PGPORT:-55460} -U postgres"
$P -d postgres -c "drop database if exists $DB" -c "create database $DB template $TPL" >/dev/null || exit 1
: > $LOG
step() {
  local name=$1; shift
  local t0=$(date +%s.%N)
  echo "=== $name" >>$LOG
  if $P -d $DB -v ON_ERROR_STOP=1 "$@" >>$LOG 2>&1; then
    printf 'ok   %-28s %5.1fs\n' "$name" "$(echo "$(date +%s.%N) - $t0" | bc)"
  else
    printf 'FAIL %-28s\n' "$name"; sed -n "/^=== $name\$/,\$p" $LOG | grep -E "ERROR|CONTEXT|LINE|DETAIL" | tail -6; exit 1
  fi
}
step engine_check_before -v part=before -f $G/engine/c_check.sql
step engine_ab -1 -f $G/engine/a_lines.sql -f $G/engine/b_domain_lift.sql
$P -d $DB -v part=after -f $G/engine/c_check.sql >>$LOG 2>&1
grep -E "lines_diff|scene .*diff|ROLLBACK_TEST" $LOG | tail -4 | sed 's/^/     /'
$P -d $DB -qc "drop function if exists public.yh_old_lines_for(jsonb,text,text,jsonb), public.yh_old_domain_fx(uuid); drop table if exists public.yh_chk_scene;" >>$LOG 2>&1
for s in ${STEPS:-land lv60 ahop device jobs pets realm epi boss3 island isle_land isle_q}; do
  case $s in
    land) step land -1 -f $O/a_land60.sql ;;
    gfix) step gather_fix -1 -f $O/gather_fix/a_gather_fix.sql ;;
    lv60) step lv60 -1 -f $O/lv60/a_lv60.sql ;;
    ahop) step ahop -1 -f $O/b_project_ahop.sql ;;
    jobs) step jobs -1 -f $O/jobs60/all_jobs60.sql ;;
    device) $P -d $DB -At -F'|' -f $O/jobs60/e_check.sql > /tmp/yh_jobs_check.txt 2>>$LOG; echo "     jobs 조각 확인: $(awk -F'|' '$3!=1' /tmp/yh_jobs_check.txt | wc -l)곳이 한 번이 아님 (전체 $(wc -l < /tmp/yh_jobs_check.txt))" ;;
    jobs_check) step jobs_check -f $O/jobs60/e_check.sql ;;
    balance) step jobs_balance -1 -f $O/jobs60/0_head.sql -f $O/jobs60/f_balance.sql ;;
    realm) step realm_bond -1 -f $O/realm_bond60/a_realm_bond60.sql ;;
    isle_q) step isle_quests -1 -f $O/island/f_quests.sql -f $O/island/g_recipes.sql ;;
    epi) step epi -1 -f $O/epi60/b_epi60.sql ;;
    pets) step pets -1 -f $O/pets60/a_pets60.sql ;;
    boss3) step boss3 -1 -f $O/jobs60/0_head.sql -f $O/boss3/a_rules.sql -f $O/boss3/b_common.sql -f $O/boss3/c_pasu.sql -f $O/boss3/d_rewards.sql ;;
    island) step island -1 -f $O/jobs60/0_head.sql -f $O/island/a_rules.sql -f $O/island/b_engine.sql -f $O/island/c_patch.sql -f $O/island/d_data.sql ;;
    isle_land) step isle_land -1 -f $O/jobs60/0_head.sql -f $O/island/e_land.sql ;;
  esac
done
echo done
