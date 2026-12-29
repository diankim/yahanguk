#!/bin/bash
set -e
OUT=$1
DB=${2:-yh60}
export PGOPTIONS="-c search_path=public,extensions"
P="psql -X -q -h ${PGHOST:-/var/lib/postgresql/pg60} -p ${PGPORT:-55460} -U postgres"
HERE=$(cd "$(dirname "$0")" && pwd)
$P -d postgres -c "drop database if exists $DB" -c "create database $DB"
$P -d $DB -v ON_ERROR_STOP=0 -f $OUT/10_roles.sql > /dev/null 2>&1 || true
$P -d $DB -v ON_ERROR_STOP=1 -f $HERE/stubs.sql
$P -d $DB -v ON_ERROR_STOP=1 -f $OUT/20_tables.sql
$P -d $DB -v ON_ERROR_STOP=1 -c "set search_path=public,extensions" -f $OUT/30_functions.sql
$P -d $DB -v ON_ERROR_STOP=1 -c "set search_path=public,extensions" -f $OUT/40_constraints.sql
$P -d $DB -v ON_ERROR_STOP=1 -f $OUT/41_views.sql
$P -d $DB -v ON_ERROR_STOP=1 -f $OUT/50_data.sql
$P -d $DB -v ON_ERROR_STOP=1 -f $OUT/60_rls.sql
$P -d $DB -v ON_ERROR_STOP=0 -f $OUT/70_grants.sql 2>&1 | grep ERROR || true
$P -d $DB -v ON_ERROR_STOP=1 -f $OUT/80_triggers.sql
$P -d $DB -v ON_ERROR_STOP=1 -f $HERE/seqfix.sql
$P -d $DB -c "alter database $DB set search_path = \"\$user\", public, extensions" -c "analyze"
