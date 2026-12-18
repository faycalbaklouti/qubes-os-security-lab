#!/bin/bash
# usage: assemble.sh [fetch]  - fetch copies the logs from the test machine first
set -eu
L=/srv/lanes/FORUM-TB-FREEZE-20261218
R=/root/e2e/FORUM-TB-FREEZE-20261218
NAME=whonix__tor-browser__preloaded-disposable-freeze
G=$L/fetched
B=$L/proof-build
F=$L/proof-final/$NAME
if [ "${1:-}" = fetch ]; then
    rm -rf "$G"
    mkdir -p "$G/logs/superseded" "$G/logs/superseded-empty-layout" "$G/setup" "$G/validation"
    scp -q "perf2bm:$R/logs/*.jsonl" "perf2bm:$R/logs/all.out" "perf2bm:$R/logs/notes.txt" \
        "perf2bm:$R/logs/watchdog-after-pause-200s.txt" "$G/logs/"
    scp -q "perf2bm:$R/logs/gdb-healthy-main-thread.txt" "$G/validation/"
    scp -q "perf2bm:$R/logs/superseded/*.jsonl" "$G/logs/superseded/"
    scp -q "perf2bm:$R/logs/superseded-empty-layout/*.jsonl" "perf2bm:$R/logs/superseded-empty-layout/*.out" "$G/logs/superseded-empty-layout/"
    for s in install-templates.sh install-tb.sh setup-qubes.sh mk-dbg-template.sh mk-variants.sh net-setup.sh fix-cache.sh marionette-debug.sh scripts/spin-validate.sh scripts/kit-test.sh; do
        scp -q "perf2bm:$R/$s" "$G/setup/"
    done
fi
rm -rf "$B" "$L/proof-final"
mkdir -p "$B/scripts/setup"
cp -r "$L/proof-stage/." "$B/"
cp -r "$G/logs" "$B/"
cp "$G/validation/gdb-healthy-main-thread.txt" "$B/capture-kit-validation/"
cp "$G/setup/"* "$B/scripts/setup/"
cp "$L/scripts/gdbshot.sh" "$L/scripts/wdcheck.sh" "$L/scripts/tbf_table.py" "$B/scripts/"
python3 "$L/scripts/tbf_table.py" "$B/logs" | sed '/^TOTAL /d' > "$B/rates.md"
python3 "$L/scripts/sanitize.py" "$B" "$F"
echo "files: $(find "$F" -type f | wc -l)  size: $(du -sh "$F" | cut -f1)"
grep -rn -I -E 'perf[0-9]bm|amd1bm|\baws[0-9]?\b|\be2e1\b|FORUM-TB|e2e-tbf|/srv/qubes-lab|/srv/lanes|lab-dom0|i-0[0-9a-f]{6,}' "$F" | head -20 || true
grep -rn -I -o -E '\b([0-9]{1,3}\.){3}[0-9]{1,3}\b' "$F" | grep -v -E ':(10\.13[789]\.|127\.|0\.)' | sort -u | head -20 || true
grep -rln -E 'TOTAL_ALL|TOTAL_PRE|TOTAL_NORM|STEP_RANGE|STEP_COUNT|FWDBACK_N|WATCHDOG_KILLS|HEALTHY_N|MIN_COLOURS|RATES_TABLE' "$F" || true
