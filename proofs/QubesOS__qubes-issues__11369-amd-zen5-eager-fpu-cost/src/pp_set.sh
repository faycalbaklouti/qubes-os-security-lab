#!/bin/bash
. <lab>/recheck/lib.sh
label=${1:?label}
runs=${2:-10}
meta "$label"
for arm in same-pcpu unpinned; do
    if [ "$arm" = same-pcpu ]; then
        xl vcpu-pin "$A" 0 4; xl vcpu-pin "$B" 0 4
    else
        xl vcpu-pin "$A" 0 all; xl vcpu-pin "$B" 0 all
    fi
    for i in $(seq "$runs"); do
        r=$(qvm-run -p "$A" "rm -f /home/user/pp.out; qrexec-client-vm $B e2e.HwEcho /home/user/pingpong 2000 20000 /home/user/pp.out; cat /home/user/pp.out" 2>&1)
        echo "PP arm=$arm i=$i $r"
    done
done | tee "$L/$label.pp"
xl vcpu-pin "$A" 0 all; xl vcpu-pin "$B" 0 all
