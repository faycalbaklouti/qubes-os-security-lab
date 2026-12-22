#!/bin/bash
set -euo pipefail
OUT=/srv/qubes-lab/runs/completion-20261212/XEN-DEVEL-GATES2-20261222
WORK=/var/tmp/GATES2-n4-amdiommu
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
SSH_OPTS=(-n -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5)
PORT=22483

cleanup() {
    if [ -f "$WORK/qemu.pid" ]; then
        pid=$(cat "$WORK/qemu.pid" 2>/dev/null || true)
        [ -n "$pid" ] && kill "$pid" 2>/dev/null || true
        for _ in $(seq 1 10); do
            [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null || break
            sleep 0.5
        done
        [ -n "$pid" ] && kill -9 "$pid" 2>/dev/null || true
    fi
    rm -rf "$WORK"
}
trap cleanup EXIT

rm -rf "$WORK" && mkdir -p "$WORK"
qemu-img create -q -f qcow2 -F qcow2 -b /srv/qubes-lab/xenlab/images/xen44.qcow2 "$WORK/disk.qcow2"
printf "set xenlab_default=xen-debug\nset xenlab_xen_args='iommu=debug,intremap=on'\n" > "$WORK/xenlab.cfg"
mkfs.vfat -n XENLABCFG -C "$WORK/cfg.img" 1024 > /dev/null
mcopy -i "$WORK/cfg.img" "$WORK/xenlab.cfg" ::xenlab.cfg

echo "=== Starting QEMU with amd-iommu,intremap=on + pcie-pci-bridge + e1000e (control on pcie.0 + aliased behind br0) ===" | tee "$OUT/logs/N4-amdiommu-unmodified.log"
qemu-system-x86_64 -name "xenlab-GATES2-n4-amdiommu,process=xenlab-GATES2-n4-amdiommu" \
    -machine q35,accel=kvm,kernel-irqchip=split,mem-merge=off -global ICH9-LPC.noreboot=true \
    -cpu host,+invtsc -smp 4 -m 8192 -mem-prealloc \
    -device amd-iommu,intremap=on \
    -device pcie-pci-bridge,id=br0,bus=pcie.0,addr=05.0 \
    -device e1000e,id=n4ctrl,bus=pcie.0,addr=06.0 \
    -device e1000e,id=n4alias,bus=br0,addr=01.0 \
    -drive file="$WORK/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
    -drive file="$WORK/cfg.img",format=raw,if=virtio,readonly=on \
    -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22 -device virtio-net-pci,netdev=n0 \
    -chardev "socket,id=ser0,path=$WORK/serial.sock,server=on,wait=off,logfile=$WORK/serial.log" \
    -serial chardev:ser0 -display none -pidfile "$WORK/qemu.pid" -daemonize

SSH_OK=0
for i in $(seq 1 60); do
    if ssh "${SSH_OPTS[@]}" -p "$PORT" <email> true 2>/dev/null; then
        SSH_OK=1
        break
    fi
    if [ -f "$WORK/serial.log" ] && grep -aqE 'Panic on CPU|Page fault|BUG at|Assertion' "$WORK/serial.log"; then
        echo "Detected Xen crash/panic in serial.log after ${i}s!" | tee -a "$OUT/logs/N4-amdiommu-unmodified.log"
        sleep 2
        break
    fi
    sleep 1
done

echo "SSH_OK=$SSH_OK" | tee -a "$OUT/logs/N4-amdiommu-unmodified.log"
if [ "$SSH_OK" = 1 ]; then
    ssh "${SSH_OPTS[@]}" -p "$PORT" <email> '
    echo "hostname: $(hostname)"
    echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
    echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo N/A)"
    echo "=== lspci -tv ==="
    lspci -tv
    echo "=== xl dmesg AMD-Vi / IVRS / IOMMU ==="
    xl dmesg | grep -iE "AMD-Vi|IVRS|IVHD|IOMMU|intremap|alias|01:01|01:00|00:06" | head -n 120
    echo "=== xl debug-keys V ==="
    xl dmesg -c >/dev/null
    xl debug-keys V
    sleep 0.3
    xl dmesg | head -n 120
    echo "=== dmesg e1000e ==="
    dmesg | grep -iE "e1000e|0000:01:|0000:00:06" | head -n 40
    ' | tee -a "$OUT/logs/N4-amdiommu-unmodified.log"
else
    echo "=== VERBATIM SERIAL.LOG (AMD-Vi + Crash/Tail) ===" | tee -a "$OUT/logs/N4-amdiommu-unmodified.log"
    tr -d '\r' < "$WORK/serial.log" | tee -a "$OUT/logs/N4-amdiommu-unmodified.log"
fi
cp "$WORK/serial.log" "$OUT/logs/N4-amdiommu-serial.log"
