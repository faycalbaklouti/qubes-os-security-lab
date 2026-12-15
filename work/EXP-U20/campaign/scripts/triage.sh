#!/bin/bash
# usage: triage.sh <target> <artifact> <binary-variant> [trace]
# Replays one fuzzer artifact on build-<binary-variant> with the target's environment,
# saves the sanitizer report next to the artifact and prints a dedup signature
# (error kind + first three QEMU frames). With "trace", also writes the qtest trace.
set -u
T=$1 A=$2 BV=$3 MODE=${4:-}
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
. "$D/targets.sh"
BIN=$D/build-$BV/build/qemu-fuzz-i386
OUT=${A}.on-$BV.txt
export QEMU_FUZZ_ARGS="${ARGS[$T]} -L $D/build-$BV/pc-bios" QEMU_FUZZ_OBJECTS="${OBJS[$T]}"
if [ -n "${GFX[$T]:-}" ]; then export EXPU20_GFX_UPDATE=1; else unset EXPU20_GFX_UPDATE; fi
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=$D/ubsan.supp
if [ "$MODE" = trace ]; then
  export QTEST_LOG=1 FUZZ_SERIALIZE_QTEST=1
  OUT=${A}.on-$BV.trace.txt
fi
taskset -c 0-7 timeout 120 "$BIN" --fuzz-target=generic-fuzz -timeout=60 -runs=1 "$A" > "$OUT" 2>&1
rc=$?
kind=$(grep -aoE 'ERROR: (AddressSanitizer|UndefinedBehaviorSanitizer|LeakSanitizer): [a-zA-Z-]+|runtime error: [^:]{0,60}|Assertion .{0,80} failed|ALARM: working on the last Unit for [0-9]+ seconds|out-of-memory|deadly signal' "$OUT" | head -1)
frames=$(grep -aE '^ +#[0-9]+ 0x[0-9a-f]+ in ' "$OUT" | grep -avE 'libc\.so|__asan|__ubsan|__sanitizer|fuzzer::|LLVMFuzzer|libFuzzer|abort|raise|pthread_kill|__assert|qemu-fuzz-i386\+|_start|__libc' | head -3 | sed -E 's/^ +#[0-9]+ 0x[0-9a-f]+ in ([^ ]+) .*\/([^/]+:[0-9]+):[0-9]+$/\1@\2/; s/^ +#[0-9]+ 0x[0-9a-f]+ in ([^ ]+) .*/\1/' | tr '\n' ' ')
echo "SIG rc=$rc bin=$BV kind=[$kind] frames=[$frames] file=$(basename "$A")"
