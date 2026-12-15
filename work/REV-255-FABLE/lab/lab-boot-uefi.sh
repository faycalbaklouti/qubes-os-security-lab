#!/bin/bash
# lab-boot-uefi.sh <second disk: 0|1>   (LW = work dir on the KVM host)
# Same machine as lab-boot.sh, but with UEFI firmware (OVMF) instead of SeaBIOS and without GRUB: the
# firmware's shell starts the unified Xen image $LW/uki/current.efi from a small FAT volume as
#   uki.efi -- <Xen options> -- <dom0 options>
# with the options this dom0 had on its last normal boot ($LW/uki/xen-options.txt, dom0-options.txt).
set -euo pipefail
LAB=rev255f
VM=/srv/e2e/$LAB/vm
LW=${LW:?}
[ -f "$VM/$LAB.qcow2" ] || { echo "missing lab disk" >&2; exit 2; }
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "already running"; exit 0; fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && mv -f "$VM/com1-boot.log" "$VM/com1-boot.prev.log"
ESP=$VM/esp
rm -rf "$ESP"; mkdir -p "$ESP"
cp --reflink=auto "$(readlink -f "$LW/uki/current.efi")" "$ESP/uki.efi"
printf 'fs0:\\uki.efi -- %s -- %s\r\n' "$(cat "$LW/uki/xen-options.txt")" "$(cat "$LW/uki/dom0-options.txt")" > "$ESP/startup.nsh"
cp /usr/share/OVMF/OVMF_VARS_4M.fd "$VM/OVMF_VARS.fd"
second=()
if [ "${1:-0}" = 1 ]; then
    second=(-drive "file=$LW/disks/second-plain.qcow2,format=qcow2,if=none,id=hd1,snapshot=on"
            -device "scsi-hd,bus=scsi0.0,scsi-id=1,lun=0,drive=hd1,serial=seconddisk")
fi
echo "BOOTING (UEFI, unified image $(sha256sum "$ESP/uki.efi" | cut -d' ' -f1)) second_disk=${1:-0} kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "startup.nsh: $(tr -d '\r' < "$ESP/startup.nsh")"
qemu-system-x86_64 -name "qubes-$LAB" \
    -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -cpu host,+vmx,+invtsc \
    -global ICH9-LPC.disable_s3=1 \
    -smp "${LAB_SMP:-4}" -m "${LAB_MEM:-12288}" \
    -drive if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
    -drive if=pflash,format=raw,unit=1,file="$VM/OVMF_VARS.fd" \
    -drive file=fat:rw:"$ESP",format=raw,if=none,id=esp -device virtio-blk-pci,drive=esp,bootindex=1 \
    -device virtio-scsi-pci,id=scsi0 \
    -drive file="$VM/$LAB.qcow2",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
    -device scsi-hd,bus=scsi0.0,scsi-id=0,lun=0,drive=hd0 \
    "${second[@]}" \
    -drive file="$VM/pool2.qcow2",format=qcow2,if=none,id=hd2,cache=writeback \
    -device scsi-hd,bus=scsi0.0,scsi-id=2,lun=0,drive=hd2,serial=pool2disk \
    -netdev user,id=net0 -device e1000e,netdev=net0,romfile= \
    -device virtio-serial-pci \
    -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off -device virtconsole,chardev=hvc1,name=hvc1 \
    -chardev socket,id=dom0ssh,path="$VM/dom0-ssh.sock",server=on,wait=off \
    -device virtserialport,chardev=dom0ssh,name=dom0-ssh,id=dom0sshport \
    -serial file:"$VM/com1-boot.log" -qmp unix:"$VM/qmp.sock",server=on,wait=off \
    -vnc unix:"$VM/vnc.sock" -display none -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU started"
