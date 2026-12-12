#!/bin/bash
cd /root/e2e/T6-live
echo "LOCKs acquired $(date -u +%FT%TZ)"
echo "$(date -u +%FT%TZ) T6-live START: per-run bind mount of stubdom rootfs (shipped/gui17/stock-rebuilt) for e2e-t6l-hvm viewer-kill test boot_id $(cat /proc/sys/kernel/random/boot_id)" >> /root/e2e/SWAP.log
for v in shipped gui17 stock-rebuilt; do bash t6l-gui.sh $v 10 > gui-$v.log 2>&1; done
mount | grep stubdom || echo "no stubdom bind mounts"
rpm -V xen-hvm-stubdom-linux && echo "rpm -V xen-hvm-stubdom-linux clean"
echo "$(date -u +%FT%TZ) T6-live END: no bind mounts, rpm -V xen-hvm-stubdom-linux clean" >> /root/e2e/SWAP.log
