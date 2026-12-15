#!/bin/bash
# boot the r255b lab (fresh R4.3.2 Btrfs install) under BIOS, with a read-only ext4 "files" disk holding test RPMs
set -euo pipefail
LAB=r255b
VM=/srv/e2e/$LAB/vm
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "already running"; exit 0; fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && mv -f "$VM/com1-boot.log" "$VM/com1-boot.prev.log"
echo "BOOTING lab=$LAB host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
qemu-system-x86_64 -name "qubes-$LAB" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -cpu host,+vmx,+invtsc -smp 4 -m 8192 \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$VM/$LAB.qcow2",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
  -device scsi-hd,bus=scsi0.0,scsi-id=0,lun=0,drive=hd0,bootindex=1 \
  -drive file="$VM/files.img",format=raw,if=none,id=hd1,readonly=on \
  -device scsi-hd,bus=scsi0.0,scsi-id=1,lun=0,drive=hd1,serial=r255files \
  -netdev user,id=net0 -device e1000e,netdev=net0 \
  -device virtio-serial-pci \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off -device virtconsole,chardev=hvc1,name=hvc1 \
  -chardev socket,id=dom0ssh,path="$VM/dom0-ssh.sock",server=on,wait=off -device virtserialport,chardev=dom0ssh,name=dom0-ssh,id=dom0sshport \
  -serial file:"$VM/com1-boot.log" -qmp unix:"$VM/qmp.sock",server=on,wait=off \
  -vnc unix:"$VM/vnc.sock" -display none -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU_PID=$(cat "$VM/qemu.pid")"
