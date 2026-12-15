#!/bin/bash
set -euo pipefail
WORK=${WORK:-/srv/qubes-lab/runs/EXP-U42}
VM=$WORK/vm
MODE=${MODE:-install}
S3=${S3:-off}
LOGNAME=${LOGNAME:-iso-$MODE-s3-$S3}
mkdir -p "$VM" "$WORK/logs"
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
  echo "VM already running (pid $(cat "$VM/qemu.pid"))" >&2
  exit 1
fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1.log" ] && mv -f "$VM/com1.log" "$VM/com1.prev.log"
if [ "$MODE" = install ]; then
  rm -f "$VM/u42.qcow2" "$VM/OVMF_VARS_4M.fd"
  qemu-img create -q -f qcow2 "$VM/u42.qcow2" 60G
  cp /usr/share/OVMF/OVMF_VARS_4M.fd "$VM/OVMF_VARS_4M.fd"
  VARS="$VM/OVMF_VARS_4M.fd"
else
  cp /usr/share/OVMF/OVMF_VARS_4M.fd "$VM/OVMF_VARS_tmp.fd"
  VARS="$VM/OVMF_VARS_tmp.fd"
fi
s3args=()
if [ "$S3" = off ]; then
  s3args=(-global ICH9-LPC.disable_s3=1)
fi
extra=()
if [ "$MODE" = install ]; then
  extra=(-drive file="$WORK/build/qubes-oem-install.img",format=raw,snapshot=on,if=none,id=oem0 -device ide-hd,bus=ide.1,drive=oem0)
elif [ "$MODE" = oemdrv ]; then
  extra=(-device qemu-xhci,id=xhci -drive file="$WORK/build/stick-oemdrv.img",format=raw,readonly=on,if=none,id=usb0 -device usb-storage,bus=xhci.0,drive=usb0)
elif [ "$MODE" = notoem ]; then
  extra=(-device qemu-xhci,id=xhci -drive file="$WORK/build/stick-notoem.img",format=raw,readonly=on,if=none,id=usb0 -device usb-storage,bus=xhci.0,drive=usb0)
fi
diskargs=()
if [ -f "$VM/u42.qcow2" ]; then
  diskargs=(-drive file="$VM/u42.qcow2",format=qcow2,if=none,id=nvme0,cache=writeback,discard=unmap -device nvme,serial=u42nvme,drive=nvme0)
fi
echo "BOOT_ISO mode=$MODE s3=$S3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
qemu-system-x86_64 -name "qubes-u42" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -cpu host,+vmx,+invtsc \
  -smp "${LAB_SMP:-4}" -m "${LAB_MEM:-10240}" \
  "${s3args[@]}" \
  -drive if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -drive if=pflash,format=raw,unit=1,file="$VARS" \
  "${diskargs[@]}" \
  -drive file="$WORK/iso/Qubes-R4.3.2-x86_64.iso",format=raw,media=cdrom,readonly=on,if=none,id=cd0 \
  -device ide-cd,bus=ide.0,drive=cd0 \
  "${extra[@]}" \
  -net none \
  -device virtio-serial-pci \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off \
  -device virtconsole,chardev=hvc1,name=hvc1 \
  -serial file:"$VM/com1.log" \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off \
  -vnc unix:"$VM/vnc.sock" \
  -display none -no-reboot \
  -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU_PID=$(cat "$VM/qemu.pid")"
