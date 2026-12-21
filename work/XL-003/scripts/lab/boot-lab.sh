#!/bin/bash
# XL-003 private nested Qubes OS R4.4 lab on aws. Disk: this lane's own qcow2 overlay on the stopped
# PERF-855-BEN disk (opened read-only as the backing file). The machine matches
# /srv/e2e/p855/scripts/boot-lab-p855.sh because the installed qubes name these PCI addresses
# (e1000e for sys-net, qemu-xhci for sys-usb). Guest RAM is not KSM-mergeable (mem-merge=off).
set -euo pipefail
VM=/srv/e2e/XL-003/vm
DISK="$VM/xl003.qcow2"
BASE=/srv/e2e/p855/vm/p855.qcow2
mkdir -p "$VM"
[ -f "$DISK" ] || qemu-img create -q -f qcow2 -b "$BASE" -F qcow2 "$DISK"
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
  echo "lab XL-003 already running (pid $(cat "$VM/qemu.pid"))"
  exit 0
fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid" "$VM"/mux/cm-*
[ -f "$VM/com1-boot.log" ] && cat "$VM/com1-boot.log" >> "$VM/com1-all.log" && rm -f "$VM/com1-boot.log"
echo "BOOTING lab=XL-003 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) date=$(date -u +%FT%TZ)"
qemu-system-x86_64 \
  -name qubes-XL-003 \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off \
  -cpu host,+vmx,+invtsc \
  -smp 8 \
  -m 16384 \
  -device intel-iommu,intremap=on,caching-mode=on \
  -netdev user,id=net0 \
  -device e1000e,netdev=net0,addr=0x3 \
  -device qemu-xhci,id=xhci,addr=0x4 \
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
VMDIR="$VM" BOOT_TIMEOUT="${BOOT_TIMEOUT:-1800}" python3 /srv/e2e/XL-003/scripts/unlock-wait.py
