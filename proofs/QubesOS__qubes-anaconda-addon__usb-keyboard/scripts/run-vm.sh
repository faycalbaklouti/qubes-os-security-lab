#!/bin/bash
# run-vm.sh <tag> <disk.qcow2> [install]   -- boots the i3 test VM (4 vCPU, 10 GiB, q35/SeaBIOS, xHCI + USB keyboard + USB tablet)
set -euo pipefail
TAG=$1; DISK=$2; D=/srv/e2e/runs/i3/vm/$TAG; mkdir -p $D
rm -f $D/qmp.sock $D/hvc1.sock $D/vnc.sock
EXTRA=()
if [ "${3:-}" = install ]; then
  EXTRA+=(-drive file=/srv/e2e/runs/i3/iso/Qubes-R4.3.2-x86_64.iso,media=cdrom,if=none,id=cd0,readonly=on -device ide-cd,drive=cd0,bus=ide.0,bootindex=0)
  EXTRA+=(-drive file=/srv/e2e/runs/i3/vm/ks.iso,media=cdrom,if=none,id=cd1,readonly=on -device ide-cd,drive=cd1,bus=ide.1)
fi
exec qemu-system-x86_64 -name i3-$TAG \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -cpu host,+vmx,+invtsc -smp 4 -m 10240 ${IOMMU:+-device intel-iommu,intremap=on,caching-mode=on} \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file=$DISK,format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  "${EXTRA[@]}" \
  -netdev user,id=net0 -device e1000e,netdev=net0 \
  -device qemu-xhci,id=xhci -device usb-kbd,bus=xhci.0 -device usb-tablet,bus=xhci.0 \
  -device virtio-serial-pci -chardev socket,id=hvc1,path=$D/hvc1.sock,server=on,wait=off -device virtconsole,chardev=hvc1,name=hvc1 \
  -serial file:$D/com1-$(date +%H%M%S).log \
  -qmp unix:$D/qmp.sock,server=on,wait=off -vnc unix:$D/vnc.sock -display none \
  -pidfile $D/qemu.pid -daemonize
