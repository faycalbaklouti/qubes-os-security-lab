#!/bin/bash
# REV-255-UKI Btrfs track: fresh R4.3.2 Btrfs install (lab r255b) must keep working with the patched package
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; VM=/srv/e2e/r255b/vm
X() { python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "$1" "${2:-600}"; }
echo "## btrfs track start $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
while pgrep -f 'name qubes-r255b-install' > /dev/null; do sleep 15; done
echo "## installer exited $(date -u +%FT%TZ)"; tr -d '\r' < $VM/install-serial.log | grep -a -E 'reboot|Power|poweroff|Installation complete|Running post' | tail -4
bash $W/bin/mk-r255files.sh
bash $W/bin/boot-r255b.sh
python3 $W/bin/r255-watch.py $VM 2400
cp $VM/com1-boot.log $W/logs/60-btrfs-boot1-com1.log
X 'mkdir -p /mnt/r255files && mount -o ro /dev/disk/by-label/R255FILES /mnt/r255files && bash /mnt/r255files/btrfs-test.sh A' 1200
echo "## power cycle into the patched hostonly initramfs $(date -u +%FT%TZ)"
X '(sleep 2; systemctl poweroff) > /dev/null 2>&1 &' 30
for i in $(seq 1 150); do kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null || break; sleep 2; done
bash $W/bin/boot-r255b.sh
python3 $W/bin/r255-watch.py $VM 2400
cp $VM/com1-boot.log $W/logs/60-btrfs-boot2-com1.log
X 'mkdir -p /mnt/r255files && mount -o ro /dev/disk/by-label/R255FILES /mnt/r255files; bash /mnt/r255files/btrfs-test.sh B' 600
echo "## btrfs track end $(date -u +%FT%TZ)"
echo BTRFS_DONE
