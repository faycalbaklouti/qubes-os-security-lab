#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver; B=$W/bin; L=$W/logs
echo "CHAIN vb start $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rm -rf $W/xfer/t805-dir $W/xfer/t805.img; mkdir -p $W/xfer/t805-dir
cp $W/work/devices_block_pr805.py $W/xfer/t805-dir/
truncate -s 8M $W/xfer/t805.img
/sbin/mke2fs -t ext4 -q -L T805 -d $W/xfer/t805-dir $W/xfer/t805.img
python3 $B/hotplug.py u25vb add t805 $W/xfer/t805.img ro | tail -1
timeout 180 $B/d0.py u25vb 90 - <<'EOF'
udevadm settle; sleep 2
DEV=$(lsblk -dnpo NAME,SERIAL | awk '$2=="t805"{print $1; exit}')
[ -n "$DEV" ] || { lsblk -o NAME,SIZE,LABEL,SERIAL; exit 1; }
mkdir -p /mnt/t805 && mount -o ro "$DEV" /mnt/t805 && cp /mnt/t805/devices_block_pr805.py /root/ver/ && umount /mnt/t805 && rmdir /mnt/t805
sha256sum /root/ver/devices_block_pr805.py
EOF
echo "CHAIN vb copy rc=$?"
python3 $B/hotplug.py u25vb del t805 | tail -1
$B/d0bg.sh start u25vb vb07 $B/vb-07-last-checks.sh | tail -1
$B/d0bg.sh wait u25vb vb07 3300
echo "CHAIN_VB_DONE $(date -u +%FT%TZ)"
