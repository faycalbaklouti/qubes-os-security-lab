#!/bin/sh
# Usage: sh final_checks.sh <tracker> <work>
set -u
T=$1
W=$2
OUT=$W/final-checks
SC=$HOME/.omo/agent/skills/qubes-description-quality/tools/style-check
rm -rf "$OUT"
mkdir -p "$OUT"
cd "$T" || exit 2
PAGES=$(git status --short --untracked-files=all | awk '{print $2}' | grep '\.md$' | sort)
for p in $PAGES; do
    name=$(echo "$p" | tr '/' '_')
    sec=""
    case $p in advisories/*) sec="--sec" ;; esac
    $SC --kind issue --repo faycalbaklouti/qubes-os-security-lab $sec "$p" > "$OUT/style-$name.txt" 2>&1
    /srv/lanes/tools/render_md.py "$p" --repo-root "$T" --check > "$OUT/render-$name.txt" 2>&1
    echo "render rc=$?" >> "$OUT/render-$name.txt"
    printf '%s: style %s | render %s\n' "$p" "$(grep '^result' "$OUT/style-$name.txt")" "$(tail -2 "$OUT/render-$name.txt" | tr '\n' ' ')"
done
python3 "$W/check_quotes.py" $PAGES > "$OUT/quotes.txt" 2>&1
printf 'quotes not found: %s\n' "$(grep -c 'NOT FOUND' "$OUT/quotes.txt")"
python3 "$W/phone_tables.py" "$T" $PAGES > "$OUT/phone-tables.txt" 2>&1
printf 'wide tables at phone width: %s\n' "$(grep -c 'px wide' "$OUT/phone-tables.txt")"
git add -N .
git diff --binary > "$W/docs.patch"
git diff --name-only | sort > "$W/FILES.txt"
printf 'patch: %s files, sha256 %s\n' "$(wc -l < "$W/FILES.txt")" "$(sha256sum "$W/docs.patch" | cut -c1-64)"
python3 - "$W/docs.patch" > "$OUT/identifier-scan.txt" <<'PY'
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import build_proofs
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
added = "\n".join(line[1:] for line in text.splitlines() if line.startswith("+") and not line.startswith("+++"))
found = build_proofs.leftovers("docs.patch", added)
print("\n".join(found) if found else "no leftover identifier")
PY
printf 'identifier scan: %s\n' "$(tail -1 "$OUT/identifier-scan.txt")"
