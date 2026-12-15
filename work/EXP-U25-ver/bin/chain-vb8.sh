#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver; B=$W/bin; L=$W/logs
echo "CHAIN vb8 start $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rm -rf $W/xfer/p246d-dir $W/xfer/p246d.img; mkdir -p $W/xfer/p246d-dir
cp $W/build/patched/qubes-core-dom0-linux-4.3.26-1.4.pr246d.fc41.x86_64.rpm $W/xfer/p246d-dir/
truncate -s 8M $W/xfer/p246d.img
/sbin/mke2fs -t ext4 -q -L P246D -d $W/xfer/p246d-dir $W/xfer/p246d.img
python3 $B/hotplug.py u25vb add p246d $W/xfer/p246d.img ro | tail -1
timeout 180 $B/d0.py u25vb 90 - <<'EOF'
udevadm settle; sleep 2
DEV=$(lsblk -dnpo NAME,SERIAL | awk '$2=="p246d"{print $1; exit}')
[ -n "$DEV" ] || { lsblk -o NAME,SIZE,LABEL,SERIAL; exit 1; }
mkdir -p /mnt/p246d && mount -o ro "$DEV" /mnt/p246d && cp /mnt/p246d/*.rpm /root/ver/ && umount /mnt/p246d && rmdir /mnt/p246d
sha256sum /root/ver/qubes-core-dom0-linux-4.3.26-1.4.pr246d.fc41.x86_64.rpm
EOF
echo "CHAIN vb8 copy rc=$?"
python3 $B/hotplug.py u25vb del p246d | tail -1
$B/d0bg.sh start u25vb vb08 $B/vb-08-final.sh | tail -1
$B/d0bg.sh wait u25vb vb08 3300
echo "CHAIN_VB8_DONE $(date -u +%FT%TZ)"
