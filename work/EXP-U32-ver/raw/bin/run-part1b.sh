#!/bin/bash
set -euo pipefail
B=/srv/e2e/u32v
LOG=$B/logs/part1b-f02-f03-f01stock.log
exec > >(tee "$LOG") 2>&1

d0() { timeout "${2:-180}" "$B/bin/d0.sh" "$1"; }
qmp() { "$B/bin/qmpv.py" "$1"; }
eject_card() {
  qmp '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}' || true
  d0 'for i in $(seq 1 30); do [ ! -e /dev/mmcblk0 ] && break; sleep 1; done; ls /dev/mmcblk0* 2>&1 || true' 60
}
insert_card() {
  local img="$1"
  qmp "{\"execute\":\"blockdev-change-medium\",\"arguments\":{\"id\":\"sdcard0\",\"filename\":\"$B/cards/$img\",\"format\":\"raw\"}}"
  d0 'for i in $(seq 1 45); do [ -b /dev/mmcblk0 ] && break; sleep 1; done; udevadm settle -t 120; lsblk -o NAME,MAJ:MIN,SIZE,TYPE,FSTYPE,LABEL,UUID /dev/mmcblk0 2>&1' 180
}

echo "=== STEP 1B-TAIL: MOUNTS & REMOVAL ==="
d0 'findmnt -rn -o TARGET,SOURCE,FSTYPE /; findmnt -rn -o TARGET,SOURCE,FSTYPE /boot' 60
eject_card
d0 'ls -l /dev/disk/by-uuid/' 60

echo "=== STEP 1C: FINDING 02 FIX + REVERT ARMS (00-qubes-ignore-devices.rules) ==="
d0 '
cp -a /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules /root/00-qubes-ignore-devices.rules.stock
python3 - <<PY
p = "/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules"
s = open(p).read()
needle = "KERNEL==\"xvd*\", ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}=\"1\", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}=\"1\"\n"
assert needle in s
rule = "SUBSYSTEMS==\"mmc\", ATTRS{removable}==\"removable\", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}=\"1\"\n"
open(p, "w").write(s.replace(needle, needle + rule, 1))
PY
udevadm control --reload
grep -n "mmc" /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
' 60

insert_card ver-md.img
d0 '
echo "--- FIX ARM ver-md.img ---"
cat /proc/mdstat
udevadm info --query=property --name=/dev/mmcblk0 | grep -E "^(ID_FS_|MD_|UDEV_DISABLE|DEVLINKS)" | sort || true
qvm-block list | grep -E "mmc|md" || true
' 120
eject_card

insert_card ver-uuid-btrfs.img
d0 '
echo "--- FIX ARM ver-uuid-btrfs.img ---"
ls -l /dev/disk/by-uuid/
udevadm info --query=property --name=/dev/mmcblk0p3 | grep -E "^(ID_FS_|ID_BTRFS_READY|UDEV_DISABLE)" | sort || true
qvm-block list | grep -E "mmc" || true
' 120
eject_card

d0 '
install -m 0644 /root/00-qubes-ignore-devices.rules.stock /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
udevadm control --reload
rpm -V qubes-core-dom0-linux && echo "RPM_V_CLEAN"
' 60

insert_card ver-md.img
d0 '
echo "--- REVERT ARM ver-md.img ---"
cat /proc/mdstat
' 120
eject_card
d0 'mdadm --stop /dev/md127 2>&1 || true; cat /proc/mdstat' 60

echo "=== STEP 1D: FINDING 03 QUADRATIC SCALING CHECK (ver-gpt32.img) ==="
d0 '
auditctl -D >/dev/null 2>&1 || true
auditctl -a always,exit -F arch=b64 -S execve -F path=/usr/bin/lsblk -k u32v_lsblk
auditctl -a always,exit -F arch=b64 -S execve -F path=/usr/lib/qubes/udev-block-add-change -k u32v_ubac
echo "AUDIT_ARMED=$(date -u +%s)"
' 60
t0=$(date +%s)
insert_card ver-gpt32.img
t1=$(date +%s)
echo "GPT32_SETTLE_SECONDS=$((t1 - t0))"
d0 '
auditctl -D >/dev/null 2>&1 || true
echo "udev-block-add-change execs: $(ausearch -k u32v_ubac 2>/dev/null | grep -c "^type=SYSCALL" || true)"
echo "lsblk execs: $(ausearch -k u32v_lsblk 2>/dev/null | grep -c "^type=SYSCALL" || true)"
' 60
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
' 1200

echo "=== STEP 2B: FINDING 01 STOCK BOOT ARM (ver-c09.img) ==="
"$B/bin/boot-arm.sh" stock-empty-slot ver-c09.img
echo "=== PART1B_ALL_DONE ==="
