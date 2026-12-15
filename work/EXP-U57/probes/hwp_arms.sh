#!/bin/bash
# usage: hwp_arms.sh <boot-tag>   (stock HWP, performance preset, stock again; restores the stock request)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
para() { for c in 0 2 4 6 8 10; do xenpm get-cpufreq-para $c | grep -E 'cpu id|configured|energy|activity|desired'; done; }
freq_set() {
    bash "$D/run_freq.sh" "$1-freq-200a" 2 8 200 "$PRE$PAY" 21000
    bash "$D/run_freq.sh" "$1-freq-200b" 2 8 200 "$PRE$PAY" 21000
    bash "$D/run_freq.sh" "$1-freq-100" 2 8 100 "$PRE$PAY" 12000
}
para > "$L/$t-hwp-para-before.txt"
freq_set "$t-hwpstock"
xenpm set-cpufreq-cppc performance
para > "$L/$t-hwp-para-performance.txt"
freq_set "$t-hwpperf"
xenpm set-cpufreq-cppc minimum:1 maximum:255 desired:0 energy-perf:128 act-window:0
para > "$L/$t-hwp-para-restored.txt"
if diff "$L/$t-hwp-para-before.txt" "$L/$t-hwp-para-restored.txt"; then
    echo "HWP request restored to stock"
else
    echo "HWP RESTORE MISMATCH"
fi
freq_set "$t-hwpstock2"
