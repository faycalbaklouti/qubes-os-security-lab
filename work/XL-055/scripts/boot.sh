#!/bin/bash
set -euo pipefail
BASE=/tmp/xl055-vm
IMG=/srv/qubes-lab/xenlab/images/xen44.qcow2
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
NAME=${1:-vtd-debug}
BUILD=${2:-debug}
PORT=${3:-22551}
XEN_EXTRA=${4:-iommu=force,verbose}
D="$BASE/$NAME"

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8

if [ -f "$D/qemu.pid" ]; then
  old=$(cat "$D/qemu.pid" 2>/dev/null || true)
  [ -n "$old" ] && kill -9 "$old" 2>/dev/null || true
  sleep 1
fi
rm -rf "$D"
mkdir -p "$D"

qemu-img create -q -f qcow2 -F qcow2 -b "$IMG" "$D/disk.qcow2"
printf "set xenlab_default=xen-%s\nset xenlab_xen_args='%s'\n" "$BUILD" "$XEN_EXTRA" > "$D/xenlab.cfg"
mkfs.vfat -n XENLABCFG -C "$D/cfg.img" 1024 >/dev/null
mcopy -i "$D/cfg.img" "$D/xenlab.cfg" ::xenlab.cfg

echo "L0_host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) L0_ksm_run=$(cat /sys/kernel/mm/ksm/run) img_sha512=$(sha512sum "$IMG" | awk '{print $1}') build=$BUILD port=$PORT xen_extra=$XEN_EXTRA started=$(date -u +%FT%TZ)" > "$D/info"

qemu-system-x86_64 -name "xl055-$NAME,process=xl055-$NAME" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off \
  -global ICH9-LPC.noreboot=true \
  -cpu host,+vmx,+invtsc -smp 4 -m 8192 -mem-prealloc \
  -device intel-iommu,intremap=on,caching-mode=on,snoop-control=on \
  -netdev user,id=ptnet,restrict=on -device e1000e,netdev=ptnet,id=ptnic,bus=pcie.0,addr=0x4 \
  -device nec-usb-xhci,id=ptxhci,bus=pcie.0,addr=0x5 \
  -netdev user,id=ptnet2,restrict=on -device igb,netdev=ptnet2,id=ptigb,bus=pcie.0,addr=0x6 \
  -drive file="$D/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
  -drive file="$D/cfg.img",format=raw,if=virtio,readonly=on \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:${PORT}-:22 -device virtio-net-pci,netdev=n0,bus=pcie.0,addr=0x2 \
  -chardev "socket,id=ser0,path=$D/serial.sock,server=on,wait=off,logfile=$D/serial.log" \
  -serial chardev:ser0 \
  -qmp "unix:$D/qmp.sock,server=on,wait=off" \
  -display none -pidfile "$D/qemu.pid" -daemonize </dev/null >/dev/null 2>&1

SSH="ssh -i $KEY -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=3 -p $PORT <email>"
for i in $(seq 1 90); do
  pid=$(cat "$D/qemu.pid" 2>/dev/null || true)
  if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then
    echo "QEMU exited during boot; serial tail:"
    tail -n 60 "$D/serial.log"
    exit 1
  fi
  if timeout 5 $SSH "xl list >/dev/null 2>&1" 2>/dev/null; then
    echo "BOOTED $NAME ($BUILD) on port $PORT in $((i*2))s"
    cat "$D/info"
    exit 0
  fi
  sleep 2
done
echo "TIMEOUT booting $NAME; serial tail:"
tail -n 60 "$D/serial.log"
exit 1

