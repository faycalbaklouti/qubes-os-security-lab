#!/bin/bash
# PERF-855-BEN copy of EXP-U34 boot-lab-r44dev.sh for lab p855 on aws: guest RAM not KSM-mergeable (mem-merge=off),
# optional spare PCI NIC at 00:08.0 (LAB_SPARE_NIC=1) for the PCI integration tests.
# Boot a nested Qubes OS R4.4 development lab (EXP-U34 image): boot-lab-r44dev.sh <labname>
# Disk: <labs dir>/<labname>/vm/<labname>.qcow2 (qcow2 overlay on <labs dir>/base/base-r44dev-20261214.qcow2).
# Unlike boot-lab.sh (4.3.2 base) this machine has an emulated VT-d IOMMU, so sys-net gets the e1000e NIC and
# sys-usb the xHCI controller by PCI passthrough; dom0 keeps a virtio tablet for pointer input. The PCI addresses
# are pinned because the qubes' device assignments name them: keep this device list unchanged.
# Size: LAB_SMP (default 8 vCPUs) and LAB_MEM (default 16384 MiB). Guest RAM is not KSM-mergeable (mem-merge=off).
set -euo pipefail
LABNAME="${1:?usage: boot-lab-r44dev.sh <labname>}"
VM="<labs dir>/$LABNAME/vm"
DISK="$VM/$LABNAME.qcow2"
[ -f "$DISK" ] || { echo "missing disk $DISK" >&2; exit 2; }

if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
  echo "lab $LABNAME already running (pid $(cat "$VM/qemu.pid"))"
  exit 0
fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && cat "$VM/com1-boot.log" >> "$VM/com1-all.log" && rm -f "$VM/com1-boot.log"

# LAB_VIRTIO_IOMMU=1: virtio devices behind the emulated VT-d, needed for their DMA when dom0 runs as PVH (dom0=pvh)
VIRTIO_IOMMU=${LAB_VIRTIO_IOMMU:+,disable-legacy=on,iommu_platform=on}
SPARE_NIC_ARGS=""
[ "${LAB_SPARE_NIC:-0}" = 1 ] && SPARE_NIC_ARGS="-netdev user,id=net1,restrict=on -device e1000e,netdev=net1,addr=0x8"
# LAB_EXTRA_PCI=1: 12 more emulated PCI devices (6 virtio-rng, 6 pci-testdev) at 00:09.0-00:14.0, so dom0 lists 23
if [ "${LAB_EXTRA_PCI:-0}" = 1 ]; then
  for a in 9 a b c d e; do SPARE_NIC_ARGS="$SPARE_NIC_ARGS -device virtio-rng-pci,addr=0x$a"; done
  for a in f 10 11 12 13 14; do SPARE_NIC_ARGS="$SPARE_NIC_ARGS -device pci-testdev,addr=0x$a"; done
fi
echo "BOOTING_QUBES_R4.4_DEVEL lab=$LABNAME spare_nic=${LAB_SPARE_NIC:-0} extra_pci=${LAB_EXTRA_PCI:-0}"
qemu-system-x86_64 \
  -name "qubes-$LABNAME" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off \
  -cpu host,+vmx,+invtsc \
  -smp "${LAB_SMP:-8}" \
  -m "${LAB_MEM:-16384}" \
  -device intel-iommu,intremap=on,caching-mode=on \
  -netdev user,id=net0 \
  -device e1000e,netdev=net0,addr=0x3 \
  -device qemu-xhci,id=xhci,addr=0x4 \
  -device virtio-scsi-pci,id=scsi0,addr=0x5${VIRTIO_IOMMU} \
  -drive file="$DISK",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
  -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -device virtio-serial-pci,addr=0x6${VIRTIO_IOMMU} \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off \
  -device virtconsole,chardev=hvc1,name=hvc1 \
  -chardev socket,id=dom0ssh,path="$VM/dom0-ssh.sock",server=on,wait=off \
  -device virtserialport,chardev=dom0ssh,name=dom0-ssh,id=dom0sshport \
  -device virtio-tablet-pci,addr=0x7${VIRTIO_IOMMU} \
  ${SPARE_NIC_ARGS} \
  -serial file:"$VM/com1-boot.log" \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off \
  -vnc unix:"$VM/vnc.sock" \
  -display none \
  -pidfile "$VM/qemu.pid" \
  -daemonize

echo "QEMU_PID=$(cat "$VM/qemu.pid")"
[ "${NO_WAIT:-0}" = 1 ] && exit 0
VMDIR="$VM" BOOT_TIMEOUT="${BOOT_TIMEOUT:-1800}" python3 <lab dir>/scripts/unlock-wait-r44dev.py
