#!/bin/bash
# usage: run_overhead.sh <label>
. /root/e2e/EXP-U57/u57lib.sh
label=$1
out=$L/$label.overhead
meta "$label"
xl vcpu-pin "$A" 0 all
xl vcpu-pin "$B" 0 all
{
    echo "== hcall_bench (7 runs each)"
    "$D/hcall_bench" xenver 1 1000000 7
    "$D/hcall_bench" evtchn 1 1000000 7
    "$D/hcall_bench" yield 1 1000000 7
    "$D/hcall_bench" evtchn 4 500000 7
    "$D/hcall_bench" yield 4 500000 7

    echo "== qrexec call latency: 3 rounds of 30 x qvm-run -p $A true"
    for round in 1 2 3; do
        for i in $(seq 30); do
            t0=$(date +%s%N)
            qvm-run -p "$A" true
            t1=$(date +%s%N)
            echo "QREXEC round=$round i=$i ms=$(( (t1 - t0) / 1000 ))e-3"
        done
    done

    echo "== qrexec bulk: 5 x 1 GiB from $A to dom0"
    for i in 1 2 3 4 5; do
        t0=$(date +%s%N)
        n=$(qvm-run -p "$A" 'head -c 1073741824 /dev/zero' | wc -c)
        t1=$(date +%s%N)
        echo "BULK i=$i bytes=$n ms=$(( (t1 - t0) / 1000000 ))"
    done

    echo "== qube start: 3 x (qvm-shutdown --wait $B; qvm-start $B)"
    for i in 1 2 3; do
        qvm-shutdown --wait "$B"
        t0=$(date +%s%N)
        qvm-start "$B"
        t1=$(date +%s%N)
        echo "START i=$i ms=$(( (t1 - t0) / 1000000 ))"
    done
} > "$out" 2>&1
grep -E '^(RUN|BULK|START)' "$out"
