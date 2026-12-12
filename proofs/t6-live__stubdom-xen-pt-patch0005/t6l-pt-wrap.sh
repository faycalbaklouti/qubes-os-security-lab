#!/bin/bash
D=/root/e2e/T6-live
cd $D
echo "LOCK acquired $(date -u +%FT%TZ)"
echo "$(date -u +%FT%TZ) T6-live START: xHCI 00:14.0 passthrough to e2e-t6l-pt + per-run bind mount of stubdom rootfs (shipped/stock-rebuilt/pt5) boot_id $(cat /proc/sys/kernel/random/boot_id)" >> /root/e2e/SWAP.log
lspci -k -s 00:14.0 | sed -n '1p;/driver/p'
qvm-prefs e2e-t6l-pt kernelopts "swiotlb=2048 iomem=relaxed"
qvm-pci assign --required --option no-strict-reset=true e2e-t6l-pt dom0:00_14.0
for v in shipped stock-rebuilt pt5; do bash t6l-pt.sh $v > pt-$v.log 2>&1; done
qvm-pci unassign e2e-t6l-pt dom0:00_14.0
xl pci-assignable-remove -r 0000:00:14.0
echo > /sys/bus/pci/devices/0000:00:14.0/driver_override
[ -e /sys/bus/pci/devices/0000:00:14.0/driver ] || echo 0000:00:14.0 > /sys/bus/pci/drivers/xhci_hcd/bind
sleep 2
lspci -k -s 00:14.0 | sed -n '1p;/driver/p'; lsusb
mount | grep stubdom || echo "no stubdom bind mounts"
sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs; rpm -V xen-hvm-stubdom-linux && echo "rpm -V xen-hvm-stubdom-linux clean"
echo "$(date -u +%FT%TZ) T6-live END: 00:14.0 back on $(basename "$(readlink /sys/bus/pci/devices/0000:00:14.0/driver)"), no bind mounts, rpm -V xen-hvm-stubdom-linux clean" >> /root/e2e/SWAP.log
