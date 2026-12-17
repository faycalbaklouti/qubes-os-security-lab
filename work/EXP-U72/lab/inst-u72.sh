#!/bin/bash
set -u
B=/srv/e2e/EXP-U72
ISO=$B/iso/Qubes-R4.3.2-x86_64.iso
X=$B/iso/x
VM=$B/vm
mkdir -p "$VM" && cd "$VM" || exit 1
if [ -f qemu.pid ] && kill -0 "$(cat qemu.pid)" 2>/dev/null; then echo "lab already running"; exit 1; fi
rm -f qmp.sock vnc.sock qemu.pid
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm_run=$(cat /sys/kernel/mm/ksm/run)" | tee install.info
sha256sum "$ISO" "$X/xen.gz" "$X/vmlinuz" "$X/initrd.img" | tee -a install.info
LABEL=$(blkid -o value -s LABEL "$ISO")
[ -n "$LABEL" ] || { echo "no ISO label" >&2; exit 1; }
echo "label=$LABEL" | tee -a install.info
mkdir -p oem
cp "$B/lab/ks.cfg" oem/ks.cfg
rm -f oem-part.ext4 oem.img
mke2fs -q -t ext4 -L QUBES_OEM -d oem -F oem-part.ext4 64M
dd if=/dev/zero of=oem.img bs=1M count=67 status=none
printf 'label: gpt\nstart=2048, size=131072, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4\n' | sfdisk -q oem.img
dd if=oem-part.ext4 of=oem.img bs=512 seek=2048 conv=notrunc status=none
rm -f oem-part.ext4
[ -f u72.qcow2 ] || qemu-img create -q -f qcow2 u72.qcow2 120G
DOM0ARGS="inst.repo=hd:LABEL=$LABEL inst.ks=hd:LABEL=QUBES_OEM:/ks.cfg inst.text console=hvc0 plymouth.ignore-serial-consoles"
echo "xen args: console=com1 com1=115200,8n1 loglvl=all dom0_mem=8192M smt=off ; dom0 args: $DOM0ARGS" | tee -a install.info
qemu-system-x86_64 -name "qubes-u72-install" \
  -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx,+invtsc -smp 8 -m 16384 \
  -kernel "$X/xen" -append "console=com1 com1=115200,8n1 loglvl=all dom0_mem=8192M smt=off" \
  -initrd "$X/vmlinuz $DOM0ARGS,$X/initrd.img" \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$VM/u72.qcow2",format=qcow2,if=none,id=hd0,cache=unsafe,discard=unmap -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -drive file="$VM/oem.img",format=raw,if=none,id=oem0,readonly=on -device scsi-hd,bus=scsi0.0,drive=oem0 \
  -drive file="$ISO",format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 \
  -net none -serial file:"$VM/install-serial.log" -display none -no-reboot \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off -vnc unix:"$VM/vnc.sock" -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU_PID=$(cat qemu.pid)"
