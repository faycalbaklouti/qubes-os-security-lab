#!/bin/bash
# REV-255-UKI private lab: boot the r255 nested Qubes OS 4.3.2 lab under BIOS or UEFI (OVMF).
# usage: FIRMWARE=bios|uefi boot-r255.sh
# Disks: sda = lab disk (overlay on the shared base), sdb = test disk for a conflicting VG,
# sdc = second LVM pool disk, (uefi) sdd = read-only FAT disk holding GRUB EFI.
set -euo pipefail
LAB=r255
VM=/srv/e2e/$LAB/vm
FW=${FIRMWARE:-bios}
[ -f "$VM/$LAB.qcow2" ] || { echo "missing disk" >&2; exit 2; }
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "already running"; exit 0; fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && mv -f "$VM/com1-boot.log" "$VM/com1-boot.prev.log"
fwargs=()
tdargs=()
if [ "${TESTDISK:-1}" = 1 ]; then
  tdargs=(-drive file="/srv/qubes-lab/runs/REV-255-UKI/build/testdisk-qubes_dom0.qcow2",format=qcow2,if=none,id=hd1,cache=writeback
          -device scsi-hd,bus=scsi0.0,scsi-id=1,lun=0,drive=hd1,serial=r255testdisk)
fi
espargs=()
if [ "$FW" = uefi ]; then
  [ -f "$VM/OVMF_VARS_4M.fd" ] || cp /usr/share/OVMF/OVMF_VARS_4M.fd "$VM/OVMF_VARS_4M.fd"
  fwargs=(-drive if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd
          -drive if=pflash,format=raw,unit=1,file="$VM/OVMF_VARS_4M.fd")
  espargs=(-drive file="$VM/esp.img",format=raw,if=none,id=esp,cache=writeback
           -device scsi-hd,bus=scsi0.0,scsi-id=3,lun=0,drive=esp,bootindex=0,serial=r255esp)
fi
echo "BOOTING lab=$LAB firmware=$FW testdisk=${TESTDISK:-1} host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
qemu-system-x86_64 -name "qubes-$LAB" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -cpu host,+vmx,+invtsc \
  -smp "${LAB_SMP:-6}" -m "${LAB_MEM:-14336}" \
  "${fwargs[@]}" \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$VM/$LAB.qcow2",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
  -device scsi-hd,bus=scsi0.0,scsi-id=0,lun=0,drive=hd0,bootindex=1 \
  "${tdargs[@]}" \
  -drive file="$VM/pool2.qcow2",format=qcow2,if=none,id=hd2,cache=writeback \
  -device scsi-hd,bus=scsi0.0,scsi-id=2,lun=0,drive=hd2,serial=r255pool2 \
  "${espargs[@]}" \
  -netdev user,id=net0 -device e1000e,netdev=net0 \
  -device virtio-serial-pci \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off -device virtconsole,chardev=hvc1,name=hvc1 \
  -chardev socket,id=dom0ssh,path="$VM/dom0-ssh.sock",server=on,wait=off -device virtserialport,chardev=dom0ssh,name=dom0-ssh,id=dom0sshport \
  -serial file:"$VM/com1-boot.log" -qmp unix:"$VM/qmp.sock",server=on,wait=off \
  -vnc unix:"$VM/vnc.sock" -display none -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU_PID=$(cat "$VM/qemu.pid")"
