#!/bin/bash
set -euo pipefail

BASE_DIR=/srv/e2e/XL-042
XENLAB=/srv/qubes-lab/xenlab
KEY=$XENLAB/keys/xenlab_ed25519
SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
    -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=15 -o ServerAliveCountMax=4)

cmd=$1
shift

case "$cmd" in
start)
    name=$1
    image=${2:-xen44}
    build=${3:-release}
    port=${4:-22471}
    xen_args=${XEN_ARGS:-}

    sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10

    d=$BASE_DIR/run/$name
    mkdir -p "$d"
    rm -f "$d/disk.qcow2" "$d/cfg.img" "$d/serial.sock" "$d/qmp.sock" "$d/qemu.pid" "$d/serial.log"
    qemu-img create -q -f qcow2 -F qcow2 -b "$XENLAB/images/$image.qcow2" "$d/disk.qcow2"
    printf "set xenlab_default=xen-%s\nset xenlab_xen_args='%s'\n" "$build" "$xen_args" > "$d/xenlab.cfg"
    mkfs.vfat -n XENLABCFG -C "$d/cfg.img" 1024 > /dev/null
    mcopy -i "$d/cfg.img" "$d/xenlab.cfg" ::xenlab.cfg
    echo "$port" > "$d/port"

    LD_PRELOAD="$BASE_DIR/scripts/libkvm_pass_bhi_ctrl.so" \
    qemu-system-x86_64 -name "xl042-$name,process=xl042-$name" \
        -machine q35,accel=kvm,mem-merge=off -cpu host,+invtsc -smp 4 -m 8192 -mem-prealloc \
        -drive file="$d/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
        -drive file="$d/cfg.img",format=raw,if=virtio,readonly=on \
        -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$port-:22 -device virtio-net-pci,netdev=n0 \
        -chardev "socket,id=ser0,path=$d/serial.sock,server=on,wait=off,logfile=$d/serial.log" \
        -serial chardev:ser0 -qmp unix:"$d/qmp.sock",server=on,wait=off \
        -display none -pidfile "$d/qemu.pid" -daemonize

    t0=$SECONDS
    while true; do
        if ssh "${SSH_OPTS[@]}" -p "$port" <email> cat /proc/sys/kernel/random/boot_id < /dev/null 2>/dev/null; then
            echo "xl042: $name ($image $build) up on port $port in $((SECONDS - t0))s" >&2
            exit 0
        fi
        if [ $((SECONDS - t0)) -ge 180 ]; then
            tail -n 40 "$d/serial.log" | tr -d '\r' >&2
            echo "xl042: timeout waiting for $name" >&2
            exit 1
        fi
        sleep 1
    done
    ;;
reboot)
    name=$1
    build=${2:-}
    d=$BASE_DIR/run/$name
    port=$(cat "$d/port")
    old=$(ssh "${SSH_OPTS[@]}" -p "$port" <email> cat /proc/sys/kernel/random/boot_id < /dev/null)
    if [ -n "$build" ]; then
        ssh "${SSH_OPTS[@]}" -p "$port" <email> grub-reboot "xen-$build" < /dev/null
    fi
    ssh "${SSH_OPTS[@]}" -p "$port" <email> systemctl reboot < /dev/null || true
    t0=$SECONDS
    while true; do
        new=$(ssh "${SSH_OPTS[@]}" -p "$port" <email> cat /proc/sys/kernel/random/boot_id < /dev/null 2>/dev/null || true)
        if [ -n "$new" ] && [ "$new" != "$old" ]; then
            echo "xl042: $name rebooted ($old -> $new) in $((SECONDS - t0))s" >&2
            exit 0
        fi
        if [ $((SECONDS - t0)) -ge 180 ]; then
            tail -n 40 "$d/serial.log" | tr -d '\r' >&2
            echo "xl042: reboot timeout for $name" >&2
            exit 1
        fi
        sleep 1
    done
    ;;
ssh)
    name=$1
    shift
    port=$(cat "$BASE_DIR/run/$name/port")
    ssh "${SSH_OPTS[@]}" -p "$port" <email> "$@"
    ;;
copy)
    name=$1
    src=$2
    dst=$3
    port=$(cat "$BASE_DIR/run/$name/port")
    scp "${SSH_OPTS[@]}" -P "$port" -r "$src" "<email>:$dst"
    ;;
stop)
    name=$1
    d=$BASE_DIR/run/$name
    if [ -f "$d/qemu.pid" ]; then
        pid=$(cat "$d/qemu.pid")
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            kill "$pid" || true
            for _ in $(seq 1 20); do
                kill -0 "$pid" 2>/dev/null || break
                sleep 0.5
            done
            kill -0 "$pid" 2>/dev/null && kill -9 "$pid" || true
        fi
    fi
    rm -f "$d/disk.qcow2" "$d/cfg.img" "$d/serial.sock" "$d/qmp.sock" "$d/qemu.pid" "$d/port"
    echo "xl042: $name stopped and overlay deleted"
    ;;
*)
    echo "usage: $0 start|reboot|ssh|copy|stop ..." >&2
    exit 2
    ;;
esac
