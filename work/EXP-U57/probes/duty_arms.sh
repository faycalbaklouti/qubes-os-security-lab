#!/bin/bash
# usage: duty_arms.sh <boot-tag>   (duty-cycled receiver: stock, performance, desired:35, stock again)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
para() { for c in 0 2 4 6 8 10; do xenpm get-cpufreq-para $c | grep -E 'cpu id|configured|energy|activity|desired'; done; }
restore() { xenpm set-cpufreq-cppc minimum:1 maximum:255 desired:0 energy-perf:128 act-window:0 2>/dev/null; }
dset() {
    bash "$D/run_freq.sh" "$1-d9a" 2 8 200 "$PRE$PAY" 21000 100 900
    bash "$D/run_freq.sh" "$1-d9b" 2 8 200 "$PRE$PAY" 21000 100 900
    bash "$D/run_freq.sh" "$1-d2" 2 8 200 "$PRE$PAY" 21000 100 4000
}
para > "$L/$t-duty-para-before.txt"
dset "$t-dstock"
xenpm set-cpufreq-cppc performance 2>/dev/null
para > "$L/$t-duty-para-performance.txt"
dset "$t-dperf"
restore
xenpm set-cpufreq-cppc desired:35 2>/dev/null
para > "$L/$t-duty-para-desired35.txt"
dset "$t-ddes35"
restore
para > "$L/$t-duty-para-restored.txt"
diff "$L/$t-duty-para-before.txt" "$L/$t-duty-para-restored.txt" && echo "HWP request restored to stock" || echo "HWP RESTORE MISMATCH"
dset "$t-dstock2"
