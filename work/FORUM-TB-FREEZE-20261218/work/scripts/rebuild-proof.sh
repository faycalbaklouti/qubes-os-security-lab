#!/bin/bash
# Rebuild the sanitized proof folder after kit council round 4: the folder
# last published to the lab host (already sanitized) plus the changed README
# and the new harness output, run through sanitize.py again, checked, and
# compared with the published copy.
set -eu
L=/srv/lanes/FORUM-TB-FREEZE-20261218
R=/srv/qubes-lab/runs/completion-20261212/FORUM-TB-FREEZE-20261218
NAME=whonix__tor-browser__preloaded-disposable-freeze
W=$L/tmp/r4
PUB=$W/pub/$NAME
IN=$W/rebuild/in
OUT=$W/rebuild/out/$NAME
grep -q '^KITTEST-EXIT=0$' "$W/kit-test-output.txt" || { echo "no passing harness run in $W"; exit 1; }
rm -rf "$W/pub" "$W/rebuild"
mkdir -p "$PUB" "$IN"
rsync -a "aws:$R/proof-for-publish/$NAME/" "$PUB/"
cp -a "$PUB/." "$IN/"
cp "$L/proof-stage/README.md" "$IN/README.md"
cp "$W/kit-test-output.txt" "$IN/capture-kit-validation/kit-test-output.txt"
python3 "$L/scripts/sanitize.py" "$IN" "$OUT"
python3 "$OUT/scripts/tbf_table.py" "$OUT/logs" > "$OUT/rates.md"
sed -i '/^KITTEST-EXIT=/d' "$OUT/capture-kit-validation/kit-test-output.txt"
echo "files: $(find "$OUT" -type f | wc -l)  size: $(du -sh "$OUT" | cut -f1)"
echo "--- lab names:"
grep -rn -I -i -E 'perf[0-9]bm|amd1bm|\baws[0-9]?\b|\be2e1\b|forum-tb|e2e-tbf|/srv/qubes-lab|/srv/lanes|lab-dom0|i-0[0-9a-f]{6,}' "$OUT" | head -20 || true
echo "--- IPv4 other than Qubes-internal, loopback and 0.x:"
grep -rn -I -o -E '\b([0-9]{1,3}\.){3}[0-9]{1,3}\b' "$OUT" | grep -v -E ':(10\.13[789]\.|127\.|0\.)' | sort -u | head -20 || true
echo "--- placeholders left:"
grep -rln -E '@@[A-Z]+@@|TOTAL_ALL|STEP_RANGE|RATES_TABLE' "$OUT" || true
echo "--- changed against the published copy:"
diff -rq "$PUB" "$OUT" || true
echo BUILD-DONE
