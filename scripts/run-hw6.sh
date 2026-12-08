#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

REMOTE="${HW6_REMOTE:-team36@171.22.73.82}"

echo "Copying source CSV"

ssh "$REMOTE" '
    cp /srv/gpfdist/taxi_small.csv \
       /srv/gpfdist/team36/team36_taxi.csv
'

echo
echo "Running Cloudberry load through gpfdist"

ssh "$REMOTE" '
    source /usr/cloudberry-db/cloudberry-env.sh
    psql -d idp -v ON_ERROR_STOP=1
' < sql/hw6-cloudberry.sql

echo
echo "Removing temporary CSV"

ssh "$REMOTE" '
    rm -f /srv/gpfdist/team36/team36_taxi.csv
'

echo
echo "HW6 pipeline finished."
