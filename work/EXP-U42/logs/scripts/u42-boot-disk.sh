#!/bin/bash
set -euo pipefail
WORK=${WORK:-/srv/qubes-lab/runs/EXP-U42}
VM=$WORK/vm
S3=${S3:-off}
SECBOOT=${SECBOOT:-0}
TESTDISK=${TESTDISK:-0}
ONLY_EXTRA=${ONLY_EXTRA:-0}
EXTRA_DISK=${EXTRA_DISK:-}
VARS_FILE=${VARS_FILE:-}
mkdir -p "$VM" "$WORK/logs"
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
  echo "VM already running (pid $(cat "$VM/qemu.pid"))" >&2
  exit 1
fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1.log" ] && mv -f "$VM/com1.log" "$VM/com1.prev.log"
s3args=()
if [ "$S3" = off ]; then
  s3args=(-global ICH9-LPC.disable_s3=1)
fi
if [ "$SECBOOT" = 1 ]; then
  MACH="q35,smm=on,kernel-irqchip=split,accel=kvm,mem-merge=on"
  CODE=/usr/share/OVMF/OVMF_CODE_4M.secboot.fd
  VARS=${VARS_FILE:-$VM/OVMF_VARS_4M.snakeoil.fd}
  [ -f "$VARS" ] || cp /usr/share/OVMF/OVMF_VARS_4M.snakeoil.fd "$VARS"
  sbargs=(-global driver=cfi.pflash01,property=secure,value=on)
else
  MACH="q35,kernel-irqchip=split,accel=kvm,mem-merge=on"
  CODE=/usr/share/OVMF/OVMF_CODE_4M.fd
  VARS=${VARS_FILE:-$VM/OVMF_VARS_4M.fd}
  sbargs=()
fi
diskargs=()
if [ "$ONLY_EXTRA" != 1 ]; then
  diskargs+=(-drive file="$VM/u42.qcow2",format=qcow2,if=none,id=nvme0,cache=writeback,discard=unmap -device nvme,serial=u42nvme,drive=nvme0)
fi
if [ "$TESTDISK" = 1 ]; then
  diskargs+=(-drive file="$WORK/build/testdisk-qubes_dom0.qcow2",format=qcow2,if=none,id=hd1,cache=writeback -device ide-hd,bus=ide.0,drive=hd1,serial=u42testdisk)
fi
if [ -n "$EXTRA_DISK" ]; then
  fmt=raw
  case "$EXTRA_DISK" in *.qcow2) fmt=qcow2;; esac
  diskargs+=(-drive file="$EXTRA_DISK",format="$fmt",if=none,id=hd2,cache=writeback -device ide-hd,bus=ide.1,drive=hd2,serial=u42extra)
fi
echo "BOOT_DISK s3=$S3 secboot=$SECBOOT testdisk=$TESTDISK only_extra=$ONLY_EXTRA extra=$EXTRA_DISK vars=$VARS host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
qemu-system-x86_64 -name "qubes-u42" \
  -machine "$MACH" -cpu host,+vmx,+invtsc \
  -smp "${LAB_SMP:-4}" -m "${LAB_MEM:-10240}" \
  "${s3args[@]}" "${sbargs[@]}" \
  -drive if=pflash,format=raw,unit=0,readonly=on,file="$CODE" \
  -drive if=pflash,format=raw,unit=1,file="$VARS" \
  "${diskargs[@]}" \
  -net none \
  -device virtio-serial-pci \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off \
  -device virtconsole,chardev=hvc1,name=hvc1 \
  -serial file:"$VM/com1.log" \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off \
  -vnc unix:"$VM/vnc.sock" \
  -display none \
  -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU_PID=$(cat "$VM/qemu.pid")"
