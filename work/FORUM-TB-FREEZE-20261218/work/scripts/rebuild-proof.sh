#!/bin/bash
# Rebuild the sanitized proof folder after the verifier's changes: the
# published folder (already sanitized) plus the changed files from
# proof-stage/ and scripts/, run through sanitize.py again, then checked.
set -eu
L=/srv/lanes/FORUM-TB-FREEZE-20261218
NAME=whonix__tor-browser__preloaded-disposable-freeze
PUB=$L/tmp/fix/pub
IN=$L/tmp/fix/rebuild/in
OUT=$L/tmp/fix/rebuild/out/$NAME
rm -rf "$L/tmp/fix/rebuild"
mkdir -p "$IN"
cp -a "$PUB/." "$IN/"
rm -f "$IN/capture-kit-validation/"*
cp "$PUB/capture-kit-validation/gdb-healthy-main-thread.txt" "$IN/capture-kit-validation/"
cp -a "$L/proof-stage/capture-kit-validation/." "$IN/capture-kit-validation/"
cp "$L/tmp/fix/kit-test-output-6.txt" "$IN/capture-kit-validation/kit-test-output.txt"
sed 's/round-3 version:/previous version:/' "$L/tmp/fix/council-kit-r4/kit-test-on-round-3-version.txt" > "$IN/capture-kit-validation/kit-test-on-previous-version.txt"
cp "$L/tmp/fix/validation5/thread-names-15s.txt" "$L/tmp/fix/validation5/thread-names-60s.txt" "$IN/capture-kit-validation/"
cp "$L/tmp/fix/validation5/raw-profile-filtered.txt" "$IN/capture-kit-validation/"
cp "$L/tmp/fix/rerun/scripts/setup/thread-names.sh" "$L/tmp/fix/rerun/scripts/setup/raw-filter.sh" "$IN/scripts/setup/"
cp "$L/proof-stage/README.md" "$IN/"
cp "$L/proof-stage/capture-kit/"* "$IN/capture-kit/"
cp "$L/proof-stage/scripts/watch-downloads.sh" "$IN/scripts/"
cp "$L/proof-stage/scripts/setup/kit-test.sh" "$L/proof-stage/scripts/setup/spin-validate.sh" "$IN/scripts/setup/"
cp "$L/scripts/tbf_table.py" "$IN/scripts/"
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
echo BUILD-DONE
