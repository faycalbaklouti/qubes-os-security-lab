#!/bin/bash
# usage: smoke.sh <variant>: 20-second run of every target, to check that each target's
# QEMU_FUZZ_OBJECTS match something and coverage grows before the real campaign.
set -u
B=$1
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
. "$D/targets.sh"
BIN=$D/build-$B/build/qemu-fuzz-i386
O=$D/smoke/$B
mkdir -p "$O"
run_one() {
  local T=$1
  mkdir -p "$O/$T/corpus"
  (
    export QEMU_FUZZ_ARGS="${ARGS[$T]} -L $D/build-$B/pc-bios" QEMU_FUZZ_OBJECTS="${OBJS[$T]}"
    [ -n "${GFX[$T]:-}" ] && export EXPU20_GFX_UPDATE=1
    export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1 UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=$D/ubsan.supp
    cd "$O/$T" && taskset -c 0-7 nice -n 10 timeout 120 "$BIN" --fuzz-target=generic-fuzz \
      -max_total_time=20 -detect_leaks=0 -artifact_prefix="$O/$T/" corpus/ > smoke.log 2>&1
    echo "rc=$?" >> smoke.log
  )
  printf '%-12s matched=%s  %s  %s\n' "$T" \
    "$(grep -cE '^ *\* |Matching|matched' "$O/$T/smoke.log")" \
    "$(grep -oE 'cov: [0-9]+ ft: [0-9]+' "$O/$T/smoke.log" | tail -1)" \
    "$(grep -E '^rc=|ERROR: |SUMMARY: |deadly signal' "$O/$T/smoke.log" | head -3 | tr '\n' ' ')"
}
for T in ${ONLY:-${!ARGS[@]}}; do run_one "$T" & done
wait
