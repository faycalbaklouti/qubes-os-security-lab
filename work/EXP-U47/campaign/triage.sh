#!/bin/bash
# usage: triage.sh <target> <artifact> <build> [trace]
# Replays one artifact on bin/<build> with the target's environment, without
# fork mode (each fork-mode input starts from the post-boot state, which is
# what a fresh replay process has too), saves the report next to the artifact
# and prints a dedup signature: error kind + first three QEMU frames. With
# "trace", also writes the serialized qtest trace.
set -u
T=$1 A=$2 B=$3 MODE=${4:-}
U=${EXPU47_ROOT:-/srv/e2e/u47}
. "$U/harness/targets.sh"
BIN=${EXPU47_BIN:-$U/bin/$B/qemu-fuzz-i386}
BIOS=${EXPU47_BIOS:-$U/bin/$B/pc-bios}
OUT=${A}.on-$B.txt
unset EXPU20_GFX_UPDATE EXPU47_FORK EXPU47_XEN_PLATFORM EXPU47_FAKE_SYSFS EXPU47_WATCHDOG EXPU47_CHILD_TIMEOUT
for kv in ${ENVS[$T]:-}; do
  case "$kv" in EXPU47_FORK=*|EXPU47_WATCHDOG=*) ;; *) export "$kv";; esac
done
export QEMU_FUZZ_ARGS="${ARGS[$T]} -L $BIOS" QEMU_FUZZ_OBJECTS="${OBJS[$T]}"
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:handle_abort=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=$U/harness/ubsan.supp
if [ "$MODE" = trace ]; then
  export QTEST_LOG=1 FUZZ_SERIALIZE_QTEST=1
  OUT=${A}.on-$B.trace.txt
fi
nice -n 10 timeout 120 "$BIN" --fuzz-target=generic-fuzz -timeout=60 -runs=1 "$A" > "$OUT" 2>&1
rc=$?
kind=$(grep -aoE 'ERROR: (AddressSanitizer|UndefinedBehaviorSanitizer|LeakSanitizer): [a-zA-Z-]+|runtime error: [^:]{0,60}|Assertion .{0,80} failed|assertion failed[^:]{0,80}|ALARM: working on the last Unit for [0-9]+ seconds|out-of-memory|deadly signal' "$OUT" | head -1)
frames=$(grep -aE '^ +#[0-9]+ 0x[0-9a-f]+ in ' "$OUT" | grep -avE 'libc\.so|libglib|__asan|__ubsan|__sanitizer|fuzzer::|LLVMFuzzer|libFuzzer|abort|raise|pthread_kill|__assert|qemu-fuzz-i386\+|_start|__libc|g_assertion' | head -3 | sed -E 's/^ +#[0-9]+ 0x[0-9a-f]+ in ([^ ]+) .*\/([^/]+:[0-9]+):[0-9]+$/\1@\2/; s/^ +#[0-9]+ 0x[0-9a-f]+ in ([^ ]+) .*/\1/' | tr '\n' ' ')
echo "SIG rc=$rc bin=$B kind=[$kind] frames=[$frames] file=$(basename "$A")"
