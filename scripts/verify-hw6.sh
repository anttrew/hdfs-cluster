#!/usr/bin/env bash
set -euo pipefail

REMOTE="${HW6_REMOTE:-team36@171.22.73.82}"

DB='source /usr/cloudberry-db/cloudberry-env.sh && psql -d idp'

echo "Checking row count"

ROWS=$(ssh "$REMOTE" "$DB -Atc 'SELECT count(*) FROM team36.team36_taxi;'")

echo "rows: $ROWS"

test "$ROWS" = "100000"

echo "[OK] 100000 rows loaded"

echo
echo "Checking distribution"

DIST=$(ssh "$REMOTE" "$DB -Atc '
SELECT gp_segment_id || '\'':'\'' || count(*)
FROM team36.team36_taxi
GROUP BY gp_segment_id
ORDER BY gp_segment_id;
'")

echo "$DIST"

echo "$DIST" | grep -q '^0:'
echo "$DIST" | grep -q '^1:'

echo "[OK] data is stored on both segments"

echo
echo "Checking daily aggregate"

DAILY=$(ssh "$REMOTE" "$DB -Atc '
SELECT count(*) FROM team36.team36_daily;
'")

echo "daily rows: $DAILY"

test "$DAILY" = "6"

echo "[OK] daily aggregate exists"

echo
echo "Checking cleanup"

EXT=$(ssh "$REMOTE" "$DB -Atc '
SELECT to_regclass('\''team36.team36_ext'\'');
'")

test -z "$EXT"

ssh "$REMOTE" '
    test ! -e /srv/gpfdist/team36/team36_taxi.csv
'

echo "[OK] external table and temporary CSV were removed"

echo
echo "Checking table sizes"

ssh "$REMOTE" "$DB -c \"
SELECT
    sotdtablename AS table_name,
    pg_size_pretty(
        (sotdsize + sotdtoastsize + sotdadditionalsize)::bigint
    ) AS total_size
FROM gp_toolkit.gp_size_of_table_disk
WHERE sotdschemaname = 'team36'
  AND sotdtablename IN ('team36_taxi', 'team36_daily')
ORDER BY sotdtablename;
\""

echo
echo "All Cloudberry checks passed."

