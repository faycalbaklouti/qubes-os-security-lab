#!/bin/bash
# lab-boot.sh <second disk: 0|1>   (LW = work dir on the KVM host)
set -euo pipefail
LAB=rev255f
VM=/srv/e2e/$LAB/vm
LW=${LW:?}
[ -f "$VM/$LAB.qcow2" ] || { echo "missing lab disk" >&2; exit 2; }
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "already running"; exit 0; fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && mv -f "$VM/com1-boot.log" "$VM/com1-boot.prev.log"
second=()
if [ "${1:-0}" = 1 ]; then
    second=(-drive "file=$LW/disks/second-plain.qcow2,format=qcow2,if=none,id=hd1,snapshot=on"
            -device "scsi-hd,bus=scsi0.0,scsi-id=1,lun=0,drive=hd1,serial=seconddisk")
fi
echo "BOOTING second_disk=${1:-0} kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
qemu-system-x86_64 -name "qubes-$LAB" \
    -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -cpu host,+vmx,+invtsc \
    -smp "${LAB_SMP:-4}" -m "${LAB_MEM:-12288}" \
    -device virtio-scsi-pci,id=scsi0 \
    -drive file="$VM/$LAB.qcow2",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
    -device scsi-hd,bus=scsi0.0,scsi-id=0,lun=0,drive=hd0,bootindex=1 \
    "${second[@]}" \
    -drive file="$VM/pool2.qcow2",format=qcow2,if=none,id=hd2,cache=writeback \
    -device scsi-hd,bus=scsi0.0,scsi-id=2,lun=0,drive=hd2,serial=pool2disk \
    -netdev user,id=net0 -device e1000e,netdev=net0 \
    -device virtio-serial-pci \
    -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off -device virtconsole,chardev=hvc1,name=hvc1 \
    -chardev socket,id=dom0ssh,path="$VM/dom0-ssh.sock",server=on,wait=off \
    -device virtserialport,chardev=dom0ssh,name=dom0-ssh,id=dom0sshport \
    -serial file:"$VM/com1-boot.log" -qmp unix:"$VM/qmp.sock",server=on,wait=off \
    -vnc unix:"$VM/vnc.sock" -display none -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU started"
