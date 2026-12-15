#!/bin/bash
# lab-arm.sh <name> <second disk 0|1>: power dom0 off if it runs, boot it once, record which root came up
# (LAB_BOOT=lab-boot-uefi.sh boots the unified image under UEFI firmware instead of GRUB under SeaBIOS)
set -u
LW=${LW:?}
export LW
D0=$LW/lab/d0.sh
VM=/srv/e2e/rev255f/vm
NAME=$1
SECOND=$2
LOG=$LW/logs/lab-$NAME.txt
exec > >(tee -a "$LOG") 2>&1
echo "## boot $NAME second_disk=$SECOND kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
    $D0 'qvm-shutdown --all --wait --timeout 300 >/dev/null 2>&1; sync; (sleep 2; systemctl poweroff) >/dev/null 2>&1 &' || true
    for _ in $(seq 1 150); do kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null || break; sleep 2; done
    kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null && { echo "QEMU still running, stopping it"; kill "$(cat "$VM/qemu.pid")"; sleep 3; }
fi
rm -f "$VM/cm.sock"
bash "$LW/lab/${LAB_BOOT:-lab-boot.sh}" "$SECOND"
python3 "$LW/lab/lab-watch.py" "$VM" 1500 | tee "$LW/logs/lab-$NAME.result"
cp "$VM/com1-boot.log" "$LW/logs/lab-$NAME.console.txt"
echo "== console lines"
tr -d '\r' < "$VM/com1-boot.log" | grep -a -E 'EFI loader|builtin config|Bootloader:|Kernel command line|Init\. ramdisk|Volume group|Cannot process|lvm\.conf filter|has PVID|TEST-INIT|EXT4-fs \(dm-[0-9]+\): mounted' | head -40
if grep -q 'RESULT DOM0_UP' "$LW/logs/lab-$NAME.result"; then
    sleep 20
    $D0 'bash /root/pr255/evidence.sh' 2>&1
fi
echo "## boot $NAME end=$(date -u +%FT%TZ)"
