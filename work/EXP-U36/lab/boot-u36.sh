#!/bin/bash
# EXP-U36: boot the lane's own Qubes OS R4.4 development lab on aws3.
# Same machine definition as aws4:/srv/e2e/scripts/boot-lab-r44dev.sh (EXP-U34); the only differences are the
# lab directory and that the read-only base image is read over NBD from aws4 (backing file of the overlay).
set -euo pipefail
LABNAME=u36
VM="/srv/e2e/$LABNAME/vm"
DISK="$VM/$LABNAME.qcow2"
[ -f "$DISK" ] || { echo "missing disk $DISK" >&2; exit 2; }
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
  echo "lab $LABNAME already running (pid $(cat "$VM/qemu.pid"))"; exit 0
fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && cat "$VM/com1-boot.log" >> "$VM/com1-all.log" && rm -f "$VM/com1-boot.log"
echo "BOOTING_QUBES_R4.4_DEVEL lab=$LABNAME"
qemu-system-x86_64 \
  -name "qubes-$LABNAME" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on \
  -cpu host,+vmx,+invtsc \
  -smp "${LAB_SMP:-8}" \
  -m "${LAB_MEM:-16384}" \
  -device intel-iommu,intremap=on,caching-mode=on \
  -netdev user,id=net0 \
  -device e1000e,netdev=net0,addr=0x3 \
  -device qemu-xhci,id=xhci,addr=0x4 \
  -device virtio-scsi-pci,id=scsi0,addr=0x5 \
  -drive file="$DISK",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap,backing.file.reconnect-delay=900 \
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
[ "${NO_WAIT:-0}" = 1 ] && exit 0
VMDIR="$VM" BOOT_TIMEOUT="${BOOT_TIMEOUT:-1800}" python3 /srv/e2e/$LABNAME/unlock-wait-r44dev.py
