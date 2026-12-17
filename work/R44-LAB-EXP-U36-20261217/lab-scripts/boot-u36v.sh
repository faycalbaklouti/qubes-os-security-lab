#!/bin/bash
# R44-LAB-EXP-U36: boot lab u36v. Emulated VT-d, so sys-net gets the e1000e at 00:03.0 by passthrough; keep the device list unchanged.
set -euo pipefail
LAB=u36v
VM=/srv/e2e/$LAB/vm
DISK="$VM/$LAB.qcow2"
[ -f "$DISK" ] || { echo "missing disk $DISK" >&2; exit 2; }
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
  echo "lab $LAB already running (pid $(cat "$VM/qemu.pid"))"
  exit 0
fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && cat "$VM/com1-boot.log" >> "$VM/com1-all.log" && rm -f "$VM/com1-boot.log"
echo "BOOTING lab=$LAB smp=${LAB_SMP:-8} mem=${LAB_MEM:-24576} date=$(date -u +%FT%TZ)"
qemu-system-x86_64 \
  -name "qubes-$LAB" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off \
  -cpu host,+vmx,+invtsc \
  -smp "${LAB_SMP:-8}" \
  -m "${LAB_MEM:-24576}" \
  -device intel-iommu,intremap=on,caching-mode=on \
  -netdev user,id=net0 \
  -device e1000e,netdev=net0,addr=0x3 \
  -device virtio-scsi-pci,id=scsi0,addr=0x5 \
  -drive file="$DISK",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
  -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -device virtio-serial-pci,addr=0x6 \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off \
  -device virtconsole,chardev=hvc1,name=hvc1 \
  -chardev socket,id=dom0ssh,path="$VM/dom0-ssh.sock",server=on,wait=off \
  -device virtserialport,chardev=dom0ssh,name=dom0-ssh,id=dom0sshport \
  -device virtio-tablet-pci,addr=0x7 \
  -serial file:"$VM/com1-boot.log" \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off \
  -vnc unix:"$VM/vnc.sock" \
  -display none \
  -pidfile "$VM/qemu.pid" \
  -daemonize
echo "QEMU_PID=$(cat "$VM/qemu.pid")"
