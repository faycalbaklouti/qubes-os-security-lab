#!/bin/bash
# usage: run_xin.sh <label> <pcpu> <slot_ms> <busy> <idle> <bits> <rx_ms>
. /root/e2e/EXP-U57/u57lib.sh
label=$1 pcpu=$2 slot=$3 busy=$4 idle=$5 bits=$6 rxms=$7
xl vcpu-pin "$A" 0 "$pcpu"
xl vcpu-pin "$B" 0 "$pcpu"
meta "$label"
echo "run=xin pcpu=$pcpu slot_ms=$slot busy=$busy idle=$idle bits=$bits rx_ms=$rxms" >> "$L/$label.meta"
qvm-run -p "$A" "/home/user/xin_rx $rxms 50000" > "$L/$label.rx" 2> "$L/$label.rx.err" &
rxpid=$!
sleep 1.5
qvm-run -p "$B" "/home/user/u57_tx $slot $busy $idle $bits" > "$L/$label.tx" 2> "$L/$label.tx.err"
wait "$rxpid"
grep -E '^(META|SUMMARY)' "$L/$label.rx"
grep -E '^TX' "$L/$label.tx" | head -1
