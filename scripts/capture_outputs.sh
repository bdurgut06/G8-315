#!/usr/bin/env bash
#
# Runs the database scripts in the Oracle container and saves what they print
# to report/outputs/, for the screenshots of the report:
#
#   rebuild.txt   scripts/rebuild_db.sh rebuild -y   (drop, create, populate, triggers, row counts)
#   test.txt      scripts/rebuild_db.sh test         (constraint and trigger tests)
#   show.txt      scripts/rebuild_db.sh show         (contents of every table)
#   queries.txt   scripts/rebuild_db.sh queries      (analysis queries)
#
# Then render the pictures with: scripts/render_screenshots.py
# WARNING: rebuild deletes all data in the schema and loads the sample data again.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="$REPO_ROOT/report/outputs"
mkdir -p "$OUT_DIR"

for cmd in rebuild test show queries; do
    args=("$cmd")
    [[ "$cmd" == rebuild ]] && args+=(-y)
    echo "==> scripts/rebuild_db.sh ${args[*]}"
    {
        echo "\$ scripts/rebuild_db.sh ${args[*]}"
        "$REPO_ROOT/scripts/rebuild_db.sh" "${args[@]}" 2>&1
    } | sed 's/\x1b\[[0-9;]*m//g' | expand > "$OUT_DIR/$cmd.txt"
done
echo "==> Saved in report/outputs/. Next: scripts/render_screenshots.py"
