#!/bin/bash
# arm.sh <name> <bios|uefi> <testdisk 0|1> <grub entry id or "-">: power dom0 off, boot it once, record the result
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; D0=$W/bin/d0.sh; VM=/srv/e2e/r255/vm
NAME=$1; FW=$2; TD=$3; ENTRY=$4
LOG=$W/logs/arm-$NAME.txt
exec > >(tee -a "$LOG") 2>&1
echo "## arm $NAME firmware=$FW testdisk=$TD entry=$ENTRY host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
if [ -f $VM/qemu.pid ] && kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null; then
  if [ "$ENTRY" != - ]; then $D0 "grub2-reboot '$ENTRY' && grub2-editenv list"; fi
  $D0 'qvm-shutdown --all --wait --timeout 300 >/dev/null 2>&1; sync; (sleep 2; systemctl poweroff) >/dev/null 2>&1 &' || true
  for i in $(seq 1 150); do kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null || break; sleep 2; done
  kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null && { echo "QEMU still running, killing"; kill "$(cat $VM/qemu.pid)"; sleep 3; }
fi
rm -f $VM/cm.sock
FIRMWARE=$FW TESTDISK=$TD $W/bin/boot-r255.sh
python3 $W/bin/r255-watch.py $VM 1500 | tee $W/logs/arm-$NAME.result
cp $VM/com1-boot.log $W/logs/arm-$NAME-com1.log
echo "== console lines"
tr -d '\r' < $VM/com1-boot.log | grep -a -E 'Loading Unified|Using builtin config|Xen version|Kernel command line|rd.qubes.lvm_device|Volume group|Cannot process|lvm.conf filter|R255-TEST-ROOT|EXT4-fs \(dm-[0-9]+\): mounted|Switching root|Bogus' | head -40
if grep -q 'RESULT DOM0_UP' $W/logs/arm-$NAME.result; then
  sleep 20
  $D0 'bash /root/r255/evidence.sh' 2>&1
fi
echo "## arm $NAME end=$(date -u +%FT%TZ)"
echo ARM_DONE
