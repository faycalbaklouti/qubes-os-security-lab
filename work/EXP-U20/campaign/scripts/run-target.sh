#!/bin/bash
# usage: run-target.sh <release4.3|main> <target> <seconds>
# One libFuzzer job, pinned to the lane's 8-core budget (cores 0-7) on aws2.
set -u
B=$1 T=$2 SECS=$3
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
. "$D/targets.sh"
BIN=$D/build-$B/build/qemu-fuzz-i386
J=$D/campaign/$B/$T
mkdir -p "$J/corpus" "$J/artifacts"
cd "$J"
echo "== $B $T start $(date -u +%FT%TZ) secs=$SECS host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)" >> run.log
echo "QEMU_FUZZ_ARGS=${ARGS[$T]}" >> run.log
echo "QEMU_FUZZ_OBJECTS=${OBJS[$T]} GFX=${GFX[$T]:-0}" >> run.log
export QEMU_FUZZ_ARGS="${ARGS[$T]} -L $D/build-$B/pc-bios" QEMU_FUZZ_OBJECTS="${OBJS[$T]}"
if [ -n "${GFX[$T]:-}" ]; then export EXPU20_GFX_UPDATE=1; else unset EXPU20_GFX_UPDATE; fi
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1:abort_on_error=0
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=$D/ubsan.supp
taskset -c 0-7 nice -n 10 timeout $((SECS + 600)) "$BIN" --fuzz-target=generic-fuzz \
  -fork=1 -ignore_crashes=1 -ignore_timeouts=1 -ignore_ooms=1 \
  -max_total_time="$SECS" -rss_limit_mb=3072 -timeout=25 -detect_leaks=0 \
  -artifact_prefix="$J/artifacts/" -print_final_stats=1 corpus/ >> fuzz.log 2>&1
echo "== $B $T end $(date -u +%FT%TZ) rc=$? corpus=$(ls corpus | wc -l) artifacts=$(ls artifacts | wc -l)" >> run.log
