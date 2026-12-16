#!/bin/bash
# Container entry for the EXP-U48 Heads VM: swtpm (TPM 2.0) + QEMU q35 with the Heads ROM, the Qubes disk on AHCI,
# the canokey virtual OpenPGP card and a USB stick, laid out like Heads' `make run` target.
set -euo pipefail
source /devenv.sh >/dev/null 2>&1 || true
ROM="$1"
VMD="$2"
MEM="${3:-8192}"
EXTRA="${4:-}"
EXTRA_POS="${5:-second}"
MAIN_BUS=ide.0
EXTRA_ARGS=()
if [ -n "$EXTRA" ]; then
  if [ "$EXTRA_POS" = first ]; then MAIN_BUS=ide.1; EXTRA_BUS=ide.0; else EXTRA_BUS=ide.1; fi
  EXTRA_ARGS=(-drive "file=$EXTRA,if=none,id=hd1,cache=writeback" -device "ide-hd,drive=hd1,bus=$EXTRA_BUS")
fi
mkdir -p "$VMD/tpm"
if [ ! -f "$VMD/tpm/.manufacture" ]; then
  swtpm_setup --create-config-files root,skip-if-exist
  swtpm_setup --tpm-state "$VMD/tpm" --create-platform-cert --lock-nvram --tpm2
  touch "$VMD/tpm/.manufacture"
fi
swtpm socket --tpm2 --tpmstate dir="$VMD/tpm" --flags startup-clear --terminate \
  --ctrl type=unixio,path="$VMD/tpm/sock" --log file="$VMD/swtpm.log",level=1 &
sleep 1
rm -f "$VMD/qmp.sock" "$VMD/serial.sock" "$VMD/hvc1.sock" "$VMD/dom0-ssh.sock"
echo "=== qemu start $(date -u +%FT%TZ) rom=$ROM sha256=$( [ -f "$ROM" ] && sha256sum "$ROM" | cut -d' ' -f1) extra=${EXTRA:-none} extra_pos=${EXTRA_POS}" >> "$VMD/serial.log"
BIOS_ARGS=(-bios "$ROM")
[ "$ROM" = seabios ] && BIOS_ARGS=()
exec qemu-system-x86_64 -name "qubes-${VMNAME:-u48h}" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on \
  -cpu host,+vmx,+invtsc -smp 4 -m "$MEM" \
  -rtc base=utc -vga std \
  "${BIOS_ARGS[@]}" \
  -drive file="$VMD/u48h.qcow2",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
  -device ide-hd,drive=hd0,bus=$MAIN_BUS "${EXTRA_ARGS[@]}" \
  -object rng-random,filename=/dev/urandom,id=rng0 -device virtio-rng-pci,rng=rng0 \
  -netdev user,id=net0 -device e1000e,netdev=net0 \
  -chardev socket,id=chrtpm,path="$VMD/tpm/sock" -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0 \
  -device qemu-xhci,id=usb -device usb-tablet \
  -drive file="$VMD/usb_fd.raw",if=none,id=usb-fd-drive,format=raw -device usb-storage,bus=usb.0,drive=usb-fd-drive \
  -device canokey,file="$VMD/canokey-file",bus=usb.0 \
  -device virtio-serial-pci \
  -chardev socket,id=hvc1,path="$VMD/hvc1.sock",server=on,wait=off -device virtconsole,chardev=hvc1,name=hvc1 \
  -chardev socket,id=dom0ssh,path="$VMD/dom0-ssh.sock",server=on,wait=off -device virtserialport,chardev=dom0ssh,name=dom0-ssh,id=dom0sshport \
  -chardev socket,id=ser0,path="$VMD/serial.sock",server=on,wait=off,logfile="$VMD/serial.log",logappend=on -serial chardev:ser0 \
  -qmp unix:"$VMD/qmp.sock",server=on,wait=off \
  -display none -vnc unix:"$VMD/vnc.sock"
