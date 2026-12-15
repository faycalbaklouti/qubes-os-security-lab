#!/bin/bash
set -euo pipefail
BASE=/srv/qubes-lab/runs/exp-u55
VM="$BASE/vm"
cmd="$1"
inst="$2"
RDIR="/dev/shm/exp-u55/runs/$inst"

case "$cmd" in
  start)
    port="$3"
    xentag="$4"
    xen_cmdline="${5:-dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot}"
    dom0_extra="${6:-xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)(0000:00:06.0)}"
    vcpus="${7:-6}"
    if [ -f "$RDIR/qemu.pid" ]; then
      oldpid=$(cat "$RDIR/qemu.pid" 2>/dev/null || true)
      [ -n "$oldpid" ] && kill -9 "$oldpid" 2>/dev/null || true
      sleep 1
    fi
    rm -rf "$RDIR"
    mkdir -p "$RDIR/bootdir"
    cp "$BASE/builds/$xentag/xen.gz" "$RDIR/bootdir/xen.gz"
    cat > "$RDIR/bootdir/xen_boot.cfg" <<EOF
set xen_cmdline="$xen_cmdline"
set dom0_extra="$dom0_extra"
EOF
    truncate -s 8M "$RDIR/xenboot.img"
    /sbin/mke2fs -q -t ext2 -L XENBOOT -d "$RDIR/bootdir" "$RDIR/xenboot.img"
    qemu-img create -f qcow2 -b "$VM/base-dom0-419.qcow2" -F qcow2 "$RDIR/overlay.qcow2" >/dev/null
    qemu-system-x86_64 -name "expu55-$inst" -smp "$vcpus" -m 4096 \
      -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx,+invtsc \
      -device intel-iommu,intremap=on,caching-mode=on,snoop-control=on \
      -netdev user,id=ptnet,restrict=on -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x4 \
      -device nec-usb-xhci,id=ptxhci,bus=pcie.0,addr=0x5 \
      -device ich9-ahci,id=ptahci,bus=pcie.0,addr=0x6 \
      -netdev user,id=n0,hostfwd=tcp:127.0.0.1:${port}-:22 -device virtio-net-pci,netdev=n0,bus=pcie.0,addr=0x2 \
      -drive file="$RDIR/overlay.qcow2",if=virtio,cache=unsafe \
      -drive file="$RDIR/xenboot.img",if=virtio,format=raw,readonly=on \
      -display none -no-reboot -serial file:"$RDIR/serial.log" \
      -pidfile "$RDIR/qemu.pid" -daemonize </dev/null >/dev/null 2>&1
    SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=3 -p $port root@127.0.0.1"
    for i in $(seq 1 120); do
      curpid=$(cat "$RDIR/qemu.pid" 2>/dev/null || true)
      if [ -n "$curpid" ] && ! kill -0 "$curpid" 2>/dev/null; then
        echo "[$inst] QEMU exited during boot; serial tail:"
        tail -n 50 "$RDIR/serial.log"
        exit 1
      fi
      if timeout 6 $SSH "/usr/local/sbin/xke2e-boot-xenstored.sh >/dev/null 2>&1; pgrep -x xenconsoled >/dev/null || /usr/sbin/xenconsoled --log=none --pid-file=/run/xenconsoled.pid; xl list >/dev/null" 2>/dev/null; then
        echo "[$inst] booted $xentag on port $port (t=$((i*2))s, vcpus=$vcpus)"
        exit 0
      fi
      sleep 2
    done
    echo "[$inst] timeout waiting for ssh/xl; serial tail:"
    tail -n 60 "$RDIR/serial.log"
    exit 1
    ;;
  stop)
    curpid=$(cat "$RDIR/qemu.pid" 2>/dev/null || true)
    if [ -n "$curpid" ]; then
      kill "$curpid" 2>/dev/null || true
      sleep 1
      kill -9 "$curpid" 2>/dev/null || true
    fi
    rm -f "$RDIR/overlay.qcow2" "$RDIR/xenboot.img" "$RDIR/qemu.pid"
    rm -rf "$RDIR/bootdir"
    ;;
esac
