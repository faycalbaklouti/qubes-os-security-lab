#!/bin/sh
# usage: fuzz-restart-emul.sh <label of the segment being stopped, e.g. seg2>
set -u
top=/srv/qubes-lab/runs/EXP-U56/fuzz
seg=$1
for v in 4.19.6 4.22.0; do
    pkill -TERM -f "^$top/xen-$v/tools/fuzz/x86_instruction_emulator/libfuzzer-harness -fork="
done
i=0
while pgrep -f "fuzz-run.sh [0-9.]+ emul" >/dev/null && [ $i -lt 90 ]; do
    sleep 2
    i=$((i + 1))
done
if pgrep -f "fuzz-run.sh [0-9.]+ emul" >/dev/null; then
    echo "RESTART-ABORTED emul campaigns still running"
    exit 3
fi
harness="$top/xen-[0-9.]+/tools/fuzz/x86_instruction_emulator/libfuzzer-harness"
pkill -TERM -f "$harness"
i=0
while pgrep -f "$harness" >/dev/null && [ $i -lt 15 ]; do
    sleep 2
    i=$((i + 1))
done
pkill -KILL -f "$harness"
sleep 1
for v in 4.19.6 4.22.0; do
    run=$top/run-emul-$v
    cp "$run/meta.txt" "$run/meta-$seg.txt"
    cp "$run/fuzz.log" "$run/fuzz-$seg.log"
    rm -rf "$run"/tmp/libFuzzerTemp.FuzzWithFork*.dir
    budget=$(sed -n 's/^workers [0-9]* seconds \([0-9]*\) .*/\1/p' "$run/meta-$seg.txt")
    started=$(sed -n 's/^ksm_run [0-9]* start \(.*\)$/\1/p' "$run/meta-$seg.txt")
    used=$(( $(date -u +%s) - $(date -u -d "$started" +%s) ))
    left=$((budget - used))
    echo "$v: $seg budget $budget used $used left $left"
    [ "$left" -gt 60 ] && setsid nohup sh "$top/fuzz-run.sh" "$v" emul 7 "$left" >/dev/null 2>&1 < /dev/null &
done
sleep 5
pgrep -af "fuzz-run.sh [0-9.]+ emul"
df -h / | tail -1
echo RESTART-DONE
