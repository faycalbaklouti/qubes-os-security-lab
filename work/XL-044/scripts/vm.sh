#!/bin/bash
set -euo pipefail

BASE=/tmp/xl044-e2e
KIT=/srv/qubes-lab/xenlab
KEY=$KIT/keys/xenlab_ed25519
SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
    -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=15 -o ServerAliveCountMax=4)

cmd_start() {
    local name=$1 image=$2 build=$3 port=$4 xen_args=${5:-"iommu=force,verbose"}
    local d=$BASE/$name
    local base_img=$KIT/images/$image.qcow2
    [ -f "$base_img" ] || { echo "missing $base_img" >&2; exit 1; }
    mkdir -p "$d"
    cmd_stop "$name" 2>/dev/null || true
    rm -f "$d/disk.qcow2" "$d/cfg.img" "$d/serial.sock" "$d/qmp.sock" "$d/qemu.pid" "$d/serial.log"
    qemu-img create -q -f qcow2 -F qcow2 -b "$base_img" "$d/disk.qcow2"
    printf "set xenlab_default=xen-%s\nset xenlab_xen_args='%s'\n" "$build" "$xen_args" > "$d/xenlab.cfg"
    mkfs.vfat -n XENLABCFG -C "$d/cfg.img" 1024 > /dev/null
    mcopy -i "$d/cfg.img" "$d/xenlab.cfg" ::xenlab.cfg
    echo "$port" > "$d/port"

    qemu-system-x86_64 -name "xl044-$name,process=xl044-$name" \
        -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off \
        -global ICH9-LPC.noreboot=true \
        -cpu host,+vmx,+invtsc \
        -smp 4 -m 4096 -mem-prealloc \
        -device intel-iommu,intremap=on,caching-mode=on,snoop-control=on \
        -device edu,bus=pcie.0,addr=0x5 \
        -drive file="$d/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
        -drive file="$d/cfg.img",format=raw,if=virtio,readonly=on \
        -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$port-:22 -device virtio-net-pci,netdev=n0 \
        -chardev "socket,id=ser0,path=$d/serial.sock,server=on,wait=off,logfile=$d/serial.log" \
        -serial chardev:ser0 \
        -qmp unix:"$d/qmp.sock",server=on,wait=off \
        -display none -pidfile "$d/qemu.pid" -daemonize

    local t0=$SECONDS
    until ssh "${SSH_OPTS[@]}" -p "$port" <email> cat /proc/sys/kernel/random/boot_id < /dev/null 2>/dev/null; do
        local pid
        pid=$(cat "$d/qemu.pid" 2>/dev/null || true)
        if [ -z "$pid" ] || ! kill -0 "$pid" 2>/dev/null; then
            echo "QEMU exited early; serial tail:" >&2
            tail -n 40 "$d/serial.log" | tr -d '\r' >&2
            exit 1
        fi
        if [ $((SECONDS - t0)) -ge 240 ]; then
            echo "timeout waiting for ssh on $name; serial tail:" >&2
            tail -n 40 "$d/serial.log" | tr -d '\r' >&2
            exit 1
        fi
        sleep 2
    done
    local bid
    bid=$(ssh "${SSH_OPTS[@]}" -p "$port" <email> cat /proc/sys/kernel/random/boot_id < /dev/null)
    echo "STARTED $name ($image $build) port=$port dom0_boot_id=$bid elapsed=$((SECONDS - t0))s"
}

cmd_ssh() {
    local name=$1; shift
    local port
    port=$(cat "$BASE/$name/port")
    ssh "${SSH_OPTS[@]}" -p "$port" <email> "$@"
}

cmd_copy() {
    local name=$1 src=$2 dst=$3
    local port
    port=$(cat "$BASE/$name/port")
    scp -r "${SSH_OPTS[@]}" -P "$port" "$src" "<email>:$dst"
}

cmd_stop() {
    local name=$1
    local d=$BASE/$name
    [ -d "$d" ] || return 0
    local pid
    pid=$(cat "$d/qemu.pid" 2>/dev/null || true)
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        kill "$pid" 2>/dev/null || true
        for _ in $(seq 1 20); do
            kill -0 "$pid" 2>/dev/null || break
            sleep 0.3
        done
        kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null || true
    fi
    rm -f "$d/disk.qcow2" "$d/cfg.img" "$d/serial.sock" "$d/qmp.sock" "$d/qemu.pid" "$d/port"
}

case "${1:-}" in
    start|ssh|copy|stop) cmd="$1"; shift; "cmd_$cmd" "$@" ;;
    *) echo "usage: vm.sh start|ssh|copy|stop ..." >&2; exit 2 ;;
esac
