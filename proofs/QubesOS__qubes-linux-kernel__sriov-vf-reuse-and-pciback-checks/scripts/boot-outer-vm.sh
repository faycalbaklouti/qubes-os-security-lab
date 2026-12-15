#!/bin/bash
set -euo pipefail
LABNAME=sriov-bed
VM="/srv/lab/$LABNAME/vm"
DISK="$VM/$LABNAME.qcow2"
BASE="/srv/lab/base/base-20261212.qcow2"
mkdir -p "$VM"

set +e
CAP=$(sh /srv/lab/scripts/lab-capacity.sh 8 2>&1 | tail -1)
CAP_RC=$?
set -e
echo "CAP_CHECK (rc=$CAP_RC): $CAP"
case "$CAP" in
  "CAPACITY OK"*) ;;
  *) echo "ABORT_CAPACITY: $CAP"; exit 11;;
esac

if [ ! -f "$DISK" ]; then
  qemu-img create -f qcow2 -F qcow2 -b "$BASE" "$DISK"
fi

if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
  echo "lab $LABNAME already running (pid $(cat "$VM/qemu.pid"))"
  exit 0
fi

rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && mv -f "$VM/com1-boot.log" "$VM/com1-boot.prev.log"

echo "BOOTING_SRIOV_BED lab=$LABNAME host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
nice -n 19 qemu-system-x86_64 \
  -name "qubes-$LABNAME" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on \
  -cpu host,+vmx,+invtsc \
  -smp 4 \
  -m 8192 \
  -device intel-iommu,intremap=on,caching-mode=on,snoop-control=on \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$DISK",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
  -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -nic none \
  -netdev user,id=sriovnet,restrict=on \
  -device pcie-root-port,id=sriovrp,chassis=1,slot=1 \
  -device igb,netdev=sriovnet,bus=sriovrp \
  -device virtio-serial-pci \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off \
  -device virtconsole,chardev=hvc1,name=hvc1 \
  -chardev socket,id=dom0ssh,path="$VM/dom0-ssh.sock",server=on,wait=off \
  -device virtserialport,chardev=dom0ssh,name=dom0-ssh,id=dom0sshport \
  -serial file:"$VM/com1-boot.log" \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off \
  -vnc unix:"$VM/vnc.sock" \
  -display none \
  -pidfile "$VM/qemu.pid" \
  -daemonize

echo "QEMU_PID=$(cat "$VM/qemu.pid")"
