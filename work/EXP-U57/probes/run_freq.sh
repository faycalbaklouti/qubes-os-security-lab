#!/bin/bash
# usage: run_freq.sh <label> <pcpu_tx> <pcpu_rx> <slot_ms> <bits> <rx_ms> [<burst> <sleep_us>]
. /root/e2e/EXP-U57/u57lib.sh
label=$1 ptx=$2 prx=$3 slot=$4 bits=$5 rxms=$6 burst=${7:-0} nap=${8:-0}
xl vcpu-pin "$B" 0 "$ptx"
xl vcpu-pin "$A" 0 "$prx"
meta "$label"
{
    echo "run=freq pcpu_tx=$ptx pcpu_rx=$prx slot_ms=$slot bits=$bits rx_ms=$rxms burst=$burst sleep_us=$nap"
    for c in $ptx $prx; do xenpm get-cpufreq-para "$c"; done
} >> "$L/$label.meta" 2>&1
qvm-run -p "$A" "/home/user/freq_rx $rxms $burst $nap" > "$L/$label.rx" 2> "$L/$label.rx.err" &
rxpid=$!
sleep 2.5
qvm-run -p "$B" "/home/user/u57_tx $slot avx2 sleep $bits" > "$L/$label.tx" 2> "$L/$label.tx.err"
wait "$rxpid"
grep -E '^META' "$L/$label.rx"
grep -E '^TX' "$L/$label.tx" | head -1
