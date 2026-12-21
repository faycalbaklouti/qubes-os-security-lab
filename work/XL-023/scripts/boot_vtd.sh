#!/bin/bash
set -euo pipefail
VMNAME=${1:-vtd1}
IMAGE=${2:-xen44}
BUILD=${3:-release}
XEN_EXTRA=${4:-}

BASE=/srv/qubes-lab/xenlab/images/${IMAGE}.qcow2
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
D=/srv/e2e/XL-023/${VMNAME}

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8

mkdir -p "$D"
if [ -f "$D/qemu.pid" ] && kill -0 "$(cat "$D/qemu.pid")" 2>/dev/null; then
    kill "$(cat "$D/qemu.pid")" || true
    sleep 1
fi
rm -f "$D/disk.qcow2" "$D/cfg.img" "$D/serial.sock" "$D/qmp.sock" "$D/qemu.pid" "$D/serial.log"

PORT=22523
while ss -Htln "sport = :$PORT" | grep -q .; do
    PORT=$((PORT + 1))
done
echo "$PORT" > "$D/port"

qemu-img create -q -f qcow2 -F qcow2 -b "$BASE" "$D/disk.qcow2"
printf "set xenlab_default=xen-%s\nset xenlab_xen_args='%s'\n" "$BUILD" "$XEN_EXTRA" > "$D/xenlab.cfg"
mkfs.vfat -n XENLABCFG -C "$D/cfg.img" 1024 > /dev/null
mcopy -i "$D/cfg.img" "$D/xenlab.cfg" ::xenlab.cfg

qemu-system-x86_64 \
    -name "xl023-${VMNAME},process=xl023-${VMNAME}" \
    -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off \
    -cpu host,+vmx,+invtsc \
    -smp 6 \
    -m 8192 -mem-prealloc \
    -device intel-iommu,intremap=on,caching-mode=on \
    -device edu,addr=0x4 \
    -netdev user,id=n1 -device e1000e,netdev=n1,addr=0x5 \
    -drive file="$D/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
    -drive file="$D/cfg.img",format=raw,if=virtio,readonly=on \
    -netdev user,id=n0,hostfwd=tcp:127.0.0.1:${PORT}-:22 \
    -device virtio-net-pci,netdev=n0,addr=0x3 \
    -chardev "socket,id=ser0,path=$D/serial.sock,server=on,wait=off,logfile=$D/serial.log" \
    -serial chardev:ser0 \
    -qmp "unix:$D/qmp.sock,server=on,wait=off" \
    -display none -pidfile "$D/qemu.pid" -daemonize

SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5)
t0=$SECONDS
until ssh "${SSH_OPTS[@]}" -p "$PORT" <email> cat /proc/sys/kernel/random/boot_id < /dev/null 2>/dev/null; do
    if ! kill -0 "$(cat "$D/qemu.pid")" 2>/dev/null; then
        echo "QEMU EXITED EARLY" >&2
        tail -n 60 "$D/serial.log" | tr -d '\r' >&2
        exit 1
    fi
    if [ $((SECONDS - t0)) -ge 120 ]; then
        echo "TIMEOUT WAITING FOR SSH" >&2
        tail -n 60 "$D/serial.log" | tr -d '\r' >&2
        exit 1
    fi
    sleep 1
done
echo "BOOTED $VMNAME ($IMAGE $BUILD) port=$PORT elapsed=$((SECONDS - t0))s"

