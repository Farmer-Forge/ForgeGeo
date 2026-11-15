#!/usr/bin/env bash
# Load (or reload) ForgeGeo's US state boundaries into any database that has
# the geo schema (migration 20261115000000_create_geo.sql). Idempotent.
#
# Usage: scripts/load-us-states.sh --db-url URL [DATA_FILE]
#   DATA_FILE defaults to supabase/data/us_states_cb_2025_500k.sql (next to this script).
# Needs psql 15+. The whole file runs in one transaction.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
URL=""
FILE="$HERE/../supabase/data/us_states_cb_2025_500k.sql"

while [ $# -gt 0 ]; do
    case "$1" in
        --db-url) URL="${2:?--db-url needs a value}"; shift 2 ;;
        -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
        *) FILE="$1"; shift ;;
    esac
done
[ -n "$URL" ] || { echo "load-us-states: --db-url is required" >&2; exit 2; }
[ -s "$FILE" ] || { echo "load-us-states: no data file at $FILE" >&2; exit 2; }

psql "$URL" -X -q -v ON_ERROR_STOP=1 --single-transaction -f "$FILE"
psql "$URL" -X -At -v ON_ERROR_STOP=1 -c "select layer, vintage, row_count from geo.dataset order by layer"
