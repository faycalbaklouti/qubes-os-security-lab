#!/bin/sh
set -u
top=/srv/qubes-lab/runs/EXP-U56/fuzz
out=$top/triage/final
mkdir -p "$out"
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) start $(date -u +%FT%TZ)" >"$out/meta.txt"
for run in "$top"/run-emul-* "$top"/run-policy-*; do
    for a in "$run"/artifacts/*; do
        [ -f "$a" ] || continue
        for v in 4.19.6 4.22.0; do
            case "$run" in
            *emul*) bin=$top/xen-$v/tools/fuzz/x86_instruction_emulator/libfuzzer-harness ;;
            *) bin=$top/xen-$v/tools/fuzz/cpu-policy/lf-policy-fuzzer ;;
            esac
            t0=$(date +%s.%N)
            ASAN_OPTIONS=abort_on_error=1:detect_leaks=0 timeout 120 nice -n 10 "$bin" -runs=3 -timeout=60 -close_fd_mask=1 "$a" >"$out/$(basename "$run")-$(basename "$a")-$v.log" 2>&1
            rc=$?
            t1=$(date +%s.%N)
            echo "$(basename "$run") $(basename "$a") on $v: rc $rc, $(echo "$t1 - $t0" | bc) s, $(grep -c -E 'ERROR: AddressSanitizer|ALARM: working on the last Unit|runtime error' "$out/$(basename "$run")-$(basename "$a")-$v.log") alarms" | tee -a "$out/summary.txt"
        done
    done
done
echo TRIAGE-END
