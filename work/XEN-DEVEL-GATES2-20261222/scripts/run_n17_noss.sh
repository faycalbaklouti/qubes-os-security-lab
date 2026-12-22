#!/bin/bash
set -euo pipefail
OUT=/srv/qubes-lab/runs/completion-20261212/XEN-DEVEL-GATES2-20261222
WORK=/var/tmp/GATES2-n17-noss
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
SSH_OPTS=(-n -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5)
PORT=22481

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
printf "set xenlab_default=xen-debug\nset xenlab_xen_args=''\n" > "$WORK/xenlab.cfg"
mkfs.vfat -n XENLABCFG -C "$WORK/cfg.img" 1024 > /dev/null
mcopy -i "$WORK/cfg.img" "$WORK/xenlab.cfg" ::xenlab.cfg

qemu-system-x86_64 -name "xenlab-GATES2-n17-noss,process=xenlab-GATES2-n17-noss" \
    -machine q35,accel=kvm,mem-merge=off -global ICH9-LPC.noreboot=true \
    -cpu host,-ss,+invtsc -smp 4 -m 8192 -mem-prealloc \
    -drive file="$WORK/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
    -drive file="$WORK/cfg.img",format=raw,if=virtio,readonly=on \
    -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22 -device virtio-net-pci,netdev=n0 \
    -chardev "socket,id=ser0,path=$WORK/serial.sock,server=on,wait=off,logfile=$WORK/serial.log" \
    -serial chardev:ser0 -display none -pidfile "$WORK/qemu.pid" -daemonize

for _ in $(seq 1 90); do
    if ssh "${SSH_OPTS[@]}" -p "$PORT" <email> true 2>/dev/null; then break; fi
    sleep 1
done

scp -r -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes \
    -P "$PORT" "$OUT/scripts/n17_apply_diag.py" "$OUT/scripts/n17_repro.c" <email>:/root/
scp -r -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes \
    -P "$PORT" "$OUT/scripts/n17-hvm-wait" <email>:/opt/xtf/tests/

OLD_BOOT=$(ssh "${SSH_OPTS[@]}" -p "$PORT" <email> cat /proc/sys/kernel/random/boot_id)
ssh "${SSH_OPTS[@]}" -p "$PORT" <email> '
set -euo pipefail
python3 /root/n17_apply_diag.py
make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/debug -j4 >/dev/null
cp /usr/src/xen-build/debug/xen.gz /boot/xen-4.22.0~debug.gz
cp /usr/src/xen-build/debug/xen-syms /usr/lib/debug/xen-syms-4.22.0~debug
cp /usr/src/xen-build/debug/xen-syms.map /usr/lib/debug/xen-syms-4.22.0~debug.map
make -C /opt/xtf -j4 >/dev/null
gcc -Wall -Wextra -Werror -O2 /root/n17_repro.c -o /root/n17_repro -lxendevicemodel -lxenctrl
grub-reboot xen-debug
systemctl reboot
' || true

for _ in $(seq 1 90); do
    NEW_BOOT=$(ssh "${SSH_OPTS[@]}" -p "$PORT" <email> cat /proc/sys/kernel/random/boot_id 2>/dev/null || true)
    if [ -n "$NEW_BOOT" ] && [ "$NEW_BOOT" != "$OLD_BOOT" ]; then break; fi
    sleep 1
done

ssh "${SSH_OPTS[@]}" -p "$PORT" <email> '
set -euo pipefail
echo "=== ENVIRONMENT (QEMU -cpu host,-ss,+invtsc -> selfsnoop=0, real WBINVD flush_all active) ==="
echo "hostname: $(hostname)"
echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo N/A)"
xl info | grep -E "^(host|xen_version|virt_caps|xen_commandline)"

cat > /tmp/gates2-n17.cfg <<CFG
name = "gates2-n17-hvm"
type = "hvm"
kernel = "/opt/xtf/tests/n17-hvm-wait/test-hvm64-n17-hvm-wait"
memory = 64
vcpus = 1
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
CFG

xl dmesg -c > /dev/null
xl create /tmp/gates2-n17.cfg
DOMID=$(xl domid gates2-n17-hvm)
sleep 1
echo "Running n17_repro on domid=$DOMID"
/root/n17_repro "$DOMID"
echo ""
echo "=== xl dmesg (N17_DIAG non-filler lines, -cpu host,-ss,+invtsc) ==="
xl dmesg | grep "N17_DIAG:" | grep -v "range=\[0x3" | grep -v "direct (flush=0) rc=0" || true
echo "--- summary counts from xl dmesg ---"
echo "total N17_DIAG finish lines: $(xl dmesg | grep -c "N17_DIAG: finish" || true)"
echo "total N17_DIAG finish lines with rc<0: $(xl dmesg | grep -cE "N17_DIAG: finish .* rc=-" || true)"
echo "total N17_DIAG memory_type_changed entered with rc<0: $(xl dmesg | grep -cE "N17_DIAG: memory_type_changed.* rc=-" || true)"
echo "total N17_DIAG flush_all(FLUSH_CACHE_EVICT) with rc<0: $(xl dmesg | grep -cE "N17_DIAG: flush_all.* rc=-" || true)"
echo "total N17_DIAG flush_all(FLUSH_CACHE_EVICT) with rc=0 (normal baseline): $(xl dmesg | grep -cE "N17_DIAG: flush_all.* rc=0" || true)"
xl destroy gates2-n17-hvm
' | tee "$OUT/logs/N17-mtrr-flush-noss.log"
