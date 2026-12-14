#!/bin/bash
set -uo pipefail
W=/srv/lanes/USBIP-YL-V3/w
cd $W
mkdir -p logs
CASES="uvc-np-less uvc-bad-f0 uvc-bad-f1 uac-bad-end sg-ok sg-bad uvc-normal uac-normal uvc-ctl-f0 uvc-ctl-f1 uac-ctl-end"
T=""
for k in 1 2 3; do for c in $CASES; do for g in base yl-v3; do T="$T,$g:$c:$k"; done; done; done
T=${T#,}
echo "$T" > triples-tcg.txt
echo "== tcg matrix start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run) qemu=$(qemu-system-x86_64 --version | head -1)" | tee -a logs/matrix-tcg.out
ACCEL=tcg QTIMEOUT=600 TMUL=2 nice -n 10 python3 harness/run_list.py 3 "$T" 2>&1 | tee -a logs/matrix-tcg.out
echo "== tcg matrix end $(date -u +%FT%TZ)" | tee -a logs/matrix-tcg.out
