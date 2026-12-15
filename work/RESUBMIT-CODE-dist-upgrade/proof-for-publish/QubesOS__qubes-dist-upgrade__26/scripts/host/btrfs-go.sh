#!/bin/bash
# Host side: push the bundle into dom0 of the Btrfs lab, unpack it and run the whole upgrade test.
set -u
W=/lab; cd $W
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
python3 bin/push-file.py lab-btrfs $W/btrfs-upgrade.tgz /root/t/btrfs-upgrade.tgz; echo "push rc=$?"
echo 'cd /root/t && sha256sum btrfs-upgrade.tgz && tar xzf btrfs-upgrade.tgz && mkdir -p /root/t/run && ls /root/t | paste -sd" "' | timeout 300 python3 bin/d0.py lab-btrfs 240 - | tail -4
echo "lab-btrfs: PUSHED $(date -u +%FT%TZ)"
exec bash bin/btrfs-upgrade.sh
