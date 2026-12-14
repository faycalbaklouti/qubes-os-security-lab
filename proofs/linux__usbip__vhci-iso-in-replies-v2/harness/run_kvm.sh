#!/bin/bash
set -uo pipefail
W=/srv/e2e/usbip-yl-v2
cd $W
mkdir -p logs
echo "== kvm matrix start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run) qemu=$(qemu-system-x86_64 --version | head -1)" | tee -a logs/matrix-kvm.out
if ! sh /srv/e2e/scripts/lab-capacity.sh 8 | tee -a logs/matrix-kvm.out; then echo "CAPACITY NOT OK, not starting" | tee -a logs/matrix-kvm.out; exit 3; fi
ACCEL=kvm QTIMEOUT=240 TMUL=1 python3 harness/run_list.py 3 "$(cat triples.txt)" 2>&1 | tee -a logs/matrix-kvm.out
echo "== kvm matrix end $(date -u +%FT%TZ)" | tee -a logs/matrix-kvm.out
