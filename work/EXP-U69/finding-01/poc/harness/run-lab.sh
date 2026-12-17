#!/bin/bash
set -u
cd /srv/e2e/EXP-U69/lab2
FINDING=$1; ARM=$2; shift 2
L=/srv/qubes-lab/runs/completion-20261212/EXP-U69/$FINDING/poc/logs/$ARM
mkdir -p $L
./vm-stop.sh
./vm-start.sh
for i in $(seq 1 90); do grep -a -q EXPU69_DOM0_READY serial.log 2>/dev/null && break; sleep 2; done
grep -a EXPU69_DOM0_READY serial.log || { echo "dom0 not ready"; tail -40 serial.log; exit 1; }
for i in $(seq 1 30); do ./vmssh true 2>/dev/null && break; sleep 2; done
echo "L0 host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) L0_ksm_run=$(cat /sys/kernel/mm/ksm/run) qemu=$(qemu-system-x86_64 --version | head -1)" | tee $L/l0.txt
./vmssh "/root/$* " > $L/run.out 2>&1
./vmssh "tar -C /root/logs -cf - $ARM" | tar -C $L/.. -xf -
cp serial.log $L/serial.log
./vm-stop.sh
tail -30 $L/run.out
echo RUN_LAB_DONE $ARM
