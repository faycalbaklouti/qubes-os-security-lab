#!/bin/bash
set -u
L=u36f
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
sh /srv/e2e/scripts/lab-capacity.sh 14 || exit 3
mkdir -p /srv/e2e/$L/vm
if [ ! -f /srv/e2e/$L/vm/$L.qcow2 ]; then
  qemu-img info nbd://<private-ip>:10836 | head -5 || exit 6
  qemu-img create -q -f qcow2 -b nbd://<private-ip>:10836 -F raw /srv/e2e/$L/vm/$L.qcow2 || exit 6
fi
qemu-img info /srv/e2e/$L/vm/$L.qcow2 | sed -n 1,10p
cd /srv/e2e/$L
LAB_SMP=6 LAB_MEM=14336 NO_WAIT=1 bash /srv/e2e/$L/boot-lab-r44dev-nbd.sh $L
kill -0 "$(cat /srv/e2e/$L/vm/qemu.pid 2>/dev/null)" 2>/dev/null || exit 4
nohup env VMDIR=/srv/e2e/$L/vm BOOT_TIMEOUT=2400 python3 /srv/e2e/$L/unlock-wait-r44dev.py > /srv/e2e/$L/unlock.log 2>&1 &
echo "unlock-wait started pid=$!"
