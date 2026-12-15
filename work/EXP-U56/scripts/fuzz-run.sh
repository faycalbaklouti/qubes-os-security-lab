#!/bin/sh
# usage: fuzz-run.sh <version> <emul|policy> <workers> <seconds>
set -eu
v=$1 kind=$2 workers=$3 secs=$4
top=/srv/qubes-lab/runs/EXP-U56/fuzz
case $kind in
emul) bin=$top/xen-$v/tools/fuzz/x86_instruction_emulator/libfuzzer-harness; maxlen=4096; quiet=-close_fd_mask=1 ;;
policy) bin=$top/xen-$v/tools/fuzz/cpu-policy/lf-policy-fuzzer; maxlen=65536; quiet= ;;
esac
run=$top/run-$kind-$v
mkdir -p "$run/corpus" "$run/artifacts" "$run/tmp"
export TMPDIR="$run/tmp"
{
    echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
    echo "ksm_run $(cat /sys/kernel/mm/ksm/run) start $(date -u +%FT%TZ)"
    echo "binary $bin sha256 $(sha256sum "$bin" | cut -d' ' -f1)"
    echo "workers $workers seconds $secs max_len $maxlen TMPDIR $TMPDIR flags $quiet"
    echo "corpus_files_at_start $(ls "$run/corpus" | wc -l)"
} >"$run/meta.txt"
cd "$run"
ASAN_OPTIONS=abort_on_error=1:detect_leaks=0:symbolize=1 \
nice -n 10 "$bin" -fork="$workers" -ignore_crashes=1 -ignore_ooms=1 \
    -ignore_timeouts=1 -max_total_time="$secs" -timeout=10 -rss_limit_mb=2560 \
    -max_len="$maxlen" -print_final_stats=1 -artifact_prefix="$run/artifacts/" $quiet \
    "$run/corpus" >"$run/fuzz.log" 2>&1 || true
echo "end $(date -u +%FT%TZ)" >>"$run/meta.txt"
echo FUZZ-DONE >>"$run/meta.txt"
