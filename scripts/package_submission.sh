#!/usr/bin/env bash
#
# Builds the Step 3/4 submission in dist/:
#
#   dist/CENG315_G8_Project_Design_Report.pdf   report (also inside the ZIP)
#   dist/CENG315_G8_Database_Schema.pdf         single-page schema (submitted separately)
#   dist/CENG315_G8_Relational_Schema.pdf       ERD to relational schema, step by step (also inside the ZIP)
#   dist/CENG315_G8_Relational_Schema_Final.pdf only the final schema of the ERD (also inside the ZIP)
#   dist/CENG315_G8_Screenshots.pdf             screenshots of the script outputs (also inside the ZIP)
#   dist/CENG315_G8_Project.zip                 report + schemas + screenshots + implementation code
#
# Usage: scripts/package_submission.sh
#
# It compiles report/latex/main_final.tex, report/latex/screenshots.tex,
# report/schema/schema.tex, report/schema/relational_schema.tex and
# report/schema/relational_schema_final.tex with pdflatex first, so the PDFs always
# match their sources. Nothing outside dist/ is changed except the five PDFs in
# report/.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST="$REPO_ROOT/dist"
REPORT="CENG315_G8_Project_Design_Report.pdf"
SCHEMA="CENG315_G8_Database_Schema.pdf"
RELATIONAL="CENG315_G8_Relational_Schema.pdf"
RELATIONAL_FINAL="CENG315_G8_Relational_Schema_Final.pdf"
SHOTS="CENG315_G8_Screenshots.pdf"
ZIP="CENG315_G8_Project.zip"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

command -v pdflatex >/dev/null || die "pdflatex is needed"
BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT

build_pdf() {   # build_pdf <dir> <file.tex> <target pdf>
    log "Compiling $1/$2 ..."
    for _ in 1 2; do
        (cd "$REPO_ROOT/$1" && pdflatex -interaction=nonstopmode -halt-on-error \
            -output-directory="$BUILD" "$2" >/dev/null) \
            || die "$1/$2 does not compile; see $BUILD/${2%.tex}.log"
    done
    cp "$BUILD/${2%.tex}.pdf" "$3"
}
# first, because Section 7.5 of the report includes its pages
build_pdf report/schema relational_schema.tex "$REPO_ROOT/report/$RELATIONAL"
build_pdf report/schema relational_schema_final.tex "$REPO_ROOT/report/$RELATIONAL_FINAL"
build_pdf report/latex main_final.tex "$REPO_ROOT/report/$REPORT"
build_pdf report/latex screenshots.tex "$REPO_ROOT/report/$SHOTS"
build_pdf report/schema schema.tex "$REPO_ROOT/report/$SCHEMA"
if command -v pdfinfo >/dev/null; then
    pages="$(pdfinfo "$REPO_ROOT/report/$SCHEMA" | awk '/^Pages:/ {print $2}')"
    [[ "$pages" == 1 ]] || die "$SCHEMA has $pages pages; it must fit on one page"
fi

log "Packing $ZIP ..."
rm -rf "$DIST" && mkdir -p "$DIST"
cp "$REPO_ROOT/report/$REPORT" "$REPO_ROOT/report/$SCHEMA" "$REPO_ROOT/report/$RELATIONAL" "$REPO_ROOT/report/$RELATIONAL_FINAL" "$REPO_ROOT/report/$SHOTS" "$DIST/"
python3 - "$REPO_ROOT" "$DIST/$ZIP" "$REPORT" "$SCHEMA" "$RELATIONAL" "$RELATIONAL_FINAL" "$SHOTS" <<'PY'
import sys, zipfile
from pathlib import Path
root, target, report, schema, relational, final, shots = Path(sys.argv[1]), *sys.argv[2:8]
files = [root / "report" / name for name in (report, schema, relational, final, shots)] + [root / "README.md"]
files += sorted((root / "db").glob("*.sql"))
files += sorted(p for p in (root / "scripts").iterdir() if p.suffix in (".sh", ".ps1", ".py"))
files += sorted((root / "report" / "outputs").glob("*.txt"))
with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        name = f.name if f.parent == root / "report" else str(f.relative_to(root))
        z.write(f, "CENG315_G8/" + name)
        print("   ", "CENG315_G8/" + name)
PY
log "Done: dist/$REPORT, dist/$SCHEMA, dist/$RELATIONAL, dist/$RELATIONAL_FINAL, dist/$SHOTS, dist/$ZIP"
