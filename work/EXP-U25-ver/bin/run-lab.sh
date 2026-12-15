#!/bin/bash
# EXP-U25-ver runtime boot of an installed lab disk: run-lab.sh <lab>  (types the LUKS passphrase, waits for an hvc1 root shell)
set -euo pipefail
LAB=${1:?lab}
VM=/srv/e2e/$LAB/vm
DISK=$VM/$LAB.qcow2
[ -f "$DISK" ] || { echo "missing $DISK" >&2; exit 2; }
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "lab $LAB already running"; exit 0; fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && cat "$VM/com1-boot.log" >> "$VM/com1-all.log" && rm -f "$VM/com1-boot.log"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=$LAB smp=${LAB_SMP:-6} mem=${LAB_MEM:-14336}"
qemu-system-x86_64 -name "qubes-$LAB" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -cpu host,+vmx,+invtsc \
  -smp "${LAB_SMP:-6}" -m "${LAB_MEM:-14336}" \
  -device intel-iommu,intremap=on,caching-mode=on \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$DISK",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
  -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -netdev user,id=net0 -device e1000e,netdev=net0 \
  -device qemu-xhci,id=xhci -device usb-tablet,bus=xhci.0 \
  -device virtio-serial-pci \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off \
  -device virtconsole,chardev=hvc1,name=hvc1 \
  -serial file:"$VM/com1-boot.log" \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off -vnc unix:"$VM/vnc.sock" -display none \
  -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU_PID=$(cat "$VM/qemu.pid") $(date -u +%FT%TZ)"
VMDIR="$VM" BOOT_TIMEOUT="${BOOT_TIMEOUT:-1500}" python3 /srv/qubes-lab/runs/EXP-U25-ver/bin/unlock-wait.py
