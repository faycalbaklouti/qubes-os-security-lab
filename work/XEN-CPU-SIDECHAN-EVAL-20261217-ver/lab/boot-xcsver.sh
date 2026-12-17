#!/bin/bash
set -euo pipefail
PROFILE="${1:?usage: boot-xcsver.sh intel|zen2}"
VM=/srv/e2e/xcsver/vm
case "$PROFILE" in
  intel) CPU="host,+vmx,+invtsc" ;;
  zen2)  CPU="host,vendor=AuthenticAMD,family=23,model=49,stepping=0,-vmx,+ibpb,+amd-stibp,+invtsc" ;;
  *) echo "unknown profile" >&2; exit 2 ;;
esac
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "already running"; exit 1; fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && cat "$VM/com1-boot.log" >> "$VM/com1-all.log" && rm -f "$VM/com1-boot.log"
echo "boot profile=$PROFILE cpu=$CPU host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) date=$(date -u +%FT%TZ)" | tee -a "$VM/boots.log"
qemu-system-x86_64 -name "qubes-xcsver-$PROFILE" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off -cpu "$CPU" -smp 4 -m 8192 \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$VM/xcsver.qcow2",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
  -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -device virtio-serial-pci \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off -device virtconsole,chardev=hvc1,name=hvc1 \
  -chardev socket,id=dom0ssh,path="$VM/dom0-ssh.sock",server=on,wait=off \
  -device virtserialport,chardev=dom0ssh,name=dom0-ssh \
  -net none -serial file:"$VM/com1-boot.log" -display none \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU_PID=$(cat "$VM/qemu.pid")"
