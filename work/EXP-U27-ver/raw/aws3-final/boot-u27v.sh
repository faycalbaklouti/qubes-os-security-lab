#!/bin/bash
# EXP-U27-ver: create and boot the private nested lab u27v on aws3 (overlay on the shared read-only base)
set -u
LAB=u27v; DIR=/srv/e2e/$LAB; VM=$DIR/vm
LOG=/srv/qubes-lab/runs/EXP-U27-ver/logs/boot-lab.log
exec >> $LOG 2>&1
echo "== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0) load $(cut -d' ' -f1-3 /proc/loadavg)"
if [ -e $VM/$LAB.qcow2 ]; then echo "overlay exists already, not recreating"; else
  mkdir -p $VM
  qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2 && echo "overlay created"
fi
cat /srv/e2e/base/base.sha256
LAB_SMP=8 LAB_MEM=16384 BOOT_TIMEOUT=1500 /srv/e2e/scripts/boot-lab.sh $LAB
echo "BOOT_RC=$? $(date -u +%FT%TZ)"
