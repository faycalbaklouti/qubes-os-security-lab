#!/bin/bash
set -u
L=u36
sh /srv/e2e/scripts/lab-capacity.sh 16 || exit 3
mkdir -p /srv/e2e/$L/vm
if [ ! -f /srv/e2e/$L/vm/$L.qcow2 ]; then
  qemu-img create -q -f qcow2 -b /srv/e2e/base/base-r44dev-20261214.qcow2 -F qcow2 /srv/e2e/$L/vm/$L.qcow2
fi
qemu-img info /srv/e2e/$L/vm/$L.qcow2 | sed -n 1,8p
cd /srv/e2e/$L
LAB_SMP=8 LAB_MEM=16384 NO_WAIT=1 /srv/e2e/scripts/boot-lab-r44dev.sh $L
nohup env VMDIR=/srv/e2e/$L/vm BOOT_TIMEOUT=2400 python3 /srv/e2e/scripts/unlock-wait-r44dev.py > /srv/e2e/$L/unlock.log 2>&1 &
echo "unlock-wait started"
