#!/usr/bin/env bash
#
# Creates the G8-315 tables and fills them with the sample data, in the Oracle
# container set up by scripts/install_oracle.sh. Run it again whenever
# something goes wrong to get back to a clean, fully populated schema.
#
# Usage: scripts/rebuild_db.sh [command] [-y]
#
#   rebuild    drop all tables, create them again, insert the sample data and
#              create the business-rule triggers (default)
#   create     create the tables (the schema must be empty)
#   populate   insert the sample data (the tables must exist and be empty)
#   triggers   create the business-rule triggers (after populate)
#   drop       drop all tables and their data
#   counts     show the number of rows in each table
#   show       show the contents of every table
#   queries    run the analysis queries
#   test       run the constraint and trigger tests (changes no data)
#
#   -y, --yes  do not ask before deleting data (needed when not run from a terminal)
#
# The SQL lives in db/: rebuild.sql runs drop_tables.sql, create_tables.sql,
# populate.sql, triggers.sql and row_counts.sql in that order, and can also be
# run by hand from SQL*Plus, SQLcl or SQL Developer.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DB_DIR="$REPO_ROOT/db"
CRED_FILE="$REPO_ROOT/.oracle/credentials.env"
REMOTE_DIR="/tmp/g8-db"          # where the SQL files are copied in the container

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

usage() { sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; }

# ---------------------------------------------------------------- options ---
cmd=rebuild
assume_yes=false
for arg in "$@"; do
    case "$arg" in
        rebuild|create|populate|triggers|drop|counts|show|queries|test) cmd="$arg" ;;
        -y|--yes) assume_yes=true ;;
        -h|--help|help) usage; exit 0 ;;
        *) die "unknown argument '$arg'. See: $0 help" ;;
    esac
done

case "$cmd" in
    rebuild)  sql_file=rebuild.sql ;;
    create)   sql_file=create_tables.sql ;;
    populate) sql_file=populate.sql ;;
    drop)     sql_file=drop_tables.sql ;;
    counts)   sql_file=row_counts.sql ;;
    triggers) sql_file=triggers.sql ;;
    show)     sql_file=show_tables.sql ;;
    queries)  sql_file=queries.sql ;;
    test)     sql_file=run_tests.sql ;;
esac
[[ -f "$DB_DIR/$sql_file" ]] || die "missing $DB_DIR/$sql_file"

# ---------------------------------------------------------------- settings ---
[[ -f "$CRED_FILE" ]] || die "no $CRED_FILE. Install the database first: scripts/install_oracle.sh"
# shellcheck disable=SC1090
source "$CRED_FILE"
ORACLE_CONTAINER="${ORACLE_CONTAINER:-g8-315-oracle}"
ORACLE_APP_USER="${ORACLE_APP_USER:-g8}"
: "${ORACLE_APP_USER_PASSWORD:?missing in $CRED_FILE}"

if [[ -n "${CONTAINER_RUNTIME:-}" ]]; then
    RT="$CONTAINER_RUNTIME"
elif command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    RT=docker
elif command -v podman >/dev/null 2>&1; then
    RT=podman
else
    die "neither a running Docker daemon nor Podman was found."
fi

[[ "$("$RT" container inspect -f '{{.State.Running}}' "$ORACLE_CONTAINER" 2>/dev/null)" == "true" ]] \
    || die "the database container '$ORACLE_CONTAINER' is not running. Run: scripts/install_oracle.sh start"

# ----------------------------------------------------------------- confirm ---
if [[ "$cmd" == rebuild || "$cmd" == drop ]] && ! $assume_yes; then
    [[ -t 0 ]] || die "'$cmd' deletes all data in schema ${ORACLE_APP_USER^^}; add -y to confirm."
    read -r -p "This deletes all tables and data in schema ${ORACLE_APP_USER^^}. Continue? [y/N] " answer
    [[ "$answer" =~ ^[Yy]([Ee][Ss])?$ ]] || { echo "Cancelled."; exit 1; }
fi

# --------------------------------------------------------------------- run ---
# Copy db/ into the container, so the @@ references in rebuild.sql resolve.
"$RT" exec "$ORACLE_CONTAINER" sh -c "rm -rf '$REMOTE_DIR' && mkdir -p '$REMOTE_DIR'"
"$RT" cp "$DB_DIR/." "$ORACLE_CONTAINER:$REMOTE_DIR/" >/dev/null

log "Running db/$sql_file as ${ORACLE_APP_USER^^} ..."
# The password goes in through stdin (CONNECT), not on a command line.
if "$RT" exec -i \
        -e DB_USER="$ORACLE_APP_USER" -e DB_PASS="$ORACLE_APP_USER_PASSWORD" \
        -e DB_FILE="$REMOTE_DIR/$sql_file" \
        "$ORACLE_CONTAINER" sh -c '
            printf "%s\n" \
                "WHENEVER SQLERROR EXIT FAILURE ROLLBACK" "SET FEEDBACK OFF" \
                "CONNECT $DB_USER/\"$DB_PASS\"@FREEPDB1" \
                "@$DB_FILE" \
                "EXIT" \
            | sqlplus -S -L /nolog'
then
    log "db/$sql_file finished."
else
    die "db/$sql_file failed; see the Oracle error above. Fix it and run the script again (rebuild starts from scratch)."
fi
