#!/bin/bash
set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"

cmd="$1"
inst="$2"
RDIR="$VM/runs/$inst"

case "$cmd" in
  start)
    port="$3"
    xentag="$4"
    xen_cmdline="${5:-dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 iommu=1,verbose noreboot}"
    dom0_extra="${6:-}"
    qemu_extra="${7:-}"

    if [ -f "$RDIR/qemu.pid" ]; then
      oldpid=$(cat "$RDIR/qemu.pid" 2>/dev/null || true)
      [ -n "$oldpid" ] && kill -9 "$oldpid" 2>/dev/null || true
      sleep 1
    fi
    rm -rf "$RDIR"
    mkdir -p "$RDIR/bootdir"

    cp "$LANE/builds/$xentag/xen.gz" "$RDIR/bootdir/xen.gz"
    cat << EOF > "$RDIR/bootdir/xen_boot.cfg"
set xen_cmdline="$xen_cmdline"
set dom0_extra="$dom0_extra"
EOF
    truncate -s 8M "$RDIR/xenboot.img"
    /sbin/mke2fs -q -t ext2 -L XENBOOT -d "$RDIR/bootdir" "$RDIR/xenboot.img"
    qemu-img create -f qcow2 -b "$VM/base-dom0.qcow2" -F qcow2 "$RDIR/overlay.qcow2" >/dev/null

    # shellcheck disable=SC2086
    qemu-system-x86_64 -name "xke2e-$inst" \
      -machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096 \
      -netdev user,id=n0,hostfwd=tcp:127.0.0.1:${port}-:22 -device virtio-net-pci,netdev=n0,bus=pcie.0,addr=0x2 \
      -drive file="$RDIR/overlay.qcow2",if=virtio,cache=unsafe \
      -drive file="$RDIR/xenboot.img",if=virtio,format=raw,readonly=on \
      $qemu_extra \
      -display none -no-reboot -serial file:"$RDIR/serial.log" \
      -pidfile "$RDIR/qemu.pid" -daemonize </dev/null >/dev/null 2>&1

    SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=3 -p $port root@127.0.0.1"
    for i in $(seq 1 90); do
      if [ -f "$RDIR/qemu.pid" ]; then
        curpid=$(cat "$RDIR/qemu.pid" 2>/dev/null || true)
        if [ -n "$curpid" ] && ! kill -0 "$curpid" 2>/dev/null; then
          echo "[$inst] QEMU exited during boot! Tail of serial.log:"
          tail -n 50 "$RDIR/serial.log"
          exit 1
        fi
      fi
      if timeout 6 $SSH "xl list >/dev/null" 2>/dev/null; then
        echo "[$inst] Booted $xentag cleanly on port $port (t=$((i*2))s)"
        exit 0
      fi
      sleep 2
    done
    echo "[$inst] Timeout waiting for SSH/xl list! Tail of serial.log:"
    tail -n 60 "$RDIR/serial.log"
    exit 1
    ;;
  stop)
    if [ -f "$RDIR/qemu.pid" ]; then
      curpid=$(cat "$RDIR/qemu.pid" 2>/dev/null || true)
      if [ -n "$curpid" ]; then
        kill "$curpid" 2>/dev/null || true
        sleep 1
        kill -9 "$curpid" 2>/dev/null || true
      fi
    fi
    rm -f "$RDIR/overlay.qcow2" "$RDIR/xenboot.img" "$RDIR/qemu.pid"
    rm -rf "$RDIR/bootdir"
    ;;
esac
