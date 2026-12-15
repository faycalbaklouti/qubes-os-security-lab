#!/bin/bash
# usage: smoke.sh <build> <seconds> <target>...   (EXPU47_BIN overrides the binary path)
# Short single-core runs that show whether each target's devices realize, which
# memory regions it fuzzes and whether coverage grows.
set -u
B=$1 SECS=$2
shift 2
U=${EXPU47_ROOT:-/srv/e2e/u47}
. "$U/harness/targets.sh"
BIN=${EXPU47_BIN:-$U/bin/$B/qemu-fuzz-i386}
BIOS=${EXPU47_BIOS:-$U/bin/$B/pc-bios}
for T in "$@"; do
  O=$U/smoke/$B/$T
  rm -rf "$O"; mkdir -p "$O/corpus"
  (
    unset EXPU20_GFX_UPDATE EXPU47_FORK EXPU47_XEN_PLATFORM EXPU47_FAKE_SYSFS EXPU47_WATCHDOG EXPU47_CHILD_TIMEOUT
    for kv in ${ENVS[$T]:-}; do export "$kv"; done
    export QEMU_FUZZ_ARGS="${ARGS[$T]} -L $BIOS" QEMU_FUZZ_OBJECTS="${OBJS[$T]}"
    export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1
    export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=$U/harness/ubsan.supp
    cd "$O" && nice -n 19 timeout $((SECS + 120)) "$BIN" --fuzz-target=generic-fuzz \
      -max_total_time="$SECS" -timeout=25 -detect_leaks=0 ${FLAGS[$T]:-} \
      -artifact_prefix="$O/" corpus/ > smoke.log 2>&1
    echo "rc=$?" >> smoke.log
  )
  printf '%-16s regions=%-3s %-28s %s\n' "$T" \
    "$(grep -c '^  \* ' "$O/smoke.log")" \
    "$(grep -oE 'cov: [0-9]+ ft: [0-9]+' "$O/smoke.log" | tail -1)" \
    "$(grep -E '^rc=|ERROR: |SUMMARY: |deadly signal|EXP-U47: fork|requires|Failed|error' "$O/smoke.log" | head -4 | tr '\n' ' ')"
done
