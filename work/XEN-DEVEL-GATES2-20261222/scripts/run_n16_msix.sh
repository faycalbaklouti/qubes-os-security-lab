#!/bin/bash
set -euo pipefail
OUT=/srv/qubes-lab/runs/completion-20261212/XEN-DEVEL-GATES2-20261222
WORK=/var/tmp/GATES2-n16-msix
KEY=/srv/qubes-lab/xenlab/keys/xenlab_ed25519
SSH_OPTS=(-n -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5)
PORT=22482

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

qemu-system-x86_64 -name "xenlab-GATES2-n16-msix,process=xenlab-GATES2-n16-msix" \
    -machine q35,accel=kvm,mem-merge=off -global ICH9-LPC.noreboot=true \
    -cpu host,+invtsc -smp 4 -m 8192 -mem-prealloc \
    -drive file="$WORK/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
    -drive file="$WORK/cfg.img",format=raw,if=virtio,readonly=on \
    -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22 -device virtio-net-pci,netdev=n0 \
    -device virtio-scsi-pci,id=scsi255,vectors=255,addr=06.0 \
    -device virtio-scsi-pci,id=scsi4,vectors=4,addr=07.0 \
    -chardev "socket,id=ser0,path=$WORK/serial.sock,server=on,wait=off,logfile=$WORK/serial.log" \
    -serial chardev:ser0 -display none -pidfile "$WORK/qemu.pid" -daemonize

for _ in $(seq 1 90); do
    if ssh "${SSH_OPTS[@]}" -p "$PORT" <email> true 2>/dev/null; then break; fi
    sleep 1
done

scp -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes \
    -P "$PORT" "$OUT/scripts/n16_mmap_probe.c" "$OUT/scripts/n16_apply_diag.py" <email>:/root/

echo "=== PART 1: UNMODIFIED xen44 debug ===" | tee "$OUT/logs/N16-msix-pba-unmodified.log"
ssh "${SSH_OPTS[@]}" -p "$PORT" <email> '
set -euo pipefail
echo "hostname: $(hostname)"
echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo N/A)"
xl info | grep -E "^(host|xen_version|virt_caps|xen_commandline)"
echo "=== lspci for 00:06.0 (vectors=255, PBA crosses 4 KiB boundary) and 00:07.0 (vectors=4 control) ==="
lspci -vvv -s 00:06.0 | grep -E "SCSI|Region 1|MSI-X|Vector table|PBA|Kernel driver"
echo "---"
lspci -vvv -s 00:07.0 | grep -E "SCSI|Region 1|MSI-X|Vector table|PBA|Kernel driver"

gcc -Wall -Wextra -Werror -O2 /root/n16_mmap_probe.c -o /root/n16_mmap_probe
echo "=== Unmodified Xen PV dom0 RW mmap+write probe of BAR1 pages ==="
echo "--- [A] 00:06.0 page 0 (BAR1+0x0000, MFN feb90: Table + PBA bytes 0..15) ---"
xl dmesg -c >/dev/null
/root/n16_mmap_probe /sys/bus/pci/devices/0000:00:06.0/resource1 1
echo "Xen dmesg count of Forcing read-only on page 0: $(xl dmesg | grep -c "Forcing read-only" || true)"
xl dmesg | grep "Forcing read-only" | head -n 3 || true

echo "--- [B] 00:06.0 page 0 + page 1 (page 1 = BAR1+0x1000, MFN feb91: trailing PBA bytes 16..31) ---"
xl dmesg -c >/dev/null
python3 - <<PY
import os, mmap, struct
fd = os.open("/sys/bus/pci/devices/0000:00:06.0/resource1", os.O_RDWR | os.O_SYNC)
mm = mmap.mmap(fd, 4096, mmap.MAP_SHARED, mmap.PROT_READ | mmap.PROT_WRITE, offset=4096)
val = struct.unpack("<I", mm[:4])[0]
mm[:4] = struct.pack("<I", val)
print(f"PYTHON_PAGE1_PROBE offset=0x1000 mmap_RW=OK read=0x{val:08x} write=SUCCEEDED_IMMEDIATELY")
mm.close()
os.close(fd)
PY
echo "Xen dmesg lines after RW mmap+write on 00:06.0 page 1 (trailing PBA page):"
xl dmesg | grep "Forcing read-only" | head -n 5 || echo "(NONE - MFN is NOT in mmio_ro_ranges!)"

echo "--- [C] 00:07.0 (vectors=4 control, BAR1=4096 B, PBA=0x0800..0x0807 on page 0) ---"
xl dmesg -c >/dev/null
/root/n16_mmap_probe /sys/bus/pci/devices/0000:00:07.0/resource1 1
echo "Xen dmesg count of Forcing read-only on 00:07.0 page 0: $(xl dmesg | grep -c "Forcing read-only" || true)"
xl dmesg | grep "Forcing read-only" | head -n 3 || true
' | tee -a "$OUT/logs/N16-msix-pba-unmodified.log"

OLD_BOOT=$(ssh "${SSH_OPTS[@]}" -p "$PORT" <email> cat /proc/sys/kernel/random/boot_id)
ssh "${SSH_OPTS[@]}" -p "$PORT" <email> '
set -euo pipefail
python3 /root/n16_apply_diag.py
make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/debug -j4 >/dev/null
cp /usr/src/xen-build/debug/xen.gz /boot/xen-4.22.0~debug.gz
cp /usr/src/xen-build/debug/xen-syms /usr/lib/debug/xen-syms-4.22.0~debug
cp /usr/src/xen-build/debug/xen-syms.map /usr/lib/debug/xen-syms-4.22.0~debug.map
grub-reboot xen-debug
systemctl reboot
' || true

for _ in $(seq 1 90); do
    NEW_BOOT=$(ssh "${SSH_OPTS[@]}" -p "$PORT" <email> cat /proc/sys/kernel/random/boot_id 2>/dev/null || true)
    if [ -n "$NEW_BOOT" ] && [ "$NEW_BOOT" != "$OLD_BOOT" ]; then break; fi
    sleep 1
done

echo "=== PART 2: READ-ONLY DIAGNOSTIC xen44 debug ===" | tee "$OUT/logs/N16-msix-pba-diag.log"
ssh "${SSH_OPTS[@]}" -p "$PORT" <email> '
set -euo pipefail
echo "hostname: $(hostname)"
echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo N/A)"
echo "=== N16_DIAG lines from xl dmesg ==="
xl dmesg | grep "N16_DIAG:" || echo "(no N16_DIAG lines)"
echo "=== lspci BAR1 & MSI-X for 00:06.0 and 00:07.0 ==="
lspci -vvv -s 00:06.0 | grep -E "SCSI|Region 1|MSI-X|Vector table|PBA"
lspci -vvv -s 00:07.0 | grep -E "SCSI|Region 1|MSI-X|Vector table|PBA"
' | tee -a "$OUT/logs/N16-msix-pba-diag.log"
