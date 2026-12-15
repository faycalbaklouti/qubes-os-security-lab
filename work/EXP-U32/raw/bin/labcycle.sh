#!/bin/bash
# EXP-U32 (runs on aws4): power dom0 off cleanly if the lab still runs, then boot it again.
# Usage: [IOMMU=1] [SDCARD_AT_BOOT=card.img] labcycle.sh   (IOMMU=1 adds the emulated VT-d)
set -u
B=/srv/e2e/u32
if [ -f $B/vm/qemu.pid ] && kill -0 "$(cat $B/vm/qemu.pid)" 2>/dev/null; then
  timeout 300 $B/bin/d0.sh "qvm-shutdown --all --wait --timeout 120 >/dev/null 2>&1; sync; systemctl poweroff" >/dev/null 2>&1
  for i in $(seq 1 90); do kill -0 "$(cat $B/vm/qemu.pid)" 2>/dev/null || break; sleep 5; done
  if kill -0 "$(cat $B/vm/qemu.pid)" 2>/dev/null; then echo "QEMU still running after poweroff"; exit 1; fi
fi
echo "CYCLE_BOOT $(date -u +%FT%TZ) iommu=${IOMMU:-0} card=${SDCARD_AT_BOOT:-none}"
LAB_SMP=4 LAB_MEM=10240 $B/bin/boot-u32.sh
rc=$?
echo "BOOT_EXIT=$rc $(date -u +%FT%TZ)"
timeout 120 $B/bin/d0.sh "echo dom0 boot_id=\$(cat /proc/sys/kernel/random/boot_id); xl info | grep -E 'virt_caps|xen_version'; xl dmesg | grep -i -E 'iommu|vt-d|dmar|intremap' | head -8; lspci -nnk -s 00:05.0"
