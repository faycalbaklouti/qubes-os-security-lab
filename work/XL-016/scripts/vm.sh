#!/bin/bash
set -euo pipefail

BASE=/srv/e2e/XL-016
KIT=/srv/qubes-lab/xenlab
KEY=$KIT/keys/xenlab_ed25519
SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
    -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=15 -o ServerAliveCountMax=4)

cmd_start() {
    local name=$1 mode=$2 image=$3 build=$4 port=$5 xen_args=${6:-}
    local d=$BASE/$name
    local base_img=$KIT/images/$image.qcow2
    [ -f "$base_img" ] || { echo "missing $base_img" >&2; exit 1; }
    mkdir -p "$d"
    cmd_stop "$name" 2>/dev/null || true
    rm -f "$d/disk.qcow2" "$d/cfg.img" "$d/serial.sock" "$d/qmp.sock" "$d/mon.sock" "$d/qemu.pid" "$d/trace.log" "$d/serial.log"
    qemu-img create -q -f qcow2 -F qcow2 -b "$base_img" "$d/disk.qcow2"
    printf "set xenlab_default=xen-%s\nset xenlab_xen_args='%s'\n" "$build" "$xen_args" > "$d/xenlab.cfg"
    mkfs.vfat -n XENLABCFG -C "$d/cfg.img" 1024 > /dev/null
    mcopy -i "$d/cfg.img" "$d/xenlab.cfg" ::xenlab.cfg
    echo "$port" > "$d/port"

    local extra=()
    if [ "$mode" = "vtd" ]; then
        extra=(
            -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off
            -cpu host,+vmx,+invtsc
            -smp 4 -m 4096 -mem-prealloc
            -device intel-iommu,intremap=on,caching-mode=on,snoop-control=on
            -netdev user,id=ptnet,restrict=on
            -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x4
            -device edu,bus=pcie.0,addr=0x5
            -no-shutdown
            -trace vtd_reg_write_gcmd -trace vtd_dmar_enable -trace vtd_dmar_fault -D "$d/trace.log"
        )
    elif [ "$mode" = "amd" ]; then
        extra=(
            -machine q35,kernel-irqchip=split,mem-merge=off
            -accel tcg,tb-size=512
            -cpu EPYC,-monitor,-smap
            -smp 2 -m 4096 -mem-prealloc
            -device amd-iommu,intremap=on
            -device edu,bus=pcie.0,addr=0x4
            -netdev user,id=ptnet,restrict=on
            -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x5
            -no-shutdown
            -trace amdvi_mmio_write -trace amdvi_evntlog_fail -trace amdvi_completion_wait_fail -D "$d/trace.log"
        )
    else
        echo "unknown mode: $mode" >&2; exit 2
    fi

    qemu-system-x86_64 -name "xl016-$name,process=xl016-$name" \
        "${extra[@]}" \
        -drive file="$d/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
        -drive file="$d/cfg.img",format=raw,if=virtio,readonly=on \
        -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$port-:22 -device virtio-net-pci,netdev=n0 \
        -chardev "socket,id=ser0,path=$d/serial.sock,server=on,wait=off,logfile=$d/serial.log" \
        -serial chardev:ser0 \
        -qmp unix:"$d/qmp.sock",server=on,wait=off \
        -monitor unix:"$d/mon.sock",server=on,wait=off \
        -display none -pidfile "$d/qemu.pid" -daemonize

    local t0=$SECONDS
    until ssh "${SSH_OPTS[@]}" -p "$port" <email> cat /proc/sys/kernel/random/boot_id < /dev/null 2>/dev/null; do
        local pid
        pid=$(cat "$d/qemu.pid" 2>/dev/null || true)
        if [ -z "$pid" ] || ! kill -0 "$pid" 2>/dev/null; then
            echo "QEMU exited early; serial tail:" >&2
            tail -n 30 "$d/serial.log" | tr -d '\r' >&2
            exit 1
        fi
        if [ $((SECONDS - t0)) -ge 240 ]; then
            echo "timeout waiting for ssh on $name; serial tail:" >&2
            tail -n 30 "$d/serial.log" | tr -d '\r' >&2
            exit 1
        fi
        sleep 2
    done
    echo "STARTED $name ($mode $image $build) port=$port elapsed=$((SECONDS - t0))s"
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

cmd_reboot() {
    local name=$1 build=${2:-}
    local port old t0=$SECONDS
    port=$(cat "$BASE/$name/port")
    old=$(ssh "${SSH_OPTS[@]}" -p "$port" <email> cat /proc/sys/kernel/random/boot_id < /dev/null)
    if [ -n "$build" ]; then
        ssh "${SSH_OPTS[@]}" -p "$port" <email> grub-reboot "xen-$build" < /dev/null
    fi
    ssh "${SSH_OPTS[@]}" -p "$port" <email> systemctl reboot < /dev/null || true
    until id=$(ssh "${SSH_OPTS[@]}" -p "$port" <email> cat /proc/sys/kernel/random/boot_id < /dev/null 2>/dev/null) && [ "$id" != "$old" ]; do
        [ $((SECONDS - t0)) -lt 240 ] || { echo "reboot timeout" >&2; exit 1; }
        sleep 2
    done
    echo "REBOOTED $name new_boot_id=$id elapsed=$((SECONDS - t0))s"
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
    rm -f "$d/disk.qcow2" "$d/cfg.img" "$d/serial.sock" "$d/qmp.sock" "$d/mon.sock" "$d/qemu.pid" "$d/port"
}

case "${1:-}" in
    start|ssh|copy|reboot|stop) cmd="$1"; shift; "cmd_$cmd" "$@" ;;
    *) echo "usage: vm.sh start|ssh|copy|reboot|stop ..." >&2; exit 2 ;;
esac

