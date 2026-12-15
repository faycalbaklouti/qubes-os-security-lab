#!/bin/bash
set -euo pipefail
B=/srv/e2e/u32v
LOG=$B/logs/part1d-f03counts-and-f01stock.log
exec > >(tee "$LOG") 2>&1

d0() { timeout "${2:-180}" "$B/bin/d0.sh" "$1"; }
qmp() { "$B/bin/qmpv.py" "$1"; }
eject_card() {
  qmp '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}' || true
  d0 'for i in $(seq 1 30); do [ ! -e /dev/mmcblk0 ] && break; sleep 1; done; ls /dev/mmcblk0* 2>&1 || true' 60
}

echo "=== STEP 1D-COUNTS: FINDING 03 GPT32 AUDIT COUNTS ==="
d0 '
udevadm settle -t 180 || true
auditctl -D >/dev/null 2>&1 || true
echo "gpt32 lsblk lines: $(lsblk -o NAME /dev/mmcblk0 | wc -l)"
echo "udev-block-add-change execs: $(journalctl _TRANSPORT=audit --since "@1797259000" --no-pager | grep -c "u32v_ubac" || true)"
echo "lsblk execs: $(journalctl _TRANSPORT=audit --since "@1797259000" --no-pager | grep -c "u32v_lsblk" || true)"
' 180
eject_card

echo "=== STEP 2A: FINDING 01 EMPTY-SLOT PRECONDITION + KERNEL-INSTALL ==="
d0 '
echo "--- verify slot is EMPTY while mmc_block remains loaded ---"
ls /dev/mmcblk0* 2>&1 || echo "SLOT_IS_EMPTY"
lsmod | grep -E "^(mmc|sdhci|cqhci)"
K=$(uname -r)
INITRD=/boot/initramfs-$K.img
echo "--- before kernel-install ---"
sha256sum "$INITRD" /boot/grub2/grub.cfg
lsinitrd "$INITRD" | grep -E "mmc|sdhci|cqhci|system\.devices" || echo "(none)"
t0=$(date +%s)
kernel-install -v add "$K" "/boot/vmlinuz-$K" > /root/u32v-ki-stock.log 2>&1
rc=$?
echo "kernel-install rc=$rc elapsed=$(( $(date +%s) - t0 ))s"
echo "--- after kernel-install (WITH EMPTY SD SLOT!) ---"
sha256sum "$INITRD" /boot/grub2/grub.cfg
lsinitrd "$INITRD" | grep -E "mmc|sdhci|cqhci|system\.devices" || echo "(none)"
' 1800

echo "=== STEP 2B: FINDING 01 STOCK BOOT ARM (ver-c09.img) ==="
"$B/bin/boot-arm.sh" stock-empty-slot ver-c09.img
echo "=== PART1D_ALL_DONE ==="
