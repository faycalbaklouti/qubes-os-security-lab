#!/bin/bash
# EXP-U25 Setup A step 3: build the dom0 script that plants guest metadata and observes dom0 (run on aws4).
set -eu
cd /srv/qubes-lab/runs/EXP-U25
FSID=${1:?dom0 btrfs fsid}
./bin/mkblobs.sh "$FSID" >> blobs-build.log 2>&1
B=blobs
{
echo 'set -u; L=/root/u25; mkdir -p $L; cd $L'
echo 'echo "## pre-create loop nodes so audit can watch them before the qubes attach"'
echo 'truncate -s 1M $L/dummy.img; for i in $(seq 24); do losetup -f --show $L/dummy.img; done > $L/dummy-loops; for d in $(cat $L/dummy-loops); do losetup -d $d; done; rm -f $L/dummy-loops $L/dummy.img; ls /dev/loop[0-9]* | wc -l'
echo 'qvm-start e2e-u25-pv e2e-u25-md e2e-u25-fs e2e-u25-vol 2>&1; qvm-ls --raw-data --fields name,state | grep e2e-u25'
python3 bin/mkplant.py $B/pv-u25-guestvg.img e2e-u25-pv private
python3 bin/mkplant.py $B/md-u25.img e2e-u25-md private
python3 bin/mkplant.py $B/btrfs-fsid-$FSID.img e2e-u25-fs private
python3 bin/mkplant.py $B/pv-qubes_dom0.img e2e-u25-vol volatile
echo 'for q in e2e-u25-pv e2e-u25-md e2e-u25-fs; do for i in $(seq 90); do qvm-check --running -q $q 2>/dev/null || break; sleep 2; done; echo "$q now: $(qvm-ls --raw-data --fields state $q)"; done'
echo 'echo "## private images now start with (dom0 view of the files):"'
echo 'for q in pv md fs; do f=/var/lib/qubes/appvms/e2e-u25-$q/private.img; echo "$f sector1=$(dd if=$f bs=512 skip=1 count=1 status=none | head -c 8 | od -An -c | tr -s " ") md@4K=$(dd if=$f bs=4096 skip=1 count=1 status=none | head -c 4 | od -An -tx1 | tr -s " ") btrfs-magic=$(dd if=$f bs=65536 skip=1 count=1 status=none | head -c 72 | tail -c 8)"; done'
echo 'DEVS="$(ls /dev/loop[0-9]*)" bash /root/u25/bin/audit-arm.sh | tail -3'
echo 'udevadm monitor -k -u -p -s block > $L/udev-monitor-A03.txt 2>&1 & UM=$!'
echo 'for q in e2e-u25-pv e2e-u25-md e2e-u25-fs; do qvm-features $q qrexec ""; qvm-start $q 2>&1; done'
echo 'sleep 30; kill $UM'
echo 'echo "## udev events for loop devices (ID_FS / ignore flags)"; grep -E "^(UDEV|KERNEL)\[|^DEVNAME=/dev/loop|^ID_FS_TYPE|^DM_UDEV_DISABLE_DISK_RULES_FLAG|^UDEV_DISABLE_PERSISTENT|^QUBES_EXPORT|^UDISKS_IGNORE" $L/udev-monitor-A03.txt | grep -B1 -A4 "DEVNAME=/dev/loop" | head -80'
echo 'TAG=A-running-after-plant bash /root/u25/bin/dom0-observe.sh'
echo 'bash /root/u25/bin/audit-report.sh'
} > logs-gen/A03.sh
wc -c logs-gen/A03.sh
