#!/bin/bash
# usage: run-target.sh <build> <target> <seconds> <cpu>
# One libFuzzer job pinned to one CPU, as in EXP-U20 (fork=1, timeout 25 s,
# rss limit 3 GB), with the target's harness switches from targets.sh.
set -u
B=$1 T=$2 SECS=$3 CPU=$4
U=${EXPU47_ROOT:-/srv/e2e/u47}
. "$U/harness/targets.sh"
BIN=$U/bin/$B/qemu-fuzz-i386
J=$U/campaign/$B/$T
mkdir -p "$J/corpus" "$J/artifacts"
cd "$J"
{
  echo "== $B $T start $(date -u +%FT%TZ) secs=$SECS cpu=$CPU host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) bin_sha256=$(sha256sum "$BIN" | cut -c1-16) corpus_in=$(ls corpus | wc -l)"
  echo "QEMU_FUZZ_ARGS=${ARGS[$T]}"
  echo "QEMU_FUZZ_OBJECTS=${OBJS[$T]}"
  echo "ENVS=${ENVS[$T]:-} FLAGS=${FLAGS[$T]:-}"
} >> run.log
unset EXPU20_GFX_UPDATE EXPU47_FORK EXPU47_XEN_PLATFORM EXPU47_FAKE_SYSFS EXPU47_WATCHDOG EXPU47_CHILD_TIMEOUT
for kv in ${ENVS[$T]:-}; do export "$kv"; done
export QEMU_FUZZ_ARGS="${ARGS[$T]} -L $U/bin/$B/pc-bios" QEMU_FUZZ_OBJECTS="${OBJS[$T]}"
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1:abort_on_error=0
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=$U/harness/ubsan.supp
taskset -c "$CPU" nice -n 19 timeout $((SECS + 600)) "$BIN" --fuzz-target=generic-fuzz \
  -fork=1 -ignore_crashes=1 -ignore_timeouts=1 -ignore_ooms=1 \
  -max_total_time="$SECS" -rss_limit_mb=3072 -timeout=25 -detect_leaks=0 ${FLAGS[$T]:-} \
  -artifact_prefix="$J/artifacts/" -print_final_stats=1 corpus/ >> fuzz.log 2>&1
rc=$?
echo "== $B $T end $(date -u +%FT%TZ) rc=$rc corpus=$(ls corpus | wc -l) artifacts=$(ls artifacts | wc -l)" >> run.log
