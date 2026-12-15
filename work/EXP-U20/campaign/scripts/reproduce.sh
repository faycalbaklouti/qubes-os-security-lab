#!/bin/bash
# usage: reproduce.sh <target> <artifact> <binary-variant> <outdir>
# Turns a fuzzer artifact into a standalone qtest trace with QEMU's own
# scripts/oss-fuzz/reorder_fuzzer_qtest_trace.py and replays it on the plain
# ASan/UBSan qemu-system-i386 of build-<binary-variant> (no fuzzer, no harness hook).
set -u
T=$1 A=$2 BV=$3 O=$4
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
. "$D/targets.sh"
mkdir -p "$O"
"$D/triage.sh" "$T" "$A" "$BV" trace > /dev/null
python3 "$D/build-$BV/scripts/oss-fuzz/reorder_fuzzer_qtest_trace.py" "${A}.on-$BV.trace.txt" > "$O/repro.qtest"
echo "python3 qtest-lockstep.py repro.qtest qemu-system-i386 -display none -machine accel=qtest -m 512M ${ARGS[$T]}" > "$O/repro.cmd"
export ASAN_OPTIONS=detect_leaks=0:symbolize=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=$D/ubsan.supp
taskset -c 0-7 timeout 300 python3 "$D/qtest-lockstep.py" "$O/repro.qtest" "$D/build-$BV/build/qemu-system-i386" \
  -display none -machine accel=qtest -m 512M ${ARGS[$T]} -L "$D/build-$BV/pc-bios" > "$O/replay-on-$BV.txt" 2>&1
rc=$?
echo "$(wc -l < "$O/repro.qtest") qtest lines; replay rc=$rc on $BV: $(grep -aoE 'ERROR: [A-Za-z]+Sanitizer: [a-z-]+|runtime error: .{0,70}|Assertion .{0,80}' "$O/replay-on-$BV.txt" | head -1)"
