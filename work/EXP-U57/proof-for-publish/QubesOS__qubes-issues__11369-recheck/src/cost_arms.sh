#!/bin/bash
# usage: cost_arms.sh <boot-tag>   (overhead set under stock HWP, then under the performance preset; restores stock)
. /root/recheck/u57lib.sh
t=$1
para() { for c in 0 2 4 6 8 10; do xenpm get-cpufreq-para $c | grep -E 'cpu id|configured|energy|activity|desired'; done; }
para > "$L/$t-cost-para-before.txt"
bash "$D/run_overhead.sh" "$t-cost-hwpstock"
xenpm set-cpufreq-cppc performance 2>/dev/null
bash "$D/run_overhead.sh" "$t-cost-hwpperf"
xenpm set-cpufreq-cppc minimum:1 maximum:255 desired:0 energy-perf:128 act-window:0 2>/dev/null
para > "$L/$t-cost-para-restored.txt"
diff "$L/$t-cost-para-before.txt" "$L/$t-cost-para-restored.txt" && echo "HWP request restored to stock" || echo "HWP RESTORE MISMATCH"
bash "$D/share_test.sh" "$t-share"
