#!/bin/bash
# REV-255-UKI Btrfs track (second start, after the offline console fix): fresh R4.3.2 Btrfs install keeps working
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; VM=/srv/e2e/r255b/vm
X() { python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "$1" "${2:-600}"; }
echo "## btrfs track (2) start $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
bash $W/bin/boot-r255b.sh
python3 $W/bin/r255-watch.py $VM 2400
cp $VM/com1-boot.log $W/logs/60-btrfs-boot1-com1.log
X 'bash /root/r255files/btrfs-test.sh A' 1500
echo "## power cycle into the patched hostonly initramfs $(date -u +%FT%TZ)"
X '(sleep 2; systemctl poweroff) > /dev/null 2>&1 &' 30
for i in $(seq 1 200); do kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null || break; sleep 3; done
bash $W/bin/boot-r255b.sh
python3 $W/bin/r255-watch.py $VM 2400
cp $VM/com1-boot.log $W/logs/60-btrfs-boot2-com1.log
X 'bash /root/r255files/btrfs-test.sh B' 600
echo "## btrfs track end $(date -u +%FT%TZ)"
echo BTRFS_DONE
