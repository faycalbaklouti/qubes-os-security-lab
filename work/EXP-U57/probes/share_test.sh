#!/bin/bash
# usage: share_test.sh <label>   (both qubes run avx_count on one pCPU, 3 trials)
. /root/e2e/EXP-U57/u57lib.sh
label=$1
xl vcpu-pin "$A" 0 4
xl vcpu-pin "$B" 0 4
meta "$label"
for i in 1 2 3; do
    qvm-run -p "$A" '/home/user/avx_count 10000' > "$L/$label.a$i" 2>&1 &
    qvm-run -p "$B" '/home/user/avx_count 10000' > "$L/$label.b$i" 2>&1
    wait
    echo "SHARE trial=$i a=$(grep -o 'blocks=[0-9]*' "$L/$label.a$i") b=$(grep -o 'blocks=[0-9]*' "$L/$label.b$i")"
done | tee "$L/$label.share"
xl vcpu-pin "$A" 0 all
xl vcpu-pin "$B" 0 all
