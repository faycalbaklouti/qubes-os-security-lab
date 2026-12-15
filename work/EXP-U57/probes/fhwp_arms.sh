#!/bin/bash
# usage: fhwp_arms.sh <boot-tag>   (control: the finder's published HWP pair, built from its source,
#                                   in the same arms: stock, performance, desired:35, stock again)
. /root/e2e/EXP-U57/u57lib.sh
t=$1
FPRE=00110011
para() { for c in 0 2 4 6 8 10; do xenpm get-cpufreq-para $c | grep -E 'cpu id|configured|energy|activity|desired'; done; }
restore() { xenpm set-cpufreq-cppc minimum:1 maximum:255 desired:0 energy-perf:128 act-window:0 2>/dev/null; }
frun() {
    label=$1
    xl vcpu-pin "$B" 0 2
    xl vcpu-pin "$A" 0 8
    meta "$label"
    start=$(( $(date +%s) + 5 ))
    echo "run=fhwp pcpu_tx=2 pcpu_rx=8 slot_ms=200 bits=$FPRE$PAY start=$start" >> "$L/$label.meta"
    qvm-run -p "$A" "/home/user/f_hwp_rx $start 200 8 72 $FPRE$PAY" > "$L/$label.rx" 2>&1 &
    qvm-run -p "$B" "/home/user/f_hwp_tx $start 200 $FPRE$PAY" > "$L/$label.tx" 2>&1
    wait
    echo "$label $(grep -E '^SUMMARY' "$L/$label.rx")"
}
para > "$L/$t-fhwp-para-before.txt"
frun "$t-fstock"
xenpm set-cpufreq-cppc performance 2>/dev/null
frun "$t-fperf"
restore
xenpm set-cpufreq-cppc desired:35 2>/dev/null
frun "$t-fdes35"
restore
para > "$L/$t-fhwp-para-restored.txt"
diff "$L/$t-fhwp-para-before.txt" "$L/$t-fhwp-para-restored.txt" && echo "HWP request restored to stock" || echo "HWP RESTORE MISMATCH"
frun "$t-fstock2"
