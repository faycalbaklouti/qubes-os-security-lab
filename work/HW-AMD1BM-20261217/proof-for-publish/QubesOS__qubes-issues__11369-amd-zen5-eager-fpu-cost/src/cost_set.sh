#!/bin/bash
. <lab>/recheck/lib.sh
t=${1:?boot-tag}
gov() { for c in 0 2 4 6 8 10 12 14; do xenpm get-cpufreq-para $c | grep -E 'cpu id|scaling_driver|current_governor|sampling_rate|up_threshold|turbo'; done; }
gov > "$L/$t-gov-before.txt"
bash "$D/run_overhead.sh" "$t-cost-ondemand"
bash "$D/pp_set.sh" "$t-pp-ondemand" 10
bash "$D/fpu_set.sh" "$t-fpu-ondemand" 5
xenpm set-scaling-governor performance
gov > "$L/$t-gov-performance.txt"
bash "$D/pp_set.sh" "$t-pp-performance" 10
bash "$D/fpu_set.sh" "$t-fpu-performance" 5 "share512 wake512"
xenpm set-scaling-governor ondemand
gov > "$L/$t-gov-restored.txt"
diff "$L/$t-gov-before.txt" "$L/$t-gov-restored.txt" > /dev/null && echo "GOVERNOR restored to ondemand" || echo "GOVERNOR RESTORE MISMATCH"
