#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver; B=$W/bin; L=$W/logs
until grep -q CHAIN_VB9_DONE $L/chain-vb9.out; do sleep 10; done
echo "CHAIN vb10 start $(date -u +%FT%TZ)"
rm -rf $W/xfer/p246e-dir $W/xfer/p246e.img; mkdir -p $W/xfer/p246e-dir
cp $W/build/patched/qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64.rpm $W/xfer/p246e-dir/
truncate -s 8M $W/xfer/p246e.img
/sbin/mke2fs -t ext4 -q -L P246E -d $W/xfer/p246e-dir $W/xfer/p246e.img
python3 $B/hotplug.py u25vb add p246e $W/xfer/p246e.img ro | tail -1
timeout 180 $B/d0.py u25vb 90 - <<'EOF'
udevadm settle; sleep 2
DEV=$(lsblk -dnpo NAME,SERIAL | awk '$2=="p246e"{print $1; exit}')
[ -n "$DEV" ] || { lsblk -o NAME,SIZE,LABEL,SERIAL; exit 1; }
mkdir -p /mnt/p246e && mount -o ro "$DEV" /mnt/p246e && cp /mnt/p246e/*.rpm /root/ver/ && umount /mnt/p246e && rmdir /mnt/p246e
sha256sum /root/ver/qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64.rpm
EOF
echo "CHAIN vb10 copy rc=$?"
python3 $B/hotplug.py u25vb del p246e | tail -1
$B/d0bg.sh start u25vb vb10 $B/vb-10-partitions-follow-parent.sh | tail -1
$B/d0bg.sh wait u25vb vb10 3300
echo "CHAIN_VB10_DONE $(date -u +%FT%TZ)"
