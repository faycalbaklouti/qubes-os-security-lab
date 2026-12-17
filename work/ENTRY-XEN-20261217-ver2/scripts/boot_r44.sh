#!/bin/bash
set -euo pipefail
VM=/srv/qubes-lab/runs/completion-20261212/ENTRY-XEN-20261217-ver2/r44-vm
BASE=/srv/e2e/p855/vm/p855.qcow2
mkdir -p "$VM"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
free -g | head -2; uptime
if [ ! -f "$VM/overlay.qcow2" ]; then
  size=$(qemu-img info -U --output=json "$BASE" | python3 -c 'import json,sys; print(json.load(sys.stdin)["virtual-size"])')
  qemu-img create -q -f qcow2 -F qcow2 -b "$BASE" -u "$VM/overlay.qcow2" "$size"
fi
qemu-img info -U "$VM/overlay.qcow2" | head -8
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
qemu-system-x86_64 \
  -name qubes-xenver2-r44 \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off \
  -cpu host,+vmx,+invtsc \
  -smp 4 -m 12288 \
  -device intel-iommu,intremap=on,caching-mode=on \
  -netdev user,id=net0 \
  -device e1000e,netdev=net0,addr=0x3 \
  -device qemu-xhci,id=xhci,addr=0x4 \
  -device virtio-scsi-pci,id=scsi0,addr=0x5 \
  -drive file="$VM/overlay.qcow2",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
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
VMDIR="$VM" BOOT_TIMEOUT=2400 python3 /srv/e2e/p855/scripts/unlock-wait-r44dev.py
